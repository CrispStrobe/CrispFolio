// Run with playwright-core and an existing Chromium. Only a temporary browser
// profile is used. This fetches the deployed app and Lane, including all data.
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const [, , address, commit] = process.argv;
const site = address?.endsWith('/') ? address : address + '/';
assert.match(commit ?? '', /^[0-9a-f]{40}$/, 'Usage: node tool/reader_smoke.mjs URL FULL_COMMIT');
const browser = await chromium.launch({
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
  headless: true,
  timeout: 120000,
  args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
});
let page;
try {
  const errors = [];
  const newProfile = async () => {
    page = await browser.newPage({locale: 'en-US', serviceWorkers: 'block', viewport: {width: 1260, height: 900}});
    page.setDefaultTimeout(90000);
    page.on('pageerror', e => errors.push(e.message));
  };
  await newProfile();
  const tree = () => page.locator('body').ariaSnapshot();
  const tap = async (name, role = 'button') => {
    const locator = page.getByRole(role, {name}).first();
    // Flutter exposes some dropdowns as a labelled semantics node.
    if (role === 'button' && !await locator.count()) {
      await page.locator('flt-semantics').filter({hasText: name}).last().click({force: true, timeout: 15000});
    } else {
      await locator.click({force: true});
    }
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
    console.error((await tree()).slice(-1500));
    assert.fail('Missing from the reader: ' + text);
  };
  // The deployment API can return before edge caches have caught up.
  let live;
  for (let attempt = 0; attempt < 18; attempt++) {
    const response = await page.request.get(new URL('version.json?t=' + Date.now(), site).href);
    if (response.ok() && (await response.json()).commit === commit) {
      live = true;
      break;
    }
    await page.waitForTimeout(3000);
  }
  assert.ok(live, 'Revision has not reached this edge');
  await page.goto(site, {waitUntil: 'domcontentloaded'});
  await enable();
  console.log('Reader started');
  const version = await page.evaluate(async () => (await fetch('version.json', {cache: 'no-store'})).json());
  assert.equal(version.commit, commit);
  const home = await tree();
  const sections = ['Browse', 'Downloaded and recent', 'Dictionaries and notes'].map(v => home.indexOf(v));
  assert.ok(sections[0] >= 0 && sections[0] < sections[1] && sections[1] < sections[2]);
  await filter(/Filter library/, 'chainbank');
  await expectText('Arabic ChainBank 1.3');
  await expectText('Arabic WordNet 4.1');
  await tap(/^Clear$/);
  console.log('Arabic downloads found by source name');
  const installLane = async () => {
    await filter(/Filter library/, 'lane');
    await tap(/^Download Lane/);
    await expectText('More about Lane', 180000);
  };
  await installLane();
  await tap(/^Clear$/);
  await tap(/^Open files$/);
  const [dialog] = await Promise.all([page.waitForEvent('filechooser'), tap(/^Choose files$/)]);
  await dialog.setFiles({name: 'mercy.txt', mimeType: 'text/plain', buffer: Buffer.from('الرحمن الرحيم')});
  await page.waitForTimeout(1100);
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
  // On a fresh shelf the Lane article precedes Word study. Move it down
  // once and check that the new order survives a real page reload.
  await tap(/Move down/);
  await tap(/^Save$/);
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
  await page.mouse.move(640, 625);
  for (let i = 0; i < 6 && !(await tree()).includes('Model catalogue'); i++) {
    await page.mouse.wheel(0, 360);
    await page.waitForTimeout(500);
  }
  await expectText('Model catalogue');
  await tap(/Model catalogue/);
  await filter(/Search models/, 'ugarit');
  await expectText('UGARIT grc-alignment');
  await page.keyboard.press('Control+a');
  await page.keyboard.type('nlp-ar-v3-tafsir-encoder', {delay: 75});
  await expectText('CrispNLP v3 (Qurʾanic Arabic, contextual)');
  await expectText('Requires the CrispNLP helper');
  for (const [variant, label] of [
    ['library', '31 books'],
    ['library-names', '31 books, names'],
    ['broader', 'broader books'],
    ['expanded', 'expanded POS'],
    ['clitics', 'clitics'],
  ]) {
    await page.keyboard.press('Control+a');
    await page.keyboard.type('nlp-he-v3-biblical-' + variant, {delay: 65});
    await expectText('CrispNLP v3 (Biblical Hebrew, ' + label + ')');
    await expectText('Requires the CrispNLP helper');
  }
  console.log('Arabic and Biblical Hebrew model search and helper requirements passed');
  // Reading an installed dictionary can happen entirely on the main thread.
  // Check persistence separately from the worker needed to download a pack.
  await page.goto(site, {waitUntil: 'domcontentloaded'});
  await enable();
  if (!(await tree()).includes('Filter library')) await tap('Texts', 'tab');
  await filter(/Filter library/, 'lane');
  await expectText('More about Lane');
  await tap(/^Clear$/);
  await tap(/^الرحمن الرحيم .*mercy/i);
  await expectText('Ichkil');
  await page.mouse.click(689, 85);
  await expectText('Go to study section');
  await tap(/^Go to study section/);
  const studyItems = page.getByRole('menuitem', {name: /Word study|Dictionary articles/});
  await studyItems.nth(1).waitFor({state: 'attached'});
  assert.match(await studyItems.first().ariaSnapshot(), /Word study/);
  await tap(/Dictionary articles/, 'menuitem');
  await expectText('Show the whole article');
  assert.ok((await tree()).includes('الرَّحْمٰنُ'));
  console.log('Reopened the saved text, customized study order and Lane after restart');

  // Start at the public link with neither edition installed. Exercise both
  // selectors against the actual downloaded Bible packs and reload the link.
  await page.close();
  await newProfile();
  const genesis = new URL('#/read/vulgata,luther/GEN.1.1', site).href;
  await page.goto(genesis, {waitUntil: 'domcontentloaded'});
  await enable();
  await expectText('Download and compare');
  await tap(/Download and compare/);
  const column = n => new RegExp('Choose edition for column ' + n);
  await expectText('Choose edition for column 2', 180000);
  for (const n of [1, 2]) {
    await tap(column(n));
    // The swap action exists only in the open menu beside the other edition.
    await expectText('Swap columns', 15000);
    await expectText('Independent parallel panes', 15000);
    assert.match(await tree(), n === 1 ? /Luther/i : /Vulgata|Vulgate|Clementina/i);
    await page.keyboard.press('Escape');
    await page.waitForTimeout(500);
    assert.ok(!(await tree()).includes('Swap columns'));
  }
  await page.reload({waitUntil: 'domcontentloaded'});
  await enable();
  await expectText('Choose edition for column 1');
  await expectText('Choose edition for column 2');
  assert.ok(!(await tree()).includes('Download and compare'));
  console.log('Genesis 1:1 opened both Vulgate and Luther edition selectors and survived reload');

  // Keep the installed editions and start at two different chapters. Check
  // both references after a full navigation through persisted Sessions.
  const reopen = async route => {
    await page.goto('about:blank');
    await page.goto(new URL(route, site).href, {waitUntil: 'domcontentloaded'});
    await enable();
  };
  const checkPair = async () => {
    await expectText('Independent parallel panes');
    await expectText('GEN.1.3');
    await expectText('GEN.3.8');
  };
  await reopen('#/read/vulgata,luther/GEN.1.3?parallel=GEN.3.8');
  await checkPair();
  await tap(/Save or share both panes/);
  await tap(/Save session/, 'menuitem');
  await expectText('Session name');
  await tap(/^Save$/);
  await expectText('Save or share both panes');
  await reopen('#/sessions');
  await expectText('GEN.3.8');
  await tap(/^Open$/);
  await checkPair();
  console.log('Independent Vulgate and Luther positions survived a session restart');

  // Use a clean shelf so downloadPack really has to start a worker.
  await page.close();
  await newProfile();
  await page.addInitScript(() => {
    const OriginalWorker = window.Worker;
    window.workerProbe = {greetings: 0, jobs: 0};
    window.Worker = class extends OriginalWorker {
      constructor(url, options) {
        const stale = /\/worker(_bootstrap)?\.js$/.test(new URL(url, location.href).pathname);
        if (!stale) {
          super(url, options);
          return;
        }
        const blob = new Blob(["postMessage(['ready'])"], {type: 'text/javascript'});
        const script = URL.createObjectURL(blob);
        super(script, options);
        this.addEventListener('message', () => {
          window.workerProbe.greetings++;
          URL.revokeObjectURL(script);
        }, {once: true});
        this.postMessage = () => {
          window.workerProbe.jobs++;
          throw Error('Job sent to an old worker');
        };
      }
    };
  });
  await page.goto(site, {waitUntil: 'domcontentloaded'});
  await enable();
  await installLane();
  const probe = await page.evaluate(() => window.workerProbe);
  assert.ok(probe.greetings > 0, 'No stale worker started');
  assert.equal(probe.jobs, 0, 'An obsolete worker received user data');
  assert.deepEqual(errors, []);
  console.log('Model search, stale worker fallback and downloads after restart passed');
} catch (error) {
  if (page && !page.isClosed()) {
    const snapshot = await page.locator('body').ariaSnapshot({timeout: 3000}).catch(() => '');
    console.error(snapshot.slice(-2300));
  }
  throw error;
} finally {
  await browser.close();
}
