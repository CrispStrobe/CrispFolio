// node --test tool/test_reader_cache.mjs
import assert from 'node:assert/strict';
import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';

const sw = readFileSync(new URL('../app/web/sw.js', import.meta.url), 'utf8');
const scope = 'https://reader.example/library/';

function setup(missing, existing = false, integrity = {}, search = '', executables = []) {
  const handlers = {}, added = [], removed = [], fetched = [], promoted = [];
  const cache = {
    add: async request => {
      if (request.url === missing) throw Error('Cannot install');
      const fresh = search || (integrity[request.url] && !executables.includes(request.url));
      assert.equal(request.cache, fresh ? 'reload' : 'no-cache');
      assert.equal(request.integrity, integrity[request.url]);
      added.push(request.url);
    },
    match: async (request, {ignoreSearch = false} = {}) => {
      const url = new URL(request.url ?? request, scope);
      if (url.search && !ignoreSearch) return undefined;
      const path = url.href.slice(scope.length).split('?')[0];
      if (path === 'index.html') return 'offline';
      if (path === 'version.json') {
        return {json: async () => ({commit: 'installed', datasetRevision: 'data', buildUtc: 'then'})};
      }
      if (['worker.js', 'scan_document.mjs', 'ocr_browser.mjs', 'scan-codecs/scan_document.mjs',
           'ocr-codecs/ocr_browser.mjs', 'other.mjs'].includes(path)) return path;
    },
    put: async () => {}
  };
  const self = {
    registration: {scope}, location: {search},
    skipWaiting: async () => promoted.push(search),
    clients: {claim: async () => {}},
    addEventListener: (key, fn) => {handlers[key] = fn;}
  };
  const caches = {
    has: async () => existing,
    open: async () => cache,
    keys: async () => ['crispfolio-' + scope + '|old', 'crispfolio-https://reader.example/other/|v1'],
    delete: key => removed.push(key),
  };
  class LocalRequest {
    constructor(url, options) { this.url = url; Object.assign(this, options); }
  }
  const source = sw.replace('/*__CRISPFOLIO_INTEGRITY__*/ {}', JSON.stringify(integrity))
    .replace("'./favicon.png',", ["'./favicon.png'", ...executables.map(path => JSON.stringify(path))].join(',') + ',');
  runInNewContext(source, {self, caches, URL, Request: LocalRequest, fetch: async request => {
    fetched.push(request.url);
    return {status: 200};
  }});
  function dispatch(type, path = '', extra = {}) {
    let result;
    const respond = value => {result = value;};
    handlers[type]?.({data: extra.data, source: extra.source, waitUntil: respond, respondWith: respond,
      request: {method: 'GET', url: new URL(path, scope).href, headers: new Headers(), ...extra}});
    return result;
  }
  return {dispatch, added, removed, fetched, promoted};
}

test('failed shell install rejects the upgrade', async () => {
  const state = setup('./index.html');
  await assert.rejects(state.dispatch('install'), /Cannot install/);
  assert.deepEqual(state.removed, ['crispfolio-' + scope + '|__CRISPFOLIO_CACHE_VERSION__']);
  assert.ok(!state.added.includes('./flutter_bootstrap.js'));
});

test('a failed reinstall never removes an existing reader cache', async () => {
  const state = setup('./manifest.json', true);
  await assert.rejects(state.dispatch('install'), /Cannot install/);
  assert.deepEqual(state.removed, []);
});

test('offline navigation and updates stay within the deployment path', async () => {
  const {dispatch, added, removed, fetched} = setup();
  await dispatch('install');
  assert.ok(added.includes('./index.html'));
  await dispatch('activate');
  assert.deepEqual(removed, ['crispfolio-' + scope + '|old']);
  assert.equal(await dispatch('fetch', '?page=1', {mode: 'navigate'}), 'offline');
  for (const path of ['../other/worker.js', 'readings/v1/lane.folio.gz', 'sources/a', 'models/a']) {
    assert.equal(dispatch('fetch', path), undefined);
  }
  assert.equal(dispatch('fetch', 'scan', {headers: new Headers({Range:'bytes=0-4'})}), undefined);
  assert.equal(dispatch('fetch', 'version.json', {cache:'no-store'}), undefined);
  await dispatch('fetch', 'version.json');
  assert.deepEqual(fetched, [scope + 'version.json']);
});

