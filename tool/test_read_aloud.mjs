import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import vm from 'node:vm';
const script=readFileSync(new URL('../app/web/read_aloud.js',import.meta.url),'utf8');

function reader() {
  const spoken=[];
  const window={};
  const speechSynthesis={
    getVoices:()=>[{voiceURI:'local',localService:true,lang:'de'},{voiceURI:'remote',localService:false}],
    speak:u=>spoken.push(u),cancel:()=>{}
  };
  vm.runInNewContext(script,{window,console,speechSynthesis,setTimeout,clearTimeout,
    SpeechSynthesisUtterance:class {constructor(text){this.text=text;}}});
  return {spoken,window};
}

test('local voices only, preserve order and ignore late completions after stop',async()=>{
  const {spoken,window}=reader();
  assert.equal(await window.folioRead('de','remote','Test',()=>{}),false);
  const first=window.folioRead('de','local','Im Anfang. Zweiter Satz.',()=>{});
  assert.equal(spoken[0].text,'Im Anfang.');
  window.folioStop();
  assert.equal(await first,false);
  const next=window.folioRead('de','local','Ein Satz. Zwei.',()=>{});
  spoken[0].onend();
  assert.equal(spoken.length,2);
  spoken[1].onend();
  assert.equal(spoken[2].text,'Zwei.');
  spoken[2].onend();
  assert.equal(await next,true);
});

import {webcrypto,createHash} from 'node:crypto';
test('Arabic uses the embedded Pokka preset and verifies weights before loading',async()=>{
  const worker=readFileSync(new URL('../app/web/crispasr/reader.js',import.meta.url),'utf8');
  const catalog=JSON.parse(readFileSync(new URL('../app/assets/crispasr.json',import.meta.url)));
  const selected='pokka-mini-q4_k.gguf';
  const item=catalog.find(row=>row.url.endsWith('/'+selected));
  const bytes='model';
  item.sha256=createHash('sha256').update(bytes).digest('hex');
  const calls=[];
  async function run(language, file, body=bytes) {
    let last;
    const context={onmessage:null,importScripts(){},crypto:webcrypto,caches:{open:async()=>null},
      postMessage:m=>last=m,
      fetch:async url=>{
        if(url==='../assets/assets/crispasr.json')return Response.json(catalog);
        assert.equal(url,item.url);
        return new Response(body);
      },
      whisper_factory:async()=>({
        FS_createPath(){},FS_createDataFile(){},FS_unlink(){},
        ttsOpenExplicit(...args){calls.push(args);return true;},
        sessionSetTargetLanguage(lang){calls.push(lang);return 0;},
        ttsSynthesize(){return [0.1,0.2];},sessionOutputSampleRate(){return 24000;}
      })
    };
    vm.runInNewContext(worker,context);
    await context.onmessage({data:{language,selected:file,backend:'pokka-tts',text:'سلام'}});
    return last;
  }
  assert.match((await run('ar',selected,'corrupt')).error,/SHA-256/);
  assert.match((await run('zz',selected)).error,/Unsupported/);
  assert.match((await run('ar','unknown.gguf')).error,/Unsupported/);
  assert.deepEqual(calls,[]);
  assert.equal((await run('ar',selected)).rate,24000);
  assert.deepEqual(calls,[['/tts.gguf','pokka-tts',1],'ar']);
});
