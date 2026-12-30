// Adapted from CrisperWeaver web/speech/engine-worker.js (b0de1d07).
// CrispASR cd2f7810, single-thread artifact 18283155361, runs off the UI thread.
'use strict';
importScripts('libwhisper.js');
const model = 'cstr/kokoro-82m-GGUF/resolve/ab19534a3b5cc12bc2741478e9790eadb328654a/';
const voices = 'cstr/kokoro-voices-GGUF/resolve/1c98db113c69e3feef9644cf0aaec5c0bea02a8e/';
const dicts = 'datasets/cstr/g2p-dicts/resolve/c593a1cb0743ae1f9938b49f6b67646264299a4c/';
const dir = '/home/web_user/.cache/crispasr/';
const files = [
  ['/tts.gguf', model+'kokoro-82m-q8_0.gguf', '3c8b60064b287a10abd35396a59c9981675c618db8bc91bd290db63f55eb492d'],
  [dir+'cmudict.dict', dicts+'cmudict.dict', '81917843c7f44ce2b094ac63873c2c7a4cf802040792c455ba3ca406891c3d22']
];
const languages = {
  en: [['/voice.gguf', voices+'kokoro-voice-af_heart.gguf', '14463a5a5204a16a382b2da87b4b0206fcda225b44b7c4627999eb527f49c018']],
  de: [
    ['/voice.gguf', voices+'kokoro-voice-df_eva.gguf', '3942404617a4a77728a46b54ead8bbc4dd799128784e071ee37c941a08acc674'],
    [dir+'olaph_de.txt', dicts+'olaph_de.txt', 'aa70d85ce245c8a8f1db2cc109a0f3da6594eaba5b414a61bcd28f1ccc40ca46'],
    [dir+'espeak_de.tsv', dicts+'espeak_de.tsv', '190b62f1ddcf6616b62214173f05b09804635b170f75b9877eceab20b1624dbf']
  ]
};
async function asset(path, digest) {
  const url = 'https://huggingface.co/'+path;
  const cache = await caches.open('folio-voices-v1').catch(() => null);
  const stored = await cache?.match(url);
  const response = stored || await fetch(url, {credentials:'omit', referrerPolicy:'no-referrer'});
  if (!response.ok) throw Error(path+' HTTP '+response.status);
  const bytes = await response.arrayBuffer();
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256',bytes));
  if (Array.from(hash,b=>b.toString(16).padStart(2,'0')).join('') !== digest) {
    await cache?.delete(url);
    throw Error('SHA-256 '+path);
  }
  if (!stored) await cache?.put(url,new Response(bytes)).catch(() => {});
  return new Uint8Array(bytes);
}
async function open(language) {
  const m = await whisper_factory();
  m.FS_createPath('/',dir.slice(1,-1),true,true);
  const all = [...files,...languages[language]];
  for (const [i,[path,url,digest]] of all.entries()) {
    postMessage({stage: (i+1)+' / '+all.length});
    const bytes = await asset(url,digest);
    const slash = path.lastIndexOf('/');
    m.FS_createDataFile(path.slice(0,slash)||'/',path.slice(slash+1),bytes,true,true,true);
  }
  if (!m.ttsOpenExplicit('/tts.gguf','kokoro',1)) throw Error('Kokoro');
  if (m.ttsSetVoice('/voice.gguf','') !== 0) throw Error('Kokoro voice');
  m.sessionSetSourceLanguage(language);
  m.FS_unlink('/tts.gguf');
  m.FS_unlink('/voice.gguf');
  return m;
}
let engine;
onmessage = async ({data:{language,text}}) => {
  try {
    if (!Object.hasOwn(languages,language) || !text.trim() || text.length > 500) throw Error('Invalid input');
    const m = await (engine ??= open(language));
    postMessage({stage:'…'});
    const pcm = Float32Array.from(m.ttsSynthesize(text));
    if (!pcm.length || !pcm.every(Number.isFinite) || !pcm.some(x=>Math.abs(x)>0.0001)) throw Error('Empty PCM');
    postMessage({pcm,rate:m.sessionOutputSampleRate()||24000},[pcm.buffer]);
  } catch (e) { postMessage({error:String(e)}); }
};
