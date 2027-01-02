{{flutter_js}}
{{flutter_build_config}}

// Everything the app needs comes with it. Without this line Flutter would load
// missing characters from Google and so tell Google what is being read.
const config = { fontFallbackBaseUrl: "fallback-fonts/" };
// Compare the compiled JS/Wasm with the HTML actually in this window. A
// network version.json can be newer than both while offline tabs are open.
window.addEventListener('flutter-first-frame', () => {
  const dataset = document.documentElement.dataset;
  let offered = false;
  function checkBuild() {
    if (!offered && mixedReaderBuild(dataset)) {
      offered = true;
      readerNotice(document.baseURI, true);
    }
  }
  checkBuild();
  const workers = navigator.serviceWorker;
  if (!workers) return;
  function inspectController() {
    workers.controller?.postMessage('crispfolio-build');
  }
  workers.addEventListener('message', event => {
    if (!event.source || event.source !== workers.controller || event.data?.type !== 'crispfolio-build') return;
    dataset.readerController = event.data.build;
    checkBuild();
  });
  // An explicit reset in another tab can replace the controller while this
  // window is editing. Offer a reset here too, without navigating it.
  workers.addEventListener('controllerchange', inspectController);
  inspectController();
}, {once: true});
// The worker can't see window.ImageDecoder or WebGL. Tell it which local
// renderer actually loaded, including when Flutter fell back to JavaScript.
function readerRenderer(entries, base) {
  const root = new URL('canvaskit/', base).href;
  for (const {name} of entries) {
    if (!name.startsWith(root)) continue;
    const match = /^(skwasm(?:_heavy)?|(?:chromium\/)?canvaskit)\.(?:js|wasm)(?:[?#].*)?$/.exec(name.slice(root.length));
    if (match) return match[1];
  }
  return null;
}

navigator.serviceWorker?.addEventListener('message', event => {
  if (event.data !== 'crispfolio-renderer' || !event.ports[0]) return;
  event.ports[0].postMessage(readerRenderer(performance.getEntriesByType('resource'), document.baseURI));
});

_flutter.loader.load({
  config,
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine(config);
    await appRunner.runApp();
    // Register the offline-first PWA service worker scoped to the deployment
    // path (including GitHub Pages subpaths like /CrispFolio/) after startup so
    // precaching never competes with cold first-frame rendering.
    if ("serviceWorker" in navigator) {
      registerReader().then(watchReaderUpdates).catch(() => {});
    }
  },
});

async function registerReader() {
  const workers = navigator.serviceWorker;
  const scope = new URL('./', document.baseURI).href;
  const registration = await workers.getRegistration(scope);
  // Registering the bare URL again would supersede a manual reload while
  // it is waiting for other windows, or reinstall immediately afterwards.
  if (registration?.scope === scope &&
      [registration.active, registration.installing, registration.waiting].some(worker =>
        worker?.scriptURL === scope + 'sw.js?reload=1' ||
        worker?.scriptURL?.startsWith(scope + 'sw.js?reset=') ||
        worker?.scriptURL === scope + 'sw.js?reload=0')) return registration;
  return workers.register('./sw.js', {scope: './', updateViaCache: 'none'});
}

// A normal reload still belongs to the old worker while reader windows are
// open. Offer a deliberate handoff instead of reloading an editor mid-session.
function watchReaderUpdates(registration) {
  let announced;
  function showUpdate() {
    const waiting = registration.waiting;
    if (!waiting || !registration.active || announced === waiting) return;
    announced = waiting;
    if (mixedReaderBuild(document.documentElement?.dataset)) return;
    const notice = readerNotice(registration.scope, false);
    waiting.addEventListener('statechange', () => notice.remove(), {once: true});
  }
  function observe() {
    registration.installing?.addEventListener('statechange', showUpdate);
    showUpdate();
  }
  registration.addEventListener('updatefound', observe);
  observe();
  let checked = Date.now();
  function check() {
    if (!navigator.onLine || registration.installing || registration.waiting) return;
    checked = Date.now();
    registration.update().catch(() => {});
  }
  if (navigator.serviceWorker.controller) check();
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden && Date.now() - checked > 3600000) check();
  });
}

function mixedReaderBuild(dataset) {
  const shell = dataset?.readerShell;
  if (!shell || shell.startsWith('__')) return false;
  return shell !== dataset.readerApp || (!!dataset.readerController && shell !== dataset.readerController);
}

function readerNotice(scope, mixed) {
  const language = navigator.language.split('-')[0];
  const [label, dismiss, reset] = {
    de: ['Neue Version öffnen', 'Schließen', 'Zurücksetzen'],
    fr: ['Ouvrir la nouvelle version', 'Fermer', 'Réinitialiser'],
  }[language] || ['Open updated reader', 'Dismiss', 'Hard reset'];
  const notice = document.createElement('aside');
  notice.setAttribute('role', 'status');
  notice.style.cssText = 'position:fixed;bottom:1rem;right:1rem;z-index:2147483647;' +
    'display:flex;align-items:center;gap:1em;padding:.6em 1em;border-radius:.5em;' +
    'background:#26506e;color:white;font:16px system-ui;box-shadow:0 2px 6px #0004';
  const link = document.createElement('a');
  link.target = mixed ? '_self' : '_blank';
  link.rel = 'noopener';
  link.style.color = 'inherit';
  link.textContent = mixed ? reset : label;
  const updateLink = () => {
    const url = new URL('readings/update/index.html', scope);
    url.searchParams.set(mixed ? 'reset' : 't', Date.now());
    url.hash = location.hash;
    link.href = url.href;
  };
  updateLink();
  link.onclick = updateLink;
  const close = document.createElement('button');
  close.textContent = dismiss;
  close.onclick = () => notice.remove();
  notice.append(link, close);
  document.body.append(notice);
  return notice;
}
