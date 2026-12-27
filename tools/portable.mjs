// Create a local, single-file copy of the validated Web export. No server needed.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { gzipSync } from 'node:zlib';
import assert from 'node:assert/strict';
import { GODOT_WEB_ROOT, ROOT, PACK, packLoader, readWebPack, artifactContract, computeGodotSourceDigest } from './godot-web-contract.mjs';

const read = name => readFileSync(join(GODOT_WEB_ROOT, name));
const build = JSON.parse(read('build.json'));
assert.equal(build.sourceSha256, computeGodotSourceDigest());
const pack = readWebPack(build);
assert.deepEqual(build.artifacts, artifactContract(pack));
const base = 'mecha-overdrive';
let page = read(base + '.html').toString().replace('lang="en"', 'lang="fr"');
const loader = packLoader(build.packParts, build.artifacts[PACK]);
assert.ok(page.includes(loader));
page = page.replace(loader, '');
// A standalone document already embeds every runtime resource.
page = page.replace('\n\toffline()',
  "\n\tcopy.text = 'Jeu autonome. Ce fichier contient déjà le jeu complet et fonctionne sans connexion.'");
for (const suffix of ['.icon.png', '.apple-touch-icon.png', '.png']) {
  const name = base + suffix;
  page = page.replace('"' + name + '"', '"data:image/png;base64,' + read(name).toString('base64') + '"');
}
const resources = {};
for (const suffix of ['.wasm', '.pck']) {
  const path = base + suffix;
  resources[path] = gzipSync(path === PACK ? pack : read(path), { level: 7 }).toString('base64');
}
const decode = `
const localData = ${JSON.stringify(resources)};
async function localResource(path) {
  const encoded = localData[path];
  if (!encoded) throw new Error('Données absentes pour ' + path);
  if (!globalThis.DecompressionStream) throw new Error('Utilisez un navigateur récent compatible avec la décompression gzip.');
  const bytes = typeof Uint8Array.fromBase64 === 'function'
    ? Uint8Array.fromBase64(encoded)
    : Uint8Array.from(atob(encoded), c => c.charCodeAt(0));
  const body = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
  const mime = path.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream';
  return new Response(body, {headers:{'Content-Type':mime}});
}
`;
let engine = read(base + '.js').toString();
assert(engine.includes('return fetch(file).then('));
engine = engine.replace('return fetch(file).then(', 'return localResource(file).then(');
for (const suffix of ['.audio.worklet.js', '.audio.position.worklet.js']) {
  const statement = 'return `' + '${loadPath}' + suffix + '`;';
  assert(engine.includes(statement));
  const url = JSON.stringify('data:text/javascript;base64,' + read(base + suffix).toString('base64'));
  engine = engine.replace(statement, () => 'return ' + url + ';');
}
// The local file has no service worker origin. Keep the hosted runtime untouched.
engine = engine.replaceAll('"serviceWorker"in navigator', 'location.protocol!=="file:"&&"serviceWorker"in navigator');
const notice = readFileSync(join(ROOT, 'THIRD_PARTY_NOTICES.md'), 'utf8');
page = page.replace('<script src="mecha-overdrive.js"></script>', () =>
  '<!--\n' + notice + '\n-->\n<script>\n' + decode + engine.replace(/<\/script/gi, '<\\/script') + '\n</script>');
const output = process.argv[2] || 'MECHA-OVERDRIVE-' + build.gameVersion + '.html';
writeFileSync(output, page, {flag: 'wx'});
console.log(output);
