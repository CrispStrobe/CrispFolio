// Older readers intercept every navigation except a few data paths, including
// readings/. Keep this entry point there so even an old cached shell can reach it.
export async function recover(browser, report, pause = ms => new Promise(done => setTimeout(done, ms))) {
  const {location, navigator, caches} = browser;
  const root = new URL('../../', location.href);
  const target = new URL(root);
  target.hash = location.hash;
  const workers = navigator.serviceWorker;
  let reader = await workers?.getRegistration(root.href);
  // A fresh browser, or an unrelated registration on the same origin.
  if (!reader || reader.scope !== root.href) return location.replace(target.href);

  const versionUrl = new URL('version.json', root);
  const response = await browser.fetch(versionUrl.href, {cache: 'no-store'});
  if (!response.ok) throw Error('Cannot check the published version');
  const version = await response.json();
  const helper = new URL('standby.js', location.href);
  if (workers.controller && workers.controller.scriptURL !== helper.href) {
    await workers.register(helper.href, {scope: new URL('./', helper).href, updateViaCache: 'none'});
    for (let i = 0; workers.controller?.scriptURL !== helper.href; i++) {
      if (i === 100) throw Error('Could not release the update window');
      await pause(100);
    }
  }

  // Never force an activation. Other readers may be editing a transcription
  // or using deferred code from their original build.
  async function waitForActivation() {
    while (reader.installing || reader.waiting || reader.active?.state === 'activating') {
      report(reader.waiting ? 'waiting' : 'installing');
      await pause(500);
    }
  }
  if (new URL(location.href).searchParams.has('reload')) {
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
  const suffix = reader.active?.scriptURL?.endsWith('?reload=1') ? '|fresh' : '';
  const cacheName = 'crispfolio-' + root.href + '|' + version.version + '-' + version.gitHash + suffix;
  const installed = await caches.match(versionUrl.href, {cacheName});
  const cached = await installed?.json();
  if (reader.active?.state !== 'activated' || !version.commit || cached?.commit !== version.commit ||
      cached.buildUtc !== version.buildUtc) {
    throw Error('The active reader does not match the published version');
  }
  location.replace(target.href);
}
