// Exercise the built service worker under a Pages-style subpath. Only the
// loopback server and a disposable Chromium profile are used for this test.
import assert from 'node:assert/strict';
import {createReadStream} from 'node:fs';
import {mkdtemp, readFile, realpath, rm, stat} from 'node:fs/promises';
import {createServer} from 'node:http';
import {tmpdir} from 'node:os';
import {extname, resolve, sep} from 'node:path';
import {createRequire} from 'node:module';
import {once} from 'node:events';
import {waitForReaderActivation} from './reader_activation.mjs';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const root = await realpath(process.argv[2] ?? 'app/build/web');
const scope = '/CrispFolio/';
const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'application/javascript',
  '.mjs': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json',
  '.css': 'text/css', '.ttf': 'font/ttf', '.otf': 'font/otf', '.woff2': 'font/woff2',
  '.png': 'image/png', '.svg': 'image/svg+xml',
};
// When run by the release workflow, the first reader is the previous
// published build. A single directory is still useful for local smoke tests.
const previous = process.argv[3] ? await realpath(process.argv[3]) : root;
const versionPattern = /const CACHE_VERSION = '([^']+)';/;
async function describe(dir) {
  const worker = await readFile(resolve(dir, 'sw.js'), 'utf8');
  const version = JSON.parse(await readFile(resolve(dir, 'version.json'), 'utf8'));
  const key = versionPattern.exec(worker)?.[1];
  assert.ok(key && key.includes(version.gitHash));
  const list = /const PRECACHE_URLS = (\[[^;]+\]);/.exec(worker)?.[1];
  assert.ok(list, 'Missing offline asset list in ' + version.commit);
  for (const entry of JSON.parse(list)) {
    const name = decodeURIComponent(entry.slice(2)) || 'index.html';
    const file = await realpath(resolve(dir, name)).catch(() => null);
    assert.ok(file && file.startsWith(dir + sep) && (await stat(file)).isFile(),
      'Missing offline asset ' + entry + ' in ' + version.commit);
  }
  return {worker, key, commit: version.commit};
}
const oldBuild = await describe(previous);
const newBuild = await describe(root);
const distinct = oldBuild.commit !== newBuild.commit;
if (distinct) assert.notEqual(oldBuild.key, newBuild.key);
const firstKey = distinct ? oldBuild.key : 'first';
const secondKey = distinct ? newBuild.key : 'second';
const pack = 'readings/v1/munqidh.folio.gz';
let truncate = true;
console.log('Reader upgrade', oldBuild.commit, 'to', newBuild.commit);
let revision = 'first';
let interrupted = false;
let mixed = false;
let staleExecutable = false;
let offlineOnly = false;
const server = createServer(async (req, res) => {
  if (offlineOnly) return req.socket.destroy();
  const fail = code => { res.writeHead(code); res.end(); };
  try {
    const url = new URL(req.url, 'http://localhost');
    res.setHeader('Cache-Control', 'no-store');
    if (url.pathname === '/monitor') {
      res.setHeader('Content-Type', 'text/html');
      return res.end('<title>Monitor</title>');
    }
    if (!url.pathname.startsWith(scope)) return fail(404);
    const name = decodeURIComponent(url.pathname.slice(scope.length)) || 'index.html';
    const dir = revision === 'first' && name !== pack ? previous : root;
    const file = await realpath(resolve(dir, name));
    if (!file.startsWith(dir + sep) || !(await stat(file)).isFile()) return fail(404);
    res.setHeader('Content-Type', types[extname(file)] ?? 'application/octet-stream');
    if (name === 'sw.js') {
      const build = revision === 'first' ? oldBuild : newBuild;
      if (distinct && (revision === 'first' || revision === 'second')) return res.end(build.worker);
      return res.end(build.worker.replace(versionPattern,
        "const CACHE_VERSION = '" + revision + "';"));
    }
    if (name === pack && truncate) {
      // A transport failure partway through a real book must not leave a
      // partial object in Cache Storage or interfere with the next attempt.
      res.setHeader('Content-Length', (await stat(file)).size);
      res.setHeader('Connection', 'close');
      return res.end((await readFile(file)).subarray(0, 8192));
    }
    // Mark the response without modifying the integrity-checked HTML.
    if (name === 'index.html') res.setHeader('X-Test-Shell', revision);
    if (name === 'index.html' && revision === 'mixed') {
      mixed = true;
      return res.end('<html><title>Stale reader</title></html>');
    }
    if (name === 'main.dart.js' && revision === 'stale-executable') {
      staleExecutable = true;
      return res.end('window.oldReader = true;');
    }
    if (name === 'version.json' && revision === 'interrupted') {
      interrupted = true;
      return fail(503);
    }
    const stream = createReadStream(file);
    stream.on('error', () => res.destroy());
    res.on('close', () => stream.destroy());
    stream.pipe(res);
  } catch {
    fail(404);
  }
});
server.listen(0, '127.0.0.1');
await once(server, 'listening');
const origin = 'http://127.0.0.1:' + server.address().port;
const site = origin + scope;
const profile = await mkdtemp(resolve(tmpdir(), 'folio-upgrade-'));
const errors = [];
let context;
async function launchReader(locale = 'en-US') {
  context = await chromium.launchPersistentContext(profile, {
    locale, viewport: {width: 1260, height: 900}, offline: offlineOnly,
    executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
    args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
  });
  context.setDefaultTimeout(45000);
  context.on('page', p => p.on('pageerror', e => errors.push(e.message)));
}
try {
  await launchReader();
  const monitor = await context.newPage();
  await monitor.goto(origin + '/monitor');
  async function openReader(filter = /Filter library/) {
    const p = await context.newPage();
    const response = await p.goto(site, {waitUntil: 'domcontentloaded'});
    if (offlineOnly) assert.equal(response.fromServiceWorker(), true);
    const served = await response.headerValue('x-test-shell');
    if (offlineOnly && served !== 'second') {
      console.error('Unexpected offline response', served, response.url());
      console.error('Remaining caches', await p.evaluate(() => caches.keys()));
    }
    assert.equal(served, offlineOnly ? 'second' : 'first');
    await p.waitForFunction(() => document.querySelector('flt-semantics-placeholder,flt-semantics'));
    await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
    await p.getByRole('textbox', {name: filter}).waitFor({state: 'attached'});
    return p;
  }
  async function tap(p, name, role = 'button') {
    const target = p.getByRole(role, {name}).first();
    if (role !== 'button' || await target.count()) {
      await target.click({force: true});
    } else {
      await p.locator('flt-semantics').filter({hasText: name}).last().click({force: true});
    }
    await p.waitForTimeout(800);
  }

  async function expectText(p, text) {
    for (let i = 0; i < 80; i++) {
      if ((await p.locator('body').ariaSnapshot()).includes(text)) return;
      await p.waitForTimeout(300);
    }
    assert.fail('Missing ' + text + ': ' + (await p.locator('body').ariaSnapshot()).slice(-900));
  }
  async function chooseFiles(p, files) {
    await tap(p, /^Open files$/);
    const [dialog] = await Promise.all([p.waitForEvent('filechooser'), tap(p, /^Choose files$/)]);
    await dialog.setFiles(files);
    await expectText(p, 'Add to my texts');
  }

  // REL-04: tiny synthetic TEI fixtures, not excerpts from the published
  // editions. Let the old reader build and store the packs itself. A distinct
  // lemma in each tests the contents, beyond merely retaining shelf titles.
  const editions = [
    {title: 'Hebrew grammar fixture', lang: 'he', ref: '1.1', lemma: 'שורש', word: 'שורשים'},
    {title: 'Kaufmann fixture', lang: 'he', ref: '1.2', lemma: 'קרא', word: 'קוֹרִין'},
    {title: 'Early German fixture', lang: 'de', ref: 'F004-042v,02', lemma: 'lesen', word: 'leſen'},
  ];
  // The old shell must support writing preferences. Its localized error
  // catalogue identifies that version without loading the complete JS bundle.
  const checkReview = oldBuild.worker.includes('./assets/ui-de.json') &&
    'Invalid review preferences' in (JSON.parse(
      await readFile(resolve(previous, 'assets/ui-de.json'), 'utf8')).messages ?? {});
  if (!checkReview) console.log('Historical reader predates review preferences, skipping profile check');
  // The Learn tab always starts without a selected edition. Only the
  // review preferences carry over when the new process opens a deck.
  async function openReview(p, edition, current = 'Choose an installed text') {
    await expectText(p, current);
    await tap(p, current);
    await tap(p, edition.title, 'menuitem');
    await expectText(p, edition.lemma + ' ×1');
    await expectText(p, edition.title);
  }
  const first = await openReader();
  await first.waitForFunction(() => !!navigator.serviceWorker.controller);
  if (checkReview) {
    await chooseFiles(first, editions.map(({title, lang, ref, lemma, word}) => ({
      name: title + '.tei', mimeType: 'application/xml',
      buffer: Buffer.from('<TEI><teiHeader><fileDesc><titleStmt><title>' + title +
        '</title></titleStmt></fileDesc></teiHeader><text xml:lang="' + lang +
        '"><body><p n="' + ref + '"><w lemma="' + lemma + '">' + word +
        '</w></p></body></text></TEI>'),
    })));
    await tap(first, /^Add to my texts$/);
    await expectText(first, '3 texts imported');
    await tap(first, /^Close$/);
    await tap(first, 'Learn', 'tab');
    await openReview(first, editions[0]);
    await expectText(first, '5 new words');
    await tap(first, /^5 new words/);
    await tap(first, /^8 new words/, 'menuitem');
    await expectText(first, '8 new words');
    await tap(first, 'Texts', 'tab');
    console.log('Previous reader imported three synthetic editions and saved a review limit');
  }
  await chooseFiles(first, {name: 'mercy.txt', mimeType: 'text/plain', buffer: Buffer.from('الرحمن الرحيم')});
  await tap(first, /^Language As/);
  await tap(first, /^Arabic$/, 'menuitem');
  await tap(first, /^Add to my texts$/);
  await expectText(first, 'Ichkil');
  const second = await openReader();
  const saved = /^الرحمن الرحيم .*mercy/i;
  await second.getByRole('button', {name: saved}).waitFor({state: 'attached'});
  console.log('Two controlled tabs share the imported text');

  async function cachedVersion(p, key) {
    return p.evaluate(async ({site, key}) => {
      const name = 'crispfolio-' + site + '|' + key;
      if (!await caches.has(name)) return null;
      const response = await (await caches.open(name)).match(new URL('version.json', site));
      return response ? (await response.json()).commit : null;
    }, {site, key});
  }
  assert.equal(await cachedVersion(first, firstKey), oldBuild.commit);
  if (process.argv[3]) {
    const expected = JSON.parse(await readFile(resolve(root, 'readings/v1/manifest.json'), 'utf8'));
    const readPack = () => first.evaluate(async path => {
      try {
        const response = await fetch(path);
        if (!response.ok) return response.status;
        const data = await response.arrayBuffer();
        const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', data));
        return Array.from(digest, v => v.toString(16).padStart(2, '0')).join('');
      } catch {
        return 'interrupted';
      }
    }, pack);
    assert.equal(await readPack(), 'interrupted');
    truncate = false;
    assert.equal(await readPack(), expected['munqidh.folio.gz'].sha256);
    assert.equal(await first.evaluate(async path => !!await caches.match(path), pack), false);
    console.log('Interrupted reading download recovered with the published digest');
  }

  async function update() {
    return first.evaluate(async () => {
      const registration = await navigator.serviceWorker.ready;
      return new Promise((resolve, reject) => {
        const timeout = setTimeout(() => reject(Error('Update never settled')), 60000);
        registration.addEventListener('updatefound', () => {
          const candidate = registration.installing;
          candidate.addEventListener('statechange', () => {
            if (['installed', 'redundant'].includes(candidate.state)) {
              clearTimeout(timeout);
              resolve(candidate.state);
            }
          });
        }, {once: true});
        registration.update().catch(reject);
      });
    });
  }
  revision = 'interrupted';
  assert.equal(await update(), 'redundant');
  assert.ok(interrupted);
  assert.equal(await first.evaluate(async () => (await navigator.serviceWorker.ready).waiting), null);
  assert.equal(await cachedVersion(first, firstKey), oldBuild.commit);
  assert.equal(await first.evaluate(async site =>
    caches.has('crispfolio-' + site + '|interrupted'), site), false);
  // Earlier published workers did not pin the shell bytes.
  if (newBuild.worker.includes('const INTEGRITY = {')) {
    revision = 'mixed';
    assert.equal(await update(), 'redundant');
    assert.ok(mixed);
    assert.equal(await cachedVersion(first, firstKey), oldBuild.commit);
    assert.equal(await first.evaluate(async site =>
      caches.has('crispfolio-' + site + '|mixed'), site), false);
    console.log('Stale HTML with HTTP 200 rejected, working shell retained');
  }
  if (newBuild.worker.includes('"./main.dart.js": "sha256-')) {
    revision = 'stale-executable';
    assert.equal(await update(), 'redundant');
    assert.ok(staleExecutable);
    assert.equal(await cachedVersion(first, firstKey), oldBuild.commit);
    assert.equal(await first.evaluate(async site =>
      caches.has('crispfolio-' + site + '|stale-executable'), site), false);
    console.log('Stale compiled JS rejected despite current HTML and version.json');
  }
  revision = 'second';
  assert.equal(await update(), 'installed');
  const reloaded = await second.reload({waitUntil: 'domcontentloaded'});
  assert.equal(await reloaded.headerValue('x-test-shell'), 'first');
  await first.close();
  assert.equal(await second.evaluate(async () =>
    (await navigator.serviceWorker.getRegistration())?.waiting?.state), 'installed');
  console.log('Interrupted update rejected, working shell retained while a tab was open');
  await second.close();
  await waitForReaderActivation(monitor, {site, secondKey});
  // Check the installed bytes independently of navigation. The monitor
  // lives outside the worker scope, so inspecting Cache Storage here does
  // not create a controlled tab or interfere with activation.
  assert.equal(await cachedVersion(monitor, secondKey), newBuild.commit);
  const marker = await monitor.evaluate(async ({site, key}) => {
    const cache = await caches.open('crispfolio-' + site + '|' + key);
    const response = await cache.match(new URL('index.html', site));
    return response?.headers.get('x-test-shell');
  }, {site, key: secondKey});
  assert.equal(marker, 'second', 'Activated cache contains the wrong index.html');
  console.log('Activated cache contains the new version and index.html');
  offlineOnly = true;
  await context.setOffline(true);
  async function checkOfflineReader() {
    const offline = await openReader();
    assert.equal(await cachedVersion(offline, secondKey), newBuild.commit);
    assert.equal(await cachedVersion(offline, firstKey), null);
    const servedCommit = await offline.evaluate(async () =>
      (await (await fetch('version.json')).json()).commit);
    assert.equal(servedCommit, newBuild.commit);
    // Older releases excluded the Arabic input list and metre font. Test
    // the new shell before any of these features has been used online.
    if (newBuild.worker.includes('./assets/packages/folio_tools/arabic_words.xz')) {
      const result = await offline.evaluate(async () => {
        const {gitHash} = await (await fetch('version.json')).json();
        const words = await fetch('assets/packages/folio_tools/arabic_words.xz');
        const magic = Array.from(new Uint8Array(await words.arrayBuffer(), 0, 6));
        const font = await fetch('assets/assets/fonts/PoetryKitab.ttf');
        const face = await new FontFace('Poetry Kitab', await font.arrayBuffer()).load();
        // The small entry modules ship with the shell. Decoder libraries
        // and OCR languages still require a separate online first use.
        const scan = await fetch('scan_document.mjs?v=' + gitHash);
        const ocr = await fetch('ocr_browser.mjs?v=' + gitHash);
        return {magic, font: face.status, scan: (await scan.text()).includes('openScan'),
          ocr: (await ocr.text()).includes('ocrImage')};
      });
      assert.deepEqual(result, {
        magic: [0xfd, 0x37, 0x7a, 0x58, 0x5a, 0], font: 'loaded', scan: true, ocr: true,
      });
    }
    // The app must restore mixed-script fallbacks even after an offline restart.
    await offline.waitForFunction(() => {
      const loaded = performance.getEntriesByType('resource').map(r => new URL(r.name).pathname);
      return ['NotoSansSyriac.ttf', 'NotoSansThai.ttf', 'NotoSansCoptic-Regular.ttf']
        .every(name => loaded.some(path => path.endsWith('/' + name)));
    });
    // The italic face is loaded on demand, even on a first visit to tafsir
    // after an offline restart. Verify the browser can decode the cached font.
    assert.equal(await offline.evaluate(async () => {
      const file = await fetch('assets/assets/fonts/GentiumPlus-Italic.ttf');
      const face = new FontFace('Gentium Plus', await file.arrayBuffer(), {style: 'italic'});
      return (await face.load()).status;
    }), 'loaded');
    await tap(offline, saved);
    await expectText(offline, 'Ichkil');
    assert.deepEqual(errors, []);
    return offline;
  }
  await checkOfflineReader();
  console.log('Updated shell reopened the imported Arabic text offline');

  // Closing a persistent context exits Chromium. Keep the loopback origin
  // unreachable throughout the restart, including service worker startup.
  await context.close();
  await launchReader();
  const restarted = await checkOfflineReader();
  console.log('New browser process reopened the updated reader and saved text offline');
  if (checkReview) {
    await tap(restarted, /^Back$/);
    await tap(restarted, 'Learn', 'tab');
    for (const [i, edition] of editions.entries()) {
      await openReview(restarted, edition, editions[i - 1]?.title);
      await expectText(restarted, '8 new words');
    }
    assert.deepEqual(errors, []);
    console.log('Offline restart restored Hebrew grammar, Kaufmann and early German fixtures and review limit');
  }
  // Exercise actual Flutter asset resolution and translation after a cold
  // offline restart. Older published shells can still be replayed as well.
  if (newBuild.worker.includes('./assets/ui-de.json')) {
    for (const [locale, filter] of [
      ['de-DE', /Bibliothek filtern/], ['fr-FR', /Filtrer la bibliothèque/],
    ]) {
      await context.close();
      await launchReader(locale);
      const translated = await openReader(filter);
      const loaded = await translated.evaluate(() => performance.getEntriesByType('resource')
        .map(r => new URL(r.name).pathname.split('/').pop())
        .filter(name => /^ui-(de|fr)\.json$/.test(name)));
      assert.deepEqual(loaded, ['ui-' + locale.slice(0, 2) + '.json']);
      assert.deepEqual(errors, []);
      console.log('Offline library translated using only', locale);
    }
  }
} finally {
  server.close();
  server.closeAllConnections();
  await context?.close();
  await rm(profile, {recursive: true, force: true, maxRetries: 3});
}
