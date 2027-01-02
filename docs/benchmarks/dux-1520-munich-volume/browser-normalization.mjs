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
  await picker.setFiles(path.resolve(process.argv[2] ?? 'maimonides-dux-1520-munich-layout-repaired.folio.zip'));
  await shown(/Add to my texts/);
  await tap(/^Add to my texts$/);
  const accepted = await shown(/1 text imported|Dux neutrorum|failed/i);
  if (/failed/i.test(accepted)) throw new Error(accepted.slice(-5000));
  if (/1 text imported/i.test(accepted)) await tap(/^Close$/);
  await shown(/Dux neutrorum/i);
  const opened = new URL(page.url());
  const segments = opened.hash.split('/');
  if (segments[1] !== 'read' || !segments[2]) throw new Error('Unrecognized reader route: ' + page.url());
  const readerId = segments[2];
  async function go(ref) {
    await page.goto(new URL(`#/read/${readerId}/${ref}`, base).href,{waitUntil:'domcontentloaded'});
    await enableSemantics();
  }
  async function toggleEdition() {
    const current = await page.locator('body').ariaSnapshot();
    const options = page.getByRole('button', {name:/options/i}).first();
    assert.ok(await options.count(), current.slice(0, 3200));
    await options.scrollIntoViewIfNeeded();
    await options.click({force:true});
    const menu = await shown(/Edition text/);
    const control = page.getByRole('menuitem', {name:/Edition text/}).or(
      page.getByRole('checkbox', {name:/Edition text/})).or(
      page.getByRole('button', {name:/Edition text/})).or(
      page.locator('[aria-label^="Edition text"]')).first();
    assert.ok(await control.count(), menu);
    await control.scrollIntoViewIfNeeded();
    await control.click({force:true});
  }
  await go('81.0');
  assert.match(await shown(/Postquam ergo premisi/), /Details of 81\.0/);
  await toggleEdition();
  assert.match(await shown(/Poſtꝗ̄ ergo p̄miſi/), /Details of 81\.0/);

  await go('23.46');
  assert.match(await shown(/aīam ſuā cupidam/), /Details of 23\.46/);
  await toggleEdition();
  assert.match(await shown(/animam suam cupidam/), /Details of 23\.46/);
  await page.reload({waitUntil:'domcontentloaded'});
  await enableSemantics();
  assert.match(await shown(/animam suam cupidam/), /Details of 23\.46/);
  console.log('The deployed reader switched between diplomatic and normalized Latin at 81.0 and 23.46.');
} finally {
  await browser.close();
}
