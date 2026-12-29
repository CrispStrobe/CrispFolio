// node --test tool/test_reader_cache.mjs
import assert from 'node:assert/strict';
import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';

const sw = readFileSync(new URL('../app/web/sw.js', import.meta.url), 'utf8');
const scope = 'https://reader.example/library/';

function setup(missing, existing = false, integrity = {}) {
  const handlers = {}, added = [], removed = [], fetched = [];
  const cache = {
    add: async request => {
      if (request.url === missing) throw Error('Cannot install');
      assert.equal(request.cache, integrity[request.url] ? 'reload' : 'no-cache');
      assert.equal(request.integrity, integrity[request.url]);
      added.push(request.url);
    },
    match: async (request, {ignoreSearch = false} = {}) => {
      const url = new URL(request.url ?? request, scope);
      if (url.search && !ignoreSearch) return undefined;
      const path = url.href.slice(scope.length).split('?')[0];
      if (path === 'index.html') return 'offline';
      if (['worker.js', 'scan_document.mjs', 'ocr_browser.mjs', 'scan-codecs/scan_document.mjs',
           'ocr-codecs/ocr_browser.mjs', 'other.mjs'].includes(path)) return path;
    },
    put: async () => {}
  };
  const self = {
    registration: {scope},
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
  const source = sw.replace('/*__CRISPFOLIO_INTEGRITY__*/ {}', JSON.stringify(integrity));
  runInNewContext(source, {self, caches, URL, Request: LocalRequest, fetch: async request => {
    fetched.push(request.url);
    return {status: 200};
  }});
  function dispatch(type, path = '', extra = {}) {
    let result;
    const respond = value => {result = value;};
    handlers[type]({waitUntil: respond, respondWith: respond,
      request: {method: 'GET', url: new URL(path, scope).href, headers: new Headers(), ...extra}});
    return result;
  }
  return {dispatch, added, removed, fetched};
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