test('only versioned shell loaders reuse the installed document modules', async () => {
  const {dispatch, fetched} = setup();
  for (const path of ['scan_document.mjs', 'ocr_browser.mjs', 'worker.js']) {
    assert.equal(await dispatch('fetch', path + '?v=3a638b03'), path);
  }
  assert.deepEqual(fetched, []);
  const network = [
    'scan_document.mjs?v=3a638b03&variant=2', 'ocr_browser.mjs?variant=2',
    'scan-codecs/scan_document.mjs?v=abc', 'ocr-codecs/ocr_browser.mjs?v=abc',
    'other.mjs?v=abc',
  ];
  for (const path of network) await dispatch('fetch', path);
  assert.deepEqual(fetched, network.map(path => scope + path));
});

test('entry points are integrity checked, other files use conditional requests', async () => {
  const state = setup(null, false, {'./index.html': 'sha256-example'});
  await state.dispatch('install');
  assert.ok(state.added.includes('./index.html'));
  assert.ok(state.added.includes('./favicon.png'));
});

test('compiled JS and Wasm keep integrity on ordinary revalidation and forced downloads', async () => {
  const paths = ['./main.dart.js', './main.dart.wasm', './worker.wasm', './worker.js'];
  const integrity = Object.fromEntries(paths.map((path, i) => [path, 'sha256-' + i]));
  for (const search of ['', '?reset=123-45']) {
    const state = setup(undefined, false, integrity, search, paths);
    await state.dispatch('install');
    assert.deepEqual(state.added.filter(path => paths.includes(path)), paths);
    const stale = setup(paths[0], false, integrity, search, paths);
    await assert.rejects(stale.dispatch('install'), /Cannot install/);
    assert.equal(stale.removed.length, 1);
    assert.ok(!stale.added.includes(paths[1]));
  }
});

test('offline navigation waits for activation and removal of the prior cache', async () => {
  const {waitForReaderActivation} = await import('./reader_activation.mjs');
  const states = [
    {active: 'activated', waiting: 'installed', keys: ['old', 'new']},
    {active: 'activated', installing: 'installing', keys: ['new']},
    {active: 'activating', keys: ['new']},
    {active: 'activated', keys: ['old', 'new']},
    {active: 'activated', keys: ['new']},
  ];
  const monitor = {evaluate: async () => states.shift()};
  const versions = {site: scope, secondKey: 'new'};
  await waitForReaderActivation(monitor, versions, {interval: 1});
  assert.equal(states.length, 0);
  states.push({active: 'activated', waiting: 'installed', keys: ['old', 'new']});
  await assert.rejects(waitForReaderActivation(monitor, versions, {timeout: 0}),
    /Reader activation did not finish.*"waiting":"installed".*old.*new/);
});

test('recovery bypasses the cached reader even for navigation', () => {
  const {dispatch} = setup();
  for (const name of ['index.html', 'recover.mjs', 'standby.js']) {
    assert.equal(dispatch('fetch', 'readings/update/' + name, {mode: 'navigate'}), undefined);
  }
  const query = '?reset=123-45';
  const reset = setup(undefined, false, {}, query);
  const automatic = setup();
  const action = {data: query, source: {url: scope + 'readings/update/index.html?reset=1'}};
  automatic.dispatch('message', '', action);
  reset.dispatch('message', '', {...action, data: '?reset=999-12'});
  reset.dispatch('message', '', {...action, source: {url: scope}});
  assert.deepEqual(automatic.promoted, []);
  assert.deepEqual(reset.promoted, []);
  reset.dispatch('message', '', action);
  assert.deepEqual(reset.promoted, [query]);
});

