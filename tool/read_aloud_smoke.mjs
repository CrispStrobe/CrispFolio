// Explicit opt-in smoke test. Uses the shared Chromium and ~280 MB of voice data.
// NODE_PATH=... node tool/read_aloud_smoke.mjs https://crispstrobe.github.io/CrispFolio/
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
const {chromium}=createRequire(import.meta.url)('playwright-core');
const root=new URL(process.argv[2]);
const browser=await chromium.launch({
  executablePath:process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH,
  args:['--mute-audio'],headless:true,
});
try {
  const page=await browser.newPage();
  page.on('console',message=>console.log(message.text().slice(0,200)));
  page.on('pageerror',err=>console.error(err.message));
  page.on('requestfailed',request=>console.log(request.url().split('?')[0],request.failure()));
  // Stay on the same origin as the worker, without booting Flutter.
  await page.goto(new URL('crispasr/THIRD_PARTY_NOTICES.txt',root).href);
  await page.evaluate(url=>{
    const base=document.createElement('base');
    base.href=url;
    document.head.append(base);
  },root.href);
  await page.addScriptTag({url:new URL('read_aloud.js',root).href});
  for (const [language,text] of [['en','In the beginning.'],['de','Im Anfang.'],['fr','Au début.'],['es','Al principio.']]) {
    const button=await page.evaluateHandle(({language,text})=>{
      const button=document.createElement('button');
      button.textContent=language;
      document.body.append(button);
      button.onclick=()=>{
        window.playback=window.folioRead(language,'folio:kokoro',text,stage=>console.log(stage));
      };
      return button;
    },{language,text});
    await button.click();
    assert.equal(await page.evaluate(()=>window.playback),true);
    console.log(language,'finished playing non-silent PCM');
  }
  await page.context().route('https://huggingface.co/**', route=>route.abort());
  await page.locator('button').first().click();
  assert.equal(await page.evaluate(()=>window.playback),true);
  console.log('Cached voice replay without Hugging Face passed');
} finally {
  await browser.close();
}
