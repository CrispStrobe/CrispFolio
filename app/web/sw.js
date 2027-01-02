// tool/web_startup.py fills in the revision and the shell assets at build time.
const CACHE_VERSION = '__CRISPFOLIO_CACHE_VERSION__';
const SCOPE = self.registration.scope;
const SCOPE_PATH_LEN = new URL(SCOPE).pathname.length;
const PREFIX = 'crispfolio-' + SCOPE + '|';
// A manual reload alternates between two names so a failed refresh can
// never overwrite the live shell, even when both builds have the same hash.
const RELOAD = self.location?.search;
const RESET = /^\?reset=\d+-\d+$/.test(RELOAD);
const HARD_RELOAD = RESET || RELOAD === '?reload=1' || RELOAD === '?reload=0';
const CACHE_NAME = PREFIX + CACHE_VERSION + (RESET ? '|' + RELOAD : RELOAD === '?reload=1' ? '|fresh' : '');
const INTEGRITY = /*__CRISPFOLIO_INTEGRITY__*/ {};
const PRECACHE_URLS = /*__CRISPFOLIO_PRECACHE_URLS__*/ [
  './',
  './index.html',
  './manifest.json',
  './favicon.png',
  './flutter_bootstrap.js',
];
const VERSIONED_MANIFESTS = new Set(['version.json', 'reader-release.json', 'model-inventory.json']);
const SKIP_PATH = /^(sources|readings|models|packs|meaning|dataset-index)\//;
const WORKER_PATH = /^worker(_bootstrap|_module\d+)?\.(m?js|wasm)$/;

const DOCUMENT_LOADERS = new Set(['scan_document.mjs', 'ocr_browser.mjs']);

// Detect WasmGC support (same minimal struct module Flutter checks) so install
// only precaches the executable runtime this browser will actually run. The
// alternate runtime remains online and caches on demand via fetch if ever used.
function supportsWasmGc() {
  try {
    return typeof WebAssembly === 'object' &&
      typeof WebAssembly.validate === 'function' &&
      WebAssembly.validate(new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0, 1, 5, 1, 95, 1, 120, 0]));
  } catch {
    return false;
  }
}

// Existing windows may predate this protocol. In that case cache both app
// runtimes so the first offline reload can still start.
async function activeRenderer() {
  try {
    const windows = await self.clients.matchAll({type: 'window', includeUncontrolled: true});
    const reader = windows.find(client => client.url.startsWith(SCOPE));
    if (!reader) return null;
    const {port1, port2} = new MessageChannel();
    return await new Promise(resolve => {
      const finish = value => {
        clearTimeout(timer);
        port1.close();
        resolve(value);
      };
      const timer = setTimeout(() => finish(null), 750);
      port1.onmessage = event => finish(event.data);
      reader.postMessage('crispfolio-renderer', [port2]);
    });
  } catch {
    return null;
  }
}

function preferredUiLanguage() {
  try {
    return (self.navigator?.language || '').split('-')[0].toLowerCase();
  } catch {
    return '';
  }
}

function selectPrecacheUrls(
  urls,
  wasmGc,
  renderer,
  uiLang = preferredUiLanguage(),
) {
  const skip = new Set();
  const variants = ['skwasm', 'skwasm_heavy', 'canvaskit', 'chromium/canvaskit'];
  const wasmApp = renderer === 'skwasm' || renderer === 'skwasm_heavy';
  const runtime = wasmApp ? ['./main.dart.wasm', './main.dart.mjs'] : ['./main.dart.js'];
  if (variants.includes(renderer) && runtime.every(path => urls.includes(path)) &&
      ['js', 'wasm'].every(ext => urls.includes('./canvaskit/' + renderer + '.' + ext))) {
    for (const variant of variants) {
      if (variant === renderer) continue;
      skip.add('./canvaskit/' + variant + '.js');
      skip.add('./canvaskit/' + variant + '.wasm');
    }
    if (wasmApp) {
      skip.add('./main.dart.js');
    } else {
      skip.add('./main.dart.wasm');
      skip.add('./main.dart.mjs');
    }
  }
  // The background worker selects its runtime independently of Flutter.
  if (wasmGc && urls.includes('./worker.wasm') && urls.includes('./worker.mjs')) {
    skip.add('./worker.js');
  } else if (!wasmGc && urls.includes('./worker.js')) {
    skip.add('./worker.wasm');
    skip.add('./worker.mjs');
    skip.add('./worker.support.js');
  }
  if (uiLang) {
    if (uiLang !== 'de') skip.add('./assets/ui-de.json');
    if (uiLang !== 'fr') skip.add('./assets/ui-fr.json');
  }
  return urls.filter(path => !skip.has(path));
}

