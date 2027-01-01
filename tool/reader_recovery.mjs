// node tool/reader_recovery.mjs CURRENT_WEB_DIRECTORY PREVIOUS_WEB_DIRECTORY
// Use real archived worker scripts, cache manifests and files. Only loopback
// and a disposable Chromium context are involved.
import assert from 'node:assert/strict';
import {once} from 'node:events';
import {createReadStream} from 'node:fs';
import {readFile, realpath} from 'node:fs/promises';
import {createServer} from 'node:http';
import {createRequire} from 'node:module';
import {extname, resolve, sep} from 'node:path';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const current = await realpath(process.argv[2]);
const previous = await realpath(process.argv[3]);
const version = async dir => JSON.parse(await readFile(resolve(dir, 'version.json'), 'utf8'));
const before = await version(previous), after = await version(current);
assert.notEqual(before.commit, after.commit);
const prefix = '/CrispFolio/';
const types = {'.js': 'application/javascript', '.mjs': 'application/javascript',
  '.json': 'application/json', '.html': 'text/html; charset=utf-8', '.wasm': 'application/wasm'};
let active = previous, pass = 'normal';
const server = createServer(async (req, res) => {
  const dir = active;
  res.setHeader('Cache-Control', 'no-store');
  const path = new URL(req.url, 'http://localhost').pathname;
  // Hold a real, controlled client open without booting a second Flutter VM.
  if (path === prefix + 'readings/edit.html') {
    res.setHeader('Content-Type', 'text/html');
    return res.end('<title>Editing</title><textarea>unsaved</textarea>');
  }
  try {
    assert.ok(path.startsWith(prefix));
    const file = await realpath(resolve(dir, decodeURIComponent(path.slice(prefix.length)) || 'index.html'));
    assert.ok(file.startsWith(dir + sep));
    res.setHeader('Content-Type', types[extname(file)] || 'application/octet-stream');
    if (file === resolve(dir, 'index.html')) res.setHeader('X-Recovery-Pass', pass);
    const stream = createReadStream(file);
    stream.on('error', () => res.destroy());
    res.on('close', () => stream.destroy());
    stream.pipe(res);
  } catch {
    res.writeHead(404);
    res.end();
  }
});
server.listen(0, '127.0.0.1');
await once(server, 'listening');
const root = 'http://127.0.0.1:' + server.address().port + prefix;
const hash = '#/read/vulgata,luther/GEN.1.1';
// Use the reader's actual store and byte representation in the disposable profile.
function savedBytes(page, write = false) {
  return page.evaluate(write => new Promise((resolve, reject) => {
    const open = indexedDB.open('crispfolio', 1);
    open.onerror = () => reject(open.error);
    open.onupgradeneeded = () => open.result.createObjectStore('files');
    open.onsuccess = () => {
      const db = open.result;
      const tx = db.transaction('files', write ? 'readwrite' : 'readonly');
      const files = tx.objectStore('files');
      if (write) files.put(new Uint8Array([19, 23]), 'recovery-test');
      const read = files.get('recovery-test');
      tx.oncomplete = () => resolve(Array.from(read.result ?? []));
      tx.onabort = () => reject(tx.error);
      db.close();
    };
  }), write);
}

