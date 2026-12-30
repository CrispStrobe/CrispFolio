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
