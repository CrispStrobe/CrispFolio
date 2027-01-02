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
    throw new Error('Missing ' + pattern + '\n' + (await page.locator('body').ariaSnapshot()).slice(-5000));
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
  await picker.setFiles(path.resolve(process.argv[2] ?? 'maimonides-dux-1520-munich-body-review.xml'));
  await shown(/Add to my texts/);
  await tap(/^Add to my texts$/);
  const accepted = await shown(/1 text imported|Munich body-line review|Recentiores|failed/i);
  if (/failed/i.test(accepted)) throw new Error(accepted.slice(-5000));
  if (/1 text imported/i.test(accepted)) await tap(/^Close$/);
  await shown(/Recentiores/i);
  const opened = new URL(page.url());
  const segments = opened.hash.split('/');
  if (segments[1] !== 'read' || !segments[2]) throw new Error('Unrecognized reader route: ' + page.url());
  const readerId = segments[2];
  for (const [scan, text] of [[4,/Recentiores/i],[81,/exponere/],[228,/decolorauit/]]) {
    const route = `#/read/${readerId}/${scan}.0`;
    await page.goto(new URL(route, base).href,{waitUntil:'domcontentloaded'});
    await enableSemantics();
    const snapshot = await shown(text);
    assert.match(snapshot, new RegExp(`Details of ${scan}\\.0`));
    assert.match(snapshot, new RegExp(`Details of ${scan}\\.1`));
    console.log(`Deployed reader opened restored ${scan}.0 and retained ${scan}.1.`);
    if (scan === 81) {
      await tap(/^Details of 81\.0$/);
      await shown(/Study notes/);
      const notes = page.getByRole('button', {name:/Included with this edition/}).first();
      await notes.scrollIntoViewIfNeeded();
      await notes.press('Enter');
      const expanded = await shown(/Notes in the text/);
      assert.equal((expanded.match(/Translate this note → English/g) ?? []).length, 2);
      if (process.env.DUX_BROWSER_SCREENSHOT) {
        await page.screenshot({path: process.env.DUX_BROWSER_SCREENSHOT});
      }
      console.log('The deployed reader listed both bundled TEI notes at 81.0.');
    }
  }
  const firstUrl = new URL(`#/read/${readerId}/4.0`, base).href;
  await page.goto(firstUrl, {waitUntil:'domcontentloaded'});
  await enableSemantics();
  await shown(/Recentiores/i);
  await tap(/^Menu$/);
  await shown(/Proofread & OCR correction/);
  const proofread = page.getByRole('button', {name:/^Proofread & OCR correction/}).or(
    page.getByRole('menuitem', {name:/^Proofread & OCR correction/})).or(
    page.locator('[aria-label^="Proofread & OCR correction"]')).first();
  await proofread.scrollIntoViewIfNeeded();
  await proofread.click({force:true});
  await shown(/Save & mark proofread/);
  const field = page.getByRole('textbox', {name:/Transcription.*4\.0/}).first();
  await field.scrollIntoViewIfNeeded();
  await field.click({force:true});
  const active = page.locator('textarea:focus, input:focus').first();
  await active.waitFor({state:'attached'});
  await active.fill((await active.inputValue()) + ' probatio');
  await active.press('End');
  await active.press('Space');
  await active.press('Backspace');
  await tap(/^Save & mark proofread$/);
  await shown(/Transcription.*4\.1/);
  await page.goto(firstUrl, {waitUntil:'domcontentloaded'});
  await enableSemantics();
  await shown(/probatio/);
  console.log('The deployed proofread editor saved 4.0, advanced to 4.1 and retained the edit on reload.');
} finally {
  await browser.close();
}
