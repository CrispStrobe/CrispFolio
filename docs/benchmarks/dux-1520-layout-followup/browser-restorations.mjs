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
  await picker.setFiles(path.resolve('maimonides-dux-1520-pilot-layout-review.xml'));
  await shown(/Add to my texts/);
  await tap(/^Add to my texts$/);
  const accepted = await shown(/1 text imported|restored layout|tum ex eius/i);
  if (/failed/i.test(accepted)) throw new Error(accepted.slice(0, 3300));
  if (/1 text imported/i.test(accepted)) await tap(/^Close$/);
  await shown(/tum ex eius accidentibus/);
  const opened = new URL(page.url());
  const segments = opened.hash.split('/');
  if (segments[1] !== 'read' || !segments[2]) throw new Error('Unrecognized reader route: ' + page.url());
  const readerId = segments[2];
  for (const [scan, text] of [[47,/sunt ab eo remouenda/],[227,/est qđ probat ea quæ recipimus ex lege/]]) {
    const route = `#/read/${readerId}/${scan}.0`;
    await page.goto(new URL(route, base).href,{waitUntil:'domcontentloaded'});
    await enableSemantics();
    const snapshot = await shown(text);
    assert.match(snapshot, new RegExp(`Details of ${scan}\\.0`));
    assert.match(snapshot, new RegExp(`Details of ${scan}\\.1`));
    console.log(`Deployed reader opened restored ${scan}.0 and retained ${scan}.1.`);
  }
} finally {
  await browser.close();
}
