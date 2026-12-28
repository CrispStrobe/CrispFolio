// Run with playwright-core and an existing Chromium. Only a temporary browser
// profile is used. This fetches the deployed app and Lane, including all data.
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const [, , site, commit] = process.argv;
assert.match(commit ?? '', /^[0-9a-f]{40}$/, 'Usage: node tool/reader_smoke.mjs URL FULL_COMMIT');
const browser = await chromium.launch({
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
  headless: true,
  timeout: 120000,
  args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
});
try {
  const page = await browser.newPage({locale: 'en-US', serviceWorkers: 'block', viewport: {width: 1260, height: 900}});
  page.setDefaultTimeout(90000);
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  const tree = () => page.locator('body').ariaSnapshot();
  const tap = async (name, role = 'button') => {
    await page.getByRole(role, {name}).first().click({force: true});
    await page.waitForTimeout(750);
  };
  const filter = async (name, query) => {
    await tap(name, 'textbox');
    await page.keyboard.type(query, {delay: 95});
    await page.waitForTimeout(950);
  };
  const enable = async () => {
    await page.waitForFunction(() => document.querySelector('flt-semantics-placeholder,flt-semantics'));
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
    await page.waitForFunction(() => document.querySelectorAll('flt-semantics').length > 4);
    await page.waitForTimeout(1200);
  };
  const expectText = async (text, timeout = 30000) => {
    const start = Date.now();
    while (Date.now() - start < timeout) {
      if ((await tree()).includes(text)) return;
      await page.waitForTimeout(400);
    }
    assert.fail('Missing from the reader: ' + text);
  };
  await page.goto(site, {waitUntil: 'domcontentloaded'});
  await enable();
  const version = await page.evaluate(async () => (await fetch('version.json', {cache: 'no-store'})).json());
  assert.equal(version.commit, commit);
  const home = await tree();
  const sections = ['Browse', 'Downloaded and recent', 'Dictionaries and notes'].map(v => home.indexOf(v));
  assert.ok(sections[0] >= 0 && sections[0] < sections[1] && sections[1] < sections[2]);
  await filter(/Filter library/, 'lane');
  await tap(/^Download Lane/);
  await expectText('More about Lane', 180000);
  await tap(/^Clear$/);
  await tap(/^Open files$/);
  const [dialog] = await Promise.all([page.waitForEvent('filechooser'), tap(/^Choose files$/)]);
  await dialog.setFiles({name: 'mercy.txt', mimeType: 'text/plain', buffer: Buffer.from('الرحمن الرحيم')});
  await tap(/^Language As/);
  await tap(/^Arabic$/, 'menuitem');
  await tap(/^Add to my texts$/);
  await expectText('Ichkil');
  // First word in the only line, at the right edge of the RTL text column.
  await page.mouse.click(689, 85);
  await expectText('Show the whole article');
  const article = await tree();
  assert.ok(article.includes('الرَّحْمٰنُ'));
  assert.ok(!article.includes('In a test,'));
  await tap(/^Customize study pane/);
  await expectText('Collapsed');
  await tap(/^Cancel$/);
  await tap(/^Back$/);
  console.log('Lane opened with its headword on the first click');
  for (const script of ['worker_bootstrap.js', 'worker.js']) {
    const ready = await page.evaluate(({script, hash}) => new Promise((resolve, reject) => {
      const worker = new Worker(script + '?v=' + hash);
      const done = () => { clearTimeout(timeout); worker.terminate(); };
      const timeout = setTimeout(() => { done(); reject(Error('Worker timeout')); }, 90000);
      worker.onmessage = event => { done(); resolve(event.data); };
      worker.onerror = event => { done(); reject(Error(event.message)); };
    }), {script, hash: version.gitHash});
    assert.deepEqual(ready, ['ready:' + commit]);
  }
  console.log('Both worker entry points match', commit);
  await tap('Settings', 'tab');
  await tap(/Model catalogue/);
  await filter(/Search models/, 'ugarit');
  await expectText('UGARIT grc-alignment');
  // Simulate an old cached worker during startup. The page must never pass
  // text to this worker and must still open the existing local shelf.
  let oldWorkers = 0;
  await page.route(/\/worker(_bootstrap)?\.js(\?|$)/, route => {
    oldWorkers++;
    return route.fulfill({contentType: 'application/javascript',
      body: "onmessage=()=>fetch('obsolete-job');postMessage(['ready']);"});
  });
  page.on('request', request => {
    if (request.url().endsWith('obsolete-job')) errors.push('Job sent to an old worker');
  });
  await page.goto(site, {waitUntil: 'domcontentloaded'});
  await enable();
  await tap('Texts', 'tab');
  await filter(/Filter library/, 'lane');
  await expectText('More about Lane');
  assert.ok(oldWorkers > 0);
  assert.deepEqual(errors, []);
  console.log('Model search, stale worker fallback and downloads after restart passed');
} finally {
  await browser.close();
}
