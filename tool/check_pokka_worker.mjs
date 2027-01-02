// Optional live smoke. Run with Node 22+ on a build host, one model per process.
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import assert from 'node:assert/strict';
const require = createRequire(import.meta.url);
const factory = require('../app/web/crispasr/libwhisper.js');
const script = readFileSync(new URL('../app/web/crispasr/reader.js', import.meta.url), 'utf8');
const catalog = readFileSync(new URL('../app/assets/crispasr.json', import.meta.url));
const selected = process.argv[2] || 'pokka-mini-q4_k.gguf';
let result;
const dispatch = new Function('importScripts','whisper_factory','fetch','caches','postMessage',
  '"use strict"; let onmessage;\n'+script+'\nreturn onmessage;')(
  () => {}, factory,
  url => url === '../assets/assets/crispasr.json' ? new Response(catalog) : fetch(url),
  {open: async () => null}, message => { result = message; },
);
const speaker = process.argv[3];
const backend = selected.startsWith('chatterbox-') ? 'chatterbox'
  : selected.startsWith('tiny-voca-') ? 'tiny-voca' : 'pokka-tts';
await dispatch({data: {language:'ar',backend,selected,speaker,text:'السَّلَامُ عَلَيْكُمْ.'}});
assert.ok(!result.error, result.error);
assert.ok(result.rate > 0 && result.pcm.length > result.rate / 10);
const hash = await crypto.subtle.digest('SHA-256',result.pcm);
console.log(selected, speaker || backend, Buffer.from(hash).toString('hex').slice(0,16), result.pcm.length, 'samples at', result.rate, 'Hz');
