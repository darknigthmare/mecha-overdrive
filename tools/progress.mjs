// Run from the repository root with node tools/progress.mjs [--write].
// The tables are a human review. This tool verifies their evidence paths,
// the totals, the catalogue identifiers and the assets, without starting Godot.
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs'

const root = new URL('../', import.meta.url)
const read = file => readFileSync(new URL(file, root), 'utf8').replace(/\r\n/g, '\n')
const documentPath = 'docs/PROGRESSION.md'
const report = read(documentPath)
const statuses = ['Acquis', 'Partiel', 'Ouvert']
const versions = report.match(/^\| ID \| Critère \| (.+) \| Preuve et portée \|$/m)[1].split(' | ')
assert(versions.length >= 2 && versions.every((v, i) => /^\d+\.\d+$/.test(v)
  && (!i || v.localeCompare(versions[i - 1], 'fr', { numeric: true }) > 0)), 'Versions hors ordre')
const latest = versions.at(-1)
const all = []
const ids = new Set()
const sections = new Map()
let group

for (const line of report.split('\n')) {
  const title = line.match(/^### ([A-Z])\. (.+)$/)
  if (title) {
    group = title[1]
    assert(!sections.has(group), 'Axe en double ' + group)
    sections.set(group, { title: title[2], rows: [] })
    continue
  }
  if (!line.startsWith('| ') || !group) continue
  const cells = line.slice(1, -1).split('|').map(s => s.trim())
  assert.equal(cells.length, versions.length + 3, line)
  const [id, objective] = cells
  const proof = cells.at(-1)
  const history = cells.slice(2, -1)
  if (id === 'ID') {
    assert.deepEqual(history, versions, 'En-tête de versions incohérent')
    continue
  }
  assert(/^[A-Z]\d\d$/.test(id) && id[0] === group && !ids.has(id), 'ID invalide ou dupliqué ' + id)
  assert(objective && proof && history.every(s => statuses.includes(s)), id)
  if (history.some(s => s !== 'Ouvert')) {
    assert(/\]\(\.\.\//.test(proof), 'Preuve absente pour ' + id)
  }
  const row = { id, objective, ...Object.fromEntries(versions.map((v, i) => [v, history[i]])), proof }
  ids.add(id)
  sections.get(group).rows.push(row)
  all.push(row)
}
assert(all.length, 'Aucun critère trouvé')
// The dashboard's latest-release filter also includes improvements to
// already acquired goals. The review table lists all of those IDs.
const review = report.split('| Évolution de la ' + latest + '.0 |')[1]?.split('\n\n')[0]
assert(review, 'Revue manquante pour ' + latest)
const recent = [...new Set(review.split('\n').slice(2).flatMap(line =>
  line.split('|')[2]?.match(/\b[A-Z]\d\d\b/g) ?? []))]
assert(recent.length && recent.every(id => ids.has(id)), 'Critères de la revue inconnus')
for (const row of all) {
  if (row[latest] !== row[versions.at(-2)]) assert(recent.includes(row.id), 'Changement sans revue ' + row.id)
}
for (const file of [documentPath, 'docs/BIBLE_DU_JEU.md']) {
  for (const [, path] of read(file).matchAll(/\]\(([^)#\s]+)(?:#[^)]*)?\)/g)) {
    if (path.startsWith('https://') || path === 'progression.html') continue
    const location = new URL(path, new URL(file, root))
    assert(location.href.startsWith(root.href) && statSync(location).isFile(), path)
  }
}

const percent = (part, total) => (100 * part / total).toFixed(1).replace('.', ',') + ' %'
function summary(title, rows) {
  assert(rows.length, 'Axe vide ' + title)
  const counts = versions.map(v => rows.filter(r => r[v] === 'Acquis').length)
  const [partial, remaining] = statuses.slice(1).map(s => rows.filter(r => r[latest] === s).length)
  const done = counts.at(-1)
  const delta = done - counts[0]
  return '| ' + [title, rows.length, ...counts, partial, remaining, percent(done, rows.length),
    (delta > 0 ? '+' : '') + delta].join(' | ') + ' |'
}
const result = [
  '| Axe | Objectifs | ' + versions.map(v => 'Acquis ' + v).join(' | ') +
    ` | Partiels ${latest} | Ouverts ${latest} | Couverture ${latest} | Écart depuis ${versions[0]} |`,
  '|---|' + '---:|'.repeat(versions.length + 5),
  ...[...sections.values()].map(({ title, rows }) => summary(title, rows)),
  summary('**Ensemble**', all)
]
const totals = result.join('\n')
const block = /<!-- progress:start -->\n[\s\S]*?\n<!-- progress:end -->/
assert(block.test(report), 'Bloc de synthèse introuvable')
const next = report.replace(block, '<!-- progress:start -->\n' + totals + '\n<!-- progress:end -->')

// Check catalogue entries by stable IDs, including the IDs exposed in each atlas.
function series(file, name) {
  const source = read('godot/scripts/' + file + '.gd')
  const block = source.split('const ' + name + ':')[1]?.split('\n]')[0]
  assert(block, name)
  const entries = [...block.matchAll(/"id": "([a-z0-9_]+)"/g)].map(match => match[1])
  assert(entries.length && new Set(entries).size === entries.length, name)
  return entries
}
const database = name => series('data/game_database', name)
const art = read('godot/scripts/ui/league_art.gd')
const sky = read('godot/scripts/visual/circuit_presentation.gd')
const worlds = JSON.parse(sky.split('const WORLDS := ')[1].split('\n')[0])
const frames = [...art.matchAll(/"([a-z0-9_]+)": Rect2\(/g)].map(m => m[1])
const chassis = [...read('godot/scripts/data/game_database.gd').matchAll(/^\s*_chassis\("(\w+)"/gm)].map(m => m[1])
assert.deepEqual(frames.sort(), chassis.sort(), 'Silhouettes de châssis')
let slices = frames.length
for (const name of ['TRACKS', 'PILOTS', 'ITEMS']) {
  const ids = JSON.parse(art.split('const ' + name + ' := ')[1].split('\n')[0])
  // A track also owns a nested mechanic ID, not an atlas key.
  const entries = name === 'TRACKS'
    ? [...read('godot/scripts/data/game_database.gd').matchAll(/"id": "(\w+)", "name": "[^"]+", "region":/g)].map(m => m[1])
    : database(name)
  if (name === 'TRACKS') assert.deepEqual(worlds, entries, 'Ordre des panoramas')
  assert.deepEqual(ids.sort(), entries.sort(), name)
  slices += entries.length
}
const modules = database('MODULE_SLOTS').filter(id => id.includes('_'))
const drives = series('data/locomotion_catalog', 'DRIVE_OPTIONS')
const mounts = series('data/locomotion_catalog', 'MOUNT_OPTIONS')
const perFrame = drives.length * mounts.length
const pngFolder = 'godot/assets/textures/openai/'
const { assets, release } = JSON.parse(read(pngFolder + 'manifest.json'))
assert.equal(release, latest + '.0', 'Version du manifeste OpenAI')
const files = readdirSync(new URL(pngFolder, root)).filter(s => s.endsWith('.png'))
assert.deepEqual(files.sort(), assets.map(a => a.file).sort(), 'Fichiers du manifeste')
for (const name of ['sky_meridian', 'sky_frontier', 'circuit_deck', 'league_strip']) {
  assert(files.includes(name + '.png') && sky.includes(name + '.png'), name)
}
assert.equal(new Set(assets.map(a => a.sha256)).size, files.length, 'PNG dupliqué')
const catalogue = report.split('## Contenu mesurable\n')[1].trimStart().split('\n\n')[0].split('\n')
  .map(line => line.split('|').slice(1, -1).map(cell => cell.trim()))
assert.deepEqual(catalogue[0].slice(1, -1), versions.map(v => v + '.0'), 'Versions du catalogue')
for (const row of catalogue.slice(2)) assert.equal(row.length, versions.length + 2, row[0])
for (const [label, expected] of [
  ['Catégories et cadres', chassis.length], ['Configurations locomotrices', chassis.length * perFrame],
  ['Modules', modules.length], ['Circuits', worlds.length], ['Championnats', database('CHAMPIONSHIPS').length],
  ['PNG du manifeste OpenAI', files.length], ['Découpes d’interface', slices], ['Panoramas en course', worlds.length]
]) {
  assert.equal(catalogue.find(row => row[0] === label)?.at(-2), String(expected), label)
}
for (const asset of assets) {
  const content = readFileSync(new URL(pngFolder + asset.file, root))
  assert.equal(content.toString('hex', 0, 8), '89504e470d0a1a0a', asset.file)
  assert.deepEqual([content.readUInt32BE(16), content.readUInt32BE(20)], asset.dimensions, asset.file)
  assert.equal(createHash('sha256').update(content).digest('hex'), asset.sha256, asset.file)
  assert(asset.prompt && asset.generation_id && asset.usage?.length, asset.file)
}
console.log(totals)
console.log(chassis.length, 'cadres ×', perFrame, '=', chassis.length * perFrame, 'montages,',
  modules.length, 'modules,', database('CHAMPIONSHIPS').length, 'championnats,',
  files.length, 'PNG vérifiés,', slices, 'découpes d’interface,', worlds.length, 'panoramas référencés.')
const dashboard = 'docs/progression.html'
const html = read('tools/progress-view.html')
  .replace('/* REVIEW_DATA */', () => JSON.stringify({ versions, recent, groups: [...sections.values()] }).replaceAll('<', '\\u003c'))
// The dashboard is also served without the audit tree on Vercel.
for (const [, path] of html.matchAll(/(?:url\('|href=")([^'"]+\.jpg)['"]/g)) {
  assert(path.startsWith('../media/') && statSync(new URL(path, new URL(dashboard, root))).isFile(),
    'Image de progression indisponible sur le site public ' + path)
}
if (process.argv.includes('--write')) {
  writeFileSync(new URL(documentPath, root), next)
  writeFileSync(new URL(dashboard, root), html)
} else {
  assert(next === report, 'Synthèse à recalculer avec node tools/progress.mjs --write')
  assert(read(dashboard) === html, 'Tableau à recalculer avec node tools/progress.mjs --write')
}
