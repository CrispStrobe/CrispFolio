// Run with playwright-core and an existing Chromium. Only a temporary browser
// profile is used. This fetches the deployed app and the two editions.
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const [, , address, commit] = process.argv;
const site = address?.endsWith('/') ? address : address + '/';
assert.match(commit ?? '', /^[0-9a-f]{40}$/, 'Usage: node tool/munqidh_smoke.mjs URL FULL_COMMIT');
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
  const enable = async () => {
    await page.waitForFunction(() => document.querySelector('flt-semantics-placeholder,flt-semantics'));
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
    await page.waitForFunction(() => document.querySelectorAll('flt-semantics').length > 4);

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
  const live = await (await page.request.get(new URL('version.json?t='+Date.now(), site).href)).json();
  assert.equal(live.commit, commit);
  const started = Date.now();
  page.on('response', r=>{if(r.url().includes('munqidh'))console.log(r.status(),r.url().split('?')[0])});
  await page.goto(new URL('#/read/munqidh,munqidh-en-machine/1.8', site).href,{waitUntil:'domcontentloaded'});
  await enable();
  await expectText('Download al-Munqidh');
  await tap(await page.getByRole('button', {name: /Download and compare/}).count()
    ? /Download and compare/ : /Download al-Munqidh/);
  await expectText('Details of 1.8', 120000);
  console.log('cold', Date.now()-started);
  if (!(await tree()).includes('Reading view Word by word')) {
    await tap(/Reading view/);
    await tap(/Word by word/, 'menuitem');
  }
  const warm = Date.now();
  await page.reload({waitUntil:'domcontentloaded'});
  await enable();
  await expectText('Details of 1.8');
  console.log('warm', Date.now()-warm);
  const words = page.getByRole('button', {name: /^العلم /});
  assert.ok(await words.count() >= 3);
  const baseline = process.argv.includes('--baseline');
  for (const [i, form] of [[1,'العِلْمِ'], [2,'العِلْمَ'], [0,baseline ? 'العِلْمِ' : 'العِلْمُ']]) {
    await words.nth(i).click({force:true});
    await expectText('Root concordance · علم');
    await expectText(form);
    console.log('1.8',i,form);
  }
  await tap(/Study this sentence/);
  await expectText('15 CAMeL Morph readings');
  assert.match(await tree(), baseline ? /15 CAMeL Morph readings .*العِلْمِ.*genitive/ :
    /15 CAMeL Morph readings .*العِلْمُ.*nominative/);
  if (!baseline) assert.match(await tree(), /14 CAMeL Morph readings .*مَطْلُوبِي.*noun.*singular.*nominative/);
  await page.goto(new URL('#/read/munqidh,munqidh-en-machine/1.1',site).href);
  await page.reload({waitUntil:'domcontentloaded'});
  await enable();
  await expectText('Details of 1.1');
  await tap(/^النبو/);
  await expectText('النُّبُوَّةِ');
  await expectText('Root concordance · نبو');
  await expectText('Prophecy or prophethood');
  await expectText('noun · feminine · singular · genitive');
  await tap(/Input without vowel marks/);
  await expectText('Input with vowel marks');
  assert.deepEqual(errors, []);
  console.log('Munqidh checks passed', commit, baseline ? 'baseline' : 'corrected');
} finally { await browser.close(); }
