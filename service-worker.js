const CACHE = 'mecha-overdrive-cz-v2.30.0';
const CORE = [
  './', './index.html', './styles.css', './manifest.webmanifest', './media/icon.svg',
  './media/openai/mecha-overdrive-hero.png', './js/core.js', './js/data.js', './js/storage.js',
  './js/audio.js', './js/input.js', './js/track.js', './js/renderer.js', './js/game.js',
  './js/ui.js', './js/main.js',
  './media/stand/avant-grille.webp', './media/stand/overdrive.svg', './media/stand/BarlowCondensed-Bold.ttf',
];

// The pilot resources stay light. Installing the 3D game is still optional
// and is managed solely by godot3d/offline.js.
const PILOT_PAGES = ['atlas-rivages', 'guide-circuit-zero', 'progression'];
const MAP_FILES = ['atlas.js', 'navigation.js', 'navigation.css', 'kharis.webp',
  'nacre.webp', 'vesper.webp', 'silex.webp', 'oree.webp', 'ione.webp', 'rivages.webp', 'departs.js'];

async function installPortal() {
  const cache = await caches.open(CACHE);
  await cache.addAll([...CORE, './media/preview-rivages.jpg',
    ...MAP_FILES.map(file => './media/rivages/' + file)]);
  await Promise.all(PILOT_PAGES.map(async name => {
    const key = './docs/' + name + '.html';
    const page = await fetch(key, {cache: 'reload'});
    if (!page.ok || !page.headers.get('Content-Type')?.includes('text/html'))
      throw Error('Document indisponible ' + name);
    // Vercel removes .html, localhost keeps it. Save a non-redirected page
    // under one canonical key so offline reload works on either address.
    await cache.put(key, new Response(page.body, { headers: page.headers }));
  }));
  await self.skipWaiting();
}

self.addEventListener('install', event => event.waitUntil(installPortal()));

self.addEventListener('activate', (event) => {
  event.waitUntil(caches.keys()
    .then((keys) => Promise.all(keys.filter((key) => key.startsWith('mecha-overdrive-cz-') && key !== CACHE).map((key) => caches.delete(key))))
    .then(() => self.clients.claim()));
});

self.addEventListener('fetch', (event) => {
  const url = new URL(event.request.url);
  const isGodot3D = url.pathname === '/godot3d' || url.pathname.startsWith('/godot3d/');
  if (event.request.method !== 'GET' || url.origin !== self.location.origin || isGodot3D) return;
  if (event.request.mode === 'navigate') {
    const article = PILOT_PAGES.find(name => url.pathname === '/docs/' + name ||
      url.pathname === '/docs/' + name + '.html');
    event.respondWith(fetch(event.request).then(response => {
      if (response.status >= 500) throw Error('Connexion indisponible');
      return response;
    }).catch(async () => {
      // Vercel cleanUrls redirects /index.html to /. A redirected cached
      // response cannot safely satisfy an offline navigation, so use the
      // canonical root document installed in CORE as the app-shell fallback.
      const own = await caches.open(CACHE);
      if (article) {
        const saved = await own.match('./docs/' + article + '.html');
        if (saved) return saved;
      }
      return (await own.match('./')) || own.match('./index.html');
    }));
    return;
  }
  event.respondWith(caches.open(CACHE).then(cache => cache.match(event.request)).then((cached) => cached || fetch(event.request).then((response) => {
    if (response.ok && response.type === 'basic') {
      const copy = response.clone();
      return caches.open(CACHE).then(cache => cache.put(event.request, copy)).catch(() => {}).then(() => response);
    }
    return response;
  })));
});
