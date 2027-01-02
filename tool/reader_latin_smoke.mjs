// Run with playwright-core and an existing Chromium against a published reader.
// Download a release-index-only Latin edition, then exercise the deferred tables.
import {createHash} from 'node:crypto';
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
  const path = 'lasciva-roma/data/tlg0527/tlg001/tlg0527.tlg001.obi-lat1.xml';
  const id = 'dataset-etext.' + createHash('sha256').update(path).digest('hex');
  await page.goto(new URL('#/read/' + id, site).href);
  await enable();
  await tap(/^Download and read$/);
  await page.getByRole('button', {name: /^Details of Genesis 1:1$/}).waitFor();
  await page.reload();
  await enable();
  await tap(/^Reading view/);
  await tap(/Word by word/, 'menuitem');
  for (const field of [/^Morphology$/, /^Syntax$/]) {
    await tap(/^Options Display/);
    await tap(field, 'menuitem');
  }
  const lines = await page.locator('body').ariaSnapshot();
  assert.match(lines, /creavit ~verb pf\.ind\.act\.3sg ~root/);
  assert.match(lines, /caelum ~noun acc\.n\.sg ~obj → creavit/);
  assert.match(lines, /terram ~noun acc\.f\.sg ~conj → caelum/);
  assert.deepEqual(errors, []);
  console.log('Genesis 1:1, estimated Latin morphology and coordinated objects passed');
} finally {
  await browser.close();
}