let cachePromise;
function openCache() {
  return cachePromise || (cachePromise = caches.open(CACHE_NAME).catch(error => {
    cachePromise = undefined;
    throw error;
  }));
}

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const existing = await caches.has(CACHE_NAME);
    const cache = await openCache();
    // Keep the last working shell if this deployment is incomplete. Limit
    // concurrent requests on a slow link. Optional resources load on demand.
    // Fetch the large, integrity-checked executables one at a time so the
    // browser need only buffer one for verification. Revalidate on normal
    // upgrades, bypass HTTP cache entirely on a manual refresh.
    const installUrls = selectPrecacheUrls(PRECACHE_URLS, supportsWasmGc(), await activeRenderer());
    const large = /^\.\/(main\.dart|worker)\.(js|wasm)$/;
    const queue = installUrls.filter(path => !large.test(path));
    const executables = installUrls.filter(path => large.test(path));
    let failure;
    async function fill(paths) {
      while (paths.length && !failure) {
        const path = paths.shift();
        try {
          // Fetch the small entry points afresh. A mixed deployment must
          // fail installation even when the stale response has status 200.
          // Larger assets can still reuse their HTTP cache body after a 304.
          const integrity = INTEGRITY[path];
          const cacheMode = HARD_RELOAD || (integrity && !large.test(path)) ? 'reload' : 'no-cache';
          await cache.add(new Request(path, {cache: cacheMode, integrity}));
        } catch (error) {
          failure = error;
        }
      }
    }
    // Finish any outstanding writes before reclaiming a failed installation.
    await Promise.all([fill(queue), fill(queue), fill(executables)]);
    if (failure) {
      if (!existing) {
        cachePromise = undefined;
        await caches.delete(CACHE_NAME);
      }
      throw failure;
    }
  })());
  // An old reader can still be editing a transcription or using deferred
  // modules. Switch versions together once those tabs have closed.
});

self.addEventListener('message', event => {
  const client = event.source;
  if (!client?.url?.startsWith(SCOPE)) return;
  if (event.data === 'crispfolio-build') {
    // Read the installed version, never the network-first public manifest.
    event.waitUntil((async () => {
      const response = await (await openCache()).match('./version.json');
      if (!response) return;
      const {commit, datasetRevision, buildUtc} = await response.json();
      client.postMessage({type: 'crispfolio-build', build: [commit, datasetRevision, buildUtc].join('|')});
    })());
  } else if (RESET && event.data === RELOAD && client.url.startsWith(SCOPE + 'readings/update/')) {
    // Only the explicit recovery window can promote its verified waiting worker.
    event.waitUntil(self.skipWaiting());
  }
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
  if (!url.href.startsWith(SCOPE)) return;
  const path = url.pathname.slice(SCOPE_PATH_LEN);
  // The reader owns installed texts and models. Duplicating them here can
  // exhaust the browser's storage and make a removed resource reappear.
  if (SKIP_PATH.test(path)) return;
  event.respondWith((async () => {
    const cache = await openCache();
    if (request.mode === 'navigate') {
      return (await cache.match('./index.html')) || fetch(request);
    }
    if (VERSIONED_MANIFESTS.has(path)) {
      try {
        return await fetch(request);
      } catch {
        return (await cache.match(request, {ignoreSearch: true})) || Response.error();
      }
    }
    // Dart imports these two shell files with ?v=<git hash>. Resolve only
    // those requests to the installed URL. Codec and model keys stay exact.
    const loader = DOCUMENT_LOADERS.has(path) && /^\?v=[0-9a-f]+$/.test(url.search);
    const cached = await cache.match(loader ? './' + path : request, {
      ignoreSearch: WORKER_PATH.test(path),
    });
    if (cached) return cached;
    const response = await fetch(request);
    if (response.status === 200 && response.type === 'basic') {
      // A full cache must not break reading online.
      try { await cache.put(request, response.clone()); } catch {}
    }
    return response;
  })());
});
