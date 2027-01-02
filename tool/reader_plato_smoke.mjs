// Run with playwright-core and an existing Chromium against a published reader.
// A temporary profile downloads Greek and German Euthyphro and the GLAUx analysis.
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const site = process.argv[2] ?? 'https://crispstrobe.github.io/CrispFolio/';
const browser = await chromium.launch({
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
  args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
});
try {
  const page = await browser.newPage({
    locale: 'en-US', serviceWorkers: 'block', viewport: {width: 1260, height: 850},
  });
  page.setDefaultTimeout(45000);
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  const enable = async () => {
    await page.waitForFunction(() => document.querySelector('flt-semantics-placeholder,flt-semantics'));
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  };
  const tap = async (name, role = 'button') => {
    await page.getByRole(role, {name}).first().click({force: true});
    await page.waitForTimeout(800); // Allow Flutter's menu and layout animations to settle.
  };
  const gap = async () => {
    const top = async ref => (await page.getByRole('button', {name: 'Details of ' + ref, exact: true}).boundingBox()).y;
    return (await top('2b')) - (await top('2a'));
  };
  await page.goto(new URL('#/read/tlg0059.tlg001.plato-grc', site).href);
  await enable();
  await tap(/^Download and read$/);
  await page.getByRole('button', {name: /^Details of 2a$/}).waitFor();
  await page.reload();
  await enable();
  await page.getByRole('button', {name: /^Details of 2a$/}).waitFor();
  await page.waitForTimeout(1500);
  const original = await gap();
  assert.ok(original > 0);
  await tap(/^Reading view/);
  await tap(/Word by word/, 'menuitem');
  const heights = [original, await gap()];
  for (const enabled of [false, true, false]) {
    await tap(/^Options Display/);
    await tap(/Transliteration/, 'menuitem');
    const height = await gap();
    heights.push(height);
    assert.ok(enabled ? height > original : Math.abs(height - original) < 1,
      'Unexpected spacing from 2a to 2b in pixels: ' + heights.join(', '));
  }
  console.log('Euthyphro 2a to 2b in pixels', heights);
  await tap(/^Reading view/);
  await tap(/^Text$/, 'menuitem');
  await tap(/^Show another text beside/);
  await tap(/All translations and editions/, 'menuitem');
  for (const [label, expected, excluded] of [
    [/^German \(/, /Schleiermacher/, /Jowett/],
    [/^English \(/, /Jowett/, /Schleiermacher/],
  ]) {
    await tap(label, 'checkbox');
    const tree = await page.locator('body').ariaSnapshot();
    assert.match(tree, expected);
    assert.doesNotMatch(tree, excluded);
  }
  console.log('German and English edition filters passed');

  // Load the installed text again to close the sheet without depending on
  // the platform-specific presentation of Flutter's modal route.
  await page.reload();
  await enable();
  await page.getByRole('button', {name: /^Details of 2a$/}).waitFor();
  await tap(/^Show another text beside/);
  await tap(/Download Platons Werke/, 'menuitem');
  await page.getByRole('button', {name: /^Show another text beside.*Euthyphron/}).waitFor();
  // Start at the requested section with a fresh document. A same-document
  // hash change followed by reload can race the previous reader's route updates.
  await page.goto('about:blank');
  await page.goto(new URL('#/read/tlg0059.tlg001.plato-grc,tlg0059.tlg001.schleiermacher-deu/3e', site).href);
  await enable();
  const turn = page.getByRole('button', {name: /^Details of 4a$/});
  try {
    await turn.waitFor();
  } catch (error) {
    console.error(page.url(), (await page.locator('body').ariaSnapshot()).slice(0, 2500), errors);
    throw error;
  }
  const pair = await page.locator('body').ariaSnapshot();
  assert.match(pair, /ΕΥΘ\. Διώκω\. Euth\. Ich verfolge, ΣΩ\. Τίνα[;;] Sok\. Und wen/);
  assert.match(pair, /ΕΥΘ\. Ὁ ἐμὸς πατήρ\. Euth\. Mein Vater/);

  await tap(/^Reading view/);
  await tap(/Word by word/, 'menuitem');
  await tap(/^Options Display/);
  await tap(/Word analysis/, 'menuitem');
  await tap(/^Take over$/);
  await tap(/^Close$/);
  // Wait for the imported analysis to reach the reader, without assuming
  // a fixed network delay or using a saved model.
  for (let attempt = 0; attempt < 20; attempt++) {
    await tap(/^Options Display/);
    if (await page.getByRole('menuitem', {name: /^Morphology$/}).count()) break;
    await page.keyboard.press('Escape');
    await page.waitForTimeout(1000);
  }
  await tap(/^Morphology$/, 'menuitem');
  await tap(/^Options Display/);
  await tap(/^Syntax$/, 'menuitem');
  const words = await page.locator('body').ariaSnapshot();
  assert.match(words, /φῂς .*verb prs\.ind\.act\.2sg adv → ὥσπερ/);
  await tap(/^Show another text beside/);
  await tap(/Translate by machine/, 'menuitem');
  await tap(/^English$/);
  await page.getByRole('menuitem', {name: /^German$/})
    .or(page.getByRole('button', {name: /^German$/})).first().click({force: true});
  await page.waitForTimeout(800);
  await tap(/Models unavailable/);
  const translation = await page.locator('body').ariaSnapshot();
  assert.match(translation, /MADLAD.*native translation runtime/);
  assert.match(translation, /OPUS-MT tc-bible-big.*Experimental for Ancient Greek/);
  assert.match(translation, /Modern Greek \(el\)/);
  assert.match(translation, /Set up a service/);
  assert.deepEqual(errors, []);
  console.log('Dialogue alignment, imported grammar and translation warnings passed');
} finally {
  await browser.close();
}
