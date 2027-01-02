// One playback session per reader. Stopping cancels pending model loads too.
(() => {
  let active;
  window.folioStop = () => active?.finish(false);
  window.folioRead = (language, voice, text, progress) => new Promise(resolve => {
    window.folioStop();
    let worker, context, source, timer, utterance;
    const session = active = {finish};
    function finish(ok) {
      if (active !== session) return;
      active = null;
      clearTimeout(timer);
      worker?.terminate();
      if (utterance) speechSynthesis.cancel();
      context?.close().catch(()=>{});
      resolve(ok);
    }
    function fail(error) {
      console.warn('Read aloud', error);
      finish(false);
    }
    function timeout() {
      clearTimeout(timer);
      timer = setTimeout(()=>finish(false),180000);
    }
    const parts = [];
    let line = '';
    for (const word of text.trim().split(/\s+/)) {
      if (line && (line.length+word.length>180 || /[.!?؟。]$/.test(line.trimEnd()))) {
        parts.push(line);
        line = '';
      }
      for (const c of word) {
        if (line.length+c.length>240) { parts.push(line); line=''; }
        line+=c;
      }
      line+=' ';
    }
    if (line.trim()) parts.push(line.trim());
    let index = 0;
    function next() {
      if (active !== session) return;
      if (index===parts.length) return finish(true);
      timeout();
      const chunk = parts[index++].trim();
      progress(index+' / '+parts.length);
      try {
        if (worker) {
          const [,backend,selected,speaker] = voice.split(':');
          return worker.postMessage({language,text:chunk,backend,selected,...(speaker ? {speaker} : {})});
        }
        const selected = speechSynthesis.getVoices().find(v=>v.localService && v.voiceURI===voice);
        if (!selected) return finish(false);
        utterance = new SpeechSynthesisUtterance(chunk);
        utterance.voice=selected;
        utterance.lang=selected.lang;
        utterance.onend=next;
        utterance.onerror=()=>finish(false);
        speechSynthesis.speak(utterance);
      } catch(e) { fail(e); }
    }
    try {
      if (voice==='folio:kokoro' || voice.startsWith('folio:kokoro:') || voice.startsWith('folio:pokka-tts:') || voice.startsWith('folio:tiny-voca:')) {
        context = new AudioContext();
        context.resume().catch(fail);
        worker = new Worker(new URL('crispasr/reader.js',document.baseURI));
        worker.onerror=()=>fail('CrispASR worker');
        worker.onmessage=({data:{pcm,rate,error,stage}})=>{
          if (active!==session) return;
          timeout();
          if (error) return fail(error);
          if (stage) return progress('CrispASR '+stage);
          try {
            progress(index+' / '+parts.length);
            const buffer=context.createBuffer(1,pcm.length,rate);
            buffer.copyToChannel(pcm,0);
            source=context.createBufferSource();
            source.buffer=buffer;
            source.connect(context.destination);
            source.onended=next;
            source.start();
          } catch(e) { fail(e); }
        };
      }
      next();
    } catch(e) { fail(e); }
  });
})();
