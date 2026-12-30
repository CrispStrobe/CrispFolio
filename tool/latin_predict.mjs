// Run the pinned browser runtime in Node for the local CoNLL-U evaluation.
// The runtime targets browsers, so give its fetch a single local WASM response.
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import createModule from '../build/crispnlp/crispnlp.mjs';

const [, , corpus, model] = process.argv;
const bytes = readFileSync(model);
if (createHash('sha256').update(bytes).digest('hex') !==
    '6b52435c6663f52f38a70dbf51c921a7bac047ce29ae98a7abc1aa41cdcb63de') {
  throw Error('Expected the distilled Latin v3 model.');
}
const wasm = readFileSync(new URL('../build/crispnlp/crispnlp.wasm', import.meta.url));
globalThis.fetch = async () => new Response(wasm, {headers: {'Content-Type': 'application/wasm'}});
const engine = await createModule();
const path = '/latin.gguf';
engine.FS.writeFile(path, bytes);
const error = engine._malloc(1024);
function call(name, types, args) {
  const result = engine.ccall(name, 'number', [...types, 'number', 'number'],
    [...args, error, 1024]);
  if (!result) throw Error(engine.UTF8ToString(error) || 'CrispNLP analysis failed.');
  return result;
}
const handle = call('crispembed_nlp_init', ['string', 'string', ...Array(6).fill('number')],
  ['la', path, 0, 0, 0, 0, 0, 1]);
const plain = process.argv.includes('--sentences');
for (const section of readFileSync(corpus, 'utf8').trim().split(plain ? /\r?\n/ : /\r?\n\r?\n/)) {
  const text = plain ? section : section.split('\n').filter(l => /^\d+\t/.test(l)).map(l => l.split('\t')[1]).join(' ');
  const output = call('crispembed_arabic_process', ['number', 'string'], [handle, text]);
  console.log(engine.UTF8ToString(output));
}