let browser;
try {
  browser = await chromium.launch({
    executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
    args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
  });
  const context = await browser.newContext({locale: 'en-US'});
  context.setDefaultTimeout(90000);
  const editor = await context.newPage();
  await editor.goto(root + 'readings/edit.html');
  await editor.evaluate(async root => {
    await navigator.serviceWorker.register(root + 'sw.js', {scope: root, updateViaCache: 'none'});
  }, root);
  const saved = await savedBytes(editor, true);
  assert.deepEqual(saved, [19, 23]);
  await editor.waitForFunction(() => navigator.serviceWorker.controller?.state === 'activated');
  await editor.locator('textarea').fill('still editing');
  active = current;

  const recovery = await context.newPage();
  recovery.on('pageerror', e => console.error('Recovery error:', e.message));
  recovery.on('console', m => { if (m.type() === 'error') console.error(m.text()); });
  const entry = await recovery.goto(root + 'readings/update/index.html' + hash);
  assert.equal(entry.fromServiceWorker(), false, 'Old shell intercepted recovery');
  await recovery.locator('[data-state=waiting]').waitFor();
  assert.equal(await editor.locator('textarea').inputValue(), 'still editing');
  assert.equal(await editor.evaluate(async () =>
    (await navigator.serviceWorker.getRegistration()).waiting?.state), 'installed');
  console.log('Update from', before.commit, 'waited for the editing tab');

  const returned = recovery.waitForResponse(r => r.request().isNavigationRequest());
  await editor.close();
  assert.equal((await returned).fromServiceWorker(), true);
  await recovery.waitForURL(root + hash, {waitUntil: 'commit'});
  const result = await recovery.evaluate(async root => {
    const version = await caches.match(root + 'version.json');
    return [(await version.json()).commit, navigator.serviceWorker.controller?.scriptURL];
  }, root);
  assert.deepEqual(result, [after.commit, root + 'sw.js']);
  assert.deepEqual(await savedBytes(recovery), saved);
  console.log('Activated', after.commit, 'and restored', hash);

  // Older archived shells support recovery but predate forced reloads.
  if ((await readFile(resolve(current, 'sw.js'), 'utf8')).includes('const HARD_RELOAD')) {
    const other = await context.newPage();
    await other.goto(root + 'readings/edit.html');
    pass = 'manual';
    await recovery.goto(root + 'readings/update/index.html?reload=1' + hash);
    await recovery.locator('[data-state=waiting]').waitFor();
    assert.equal(await other.evaluate(async root =>
      (await fetch(root + 'index.html')).headers.get('X-Recovery-Pass'), root), 'normal');
    assert.equal(await other.locator('textarea').inputValue(), 'unsaved');
    const refreshed = recovery.waitForResponse(r => r.request().isNavigationRequest());
    await other.close();
    const response = await refreshed;
    assert.equal(response.fromServiceWorker(), true);
    assert.equal(await response.headerValue('X-Recovery-Pass'), 'manual');
    await recovery.waitForURL(root + hash, {waitUntil: 'commit'});
    assert.deepEqual(await savedBytes(recovery), saved);
    console.log('Same-release hard reload fetched a fresh shell and preserved IndexedDB');
  }

  if (after.cacheVersion) {
    // Reproduce a live background editor that keeps the update waiting.
    // The escape link must work without closing or refreshing that window.
    const extra = await context.newPage();
    await extra.goto(root + 'readings/edit.html');
    await extra.locator('textarea').fill('keep this edit');
    pass = 'forced';
    await recovery.goto(root + 'readings/update/index.html?reload=2' + hash);
    await recovery.locator('[data-state=waiting]').waitFor();
    const reset = recovery.locator('#reset');
    assert.equal(new URL(await reset.getAttribute('href')).hash, hash);
    const forced = recovery.waitForResponse(r => r.request().isNavigationRequest() && r.url().split('#')[0] === root);
    await reset.click();
    const response = await forced;
    assert.equal(response.fromServiceWorker(), true);
    assert.equal(await response.headerValue('X-Recovery-Pass'), 'forced');
    await recovery.waitForURL(root + hash, {waitUntil: 'commit'});
    const expected = [after.commit, after.datasetRevision, after.buildUtc].join('|');
    await recovery.waitForFunction(value => document.documentElement.dataset.readerApp === value, expected);
    assert.equal(await recovery.locator('html').getAttribute('data-reader-shell'), expected);
    await recovery.waitForFunction(value => document.documentElement.dataset.readerController === value, expected);
    const controller = await recovery.evaluate(() => navigator.serviceWorker.controller?.scriptURL);
    assert.match(new URL(controller).search, /^\?reset=\d+-\d+$/);
    assert.equal(await extra.locator('textarea').inputValue(), 'keep this edit');
    assert.deepEqual(await savedBytes(recovery), saved);
    console.log('Forced reset restored the correct runtime, saved reader bytes and open editor');
  }
} finally {
  server.close();
  server.closeAllConnections();
  await browser?.close();
}
