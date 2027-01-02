// tool/web_startup.py fills in the revision and the shell assets at build time.
const CACHE_VERSION = '0.4.0+4-9245df2e62-b578f39402f0d759a2c7efedca49634dd5281493-2027-01-02T14:40:33Z';
const SCOPE = self.registration.scope;
const SCOPE_PATH_LEN = new URL(SCOPE).pathname.length;
const PREFIX = 'crispfolio-' + SCOPE + '|';
// A manual reload alternates between two names so a failed refresh can
// never overwrite the live shell, even when both builds have the same hash.
const RELOAD = self.location?.search;
const RESET = /^\?reset=\d+-\d+$/.test(RELOAD);
const HARD_RELOAD = RESET || RELOAD === '?reload=1' || RELOAD === '?reload=0';
const CACHE_NAME = PREFIX + CACHE_VERSION + (RESET ? '|' + RELOAD : RELOAD === '?reload=1' ? '|fresh' : '');
const INTEGRITY = {"./index.html": "sha256-g7NzyPkDxjbVVu1kZabbwKBrxjKgjaNwDGIbAf+KFa8=", "./version.json": "sha256-lQPNvd6RTnK/AsIDsyierX3RBa4qjfUHInQNCC8hAnY=", "./flutter_bootstrap.js": "sha256-KIUsqyOoUjVwS3iktKldzuLU0JDUHoJvoZZK7F01Fuc=", "./main.dart.mjs": "sha256-yy+ZoGxbQgz1C2VLCbHmxXHbBMNbu/Ksjv67rucBfCk=", "./main.dart.js": "sha256-gztCqrMK7wW4AWKK5gJx0etXRZsrB/bqKaI8u73/NwE=", "./main.dart.wasm": "sha256-7+ot0Gvl5g1FBVCBrlhCxuJQODr4MG6+MKRoKSXbdz4=", "./worker_bootstrap.js": "sha256-6BTtXJgDjwUD6glhX4SIHcgakpinpA+y06s8CThVqBY=", "./worker.js": "sha256-tvYM7PxgQb7WDsZUttAm2Akb9lvdxBQy93Iot76X2zY=", "./worker.wasm": "sha256-YC5kmRHOLBpPfDHovJHYqGxiqPbXKK7tb+t/KNp5K54=", "./worker.mjs": "sha256-ZDBP7+iG0CJs2JfpKbFfsn/7z3zn54nNDljq6TPmKVg=", "./worker.support.js": "sha256-KC2YqPn8QYmQG2DlyrFjoBE22HdlbdmqSllNPQ310q4=", "./assets/ui-de.json": "sha256-bswGFLNi6Ut4boXpBt/e32yGy6X9XgKEafDFAjIL4ig=", "./assets/ui-fr.json": "sha256-YKZBzDsodk3xJg0fdjalHdHfaz33CTr27NjS1xtkPxc=", "./": "sha256-g7NzyPkDxjbVVu1kZabbwKBrxjKgjaNwDGIbAf+KFa8="};
const PRECACHE_URLS = [
  "./",
  "./assets/AssetManifest.bin",
  "./assets/AssetManifest.bin.json",
  "./assets/FontManifest.json",
  "./assets/NOTICES",
  "./assets/assets/crispasr.json",
  "./assets/assets/crispfolio.txt",
  "./assets/assets/drey_proof.json",
  "./assets/assets/eiw_evidence_links.json",
  "./assets/assets/eiw_quran_coverage.json.gz",
  "./assets/assets/engines.txt",
  "./assets/assets/fonts/AlegreyaSans-Bold.ttf",
  "./assets/assets/fonts/AlegreyaSans-Medium.ttf",
  "./assets/assets/fonts/AlegreyaSans-Regular.ttf",
  "./assets/assets/fonts/EditionKanaHangul.ttf",
  "./assets/assets/fonts/EditionTitles.ttf",
  "./assets/assets/fonts/GentiumPlus-Italic.ttf",
  "./assets/assets/fonts/GentiumPlus-Regular.ttf",
  "./assets/assets/fonts/NotoSansCoptic-Regular.ttf",
  "./assets/assets/fonts/NotoSansSyriac.ttf",
  "./assets/assets/fonts/NotoSansThai.ttf",
  "./assets/assets/fonts/NotoSerifHebrew.ttf",
  "./assets/assets/fonts/OFL-alegreyasans.txt",
  "./assets/assets/fonts/OFL-gentiumplus.txt",
  "./assets/assets/fonts/OFL-notosanscoptic.txt",
  "./assets/assets/fonts/OFL-notosanssyriac.txt",
  "./assets/assets/fonts/OFL-notosansthai.txt",
  "./assets/assets/fonts/OFL-notoserifhebrew.txt",
  "./assets/assets/fonts/OFL-scheherazadenew.txt",
  "./assets/assets/fonts/PoetryKitab.ttf",
  "./assets/assets/fonts/ScheherazadeNew-Regular.ttf",
  "./assets/assets/georges-1843-sample.xml",
  "./assets/assets/historical_arabic_judaica_facsimiles.json",
  "./assets/assets/icon.png",
  "./assets/assets/medieval_sources.json",
  "./assets/assets/pokka_credits.md",
  "./assets/fonts/MaterialIcons-Regular.otf",
  "./assets/fonts/fallback/Roboto-Regular.ttf",
  "./assets/packages/folio_analysis/LICENSE-LATINCY.txt",
  "./assets/packages/folio_analysis/LICENSE-SPACY.txt",
  "./assets/packages/folio_core/LICENSE-SIL.txt",
  "./assets/packages/folio_import/LICENSE-PYSWORD.txt",
  "./assets/packages/folio_import/LICENSE-TUSTEP.txt",
  "./assets/packages/folio_tools/arabic_words.xz",
  "./assets/packages/material_ui/shaders/ink_sparkle.frag",
  "./assets/shaders/ink_sparkle.frag",
  "./assets/shaders/stretch_effect.frag",
  "./assets/ui-de.json",
  "./assets/ui-fr.json",
  "./canvaskit/canvaskit.js",
  "./canvaskit/canvaskit.wasm",
  "./canvaskit/chromium/canvaskit.js",
  "./canvaskit/chromium/canvaskit.wasm",
  "./canvaskit/skwasm.js",
  "./canvaskit/skwasm.wasm",
  "./canvaskit/skwasm_heavy.js",
  "./canvaskit/skwasm_heavy.wasm",
  "./crisp_nlp_worker.mjs",
  "./favicon.png",
  "./flutter.js",
  "./flutter_bootstrap.js",
  "./icons/Icon-192.png",
  "./icons/Icon-512.png",
  "./icons/Icon-maskable-192.png",
  "./icons/Icon-maskable-512.png",
  "./index.html",
  "./main.dart.js",
  "./main.dart.mjs",
  "./main.dart.wasm",
  "./manifest.json",
  "./ocr_browser.mjs",
  "./privacy.html",
  "./read_aloud.js",
  "./scan_document.mjs",
  "./version.json",
  "./worker.js",
  "./worker.mjs",
  "./worker.support.js",
  "./worker.wasm",
  "./worker_bootstrap.js"
];
const VERSIONED_MANIFESTS = new Set(['version.json', 'reader-release.json', 'model-inventory.json']);
const SKIP_PATH = /^(sources|readings|models|packs|meaning|dataset-index)\//;
const WORKER_PATH = /^worker(_bootstrap)?\.(m?js|wasm)$/;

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

function selectPrecacheUrls(urls, wasmGc) {
  const hasWasmApp = urls.includes('./main.dart.wasm') && urls.includes('./main.dart.mjs');
  const hasJsApp = urls.includes('./main.dart.js');
  const hasWasmWorker = urls.includes('./worker.wasm') && urls.includes('./worker.mjs');
  const hasJsWorker = urls.includes('./worker.js');
  const skip = new Set();
  if (wasmGc) {
    if (hasWasmApp) skip.add('./main.dart.js');
    if (hasWasmWorker) skip.add('./worker.js');
  } else {
    if (hasJsApp) {
      skip.add('./main.dart.wasm');
      skip.add('./main.dart.mjs');
    }
    if (hasJsWorker) {
      skip.add('./worker.wasm');
      skip.add('./worker.mjs');
      skip.add('./worker.support.js');
    }
  }
  return urls.filter(path => {
    if (skip.has(path)) return false;
    if (!wasmGc && hasJsApp && /^\.\/canvaskit\/skwasm/.test(path)) return false;
    return true;
  });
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
    const installUrls = selectPrecacheUrls(PRECACHE_URLS, supportsWasmGc());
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
