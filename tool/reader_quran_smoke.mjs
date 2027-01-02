// Run with playwright-core and an existing Chromium against a published reader.
// Fresh profile. Downloads Palmer and Pickthall from the public catalogue.
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const site = process.argv[2] ?? 'https://crispstrobe.github.io/CrispFolio/';
const mobile = process.env.FOLIO_MOBILE === '1';
const browser = await chromium.launch({
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
  args: ['--disable-background-networking', '--disable-extensions', '--disable-sync'],
});
try {
  const page = await browser.newPage({
    locale: 'en-US', serviceWorkers: 'block', viewport: mobile ? {width: 390, height: 844} : {width: 1260, height: 850},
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
  const enter = async value => {
    await page.getByRole('alertdialog').getByRole('textbox').first().click({force: true});
    await page.keyboard.insertText(value);
  };
  await page.goto(new URL('#/read/quran-en-palmer', site).href);
  await enable();
  await tap(/^Download and read$/);
  await page.getByRole('button', {name: 'Details of 1.1', exact: true}).waitFor();
  if (process.env.FOLIO_AUDIO_LIVE === '1') {
    const clips = new Set();
    page.on('response', r => {
      const url = new URL(r.url());
      if (url.hostname === 'everyayah.com' && r.ok()) clips.add(url.pathname.split('/').pop());
    });
    await tap(/Quran recitation/);
    await tap(/Play ayah/);
    await page.waitForURL(/quran-en-palmer\/1\.2$/);
    await tap(/^Stop( Stop)?$/);
    assert.ok(clips.has('001001.mp3') && clips.has('001002.mp3'));
    await page.getByRole('button', {name: /Play ayah/}).waitFor();
  }
  await page.reload();
  await enable();
  await tap(/^Suras$/);
  await enter('٢');
  await page.getByRole('button', {name: /Al-Faatiha/}).waitFor({state: 'hidden'});
  await tap(/^Choose an ayah$/);
  await tap(/^4$/);
  await page.waitForURL(/quran-en-palmer\/2\.4$/);
  await tap(/^Suras$/);
  await enter('٢:٢٥٥');
  await page.keyboard.press('Enter');
  await page.waitForURL(/quran-en-palmer\/2\.255$/);
  if (mobile) {
    assert.deepEqual(errors, []);
    console.log('Mobile surah filter, ayah grid and address passed', page.url());
  } else {
    await tap(/Show another text beside this one/);
    await tap(/Find editions/, 'menuitem');
    await enter('Pickthall');
    const rows = page.getByRole('alertdialog').getByRole('group').getByRole('button');
    await rows.nth(1).waitFor({state: 'hidden'});
    await tap(/^The Meaning of the Glorious Koran English/);
    await page.waitForURL(/quran-en-palmer,pickthall\/2\.255$/);
    assert.deepEqual(errors, []);
    console.log('Surah filter, ayah grid, Arabic numerals and parallel editions passed', page.url());
  }
} finally {
  await browser.close();
}
