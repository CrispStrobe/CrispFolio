// Adapted from CrisperWeaver web/speech/engine-worker.js (b0de1d07).
// CrispASR cd2f7810, single-thread artifact 18283155361, runs off the UI thread.
'use strict';
importScripts('libwhisper.js');
const dir = '/home/web_user/.cache/crispasr/';
const languages = {
  en: ['af_heart'], de: ['df_eva', 'df_victoria', 'dm_bernd', 'dm_martin'],
  es: ['ef_dora'], fr: ['ff_siwis']
};

async function requiredFiles(language, selected) {
  const voices = languages[language].map(id=>'kokoro-voice-'+id+'.gguf');
  const voice = selected || voices[0];
  if (!voices.includes(voice)) throw Error('Unsupported voice');
  const response = await fetch('../assets/assets/crispasr.json');
  if (!response.ok) throw Error('CrispASR catalogue HTTP '+response.status);
  const items = await response.json();
  const names = [
    ['/tts.gguf','kokoro-82m-q8_0.gguf'],
    [dir+'cmudict.dict','cmudict.dict'],
    ['/voice.gguf',voice],
  ];
  if (language!=='en') {
    for (const name of ['olaph_'+language+'.txt','espeak_'+language+'.tsv']) {
      names.push([dir+name,name]);
    }
  }
  return names.map(([path,name])=>{
    const item = items.find(row=>row.url.endsWith('/'+name));
    if (!item || !item.url.startsWith('https://huggingface.co/') || !item.sha256) throw Error(name);
    return [path,item.url,item.sha256];
  });
}
async function asset(url, digest) {
  const cache = await caches.open('folio-voices-v1').catch(() => null);
  const stored = await cache?.match(url);
  const response = stored || await fetch(url, {credentials:'omit', referrerPolicy:'no-referrer'});
  if (!response.ok) throw Error(url+' HTTP '+response.status);
  const bytes = await response.arrayBuffer();
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256',bytes));
  if (Array.from(hash,b=>b.toString(16).padStart(2,'0')).join('') !== digest) {
    await cache?.delete(url);
    throw Error('SHA-256 '+url);
  }
  if (!stored) await cache?.put(url,new Response(bytes)).catch(() => {});
  return new Uint8Array(bytes);
}
async function open(language, selected) {
  const m = await whisper_factory();
  m.FS_createPath('/',dir.slice(1,-1),true,true);
  const all = await requiredFiles(language, selected);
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
onmessage = async ({data:{language,text,selected}}) => {
  try {
    if (!Object.hasOwn(languages,language) || !text.trim() || text.length > 500) throw Error('Invalid input');
    const m = await (engine ??= open(language,selected));
    postMessage({stage:'…'});
    const pcm = Float32Array.from(m.ttsSynthesize(text));
    if (!pcm.length || !pcm.every(Number.isFinite) || !pcm.some(x=>Math.abs(x)>0.0001)) throw Error('Empty PCM');
    postMessage({pcm,rate:m.sessionOutputSampleRate()||24000},[pcm.buffer]);
  } catch (e) { postMessage({error:String(e)}); }
};
