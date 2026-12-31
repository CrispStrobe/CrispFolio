// Stage with python3 tool/web_crispnlp.py app/web/crispnlp.
// Run with Node 22+ and the folder containing both nlp-grc-v3 GGUFs as the only argument.
import {join} from 'node:path';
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
const text = 'καὶ εἶπαν πρὸς ἀλλήλους· οὐχὶ ἡ καρδία ἡμῶν καιομένη ἦν';
for (const [id, digest] of [
  ['nlp-grc-v3', 'db4ed959f12ca22289a5bfe1a7404a2b47ddb38e39f76b8fbb33df490f07094f'],
  ['nlp-grc-v3-expanded', 'fc904bcb519342154fd0e5465c97566530ede95bf3705ef48f1f42bb16d54cd1'],
]) {
  const bytes = new Uint8Array(await readFile(join(process.argv[2], id + '.gguf')));
  response = undefined;
  await self.onmessage({data: [bytes, digest, text, 'grc']});
  const [ok, raw] = response;
  assert.ok(ok, raw);
  const doc = JSON.parse(raw);
  assert.equal(doc.text, text);
  const source = Buffer.from(text);
  for (const token of doc.tokens) {
    assert.equal(source.subarray(token.start, token.end).toString(), token.text);
    assert.ok(doc.tokens[token.head]);
    assert.ok(token.dep && token.pos);
  }
  console.log(id, doc.tokens.map(t => [t.text, t.pos, t.dep]));
  assert.ok(doc.tokens.some(t => t.pos === 'VERB'));
}
