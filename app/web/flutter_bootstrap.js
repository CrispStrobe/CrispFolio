{{flutter_js}}
{{flutter_build_config}}

// Everything the app needs comes with it. Without this line Flutter would load
// missing characters from Google and so tell Google what is being read.
const config = { fontFallbackBaseUrl: "fallback-fonts/" };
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
    const language = navigator.language.split('-')[0];
    const [label, dismiss] = {
      de: ['Neue Version öffnen', 'Schließen'],
      fr: ['Ouvrir la nouvelle version', 'Fermer'],
    }[language] || ['Open updated reader', 'Dismiss'];
    const notice = document.createElement('aside');
    notice.setAttribute('role', 'status');
    notice.style.cssText = 'position:fixed;bottom:1rem;right:1rem;z-index:2147483647;' +
      'display:flex;align-items:center;gap:1em;padding:.6em 1em;border-radius:.5em;' +
      'background:#26506e;color:white;font:16px system-ui;box-shadow:0 2px 6px #0004';
    const link = document.createElement('a');
    link.target = '_blank';
    link.rel = 'noopener';
    link.style.color = 'inherit';
    link.textContent = label;
    const updateLink = () => {
      link.href = new URL('readings/update/index.html', registration.scope).href + location.hash;
    };
    updateLink();
    link.onclick = updateLink;
    const close = document.createElement('button');
    close.textContent = dismiss;
    close.onclick = () => notice.remove();
    notice.append(link, close);
    document.body.append(notice);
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
