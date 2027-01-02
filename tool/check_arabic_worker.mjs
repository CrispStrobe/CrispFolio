// Stage with python3 tool/web_crispnlp.py app/web/crispnlp.
// Run with Node 22+ and the local Arabic continued GGUF as the only argument.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';

const worker = new URL('../app/web/crisp_nlp_worker.mjs', import.meta.url);
const wasm = new URL('./crispnlp/crispnlp.wasm', worker);
globalThis.self = globalThis;
globalThis.location = {href: worker.href};
globalThis.importScripts = () => {};
globalThis.fetch = async url => {
  assert.equal(new URL(url, worker).href, wasm.href);
  return new Response(await readFile(wasm), {headers: {'Content-Type': 'application/wasm'}});
};
let response;
self.postMessage = value => { response = value; };
await import(worker);
const bytes = new Uint8Array(await readFile(process.argv[2]));
const hash = '3414ccf4096f33f4ea9bc0c35de0274734c7c9c2e1d7bc9341bb28493582babd';
const text = 'في الجنة';
const forms = JSON.stringify([
  {lex:'جَنَّة', pos:'noun', cas:'n', diac:'الجَنَّةُ'},
  {lex:'جِنَّة', pos:'noun', cas:'g', diac:'الجِنَّةِ'},
  {lex:'جَنَّة', pos:'noun', cas:'g', diac:'الجَنَّةِ'},
]);
const prep = [0, 4, 'في', JSON.stringify([{pos:'prep', diac:'فِي'}])];
async function predict(rows) {
  response = undefined;
  await self.onmessage({data: [bytes, hash, text, 'ar', JSON.stringify(rows)]});
  assert.equal(response[0], true, response[1]);
  const result = JSON.parse(response[1]);
  assert.equal(result.text, text);
  assert.equal(result.tokens.length, 2);
  return result.tokens[1].editionRank;
}
assert.deepEqual(await predict([prep, [5, 15, 'الجنة', forms]]), [2, 'prepositional-case']);
assert.equal(await predict([prep, [5, 13, 'الجنة', forms]]), undefined);
assert.equal(await predict([prep, [5, 15, 'الجنة', 'broken']]), undefined);
console.log('Arabic worker passed exact, shifted and damaged candidate checks.');
