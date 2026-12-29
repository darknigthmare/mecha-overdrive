import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, extname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

export const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
export const GODOT_ROOT = join(ROOT, 'godot');
export const GODOT_WEB_ROOT = join(ROOT, 'godot3d');

export const GODOT_WEB_ARTIFACTS = [
  'mecha-overdrive.html',
  'offline.js',
  'mecha-overdrive.js',
  'mecha-overdrive.wasm',
  'mecha-overdrive.pck',
  'mecha-overdrive.audio.worklet.js',
  'mecha-overdrive.audio.position.worklet.js',
  'mecha-overdrive.png',
  'mecha-overdrive.icon.png',
  'mecha-overdrive.apple-touch-icon.png',
];

const SOURCE_ROOTS = ['project.godot', 'export_presets.cfg', 'assets', 'scenes', 'scripts', 'web'];
const EXCLUDED_DIRECTORIES = new Set(['.godot', 'export', 'tests']);
const EXCLUDED_FILE_SUFFIXES = ['.rej'];

function collect(path) {
  const information = statSync(path);
  if (information.isFile()) {
    if (path.endsWith('.import') && dirname(path) !== join(GODOT_ROOT, 'assets', 'textures', 'openai')
        && path !== join(GODOT_ROOT, 'assets', 'stand', 'atelier.webp.import')
        && path !== join(GODOT_ROOT, 'assets', 'textures', 'livery_ink.svg.import')) return [];
    if (EXCLUDED_FILE_SUFFIXES.some((suffix) => path.endsWith(suffix))) return [];
    return [path];
  }
  const files = [];
  for (const entry of readdirSync(path, { withFileTypes: true })) {
    if (entry.isDirectory() && EXCLUDED_DIRECTORIES.has(entry.name)) continue;
    files.push(...collect(join(path, entry.name)));
  }
  return files;
}

const TEXT_EXTENSIONS = new Set([
  '.html', '.js', '.cfg', '.gd', '.gdshader', '.gdshaderinc', '.godot', '.json', '.md',
  '.shader', '.svg', '.tres', '.tscn', '.txt', '.uid', '.import',
]);

function readSource(path) {
  const bytes = readFileSync(path);
  if (!TEXT_EXTENSIONS.has(extname(path).toLowerCase())) return bytes;
  return Buffer.from(bytes.toString('utf8').replaceAll('\r\n', '\n'));
}

export function sourceFiles() {
  return SOURCE_ROOTS.flatMap((entry) => collect(join(GODOT_ROOT, entry)))
    .sort((left, right) => left.localeCompare(right, 'en'));
}

export function sha256File(path) {
  return createHash('sha256').update(readFileSync(path)).digest('hex');
}

export function computeGodotSourceDigest() {
  const hash = createHash('sha256');
  for (const path of sourceFiles()) {
    const name = relative(GODOT_ROOT, path).replaceAll('\\', '/');
    hash.update(name);
    hash.update('\0');
    hash.update(readSource(path));
    hash.update('\0');
  }
  return hash.digest('hex');
}

export const PACK = 'mecha-overdrive.pck';
export const PART_SIZE = 3_000_000;
const partName = index => index === 0 ? PACK : PACK + '.' + index;
const fingerprint = data => ({ bytes: data.length, sha256: createHash('sha256').update(data).digest('hex') });

export function packParts(pack) {
  const parts = [];
  for (let offset = 0; offset < pack.length; offset += PART_SIZE) {
    parts.push({ file: partName(parts.length), ...fingerprint(pack.subarray(offset, offset + PART_SIZE)) });
  }
  return parts;
}

// The Godot file is one logical artifact. Its numbered transport pieces are independently verifiable.
export function readWebPack(build = JSON.parse(readFileSync(join(GODOT_WEB_ROOT, 'build.json'), 'utf8'))) {
  const expected = build.artifacts[PACK];
  assert.equal(build.packParts.length, Math.ceil(expected.bytes / PART_SIZE), 'Nombre de fragments PCK');
  const chunks = build.packParts.map((part, i) => {
    const file = partName(i);
    const bytes = readFileSync(join(GODOT_WEB_ROOT, file));
    assert.deepEqual(part, { file, ...fingerprint(bytes) }, 'Fragment PCK invalide ' + file);
    assert.equal(bytes.length, Math.min(PART_SIZE, expected.bytes - i * PART_SIZE), 'Découpage PCK');
    return bytes;
  });
  const pack = Buffer.concat(chunks);
  assert.deepEqual(fingerprint(pack), expected, 'Paquet PCK complet invalide');
  return pack;
}

// Embedded only in the public HTML. Use the engine's own byte-buffer preload API.
function mountPack(engine, packName, parts, expected) {
  const preload = engine.preloadFile.bind(engine);
  const verify = async (data, spec) => {
    if (data.byteLength !== spec.bytes) throw new Error('Données incomplètes pour ' + (spec.file || packName));
    if (globalThis.crypto?.subtle) {
      const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', data));
      const hex = Array.from(digest, value => value.toString(16).padStart(2, '0')).join('');
      if (hex !== spec.sha256) throw new Error('Données endommagées pour ' + (spec.file || packName));
    }
  };
  engine.preloadFile = async (file, path) => {
    if (file !== packName) return preload(file, path);
    const pack = new Uint8Array(expected.bytes);
    const cancel = new AbortController();
    const url = part => part.file + '?v=' + part.sha256;
    let next = 0;
    let done = 0;
    async function receive() {
      while (next < parts.length && !cancel.signal.aborted) {
        const index = next++;
        const part = parts[index];
        // A brief outage or a single truncated reply should not discard a
        // complete download. On retry ask for a fresh response for this part.
        for (let attempt = 0; ; attempt++) {
          try {
            const response = await fetch(url(part), {
              signal: AbortSignal.any ? AbortSignal.any([cancel.signal, AbortSignal.timeout(90000)]) : cancel.signal,
              cache: attempt ? 'reload' : 'default'
            });
            if (!response.ok) throw new Error('Chargement impossible de ' + part.file);
            const data = await response.arrayBuffer();
            await verify(data, part);
            pack.set(new Uint8Array(data), index * parts[0].bytes);
            done += data.byteLength;
            packProgress(done);
            break;
          } catch (error) {
            if (attempt === 2 || cancel.signal.aborted) throw error;
            await new Promise(resolve => setTimeout(resolve, (attempt + 1) * 450));
          }
        }
      }
    }
    try {
      // Limit simultaneous pieces in memory, especially on mobile WebGL.
      await Promise.all(Array.from({ length: Math.min(4, parts.length) }, receive));
      await verify(pack, expected);
      packProgress(done, true);
    } finally { cancel.abort(); }
    return preload(pack.buffer, path);
  };
}

export function packLoader(parts, expected) {
  const args = [PACK, parts, expected].map(value => JSON.stringify(value)).join(', ');
  return ('\n(' + mountPack.toString() + ')(engine, ' + args + ');\n').replaceAll('\r\n', '\n');
}

export function artifactContract(pack = readWebPack()) {
  return Object.fromEntries(GODOT_WEB_ARTIFACTS.map((name) => {
    if (name === PACK) return [name, fingerprint(pack)];
    const path = join(GODOT_WEB_ROOT, name);
    return [name, { bytes: statSync(path).size, sha256: sha256File(path) }];
  }));
}
