// Run with playwright-core and an existing Chromium. No corpus downloads.
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const browser = await chromium.launch({
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
  args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
});
try {
  const page = await browser.newPage({serviceWorkers: 'block'});
  const html = fileURLToPath(new URL('../app/web/dataset-index/index.html', import.meta.url));
  await page.route('https://catalogue.test/', route => route.fulfill({path: html, contentType: 'text/html'}));
  await page.route('https://catalogue.test/catalog.json', route => route.fulfill({json: {
    schema: 1, revision: 'a'.repeat(40), sources: {}, counts: {authors: 1, works: 2, variants: 2},
    works: [
      ['p/a', 'p', 'Plato', 'A', [
        ['a', 'a.xml', 'grc', '', 'xml', 1, ['a'], 's', 'reader-mapped'],
        ['b', 'b.pdf', 'de', '', 'pdf', 1, [], 'b', 'facsimile-needs-text'],
      ]],
      ['p/b', 'p', 'Plato', 'B', []],
    ],
  }}));
  await page.goto('https://catalogue.test/');
  await page.locator('#query').fill('Plato');
  const results = page.locator('details');
  assert.equal(await results.count(), 1);
  assert.match(await page.locator('#coverage').innerText(), /1 of 2 works and 1 of 2 source variants/);
  await page.selectOption('#availability', 'all');
  assert.equal(await results.count(), 2);
  await page.selectOption('#availability', 'missing');
  assert.match(await results.innerText(), /B — Plato/);
  await page.selectOption('#language', 'de');
  assert.match(await results.innerText(), /A — Plato/);
  assert.match(await page.locator('#coverage').innerText(), /0 of 1 works/);
  await page.selectOption('#language', 'grc');
  assert.equal(await results.count(), 0);
} finally {
  await browser.close();
}
