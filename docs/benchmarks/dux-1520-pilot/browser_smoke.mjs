import assert from 'node:assert/strict';
import path from 'node:path';
import {chromium} from 'playwright-core';

const browser = await chromium.launch({executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH,
  headless: true, args: ['--disable-background-networking', '--disable-sync', '--disable-dev-shm-usage']});
const base = 'https://crispstrobe.github.io/CrispFolio/';
try {
  const page = await browser.newPage({locale: 'en-US', serviceWorkers: 'block', viewport: {width: 1250, height: 900}});
  page.setDefaultTimeout(25000);
  async function shown(pattern) {
    for (let i = 0; i < 50; i++) {
      const current = await page.locator('body').ariaSnapshot();
      if (pattern.test(current)) return current;
      await page.waitForTimeout(500);
    }
    throw new Error('Missing ' + pattern + '\n' + (await page.locator('body').ariaSnapshot()).slice(0, 3300));
  }
  async function tap(name) {
    const button = page.getByRole('button', {name}).first();
    await button.scrollIntoViewIfNeeded();
    await button.click({force: true});
  }
  async function enableSemantics() {
    await page.waitForFunction(() => document.querySelector('flt-semantics-placeholder,flt-semantics'));
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  }
  await page.goto(base, {waitUntil:'domcontentloaded'});
  await enableSemantics();
  await shown(/Open files/);
  await tap(/^Open files$/);
  await shown(/Choose files/);
  const [picker] = await Promise.all([page.waitForEvent('filechooser'), tap(/^Choose files$/)]);
  await picker.setFiles(path.resolve('maimonides-dux-1520-pilot-review.xml'));
  await shown(/Add to my texts/);
  await tap(/^Add to my texts$/);
  const accepted = await shown(/1 text imported|tum ex eius accidentibus|failed|opened before/i);
  if (/failed/i.test(accepted)) throw new Error(accepted.slice(0, 3300));
  if (/1 text imported/i.test(accepted)) await tap(/^Close$/);
  const reading = await shown(/tum ex eius accidentibus/);
  assert.match(reading, /pilot review|33\.1/i);
  console.log('Deployed Pages imported the actual review TEI and read source reference 33.1.', page.url());
  console.log(reading.slice(0, 1500));
  await tap(/^Menu$/);
  await shown(/Proofread & OCR correction/);
  const proofread = page.getByRole('button', {name:/^Proofread & OCR correction/}).or(
    page.getByRole('menuitem', {name:/^Proofread & OCR correction/})).or(
    page.locator('[aria-label^="Proofread & OCR correction"]')).first();
  await proofread.scrollIntoViewIfNeeded();
  await proofread.click({force:true});
  const editor = await shown(/Proofread:|Save & mark proofread/);
  assert.match(editor, /Proofread|Proofreading note/);
  const field = page.getByRole('textbox', {name:/Transcription.*33\.1/}).first();
  await field.scrollIntoViewIfNeeded();
  await field.click({force:true});
  const active = page.locator('textarea:focus, input:focus').first();
  await active.waitFor({state:'attached'});
  await active.fill("tum ex eius accidentibus, tum ex eius operibus, tum ex comparatione nimis remota inter ipsum");
  await active.press('End');
  await active.press('Space');
  await active.press('Backspace');
  await tap(/^Save & mark proofread$/);
  await shown(/Transcription.*33\.2/);
  const readerUrl = new URL('#/read/own-maimonides-dux-1520-pilot-review/33.1', base).href;
  await page.goto(readerUrl, {waitUntil:'domcontentloaded'});
  await enableSemantics();
  await shown(/tum ex comparatione/);
  console.log('The deployed proofread editor saved the expansion, advanced to 33.2 and persisted 33.1 across reload.');

} finally {
  await browser.close();
}
