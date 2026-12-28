// tool/web_startup.py fills in the revision and the shell assets at build time.
const CACHE_VERSION = '__CRISPFOLIO_CACHE_VERSION__';
const PREFIX = 'crispfolio-' + self.registration.scope + '|';
const CACHE_NAME = PREFIX + CACHE_VERSION;
const PRECACHE_URLS = /*__CRISPFOLIO_PRECACHE_URLS__*/ [
  './',
  './index.html',
  './manifest.json',
  './favicon.png',
  './flutter_bootstrap.js',
];

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const existing = await caches.has(CACHE_NAME);
    const cache = await caches.open(CACHE_NAME);
    // Keep the last working shell if this deployment is incomplete. Limit
    // concurrent requests on a slow link. Optional resources load on demand.
    const queue = PRECACHE_URLS.slice();
    let failure;
    async function fill() {
      while (queue.length && !failure) {
        const path = queue.shift();
        try {
          await cache.add(new Request(path, {cache: 'reload'}));
        } catch (error) {
          failure = error;
        }
      }
    }
    // Finish any outstanding writes before reclaiming a failed installation.
    await Promise.all([fill(), fill(), fill()]);
    if (failure) {
      if (!existing) await caches.delete(CACHE_NAME);
      throw failure;
    }
  })());
  // An old reader can still be editing a transcription or using deferred
  // modules. Switch versions together once those tabs have closed.
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    for (const key of keys) {
      if (key.startsWith(PREFIX) && key !== CACHE_NAME) await caches.delete(key);
    }
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET' || request.headers.has('Range') ||
      request.headers.has('Authorization') || request.cache === 'no-store') return;
  const url = new URL(request.url);
  if (!url.href.startsWith(self.registration.scope)) return;
  const path = url.pathname.slice(new URL(self.registration.scope).pathname.length);
  // The reader owns installed texts and models. Duplicating them here can
  // exhaust the browser's storage and make a removed resource reappear.
  if (/^(sources|readings|models|packs|meaning)\//.test(path)) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE_NAME);
    if (request.mode === 'navigate') {
      return (await cache.match('./index.html')) || fetch(request);
    }
    if (['version.json', 'reader-release.json', 'model-inventory.json'].includes(path)) {
      try {
        return await fetch(request);
      } catch {
        return (await cache.match(request, {ignoreSearch: true})) || Response.error();
      }
    }
    const worker = /^worker(_bootstrap)?\.(m?js|wasm)$/.test(path);
    const cached = await cache.match(request, {ignoreSearch: worker});
    if (cached) return cached;
    const response = await fetch(request);
    if (response.status === 200 && response.type === 'basic') {
      // A full cache must not break reading online.
      try { await cache.put(request, response.clone()); } catch {}
    }
    return response;
  })());
});
