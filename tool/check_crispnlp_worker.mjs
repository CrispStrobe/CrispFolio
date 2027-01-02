// Exercise the actual staged worker with candidate arrays from crisp-ar.
// node tool/check_crispnlp_worker.mjs WEB_DIR MODEL_GGUF DOC_JSON...
import assert from 'node:assert/strict';
import {webcrypto} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

const [dir, model, ...documents] = process.argv.slice(2);
assert.ok(documents.length, 'Pass the staged web directory, model and native JSON documents');
const worker = pathToFileURL(resolve(dir, 'crisp_nlp_worker.mjs'));
globalThis.self = globalThis;
globalThis.location = {href: worker.href};
globalThis.importScripts = () => {};
if (!globalThis.crypto) globalThis.crypto = webcrypto;
const binary = await readFile(resolve(dir, 'crispnlp/crispnlp.wasm'));
globalThis.fetch = async url => {
  assert.ok(String(url).endsWith('/crispnlp.wasm'));
  return new Response(binary, {headers: {'Content-Type': 'application/wasm'}});
};
await import(worker.href);
const bytes = new Uint8Array(await readFile(model));
const digest = '3414ccf4096f33f4ea9bc0c35de0274734c7c9c2e1d7bc9341bb28493582babd';
const required = new Set(['passive-revelation', 'opposed-participles']);
for (const filename of documents) {
  const doc = JSON.parse(await readFile(filename, 'utf8'));
  const rows = doc.tokens.map(t => [t.start, t.end, t.text, JSON.stringify(t.analyses)]);
  let result;
  self.postMessage = value => { result = value; };
  await self.onmessage({data: [bytes, digest, doc.text, 'ar', JSON.stringify(rows)]});
  assert.ok(result[0], result[1].slice(0, 200));
  const tokens = JSON.parse(result[1]).tokens;
  assert.deepEqual(tokens.map(t => t.text), doc.tokens.map(t => t.text));
  for (const [i, t] of doc.tokens.entries()) {
    if (!required.has(t.classical_rule)) continue;
    const [index, rule] = tokens[i].editionRank ?? [];
    assert.equal(rule, t.classical_rule);
    assert.equal(t.analyses[index].lex, t.lemma);
    assert.equal(t.analyses[index].diac, t.analyses[t.selected].diac);
    required.delete(rule);
  }
}
assert.deepEqual([...required], []);
console.log('Classical Arabic worker checks passed');
