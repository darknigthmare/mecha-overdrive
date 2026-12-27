import assert from 'node:assert/strict';
import { readdirSync, readFileSync, writeFileSync, unlinkSync } from 'node:fs';
import { join } from 'node:path';
import {
  GODOT_ROOT, GODOT_WEB_ROOT, PACK, PART_SIZE, packLoader, packParts, readWebPack,
  artifactContract,
  computeGodotSourceDigest,
} from './godot-web-contract.mjs';

const worker = readFileSync(join(GODOT_ROOT, 'web/offline.js'), 'utf8').replaceAll('\r\n', '\n');
writeFileSync(join(GODOT_WEB_ROOT, 'offline.js'), worker, 'utf8');
const htmlOutput = join(GODOT_WEB_ROOT, 'mecha-overdrive.html');
const output = join(GODOT_WEB_ROOT, 'build.json');
const packPath = join(GODOT_WEB_ROOT, PACK);
const entry = 'const engine = new Engine(GODOT_CONFIG);';
const html = readFileSync(htmlOutput, 'utf8');
const config = JSON.parse(html.match(/^const GODOT_CONFIG = (.+);$/m)[1]);
assert.ok(html.includes(entry), 'Initialisation Godot absente');
if (html.includes('function mountPack(')) {
  // A second stamp validates the prior export but never certifies it against newer sources.
  const prior = JSON.parse(readFileSync(output, 'utf8'));
  const pack = readWebPack(prior);
  assert.equal(prior.sourceSha256, computeGodotSourceDigest(), 'Nouvel export Godot requis');
  assert.deepEqual(prior.artifacts, artifactContract(pack));
  assert.ok(html.includes(packLoader(prior.packParts, prior.artifacts[PACK])));
  process.exit(0);
}
const pack = readFileSync(packPath);
assert.equal(pack.length, config.fileSizes[PACK], 'Export PCK tronqué');
const parts = packParts(pack);
const artifacts = artifactContract(pack);
const loader = packLoader(parts, artifacts[PACK]);
const stamped = html.replace(entry, () => entry + loader).trimEnd() + '\n';
for (const [i, part] of parts.entries()) {
  if (i !== 0) writeFileSync(join(GODOT_WEB_ROOT, part.file), pack.subarray(i * PART_SIZE, (i + 1) * PART_SIZE));
}
for (const file of readdirSync(GODOT_WEB_ROOT)) {
  if (/^mecha-overdrive\.pck\.\d+$/.test(file) && !parts.some(part => part.file === file)) {
    unlinkSync(join(GODOT_WEB_ROOT, file));
  }
}
writeFileSync(packPath, pack.subarray(0, PART_SIZE));
writeFileSync(htmlOutput, stamped, 'utf8');

const gameVersion = readFileSync(join(GODOT_WEB_ROOT, '..', 'VERSION'), 'utf8').trim();
const manifest = {
  schema: 1,
  gameVersion,
  godotVersion: '4.7.2',
  preset: 'Web',
  threads: false,
  sourceSha256: computeGodotSourceDigest(),
  artifacts: artifactContract(pack),
  packParts: parts,
};

readWebPack(manifest);
writeFileSync(output, `${JSON.stringify(manifest, null, 2)}\n`, 'utf8');
console.log(`Godot Web build stamped: ${manifest.sourceSha256}`);
