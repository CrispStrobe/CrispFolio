// Run against a deployed reader with playwright-core and an existing Chromium.
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
const {chromium} = createRequire(import.meta.url)('playwright-core');
const url = process.argv[2];
assert.ok(url, 'Supply a reader URL');
const browser = await chromium.launch({
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
  headless: true,
  timeout: 120000,
});
try {
  for (const [width, language, text] of [
    [1260, 'Latin', 'In principio creavit Deus caelum et terram.'],
    [390, 'Arabic', 'الرحمن الرحيم'],
  ]) {
    const context = await browser.newContext({
      viewport: {width, height: 844}, locale: 'en-US', hasTouch: width < 500,
    });
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    page.setDefaultTimeout(30000);
    const tree = () => page.locator('body').ariaSnapshot();
    const click = async (name, role = 'button') => {
      await page.getByRole(role, {name}).first().click({force: true});
      await page.waitForTimeout(600);
    };
    try {
      await page.goto(url, {waitUntil: 'domcontentloaded'});
      await page.waitForFunction(() => document.querySelector('flt-semantics-placeholder,flt-semantics'));
      await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
      await page.getByRole('button', {name: /^Open files$/}).waitFor({state:'attached'});
      await context.setOffline(true);
      await click(/^Open files$/);
      const [input] = await Promise.all([page.waitForEvent('filechooser'), click(/^Choose files$/)]);
      await input.setFiles({name: 'sample.txt', mimeType:'text/plain', buffer:Buffer.from(text)});
      await click(/^Language As/);
      await click(new RegExp('^' + language + '$'), 'menuitem');
      await click(/^Add to my texts$/);
      await page.getByRole('button', {name: /^Back$/}).first().waitFor({state: 'attached'});
      const deadline = Date.now() + 20000;
      while (Date.now() < deadline && !(await tree()).includes(text.split(' ')[1])) {
        await page.waitForTimeout(200);
      }
      const reader = await tree();
      assert.ok(reader.includes(text.split(' ')[1]));
      assert.ok(!reader.includes('Add to my texts'));
      assert.equal(await page.evaluate(() => navigator.onLine), false);
      assert.deepEqual(errors, []);
      console.log(width, language, 'offline import and reading passed');
    } catch (error) {
      console.error((await tree()).slice(-1800), errors);
      throw error;
    } finally {
      await context.close();
    }
  }
} finally {
  await browser.close();
}