const {recover} = await import('../app/web/readings/update/recover.mjs');
function recoveryWindow(commit = 'current', datasetRevision, installedRevision = datasetRevision) {
  const route = '#/read/vulgata,luther/GEN.1.1';
  const registration = {
    scope, active: {state: 'activated', scriptURL: scope + 'sw.js'},
    update: async () => { registration.waiting = {state: 'installed'}; },
  };
  const helper = scope + 'readings/update/';
  const workers = {
    controller: {scriptURL: scope + 'sw.js'},
    getRegistration: async url => {
      assert.equal(url, scope);
      return registration;
    },
    register: async (scriptURL, options) => {
      assert.equal(scriptURL, helper + 'standby.js');
      assert.deepEqual(options, {scope: helper, updateViaCache: 'none'});
      workers.controller = {scriptURL};
    },
  };
  const navigations = [];
  const browser = {
    location: {href: helper + 'index.html' + route, hash: route, replace: url => navigations.push(url)},
    navigator: {serviceWorker: workers},
    fetch: async (url, options) => {
      assert.match(new URL(url).search, /^\?t=\d+$/);
      assert.equal(url.split('?')[0], scope + 'version.json');
      assert.equal(options.cache, 'no-store');
      return {ok: true, json: async () => ({commit: 'current', gitHash: 'bb143895', version: '0.3.0+3', datasetRevision})};
    },
    caches: {
      match: async (url, {cacheName}) => {
        assert.equal(url, scope + 'version.json');
        const search = new URL(registration.waiting?.scriptURL || registration.active.scriptURL).search;
        const suffix = search.startsWith('?reset=') ? '|' + search : search === '?reload=1' ? '|fresh' : '';
        assert.equal(cacheName, 'crispfolio-' + scope + '|0.3.0+3-bb143895' + (datasetRevision ? '-' + datasetRevision : '') + suffix);
        return {json: async () => ({commit, datasetRevision: installedRevision})};
      },
    },
  };
  return {browser, workers, registration, navigations, route};
}

test('recovery waits for editors and activation, checks the installed version and keeps the route', async () => {
  const {browser, registration, navigations, route} = recoveryWindow();
  const states = [];
  await recover(browser, state => states.push(state), async () => {
    assert.deepEqual(navigations, []);
    if (registration.waiting) {
      registration.waiting = null;
      registration.active.state = 'activating';
    } else {
      registration.active.state = 'activated';
    }
  });
  assert.deepEqual(states, ['waiting', 'installing']);
  assert.deepEqual(navigations, [scope + route]);
});

test('recovery does not return to a stale cache or bypass installation errors', async () => {
  const {browser, registration, navigations} = recoveryWindow('old');
  await assert.rejects(recover(browser, () => {}, async () => {
    registration.waiting = null;
  }), /does not match/);
  registration.update = async () => { throw Error('Cannot install'); };
  await assert.rejects(recover(browser, () => {}), /Cannot install/);
  assert.deepEqual(navigations, []);
});

test('recovery leaves unrelated workers alone on a shared Pages origin', async () => {
  const {browser, registration, navigations, route} = recoveryWindow();
  registration.scope = new URL('/', scope).href;
  browser.fetch = () => assert.fail('Unexpected update');
  await recover(browser, () => {});
  assert.deepEqual(navigations, [scope + route]);
});

