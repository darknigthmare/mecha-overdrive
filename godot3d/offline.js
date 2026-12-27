// Dedicated /godot3d/ worker. Ordinary visits always use the network.
// Only a player request stages a build. A single pointer selects the last
// complete copy, so a failed update cannot mix a new pack and old engine.
'use strict'
const scope = self.registration.scope
const page = 'mecha-overdrive'
const shelf = 'mecha-godot-versions'
const prefix = 'mecha-godot-pack-'
const files = [
  page + '.html', page + '.js', page + '.wasm', page + '.pck',
  page + '.audio.worklet.js', page + '.audio.position.worklet.js',
  page + '.png', page + '.icon.png', page + '.apple-touch-icon.png',
]
const pack = page + '.pck'
const isPart = key => /^mecha-overdrive\.pck\.[1-9]\d*$/.test(key)
const url = name => new URL(name, scope).href
const slot = url('current')
const local = 'horsligne'
const lock = 'mecha-overdrive-offline'
const digest = async bytes => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes)),
  b => b.toString(16).padStart(2, '0')).join('')

self.addEventListener('install', event => event.waitUntil(self.skipWaiting()))
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()))

async function current() {
  const descriptor = await (await caches.open(shelf)).match(slot)
  if (!descriptor) return null
  const info = await descriptor.json()
  if (!info.name.startsWith(prefix) || !await caches.has(info.name)) return null
  const keys = await (await caches.open(info.name)).keys()
  const present = new Set(keys.map(key => key.url))
  if (![...files, ...(info.extra || [])].every(name => present.has(url(name)))) return null
  return info
}
function snapshot(info) {
  if (!info) return { text: 'Aucune copie installée sur cet appareil.', version: '' }
  return { text: 'Copie prête   /   ' + info.version + '   •   ' + Math.ceil(info.bytes / 1e6) + ' Mo', version: info.version }
}
async function prune(keep) {
  // Retain a previous copy while a tab is still racing on that version.
  const active = await self.clients.matchAll({ type: 'window', includeUncontrolled: true })
  const ids = active.map(tab => new URL(tab.url).searchParams.get(local))
  for (const name of await caches.keys()) {
    if (name.startsWith(prefix) && name !== keep && !ids.includes(name.slice(prefix.length))) await caches.delete(name)
  }
}
async function installGame(report) {
  report({ text: 'Recherche de la version en ligne…' })
  const fetchFresh = name => fetch(url(name), { cache: 'no-store', mode: 'same-origin', signal: AbortSignal.timeout(90000) })
  const response = await fetchFresh('build.json')
  if (!response.ok) throw new Error('manifest')
  const manifest = await response.json()
  if (manifest.schema !== 1 || !/^\d+\.\d+\.\d+$/.test(manifest.gameVersion)) throw new Error('manifest')
  // The first shard keeps the historical name. Check all fragments before
  // moving the pointer, preserving existing monolithic offline copies.
  const parts = manifest.packParts || []
  if (!Array.isArray(parts) || parts.length > 100 ||
    parts.some((p, i) => p.file !== (i === 0 ? pack : pack + '.' + i) ||
      !Number.isSafeInteger(p.bytes) || p.bytes <= 0 || !/^[a-f0-9]{64}$/.test(p.sha256)) ||
    (parts.length && parts.reduce((total, p) => total + p.bytes, 0) !== manifest.artifacts[pack].bytes))
    throw new Error('manifest')
  const extra = parts.slice(1).map(p => p.file)
  const bytes = files.reduce((total, key) => total + manifest.artifacts[key].bytes, 0)
  if (!Number.isSafeInteger(bytes) || bytes > 300000000) throw new Error('manifest')
  // Use the full transport contract as the cache id. A changed fragment
  // list must never be treated as an already verified local installation.
  const signature = parts.length ? [manifest.artifacts, parts] : manifest.artifacts
  const id = await digest(new TextEncoder().encode(JSON.stringify(signature)))
  const name = prefix + id
  const info = await current()
  if (info?.name === name) {
    await prune(name).catch(() => {})
    return { ...snapshot(info), text: 'La copie est à jour   /   ' + info.version }
  }
  const store = await caches.open(name)
  let count = 0
  try {
    const whole = parts.length ? new Uint8Array(manifest.artifacts[pack].bytes) : null
    let offset = 0
    for (const key of [...files, ...extra]) {
      const expected = parts.find(p => p.file === key) || manifest.artifacts[key]
      const raw = await fetchFresh(key)
      if (!raw.ok || raw.status !== 200) throw new Error('response')
      const data = await raw.arrayBuffer()
      if (data.byteLength !== expected.bytes || await digest(data) !== expected.sha256) throw new Error('checksum')
      if (whole && (key === pack || isPart(key))) {
        whole.set(new Uint8Array(data), offset)
        offset += data.byteLength
      }
      // Clean URLs can redirect HTML. Store a direct 200 response so an
      // offline navigation does not inherit a redirect chain or encoding.
      const headers = new Headers(raw.headers)
      for (const field of ['content-length', 'content-encoding', 'vary', 'transfer-encoding']) headers.delete(field)
      await store.put(url(key), new Response(data, { headers }))
      count += data.byteLength
      report({ text: 'Fichiers vérifiés   /   ' + Math.floor(count / bytes * 100) + ' %' })
    }
    if (whole && (offset !== whole.length || await digest(whole) !== manifest.artifacts[pack].sha256))
      throw new Error('checksum')
    const next = { name, id, bytes, extra, version: manifest.gameVersion }
    await (await caches.open(shelf)).put(slot, Response.json(next))
    await prune(name).catch(() => {})
    return snapshot(next)
  } catch (error) {
    await caches.delete(name)
    throw error
  }
}
let busy = false
async function handle(action, port) {
  const report = state => port.postMessage(state)
  try {
    if (action === 'state') {
      report({ ...snapshot(await current()), done: true })
      return
    }
    if (busy) {
      report({ ...snapshot(await current()), text: 'Une opération est déjà en cours dans un autre onglet.', done: true })
      return
    }
    busy = true
    try {
      if (action === 'remove') {
        const tabs = await self.clients.matchAll({ type: 'window', includeUncontrolled: true })
        if (tabs.some(tab => tab.url.startsWith(scope) && new URL(tab.url).searchParams.has(local))) {
          report({ ...snapshot(await current()), text: 'Fermez les onglets hors ligne avant le retrait.', done: true })
          return
        }
        await (await caches.open(shelf)).delete(slot)
        await prune('')
        report({ ...snapshot(null), done: true })
      } else {
        const result = await installGame(report)
        report({ ...result, done: true })
      }
    } finally { busy = false }
  } catch (error) {
    const info = await current().catch(() => null)
    const reason = error.name === 'QuotaExceededError' ? 'Espace insuffisant.' :
      error.message === 'checksum' ? 'Fichier incomplet ou modifié.' : 'Connexion ou stockage indisponible.'
    report({ ...snapshot(info), text: reason + (info ? ' Copie ' + info.version + ' conservée.' : ' Réessayez en ligne.'), done: true })
  } finally { port.close() }
}
self.addEventListener('message', event => {
  if (!event.source?.url.startsWith(scope) || !event.ports[0] || !['state','save','remove'].includes(event.data?.action)) return
  const request = () => handle(event.data.action, event.ports[0])
  event.waitUntil(navigator.locks ? navigator.locks.request(lock, request) : request())
})

