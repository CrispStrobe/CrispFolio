// Older readers intercept every navigation except a few data paths, including
// readings/. Keep this entry point there so even an old cached shell can reach it.
export async function recover(browser, report, pause = ms => new Promise(done => setTimeout(done, ms))) {
  const {location, navigator, caches} = browser;
  const root = new URL('../../', location.href);
  const target = new URL(root);
  target.hash = location.hash;
  const params = new URL(location.href).searchParams;
  const reset = params.has('reset');
  const workers = navigator.serviceWorker;
  let reader = await workers?.getRegistration(root.href);
  // A fresh browser, or an unrelated registration on the same origin.
  if (!workers || (reader && reader.scope !== root.href) || (!reader && !reset)) {
    return location.replace(target.href);
  }

  const versionUrl = new URL('version.json', root);
  const published = new URL(versionUrl);
  // A Pages edge can keep the bare version.json after a deployment, even
  // when the browser bypasses its own cache.
  published.searchParams.set('t', Date.now());
  const response = await browser.fetch(published.href, {cache: 'no-store'});
  if (!response.ok) throw Error('Cannot check the published version');
  const version = await response.json();
  if (!version.commit || !version.gitHash || !version.version) throw Error('Incomplete reader version');

  async function checkCache(script) {
    const query = script && new URL(script).search;
    const suffix = query?.startsWith('?reset=') ? '|' + query : query === '?reload=1' ? '|fresh' : '';
    const dataset = version.datasetRevision ? '-' + version.datasetRevision : '';
    const key = version.cacheVersion || version.version + '-' + version.gitHash + dataset;
    const cacheName = 'crispfolio-' + root.href + '|' + key + suffix;
    const installed = await caches.match(versionUrl.href, {cacheName});
    const cached = await installed?.json();
    if (cached?.commit !== version.commit || cached.buildUtc !== version.buildUtc ||
        cached.datasetRevision !== version.datasetRevision) {
      throw Error('The active reader does not match the published version');
    }
  }

  const helper = new URL('standby.js', location.href);
  if (!reset && workers.controller && workers.controller.scriptURL !== helper.href) {
    await workers.register(helper.href, {scope: new URL('./', helper).href, updateViaCache: 'none'});
    for (let i = 0; workers.controller?.scriptURL !== helper.href; i++) {
      if (i === 100) throw Error('Could not release the update window');
      await pause(100);
    }
  }

  // Routine updates wait for editing windows. A user-requested reset installs
  // a separate cache even if a stale worker is already waiting in Safari.
  async function waitForActivation(script) {
    const deadline = Date.now() + 180000;
    while (reader.installing || reader.waiting || reader.active?.state === 'activating') {
      if (script) {
        if (Date.now() > deadline) throw Error('Reset timed out');
        const candidate = reader.waiting;
        if (candidate?.scriptURL === script.href) {
          // A stale CDN worker must not be forced over the working reader.
          await checkCache(candidate.scriptURL);
          if (candidate === reader.waiting) candidate.postMessage(script.search);
        }
        report('installing');
      } else {
        report(reader.waiting ? 'waiting' : 'installing');
      }
      await pause(500);
    }
  }
  if (reset) {
    report('installing');
    const script = new URL('sw.js', root);
    script.search = '?reset=' + Date.now() + '-' + Math.floor(Math.random() * 1e9);
    reader = await workers.register(script.href, {scope: root.href, updateViaCache: 'none'});
    await waitForActivation(script);
    if (reader.active?.scriptURL !== script.href) throw Error('Reset install failed');
  } else if (params.has('reload')) {
    await waitForActivation();
    report('installing');
    // Changing the script URL forces an install even when sw.js is byte
    // identical. Switch back to the ordinary cache on the next hard reload.
    const slot = reader.active?.scriptURL?.endsWith('?reload=1') ? 0 : 1;
    const script = new URL('sw.js?reload=' + slot, root).href;
    reader = await workers.register(script, {scope: root.href, updateViaCache: 'none'});
    await waitForActivation();
    if (reader.active?.scriptURL !== script) throw Error('The refresh did not finish');
  } else {
    if (!reader.installing) await reader.update();
    await waitForActivation();
  }
  if (reader.active?.state !== 'activated') throw Error('Reader did not activate');
  await checkCache(reader.active.scriptURL);
  location.replace(target.href);
}