test('a waiting update is offered without reloading an active reader', () => {
  const source = readFileSync(new URL('../app/web/flutter_bootstrap.js', import.meta.url), 'utf8');
  const registration = {scope, active: {}, waiting: new EventTarget(), addEventListener() {}};
  const location = {hash: '#/read/vulgata/GEN.1.1'};
  const notices = [];
  const document = {
    addEventListener() {},
    createElement: () => ({
      style: {}, setAttribute() {},
      append(...children) { this.children = children; },
      remove() { notices.splice(notices.indexOf(this), 1); },
    }),
    body: {append: notice => notices.push(notice)},
  };
  runInNewContext(source.slice(source.indexOf('function watchReaderUpdates(')) +
    '\nwatchReaderUpdates(registration);', {
    registration, document, URL, location, navigator: {language: 'de', serviceWorker: {}},
  });
  assert.equal(notices.length, 1);
  const [link, dismiss] = notices[0].children;
  assert.equal(link.href.split('?')[0], scope + 'readings/update/index.html');
  assert.match(new URL(link.href).search, /^\?t=\d+$/);
  assert.equal(new URL(link.href).hash, location.hash);
  assert.equal(link.textContent, 'Neue Version öffnen');
  assert.equal(link.target, '_blank');
  assert.equal(link.rel, 'noopener');
  location.hash = '#/read/luther/GEN.1.2';
  link.onclick();
  assert.ok(link.href.endsWith(location.hash));
  dismiss.onclick();
  assert.equal(notices.length, 0);
});

test('hard reload refetches every entry and failed installs only remove the candidate cache', async () => {
  for (const [search, suffix] of [['?reload=1', '|fresh'], ['?reload=0', '']]) {
    const success = setup(undefined, false, {}, search);
    await success.dispatch('install');
    assert.ok(success.added.includes('./flutter_bootstrap.js'));
    assert.deepEqual(success.removed, []);
    const failed = setup('./manifest.json', false, {}, search);
    await assert.rejects(failed.dispatch('install'), /Cannot install/);
    assert.deepEqual(failed.removed, ['crispfolio-' + scope + '|__CRISPFOLIO_CACHE_VERSION__' + suffix]);
  }
});

test('same-version reload waits for other readers and alternates between two cache slots', async () => {
  const {browser, workers, registration, navigations, route} = recoveryWindow();
  browser.location.href = scope + 'readings/update/index.html?reload=123' + route;
  workers.controller.scriptURL = scope + 'readings/update/standby.js';
  const scripts = [];
  workers.register = async (scriptURL, options) => {
    assert.deepEqual(options, {scope, updateViaCache: 'none'});
    scripts.push(scriptURL);
    registration.waiting = {scriptURL, state: 'installed'};
    return registration;
  };
  for (const slot of [1, 0]) {
    const states = [];
    await recover(browser, s => states.push(s), async () => {
      assert.equal(navigations.length, scripts.length - 1);
      registration.active = {...registration.waiting, state: 'activated'};
      registration.waiting = null;
    });
    assert.deepEqual(states, ['installing', 'waiting']);
    assert.equal(scripts.at(-1), scope + 'sw.js?reload=' + slot);
  }
  assert.deepEqual(navigations, [scope + route, scope + route]);
});

test('offline hard reload leaves the working reader registration untouched', async () => {
  const {browser, workers, registration, navigations} = recoveryWindow();
  browser.location.href = scope + 'readings/update/index.html?reload=123';
  browser.fetch = async () => { throw Error('Offline'); };
  workers.register = registration.update = () => assert.fail('Unexpected update');
  await assert.rejects(recover(browser, () => {}), /Offline/);
  assert.deepEqual(navigations, []);
});

test('startup keeps the manual installation even while it is waiting', async () => {
  const source = readFileSync(new URL('../app/web/flutter_bootstrap.js', import.meta.url), 'utf8');
  const registration = {scope, active: {scriptURL: scope + 'sw.js'}};
  const workers = {
    getRegistration: async () => registration,
    register: () => assert.fail('Cannot replace the manual reload'),
  };
  for (const key of ['waiting', 'installing', 'active']) {
    registration[key] = {scriptURL: scope + 'sw.js?reload=1'};
    const result = await runInNewContext(source.slice(source.indexOf('async function registerReader(')) +
      '\nregisterReader();', {navigator: {serviceWorker: workers}, document: {baseURI: scope}, URL});
    assert.equal(result, registration);
    delete registration[key];
  }
});

