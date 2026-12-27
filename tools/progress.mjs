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
// The frontier has one terrain per world, independently from its events.
// Keep the original eight circuits intact in all historic columns.
const atlas = read('godot/scripts/data/frontier_atlas.gd')
const blockOf = (text, key) => text.split('const ' + key + ' := {')[1].split('\n}')[0]
const namesOf = key => [...blockOf(atlas, key).matchAll(/^\t"([a-z_]+)":/gm)].map(m => m[1])
const zones = namesOf('WORLDS')
const routes = namesOf('ROUTES')
const rushes = routes.filter(id => id.endsWith('_rush'))
const relays = blockOf(atlas, 'TRANSMISSIONS').match(/^\t\t\[/gm).length
const stamps = [...blockOf(atlas, 'MAIL').matchAll(/"id":"(\w+)"/g)].map(m => m[1])
const jumps = blockOf(atlas, 'FLIGHTS').match(/^\t\t\[Vector2/gm).length
const bridges = blockOf(atlas, 'SKYWAYS').match(/^\t\t\[/gm).length
for (const name of ['MAIL','FLIGHTS','SKYWAYS','TRANSMISSIONS']) assert.deepEqual(namesOf(name), zones, name)
assert.equal(new Set(stamps).size, stamps.length)
assert.equal(new Set(routes).size, routes.length)
assert.equal(zones.length * 6, relays)
assert.equal(zones.length * 6, routes.length)
const seriesEvents = [...blockOf(atlas, 'RAIDS').matchAll(/"routes":(\[[^\]]+\])/g)].flatMap(m => JSON.parse(m[1]))
assert.equal(seriesEvents.length, namesOf('RAIDS').length * 4)
assert.deepEqual([...new Set(seriesEvents)].sort(), [...routes].sort(), 'Tous les tracés de terrain ont leur manche')
for (const zone of zones) {
  const name = zone.slice(0, 2) + '_log'
  assert(art.includes('zone.left(2)+"_log"') && files.includes(name + '.png'))
  for (const suffix of ['_strand', '_wall', '_west']) assert(files.includes(zone.slice(0, 2) + suffix + '.png'))
  assert(files.includes(zone + '.png'))
}
for (const sheet of ['twelve', 'wildlife', 'freight']) assert(files.includes(sheet + '.png') && art.includes(sheet))
slices += relays + 3 * zones.length

// Cross-check the benchmark matrix, including all category-specific purses.
// The eleven CSVs below use fixed, unquoted ASCII identifiers.
function auditRows(name, count) {
  const raw = read('docs/audits/' + latest + '.0-' + name + '.csv').trim().split('\n')
  const header = raw.shift().split(',')
  assert.equal(raw.length, count, name)
  return raw.map(line => {
    const values = line.split(',')
    assert.equal(header.length, values.length)
    return Object.fromEntries(header.map((k, i) => [k, values[i]]))
  })
}
const purse = read('godot/scripts/systems/race_purse.gd')
const ordering = JSON.parse(purse.split('const CRAFT := ')[1].split('\n')[0])
assert.deepEqual([...ordering].sort(), [...chassis].sort())
const trip = key => JSON.parse('{' + blockOf(purse, key).trim().replace(/,$/, '') + '}')
const bench = trip('PACK')
const trial = trip('TRIAL')
const layoutIds = worlds.flatMap(world => [world, ...[1, 2, 3].map(n => world + '/v' + n)])
const layoutId = row => (row.track || row.course) + (+row.layout ? '/v' + row.layout : '')
const nFrames = ordering.length
const races = auditRows('grilles', routes.length * nFrames + 3 * zones.length)
const roads = auditRows('circuits', layoutIds.length * nFrames)
assert(races.every(row => routes.includes(row.course) && +row.finishers === 8 && +row.resets === 0))
assert(roads.every(row => +row.finished === 8 && +row.dnf === 0 && +row.stalled === 0 && +row.laps === 3 && row.items === 'true'))
const regulars = races.filter(row => row.grid_policy === 'division')
assert.equal(regulars.length, routes.length * nFrames)
assert.equal(new Set(races.filter(row => row.grid_policy === 'mixed').map(row => row.course)).size, 3 * zones.length)
assert.deepEqual(Object.keys(bench).sort(), [...layoutIds, ...routes].sort())
assert.deepEqual(Object.keys(trial).sort(), [...layoutIds].sort())
const durations = new Set()
for (const event of [...roads,...regulars]) {
  const id = layoutId(event)
  const i = ordering.indexOf(event.chassis)
  const key = id + '/' + event.chassis
  assert(i >= 0 && bench[id] && !durations.has(key), key)
  durations.add(key)
  assert(Math.abs(bench[id][i] - Number(event.mean_time_s)) <= 0.5001, 'Référence de prime ' + key)
}
function distinct(rows, fields) {
  assert.equal(new Set(rows.map(r => fields.map(f => r[f]).join('/'))).size, rows.length, 'Doublon ' + fields.join('/'))
  if (fields.includes('chassis')) assert(rows.every(r => ordering.includes(r.chassis)))
  if (fields.includes('zone')) assert(rows.every(r => zones.includes(r.zone)))
}
const timed = auditRows('chronos', roads.length * 3)
distinct(timed, ['course','layout','chassis','style'])
for (const row of timed) {
  const aim = trial[layoutId(row)][ordering.indexOf(row.chassis)]
  assert(['0','1','2'].includes(row.style))
  assert.equal(+row.target_s, aim)
  assert.equal(+row.prize_cr, Math.round(aim * (+row.total_s <= aim ? 950 : 700) / 60))
}
const mail = auditRows('courrier', stamps.length * nFrames)
distinct(mail, ['mission','chassis'])
assert(mail.every(r => stamps.includes(r.mission) && r.sceau === 'true' && +r.impacts === 0))
const pairs = auditRows('depassements', layoutIds.length * 200 * 2)
distinct(pairs, ['course','layout','mount','side'])
assert(pairs.every(r => layoutIds.includes(layoutId(r)) && Math.abs(+r.side) === 1 &&
  +r.min_road_margin_m > 0 && +r.min_lane_gap_m > 0 && +r.min_tps_arm_m > 0))
const forks = namesOf('FORKS')
assert.deepEqual(forks.sort(), routes.filter(id => id.endsWith('_delta')).sort())
const ways = auditRows('deltas', forks.length * nFrames * 8)
distinct(ways, ['course','chassis','choices'])
assert(ways.every(r => forks.includes(r.course) && /^[0-7]$/.test(r.choices) &&
  +r.metres > 0 && +r.resets === 0 && +r.hits === 0))
const cards = read('godot/scripts/world/frontier_roadbook.gd')
const parseTable = (source, key) => JSON.parse('{' + blockOf(source, key).trim().replace(/,$/, '') + '}')
const templates = Object.entries(parseTable(cards, 'DEFAULTS')).flatMap(([zone, presets]) =>
  presets.map(name => zone.slice(0, 2).toUpperCase() + '-' + name))
const specials = auditRows('speciales', templates.length * (nFrames + 1))
distinct(specials, ['course','chassis'])
const reverse = code => code.slice(0,3) + [...code.slice(3)].reverse().join('')
assert.deepEqual(specials.filter(r => r.grid_policy === 'mixed').map(r => r.course).sort(), templates.map(reverse).sort())
assert(specials.every(r => +r.finishers === 8 && +r.resets === 0 &&
  (r.grid_policy === 'mixed' || (r.grid_policy === 'division' && templates.includes(r.course)))))
const cargo = auditRows('escortes', zones.length * nFrames)
const deadlines = Object.fromEntries([...blockOf(atlas, 'FREIGHT').matchAll(/^\t"(\w+)": \{[\s\S]*?"goal":(\d+)/gm)].map(m => [m[1],+m[2]]))
distinct(cargo, ['zone','chassis'])
assert(cargo.every(r => +r.stage === 3 && +r.hits === 0 && +r.resets === 0 &&
  +r.goal_s === deadlines[r.zone] && +r.elapsed_s <= +r.goal_s))
const wind = parseTable(read('godot/scripts/data/wind_wells.gd'), 'GOALS')
const bursts = auditRows('meteo', zones.length * 4 * nFrames * 2)
distinct(bursts, ['zone','point','chassis','boost'])
assert(bursts.every(r => +r.charges === 1 && +r.hits === 0 && +r.kmh >= 90 &&
  wind[r.zone][+r.point] === +r.target_kmh && (r.boost === '0' || (r.boost === '1' && +r.kmh >= +r.target_kmh))))
const floods = auditRows('marees', nFrames * 2)
distinct(floods, ['course','chassis'])
assert(floods.every(r => ['na_isles','na_surge'].includes(r.course) &&
  +r.dry_s < +r.flood_s && +r.terrace_s < +r.flood_s))
const legs = auditRows('raids', seriesEvents.length)
distinct(legs, ['raid','leg'])
for (const r of legs) {
  const offset = namesOf('RAIDS').indexOf(r.raid)
  assert(offset >= 0 && /^[1-4]$/.test(r.leg) && +r.resets === 0 && +r.rank >= 1 && +r.rank <= 8)
  assert.equal(r.course, seriesEvents[4 * offset + Number(r.leg) - 1])
}
console.log('Terres libres vérifiées avec', durations.size, 'références,', timed.length, 'chronos et', pairs.length * 2, 'dépassements.')
const catalogue = report.split('## Contenu mesurable\n')[1].trimStart().split('\n\n')[0].split('\n')
  .map(line => line.split('|').slice(1, -1).map(cell => cell.trim()))
assert.deepEqual(catalogue[0].slice(1, -1), versions.map(v => v + '.0'), 'Versions du catalogue')
for (const row of catalogue.slice(2)) assert.equal(row.length, versions.length + 2, row[0])
for (const [label, expected] of [
  ['Catégories et cadres', chassis.length], ['Configurations locomotrices', chassis.length * perFrame],
  ['Modules', modules.length], ['Circuits', worlds.length], ['Championnats', database('CHAMPIONSHIPS').length],
  ['Territoires ouverts', zones.length], ['Raids', namesOf('RAIDS').length], ['Ruées', rushes.length],
  ['Sprints en terrain libre', routes.length - rushes.length - forks.length], ['Deltas', forks.length],
  ['Modèles de spéciales', templates.length], ['Défis météo', bursts.length / 2 / nFrames],
  ['Escortes', cargo.length / nFrames], ['Tracés chronométrés', layoutIds.length], ['Relais illustrés', relays], ['Tremplins', jumps],
  ['Missions de courrier', stamps.length], ['Voies hautes', bridges], ['Grilles de terrain', races.length],
  ['Grilles IA à trois tours', roads.length],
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
