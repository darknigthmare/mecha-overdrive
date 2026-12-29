// Package the illustrated guide without bundling the game or the external atlas.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import assert from 'node:assert/strict';
import { ROOT } from './godot-web-contract.mjs';

const read = path => readFileSync(join(ROOT, path));
const version = read('VERSION').toString().trim();
const source = read('docs/guide-circuit-zero.html').toString();
assert(source.includes('MECHA OVERDRIVE ' + version + '</title>'), 'Version du guide à vérifier.');
const formats = {webp:'image/webp', svg:'image/svg+xml', ttf:'font/ttf', jpg:'image/jpeg', png:'image/png'};
const inline = source.replace(/\.\.\/media\/([\w./-]+)/g, (_, file) => {
  assert(!file.includes('..'), 'Chemin de ressource invalide.');
  const mime = formats[file.split('.').at(-1)];
  assert(mime, 'Format inconnu dans le guide ' + file);
  const bytes = read('media/' + file);
  assert(bytes.length > 0, 'Ressource vide ' + file);
  return 'data:' + mime + ';base64,' + bytes.toString('base64');
}).replaceAll('href="atlas-rivages.html', 'href="https://mecha-overdrive.vercel.app/docs/atlas-rivages.html');
assert(!inline.includes('../media/'), 'Une ressource reste externe.');
const output = process.argv[2] || 'MECHA-OVERDRIVE-Guide-' + version + '.html';
writeFileSync(output, inline, {flag:'wx'});
console.log(output);
