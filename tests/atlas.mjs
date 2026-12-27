// Guard the public atlas and the actual URLs shipped to browsers. Godot
// independently rebuilds the catalogue during frontier_catalogue_test.
import { readFileSync } from 'node:fs';
import { strict as assert } from 'node:assert';

const read = file => readFileSync(new URL('../' + file, import.meta.url));
const page = read('docs/atlas-rivages.html').toString();
const src = read('media/rivages/atlas.js').toString().trim();
const data = JSON.parse(src.slice(src.indexOf('{'), -1));
const {order, regions, raids, raidOrder, letters, min, max, resolution, limit} = data;
const worker = read('service-worker.js').toString();
const version = JSON.parse(read('godot3d/build.json')).gameVersion;
assert(page.includes(version) && worker.includes('-cz-v' + version));
assert(page.indexOf('atlas.js') > 0 && page.indexOf('atlas.js') < page.indexOf('navigation.js'));
assert(!/https?:\/\//.test(page));
assert(read('index.html').includes('rivages.webp') && worker.includes('rivages.webp'));
assert(read('media/rivages/rivages.webp').length > 10000);
assert.equal(order.length, 6);
assert.equal(letters, 'ABCDEFGHIJKLMNOPQRSTUVWXY');
assert.equal((new Set(order)).size, order.length);
assert.equal((new Set(raidOrder)).size, 12);
assert.equal(Object.keys(raids).length, 12);
const ids = new Set();
const moves = new Set();
const codes = new Set();
const distance = (a,b) => Math.hypot(a[0]-b[0], a[1]-b[1]);
const point = p => Array.isArray(p) && p.length === 2 && p.every(x => Number.isFinite(x) && Math.abs(x) <= limit);
for (const zone of order) {
  const w = regions[zone];
  const art = read('media/rivages/' + zone + '.webp');
  assert.equal(art.toString('ascii', 0, 4), 'RIFF');
  assert.equal(art.toString('ascii', 8, 12), 'WEBP');
  assert.equal(art.readUInt32LE(4), art.length-8);
  assert(worker.includes(zone + '.webp'));
  assert.equal(Buffer.from(w.relief, 'base64').length, resolution**2);
  assert.deepEqual(w.routes.map(r => r.kind), ['sprint','sprint','sprint','sprint','rush','delta']);
  assert.deepEqual([w.sites.length,w.lanes.length,w.ports.length,w.mail.length,w.gaps.length,w.wells.length], [6,4,3,3,6,4]);
  assert(w.fauna[0] in w.sites && w.story[0] in w.sites);
  assert.equal(w.nodes.length, letters.length);
  assert(w.nodes.every(point));
  for (const [pos, destination] of w.ports) {
    assert(point(pos) && zone !== destination);
    assert(regions[destination].ports.some(([,back]) => back === zone));
  }
  for (const route of w.routes) {
    assert(!ids.has(route.id) && route.path.every(point));
    ids.add(route.id);
    if (route.kind === 'rush') assert.equal(route.path.length,6);
    if (route.kind !== 'delta') continue;
    assert.deepEqual(Object.keys(route.forks),['2','5','8']);
    for (const i of [2,5,8]) {
      const via = p => distance(p,route.path[i-1])+distance(p,route.path[i+1]);
      assert(point(route.forks[i]) && via(route.forks[i])>via(route.path[i]), route.id);
    }
  }
  assert.equal(w.links.length,w.nodes.length);
  for (const [i,row] of w.links.entries()) {
    assert.equal(new Set(row).size,row.length);
    for (const j of row) {
      assert(j!==i && w.links[j].includes(i) && distance(w.nodes[i],w.nodes[j])<=870);
      moves.add([zone,Math.min(i,j),Math.max(i,j)].join('/'));
    }
  }
  assert.equal(w.models.length,3);
  for (const model of w.models) {
    assert(model.length>=min && model.length<=max && new Set(model).size===model.length);
    for (const [k,c] of [...model].entries()) {
      const i=letters.indexOf(c);
      assert(i>=0 && (!k || w.links[i].includes(letters.indexOf(model[k-1]))));
    }
    codes.add(zone.slice(0,2).toUpperCase()+'-'+model);
  }
  assert.deepEqual(w.freight.path[0], w.freight.path.at(-1));
}
assert.deepEqual([ids.size, moves.size, codes.size], [36,416,18]);
const stages=raidOrder.flatMap(key=>{
  assert.equal(raids[key][2].length,4);
  return raids[key][2];
});
assert.deepEqual(new Set(stages),ids);
const guide=read('docs/guide-circuit-zero.html').toString();
for (const [,token] of guide.matchAll(/atlas-rivages\.html#atlas=([^"]+)"/g)) {
  const [type,id,option] = token.split('.');
  if (codes.has(token)) continue;
  if (type==='race') {
    assert(ids.has(id),token);
    if (option) assert(id.endsWith('_rush') ? [...option].sort().join('')==='ABCD' : id.endsWith('_delta') && /^[BO]{3}$/.test(option));
  } else assert(['wild','story','ship'].includes(type) && order.includes(id) && !option,token);
}
console.log('Atlas • 6 panoramas, 36 courses, 48 étapes, 416 liaisons et 18 modèles vérifiés.');
