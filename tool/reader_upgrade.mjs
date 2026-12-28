// Exercise the built service worker under a Pages-style subpath. Only the
// loopback server and a disposable Chromium profile are used for this test.
import assert from 'node:assert/strict';
import {createReadStream} from 'node:fs';
import {readFile, realpath, stat} from 'node:fs/promises';
import {createServer} from 'node:http';
import {extname, resolve, sep} from 'node:path';
import {createRequire} from 'node:module';
import {once} from 'node:events';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const root = await realpath(process.argv[2] ?? 'app/build/web');
const scope = '/CrispFolio/';
const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'application/javascript',
  '.mjs': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json',
  '.css': 'text/css', '.ttf': 'font/ttf', '.otf': 'font/otf', '.woff2': 'font/woff2',
  '.png': 'image/png', '.svg': 'image/svg+xml',
};
const worker = await readFile(resolve(root, 'sw.js'), 'utf8');
assert.match(worker, /const CACHE_VERSION = '[^']+';/);
let revision = 'first';
let interrupted = false;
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
    const file = await realpath(resolve(root, name));
    if (!file.startsWith(root + sep) || !(await stat(file)).isFile()) return fail(404);
    res.setHeader('Content-Type', types[extname(file)] ?? 'application/octet-stream');
    // Keep application bytes identical. Change the cache key and mark each
    // shell so a stale navigation cannot masquerade as an updated reader.
    if (name === 'sw.js') {
      return res.end(worker.replace(/const CACHE_VERSION = '[^']+';/,
        "const CACHE_VERSION = '" + revision + "';"));
    }
    if (name === 'index.html') {
      const html = await readFile(file, 'utf8');
      return res.end(html.replace('<head>', '<head><meta name="test-shell" content="' + revision + '">'));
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
let browser;
try {
  browser = await chromium.launch({
    executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
    args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
  });
  const context = await browser.newContext({locale: 'en-US', viewport: {width: 1260, height: 900}});
  context.setDefaultTimeout(45000);
  const errors = [];
  context.on('page', p => p.on('pageerror', e => errors.push(e.message)));
  const monitor = await context.newPage();
  await monitor.goto(origin + '/monitor');
  const shell = p => p.locator('meta[name=test-shell]').getAttribute('content');
  async function openReader() {
    const p = await context.newPage();
    const response = await p.goto(site, {waitUntil: 'domcontentloaded'});
    if (offlineOnly) assert.equal(response.fromServiceWorker(), true);
    await p.waitForFunction(() => document.querySelector('flt-semantics-placeholder,flt-semantics'));
    await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
    await p.getByRole('textbox', {name: /Filter library/}).waitFor({state: 'attached'});
    return p;
  }
  async function tap(p, name, role = 'button') {
    const target = p.getByRole(role, {name}).first();
    if (await target.count()) await target.click({force: true});
    else await p.locator('flt-semantics').filter({hasText: name}).last().click({force: true});
    await p.waitForTimeout(800);
  }

  async function checkArabic(p) {
    for (let i = 0; i < 80; i++) {
      if ((await p.locator('body').ariaSnapshot()).includes('Ichkil')) return;
      await p.waitForTimeout(300);
    }
    assert.fail('The imported text did not open: ' + (await p.locator('body').ariaSnapshot()).slice(-900));
  }
  const first = await openReader();
  await first.waitForFunction(() => !!navigator.serviceWorker.controller);
  assert.equal(await shell(first), 'first');
  await tap(first, /^Open files$/);
  const [dialog] = await Promise.all([first.waitForEvent('filechooser'), tap(first, /^Choose files$/)]);
  await dialog.setFiles({name: 'mercy.txt', mimeType: 'text/plain', buffer: Buffer.from('الرحمن الرحيم')});
  await first.waitForTimeout(1100);
  await tap(first, /^Language As/);
  await tap(first, /^Arabic$/, 'menuitem');
  await tap(first, /^Add to my texts$/);
  await checkArabic(first);
  const second = await openReader();
  const saved = /^الرحمن الرحيم .*mercy/i;
  await second.getByRole('button', {name: saved}).waitFor({state: 'attached'});
  console.log('Two controlled tabs share the imported text');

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
  revision = 'second';
  assert.equal(await update(), 'installed');
  await second.reload({waitUntil: 'domcontentloaded'});
  assert.equal(await shell(second), 'first');
  await first.close();
  await second.waitForFunction(async () => !!(await navigator.serviceWorker.ready).waiting);
  console.log('Interrupted update rejected, working shell retained while a tab was open');
  await second.close();
  await monitor.waitForFunction(async scope => {
    const registration = await navigator.serviceWorker.getRegistration(scope);
    const keys = await caches.keys();
    const prefix = 'crispfolio-' + new URL(scope, location.href).href + '|';
    return registration?.active?.state === 'activated' && !registration.waiting &&
      keys.includes(prefix + 'second') && !keys.includes(prefix + 'first') &&
      !keys.includes(prefix + 'interrupted');
  }, scope);
  offlineOnly = true;
  await context.setOffline(true);
  const offline = await openReader();
  assert.equal(await shell(offline), 'second');
  await tap(offline, saved);
  await checkArabic(offline);
  assert.deepEqual(errors, []);
  console.log('Updated shell reopened the imported Arabic text offline');
} finally {
  await browser?.close();
  server.close();
  server.closeAllConnections();
}