test('hard reset replaces an already waiting release and returns to the passage', async () => {
  const {browser, workers, registration, navigations, route} = recoveryWindow();
  browser.location.href = scope + 'readings/update/index.html?reset=1' + route;
  registration.waiting = {scriptURL: scope + 'sw.js'};
  workers.register = async (scriptURL, options) => {
    assert.equal(options.scope, scope);
    assert.equal(options.updateViaCache, 'none');
    assert.match(new URL(scriptURL).search, /^\?reset=\d+-\d+$/);
    registration.waiting = {scriptURL, postMessage(query) {
      assert.equal(query, new URL(scriptURL).search);
      registration.active = {scriptURL, state: 'activated'};
      registration.waiting = null;
    }};
    return registration;
  };
  await recover(browser, () => {}, async () => assert.equal(registration.waiting, null));
  assert.deepEqual(navigations, [scope + route]);
});

test('recovery distinguishes dataset revisions of the same reader build', async () => {
  const revision = 'a'.repeat(40);
  const current = recoveryWindow('current', revision);
  await recover(current.browser, () => {}, async () => {current.registration.waiting = null;});
  assert.deepEqual(current.navigations, [scope + current.route]);
  const stale = recoveryWindow('current', revision, 'b'.repeat(40));
  await assert.rejects(recover(stale.browser, () => {}, async () => {
    stale.registration.waiting = null;
  }), /does not match/);
  assert.deepEqual(stale.navigations, []);
});

test('stale reset candidates receive no activation message', async () => {
  const {browser, workers, registration, navigations} = recoveryWindow('old');
  browser.location.href = scope + 'readings/update/index.html?reset=1';
  workers.register = async scriptURL => {
    registration.waiting = {scriptURL, postMessage() { assert.fail('Activated stale worker'); }};
    return registration;
  };
  await assert.rejects(recover(browser, () => {}, () => assert.fail('Stalled')), /does not match/);
  assert.deepEqual(navigations, []);
  assert.equal(registration.active.scriptURL, scope + 'sw.js');
});

test('same-commit rebuilds check the exact published cache key and timestamp', async () => {
  const {browser, registration, navigations} = recoveryWindow();
  const version = {version: '1', commit: 'abc', gitHash: 'ab', buildUtc: 'now', cacheVersion: '1-ab-now'};
  browser.fetch = async () => ({ok: true, json: async () => version});
  browser.caches.match = async (url, {cacheName}) => {
    assert.equal(cacheName, 'crispfolio-' + scope + '|1-ab-now');
    return {json: async () => ({...version, buildUtc: 'then'})};
  };
  registration.update = async () => {};
  await assert.rejects(recover(browser, () => {}), /does not match/);
  assert.deepEqual(navigations, []);
});

test('an older compiled reader offers reset on the exact current route without auto-navigation', () => {
  const source = readFileSync(new URL('../app/web/flutter_bootstrap.js', import.meta.url), 'utf8');
  const location = {hash: '#/read/vulgata,luther/GEN.1.1'};
  for (const [readerApp, mixed] of [
    [undefined, true], ['old|data|now', true], ['current|old|now', true],
    ['current|data|then', true], ['current|data|now', false],
  ]) {
    const notices = [];
    const document = {
      baseURI: scope,
      documentElement: {dataset: {readerShell: 'current|data|now', readerApp}},
      createElement: () => ({style: {}, setAttribute() {}, append(...children) { this.children = children; }}),
      body: {append: notice => notices.push(notice)},
    };
    let frame;
    const handlers = {};
    const serviceWorker = {
      controller: {postMessage: value => assert.equal(value, 'crispfolio-build')},
      addEventListener(key, callback) { handlers[key] = callback; },
    };
    runInNewContext(source.slice(source.indexOf('const config =')), {
      window: {addEventListener(key, callback) { if (key === 'flutter-first-frame') frame = callback; }},
      document, URL, location, navigator: {language: 'en', serviceWorker}, _flutter: {loader: {load() {}}},
    });
    frame();
    assert.equal(notices.length, Number(mixed));
    if (!mixed) {
      const data = {type: 'crispfolio-build', build: 'current|data|then'};
      handlers.message({source: {}, data});
      assert.equal(notices.length, 0);
      handlers.controllerchange();
      handlers.message({source: serviceWorker.controller, data});
      handlers.message({source: serviceWorker.controller, data});
      assert.equal(notices.length, 1);
    }
    const [link] = notices[0].children;
    assert.equal(link.textContent, 'Hard reset');
    assert.match(new URL(link.href).search, /^\?reset=\d+$/);
    assert.equal(new URL(link.href).hash, location.hash);
  }
});

