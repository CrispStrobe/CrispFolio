// Run against a staged web build with the two optional local Latin weights.
import {createRequire} from 'node:module';
import {readFile} from 'node:fs/promises';
import {join} from 'node:path';
import assert from 'node:assert/strict';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const [, , site, folder] = process.argv;
const browser = await chromium.launch({
  executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH || undefined,
});
try {
  const page = await browser.newPage({serviceWorkers: 'block'});
  await page.goto(new URL('manifest.json', site).href);
  for (const [id, hash] of [
    ['nlp-la-v3', '11e420f236ba67bc17ea78ade712dbe297ccd3e616f036293b76cbb592391e85'],
    ['nlp-la-v3-distilled', '6b52435c6663f52f38a70dbf51c921a7bac047ce29ae98a7abc1aa41cdcb63de'],
  ]) {
    const data = (await readFile(join(folder, id + '.gguf'))).toString('base64');
    const text = 'In principio creavit Deus cælum et terram.';
    const [ok, output] = await page.evaluate(({data, hash, text}) => new Promise((resolve, reject) => {
      const worker = new Worker('crisp_nlp_worker.mjs', {type: 'module'});
      const timer = setTimeout(() => reject(Error('Worker timed out')), 20000);
      worker.onerror = e => reject(Error(e.message));
      worker.onmessage = e => {
        clearTimeout(timer);
        worker.terminate();
        resolve(e.data);
      };
      worker.postMessage([Uint8Array.from(atob(data), c => c.charCodeAt(0)), hash, text, 'la']);
    }), {data, hash, text});
    assert.ok(ok, output);
    const doc = JSON.parse(output);
    assert.equal(doc.text, text);
    const bytes = Buffer.from(text);
    for (const token of doc.tokens) {
      assert.equal(bytes.subarray(token.start, token.end).toString(), token.text);
      assert.ok(doc.tokens[token.head]);
    }
    const verb = doc.tokens.find(t => t.text === 'creavit');
    assert.equal(verb.pos, 'VERB');
    console.log(id, doc.tokens.map(t => [t.text, t.pos, t.dep, t.head]));
  }
} finally {
  await browser.close();
}
