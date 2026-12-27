// Optional Chromium smoke test. See docs/WEB_OCR.md for staging.
import {createRequire} from 'node:module';
import {mkdir, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import assert from 'node:assert/strict';

const {chromium} = createRequire(import.meta.url)('playwright');
const [url, out] = process.argv.slice(2);
if (!url || !out) throw Error('Expected local staging URL and output directory');
const site = new URL(url);
assert(['127.0.0.1', 'localhost'].includes(site.hostname));
const browser = await chromium.launch({executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH});
try {
  const page = await browser.newPage();
  const requests = [];
  page.on('request', request => requests.push(request.url()));
  await page.goto(site.href);
  assert(!requests.some(url => url.includes('/ocr-codecs/')));
  const samples = {
    eng: ['HELLO WORLD', 'SCHOLARLY EDITION'],
    ara: ['اللغة العربية كتاب التاريخ', 'السلام عليكم ورحمة الله'],
    lat: ['Historia linguae latinae', 'Liber primus et secundus'],
    grc: ['Ἐν ἀρχῇ ἦν ὁ λόγος', 'καὶ ὁ λόγος ἦν πρὸς τὸν θεόν'],
    heb: ['ספרים עתיקים וספרים חדשים', 'שלום לכל קוראי הספר'],
  };
  for (const dir of ['refs', 'browser']) await mkdir(join(out, dir), {recursive: true});
  for (const [code, lines] of Object.entries(samples)) {
    const {full, crop} = await page.evaluate(async ({code, lines}) => {
      const {ocrImage} = await import('./ocr_browser.mjs');
      const canvas = document.createElement('canvas');
      canvas.width = code === 'eng' ? 3500 : 1350;
      canvas.height = 400;
      const ctx = canvas.getContext('2d');
      ctx.fillStyle = 'white';
      ctx.fillRect(0, 0, canvas.width, canvas.height);
      ctx.fillStyle = 'black';
      ctx.font = '90px Arial';
      lines.forEach((text, i) => ctx.fillText(text, 80, 160 + i * 120));
      const blob = await new Promise(resolve => canvas.toBlob(resolve));
      const bytes = new Uint8Array(await blob.arrayBuffer());
      const full = JSON.parse(await ocrImage(bytes, code, '[]'));
      const crop = JSON.parse(await ocrImage(bytes, code, JSON.stringify(full.lines.slice(0, 1))));
      return {full, crop};
    }, {code, lines});
    assert(full.recognizer.endsWith('/' + code));
    assert.equal(full.width, code === 'eng' ? 3500 : 1350);
    assert.equal(full.lines.length, 2, code);
    assert(full.lines.every(l => l.confidence >= 0 && l.confidence <= 1 && l.text.trim()));
    assert.deepEqual(crop.lines[0].bbox, full.lines[0].bbox);
    assert.equal(crop.lines.length, 1);
    const text = full.lines.map(l => l.text).join('\n');
    if (code === 'eng') {
      assert.equal(text, lines.join('\n'));
      assert.equal(crop.lines[0].text, lines[0]);
      assert(Math.abs(full.lines[0].bbox[3] - 160) < 10);
    }
    await writeFile(join(out, 'refs', code + '.txt'), lines.join('\n'));
    await writeFile(join(out, 'browser', code + '.txt'), text);
  }
  assert(requests.every(url => new URL(url).origin === site.origin));
  assert.equal(requests.filter(url => url.endsWith('/worker.min.js')).length, Object.keys(samples).length);
} finally {
  await browser.close();
}
