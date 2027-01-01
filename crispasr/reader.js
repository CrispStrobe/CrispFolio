// Adapted from CrisperWeaver web/speech/engine-worker.js (b0de1d07).
// CrispASR 9c105682, single-thread artifact 18397676727, runs off the UI thread.
'use strict';
importScripts('libwhisper.js');
const dir = '/home/web_user/.cache/crispasr/';
const languages = {
  en: ['af_heart'], de: ['df_eva', 'df_victoria', 'dm_bernd', 'dm_martin'],
  es: ['ef_dora'], fr: ['ff_siwis']
};

async function requiredFiles(language, selected, backend = 'kokoro') {
  const response = await fetch('../assets/assets/crispasr.json');
  if (!response.ok) throw Error('CrispASR catalogue HTTP '+response.status);
  const items = await response.json();
  if (backend === 'chatterbox') {
    if (selected !== 'chatterbox-t3-q4_k.gguf') throw Error('Unsupported Chatterbox model');
    return [['/tts.gguf',selected],['/s3gen.gguf','chatterbox-s3gen-q4_k.gguf']].map(([path,name])=>{
      const item = items.find(row => row.backend === backend && row.url.endsWith('/'+name) &&
        row.languages.includes(language));
      if (!item?.url.startsWith('https://huggingface.co/cstr/chatterbox-GGUF/') || !item.sha256)
        throw Error('Unsupported Chatterbox language');
      return [path,item.url,item.sha256,item.bytes];
    });
  }
  if (backend === 'tiny-voca') {
    const item = items.find(row => row.backend === backend && row.kind === 'tts' &&
      row.url.endsWith('/'+selected) && row.languages.includes(language));
    if (!/^tiny-voca-(f16|f32|q4_0)\.gguf$/.test(selected) ||
        !item?.url.startsWith('https://huggingface.co/cstr/tiny-voca-GGUF/') || !item.sha256)
      throw Error('Unsupported Tiny-Voca model');
    return [['/tts.gguf',item.url,item.sha256,item.bytes]];
  }
  if (backend === 'pokka-tts') {
    const item = items.find(row => row.backend === backend && row.kind === 'tts' &&
      row.url.endsWith('/'+selected) && row.languages.includes(language));
    if (!/^pokka(-mini)?-(q4_k|q8_0|f16)\.gguf$/.test(selected) ||
        !item?.url.startsWith('https://huggingface.co/') || !item.sha256) throw Error('Unsupported Pokka voice');
    return [['/tts.gguf',item.url,item.sha256,item.bytes]];
  }
  if (backend !== 'kokoro' || !Object.hasOwn(languages,language)) throw Error('Unsupported voice');
  const voices = languages[language].map(id=>'kokoro-voice-'+id+'.gguf');
  const voice = selected || voices[0];
  if (!voices.includes(voice)) throw Error('Unsupported voice');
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
    return [path,item.url,item.sha256,item.bytes];
  });
}
async function readBytes(response, size, label) {
  if (!Number.isSafeInteger(size) || size <= 0) throw Error('Invalid asset size');
  const bytes = new Uint8Array(size);
  const reader = response.body.getReader();
  let offset = 0, last = -1;
  try {
    while (true) {
      const {done, value} = await reader.read();
      if (done) break;
      if (offset + value.length > size) throw Error('Oversized asset');
      bytes.set(value, offset);
      offset += value.length;
      const percent = Math.floor(100 * offset / size);
      if (last !== percent) {
        postMessage({stage: label+' · '+percent+'%'});
        last = percent;
      }
    }
    if (offset !== size) throw Error('Incomplete asset');
    return bytes;
  } finally {
    await reader.cancel().catch(() => {});
  }
}
async function asset(url, digest, size, label) {
  const cache = await caches.open('folio-voices-v1').catch(() => null);
  const stored = await cache?.match(url);
  const response = stored || await fetch(url, {credentials:'omit', referrerPolicy:'no-referrer'});
  if (!response.ok) throw Error(url+' HTTP '+response.status);
  let bytes;
  try {
    bytes = await readBytes(response,size,label);
  } catch (error) {
    if (stored) await cache.delete(url);
    throw error;
  }
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256',bytes));
  if (Array.from(hash,b=>b.toString(16).padStart(2,'0')).join('') !== digest) {
    await cache?.delete(url);
    throw Error('SHA-256 '+url);
  }
  if (!stored) await cache?.put(url,new Response(bytes)).catch(() => {});
  return bytes;
}
async function open(language, selected, backend, speaker) {
  if (backend === 'tiny-voca' && !['arcs_male','arcs_female'].includes(speaker))
    throw Error('Unsupported Tiny-Voca speaker');
  const m = await whisper_factory();
  m.FS_createPath('/',dir.slice(1,-1),true,true);
  const all = await requiredFiles(language, selected, backend);
  for (const [i,[path,url,digest,size]] of all.entries()) {
    const label = (i+1)+' / '+all.length;
    postMessage({stage:label});
    const bytes = await asset(url,digest,size,label);
    const slash = path.lastIndexOf('/');
    m.FS_createDataFile(path.slice(0,slash)||'/',path.slice(slash+1),bytes,true,true,true);
  }
  if (!m.ttsOpenExplicit('/tts.gguf',backend,1)) throw Error(backend);
  if (backend === 'kokoro') {
    if (m.ttsSetVoice('/voice.gguf','') !== 0) throw Error('Kokoro voice');
    m.FS_unlink('/voice.gguf');
    m.sessionSetSourceLanguage(language);
  } else if (backend === 'chatterbox') {
    if (m.ttsSetCodecPath('/s3gen.gguf') !== 0) throw Error('Chatterbox S3Gen');
    m.FS_unlink('/s3gen.gguf');
    if (m.sessionSetTargetLanguage(language) !== 0) throw Error('Chatterbox language');
  } else if (backend === 'tiny-voca') {
    if (m.ttsSetSpeakerName(speaker) !== 0) throw Error('Tiny-Voca speaker');
  } else {
    // Pokka has an embedded preset per language. An unset target defaults to English.
    if (m.sessionSetTargetLanguage(language) !== 0) throw Error('Pokka language');
  }
  m.FS_unlink('/tts.gguf');
  return m;
}
let engine;
onmessage = async ({data:{language,text,selected,speaker,backend = 'kokoro'}}) => {
  try {
    if (!text.trim() || text.length > 500) throw Error('Invalid input');
    const m = await (engine ??= open(language,selected,backend,speaker));
    postMessage({stage:'…'});
    const pcm = Float32Array.from(m.ttsSynthesize(text));
    if (!pcm.length || !pcm.every(Number.isFinite) || !pcm.some(x=>Math.abs(x)>0.0001)) throw Error('Empty PCM');
    postMessage({pcm,rate:m.sessionOutputSampleRate()||24000},[pcm.buffer]);
  } catch (e) { postMessage({error:String(e)}); }
};