test('controller reports its installed build without consulting the network or other apps', async () => {
  const {dispatch, fetched} = setup();
  const replies = [];
  const source = {url: scope, postMessage: reply => replies.push(reply)};
  await dispatch('message', '', {source, data: 'other'});
  await dispatch('message', '', {source: {...source, url: new URL('../other/', scope).href}, data: 'crispfolio-build'});
  assert.equal(replies.length, 0);
  await dispatch('message', '', {source, data: 'crispfolio-build'});
  assert.equal(replies.length, 1);
  assert.equal(replies[0].build, 'installed|data|then');
  assert.deepEqual(fetched, []);
});

test('waiting and failed updates expose a route-preserving escape even when the module fails to load', async () => {
  const html = readFileSync(new URL('../app/web/readings/update/index.html', import.meta.url), 'utf8');
  const source = html.split('<script type="module">')[1].split('</script>')[0]
    .replace(/import\('[^']+'\)/, 'load()');
  for (const phase of ['waiting', 'error', 'stalled']) {
    const hash = '#/read/vulgata,luther/GEN.1.3?parallel=GEN.3.8';
    const location = new URL(scope + 'readings/update/index.html?reload=1' + hash);
    const nodes = {'#reset': {hidden: true}, '#return': {hidden: true}, '#retry': {}, p: {dataset: {}}};
    const document = {documentElement: {}, querySelector: key => nodes[key]};
    let timeout;
    await runInNewContext(source, {
      document, location, window: {}, URL, navigator: {language: 'en-US'}, console: {error() {}},
      setTimeout: fn => { timeout = fn; },
      load: async () => {
        if (phase === 'error') throw Error('Cannot fetch module');
        return {recover: (_, report) => { if (phase === 'waiting') report('waiting'); }};
      },
    });
    if (phase === 'stalled') timeout();
    assert.equal(nodes['#reset'].hidden, false);
    assert.equal(nodes['#return'].hidden, false);
    assert.equal(nodes['#return'].hash, hash);
    const forced = new URL(nodes['#reset'].href);
    assert.equal(forced.hash, hash);
    assert.match(forced.search, /^\?reset=\d+$/);
  }
});

test('the installer uses the renderer actually loaded by the scoped reader', async () => {
  const bootstrap = readFileSync(new URL('../app/web/flutter_bootstrap.js', import.meta.url), 'utf8');
  const listener = bootstrap.slice(bootstrap.indexOf('function readerRenderer('), bootstrap.indexOf('_flutter.loader.load('));
  const query = sw.slice(sw.indexOf('async function activeRenderer('), sw.indexOf('function preferredUiLanguage('));
  for (const renderer of ['skwasm', 'skwasm_heavy', 'canvaskit', 'chromium/canvaskit', null]) {
    const entries = [{name: 'https://other.example/canvaskit/skwasm.js'}, {name: scope + 'main.dart.js'}];
    if (renderer) entries.push({name: scope + 'canvaskit/' + renderer + '.wasm?version=1'});
    let receive;
    runInNewContext(listener, {
      URL, document: {baseURI: scope},
      performance: {getEntriesByType: () => entries},
      navigator: {serviceWorker: {addEventListener: (_, fn) => { receive = fn; }}},
    });
    const clients = {matchAll: async () => [
      {url: 'https://reader.example/other/'},
      {url: scope + '#/read', postMessage: (data, ports) => receive({data, ports})},
    ]};
    assert.equal(await runInNewContext(query + '\nactiveRenderer()', {
      SCOPE: scope, self: {clients}, MessageChannel, setTimeout, clearTimeout,
    }), renderer);
  }
});
