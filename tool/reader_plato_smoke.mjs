// Run with playwright-core and an existing Chromium against a published reader.
// Only the temporary profile downloads Euthyphro. No existing library is touched.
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
  assert.deepEqual(errors, []);
  console.log('German and English edition filters passed');
} finally {
  await browser.close();
}
