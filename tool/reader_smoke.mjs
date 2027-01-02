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
  if (version.cacheVersion) {
    const expected = [commit, version.datasetRevision, version.buildUtc].join('|');
    const builds = await page.evaluate(() => {
      const {readerShell, readerApp} = document.documentElement.dataset;
      return [readerShell, readerApp];
    });
    assert.deepEqual(builds, [expected, expected], 'HTML or compiled reader is stale');
    console.log('HTML and running Dart match', expected);
  }
  const home = await tree();
  const sections = ['Browse', 'Downloaded and recent', 'Dictionaries and notes'].map(v => home.indexOf(v));
  assert.ok(sections[0] >= 0 && sections[0] < sections[1] && sections[1] < sections[2]);
  await filter(/Filter library/, 'chainbank');
  await expectText('Arabic ChainBank 1.3');
  await expectText('Arabic WordNet 4.1');
  console.log('Arabic downloads found by source name');
  const installLane = async (replaceQuery = false) => {
    if (replaceQuery) {
      // Replace the query in the active Flutter editor. Clearing and
      // refocusing may leave a detached input overlay in Chromium.
      await page.keyboard.press('ControlOrMeta+a');
      await page.keyboard.type('lane', {delay: 95});
    } else {
      await filter(/Filter library/, 'lane');
    }
    await expectText('Download Lane');
    await tap(/^Download Lane/);
    await expectText('More about Lane', 180000);
  };
  await installLane(true);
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
  // On a fresh shelf the Lane article precedes Word analysis. Move it down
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
  await expectText('Hard reset');
  await expectText(version.gitHash);
  await page.mouse.move(640, 625);
  for (let i = 0; i < 6 && !(await tree()).includes('Model catalogue'); i++) {
    await page.mouse.wheel(0, 360);
    await page.waitForTimeout(500);
  }
  await expectText('Model catalogue');
  // Scroll one extra step so the button sits clear of the bottom StatusBar.
  await page.mouse.wheel(0, 240);
  await page.waitForTimeout(600);
  await tap(/Model catalogue/);
  await expectText('Search models');
  await filter(/Search models/, 'ugarit');
  await expectText('UGARIT grc-alignment');
  await page.keyboard.press('ControlOrMeta+a');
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
    await page.keyboard.press('ControlOrMeta+a');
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
  const studyItems = page.getByRole('menuitem', {name: /Word analysis|Dictionary articles/});
  await studyItems.nth(1).waitFor({state: 'attached'});
  assert.match(await studyItems.first().ariaSnapshot(), /Word analysis/);
  await tap(/Dictionary articles/, 'menuitem');
  await expectText('Show the whole article');
  assert.ok((await tree()).includes('الرَّحْمٰنُ'));
  console.log('Reopened the saved text, customized study order and Lane after restart');

  // Check that the selected occurrence has the same contextual reading in
  // both panes without asking the reader to download a prediction model.
  await page.close();
  await newProfile();
  await page.goto(new URL('#/read/munqidh,munqidh-en-machine/27.23', site).href,
    {waitUntil: 'domcontentloaded'});
  await enable();
  await expectText('Download al-Munqidh');
  await tap(await page.getByRole('button', {name: /Download and compare/}).count()
    ? /Download and compare/ : /Download al-Munqidh/);
  await expectText('Details of 27.23', 120000);
  if (!(await tree()).includes('Reading view Word by word')) {
    await tap(/Reading view/);
    await tap(/Word by word/, 'menuitem');
  }
  await tap(/^يرزق/);
  await expectText('verb · jussive · passive');
  await expectText('يُرْزَقْ');
  await tap(/Study this sentence/);
  await expectText('10 CAMeL Morph readings');
  assert.match(await tree(), /10 CAMeL Morph readings .*يُرْزَقْ.*jussive/);
  console.log('Munqidh 27.23 showed the passive jussive in word and sentence study');
  await page.goto(new URL('#/read/munqidh,munqidh-en-machine/1.5', site).href);
  await page.reload({waitUntil: 'domcontentloaded'});
  await enable();
  await expectText('Details of 1.5', 120000);
  if (!(await tree()).includes('Reading view Word by word')) {
    await tap(/Reading view/);
    await tap(/Word by word/, 'menuitem');
  }
  await tap(/^وَ?لَ?م/);
  await expectText('and · conjunction');
  await expectText('did not · negative particle · governs the jussive');
  assert.doesNotMatch(await tree(), /Root · (Arabic ChainBank|Lisān)|cinch \(chair\)|Vowel marks via الكتاب المقدس/);
  await expectText('Input without vowel marks');
  await tap(/Input without vowel marks/);
  await expectText('Input with vowel marks');
  assert.doesNotMatch(await tree(), /Predict with(out)? vowel marks|Review next vocalization|never seen with points/);
  await tap(/Input with vowel marks/);
  await expectText('Input without vowel marks');


  // Start at the public link with neither edition installed. Exercise both
  // selectors against the actual downloaded Bible packs and reload the link.
  await page.close();
  await newProfile();
  const missingFonts = new Set();
  page.on('request', request => {
    if (/\/fallback-fonts\/notosans(sc|tc|hk|kr|jp)\//.test(request.url())) {
      missingFonts.add(request.url());
    }
  });
  const genesis = new URL('#/read/vulgata,luther/GEN.1.1', site).href;
  await page.goto(genesis, {waitUntil: 'domcontentloaded'});
  await enable();
  await expectText('Download and compare');
  await tap(/Download and compare/);
  await expectText('Choose edition for column 2', 180000);
  const checkHeadings = async () => {
    for (const [name, other] of [
      [/Choose edition for column 1, .*?(Vulgat[ae]|Clementina)/i, /Luther/i],
      [/Choose edition for column 2, .*?Luther/i, /Vulgata|Vulgate|Clementina/i],
    ]) {
      const heading = page.getByRole('button', {name}).first();
      const box = await heading.boundingBox({timeout: 10000});
      assert.ok(box?.width > 100, 'Missing full-width edition heading ' + name);
      // Click on the first letters, well away from the dropdown arrow.
      await page.mouse.click(box.x + 30, box.y + box.height / 2);
      // The swap action exists only in the open menu beside the other edition.
      await expectText('Swap columns', 15000);
      await expectText('Independent parallel panes', 15000);
      assert.match(await tree(), other);
      const current = page.getByRole('menuitemcheckbox', {checked: true});
      // Flutter exposes its semantics before the opening transition
      // finishes. Let Playwright check stability and pointer hit testing.
      await page.waitForTimeout(400);
      await current.click({timeout: 10000});
      await current.waitFor({state: 'hidden', timeout: 5000});
      await page.waitForTimeout(400);
    }
  };
  await checkHeadings();
  await page.reload({waitUntil: 'domcontentloaded'});
  await enable();
  await expectText('Choose edition for column 1');
  await expectText('Choose edition for column 2');
  assert.ok(!(await tree()).includes('Download and compare'));
  // Exercise the menus without a network after the saved pair reopens.
  for (const asset of ['EditionTitles.ttf', 'EditionKanaHangul.ttf']) {
    assert.ok(await page.evaluate(file => performance.getEntriesByType('resource')
      .some(entry => entry.name.endsWith('/assets/fonts/' + file)), asset), asset);
  }
  await page.context().setOffline(true);
  try {
    await checkHeadings();
    assert.deepEqual([...missingFonts], [], 'Edition titles requested missing fallback glyphs');
  } finally {
    await page.context().setOffline(false);
  }
  console.log('Genesis 1:1 opened both Vulgate and Luther edition selectors and survived reload');

  // Flutter paints each verse as a paragraph. Locate it via accessibility
  // and measure the third word with the reader's default font and size.
  const visibleText = async (text, region) => {
    await expectText(text, 15000);
    const box = await page.evaluate(({text, region}) => {
      for (const node of document.querySelectorAll('flt-semantics')) {
        if (node.querySelector('flt-semantics')) continue;
        if (!node.getAttribute('aria-label')?.includes(text) && !node.textContent.includes(text)) continue;
        const {x, y, width, height} = node.getBoundingClientRect();
        if (!width || !height || y < 0 || y + height > innerHeight || x < 0 || x + width > innerWidth) continue;
        if (region === 'pane' ? x < innerWidth / 2 : x >= innerWidth / 2) continue;
        return {x, y, width, height};
      }
    }, {text, region});
    assert.ok(box, 'Expected visible text in ' + region + ': ' + text);
    return box;
  };
  const verse = await visibleText('In principio creavit', 'verse');
  const offset = await page.evaluate(async () => {
    const face = new FontFace('ReaderMeasure', 'url(assets/assets/fonts/GentiumPlus-Regular.ttf)');
    document.fonts.add(await face.load());
    const ctx = document.createElement('canvas').getContext('2d');
    ctx.font = '19px ReaderMeasure';
    return ctx.measureText('In principio ').width + ctx.measureText('creavit').width / 2;
  });
  await page.mouse.click(verse.x + offset, verse.y + 15);
  const parse = 'verb, perfect, indicative, active, 3rd person, singular';
  await visibleText(parse, 'pane');
  const study = page.getByRole('button', {name: /^Word study$/}).first();
  const icon = await study.boundingBox({timeout: 10000});
  assert.ok(icon && icon.x > page.viewportSize().width / 2 && icon.width <= 64 &&
    icon.y > 0 && icon.y + icon.height <= page.viewportSize().height, 'Expected a visible Word study icon');
  await page.mouse.click(icon.x + icon.width / 2, icon.y + icon.height / 2);
  await expectText('Full concordance', 60000);
  await expectText('Possible forms');
  await expectText('Word study: creo');
  await expectText('creavit (');
  await visibleText(parse, 'dialog');
  await tap(/^Close$/);
  console.log('Genesis creavit showed the complete parse in the study pane and Word study dialog');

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
  await tap('Settings', 'tab');
  await expectText('Hard reset');
  await expectText(version.gitHash);
  await page.mouse.move(640, 625);
  for (let i = 0; i < 28 && !(await tree()).includes('About CrispFolio and Impressum'); i++) {
    await page.mouse.wheel(0, 420);
    await page.waitForTimeout(300);
  }
  await expectText('About CrispFolio and Impressum');
  await tap(/About CrispFolio and Impressum/);
  assert.match(version.buildUtc, /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$/);
  await expectText(version.gitHash);
  await expectText(version.buildUtc.replace('T', ' ').replace('Z', ' UTC'));
  await expectText('Hard reload');
  // Exercise the button and its preflight. The archived worker test separately
  // checks activation with a second, unsaved editing window.
  const navigation = page.waitForRequest(r => r.isNavigationRequest() &&
      r.url().includes('/readings/update/index.html?reload='), {timeout: 20000});
  await tap(/^Hard reload$/);
  await navigation;
  console.log('About displayed the deployed hash, build time and working Hard reload button');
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
