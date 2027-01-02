// Run with the pinned browser runtime built, playwright-core, and shared Chromium.
// node tool/latin_parity.mjs path/to/crisp-ar path/to/distilled-v3.gguf
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {createRequire} from 'node:module';
import {mkdtempSync, rmSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join, resolve} from 'node:path';

const {chromium} = createRequire(import.meta.url)('playwright-core');
const [, , helper, model] = process.argv;
const executablePath = process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH;
assert(helper && model && executablePath, 'Supply helper, model and shared Chromium path');
const work = mkdtempSync(join(tmpdir(), 'latin-parity-'));
const sample = 'In principio creavit Deus caelum et terram.';
const probe = 'packages/crisp_language/tool/parity.dart';
function run(name, args) {
  return execFileSync(name, args, {
    encoding: 'utf8',
    env: {...process.env, CRISPEMBED_ARABIC_NLP: '1'},
  }).trim();
}
let browser;
try {
  const file = join(work, 'sample.txt');
  writeFileSync(file, sample);
  const wasm = run(process.execPath, ['tool/latin_predict.mjs', file, model, '--sentences']);
  const native = run(resolve(helper), ['--language', 'la', '--model', model, '--threads', '1', sample]);
  const vm = doc => JSON.parse(run('dart', ['-Dprediction=' + doc, probe]));
  const expected = vm(native);
  assert.deepEqual(vm(wasm), expected);
  browser = await chromium.launch({executablePath, timeout: 120000});
  for (const doc of [wasm, '']) {
    const path = join(work, doc ? 'model.js' : 'offline.js');
    run('dart', ['compile', 'js', '-Dprediction=' + doc, probe, '-o', path]);
    const page = await browser.newPage();
    await page.evaluate(() => { window.dartPrint = value => { window.result = value; }; });
    await page.addScriptTag({path});
    await page.waitForFunction(() => window.result);
    const result = JSON.parse(await page.evaluate(() => window.result));
    assert.deepEqual(result, doc ? expected : vm(''));
    const verb = result.tokens[2];
    assert.equal(verb.readings[0].lemma, 'creo');
    assert.match(verb.readings[0].features, /Tense=Perf/);
    if (doc) assert.equal(verb.prediction.pos, 'VERB');
    console.log(doc ? 'Model parity passed' : 'Offline parity passed');
    await page.close();
  }
} finally {
  await browser?.close();
  rmSync(work, {recursive: true, force: true});
}