async function navigate(request, link) {
  if (!link.searchParams.has(local)) {
    try {
      const live = await fetch(request)
      if (live.ok || live.type === 'opaqueredirect' || live.status < 500) return live
    } catch { /* use only a complete pack */ }
  }
  const info = await current().catch(() => null)
  if (!info) {
    if (link.searchParams.has(local)) return Response.redirect(url(page + '.html'))
    return new Response('<!doctype html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>MECHA OVERDRIVE</title><body style="color:white;background:#091322;font:18px system-ui;padding:8%"><h1>MECHA OVERDRIVE</h1><p>Cette partie nécessite une connexion. Pour jouer hors ligne, installez une copie depuis l’accueil du jeu 3D.</p><a style="color:#76eaff" href="">Réessayer</a></body></html>', { status: 503, headers: { 'Content-Type': 'text/html;charset=UTF-8' } })
  }
  if (link.searchParams.get(local) !== info.id) {
    link.searchParams.set(local,info.id)
    return Response.redirect(link.href)
  }
  return (await caches.open(info.name)).match(url(page + '.html'))
}
self.addEventListener('fetch', event => {
  const request = event.request
  if (request.method !== 'GET' || !request.url.startsWith(scope)) return
  const link = new URL(request.url)
  const key = link.pathname.slice(new URL(scope).pathname.length)
  if (request.mode === 'navigate' && (key === page || key === page + '.html')) {
    event.respondWith(navigate(request,link))
  } else if ((files.includes(key) || isPart(key)) && event.clientId) {
    event.respondWith((async () => {
      const tab = await self.clients.get(event.clientId)
      const id = tab && new URL(tab.url).searchParams.get(local)
      if (id && /^[a-f0-9]{64}$/.test(id)) {
        const cached = await caches.match(url(key), { cacheName: prefix + id })
        return cached || Response.error()
      }
      return fetch(request)
    })())
  }
})
