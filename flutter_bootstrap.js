(()=>{var T=()=>WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,5,1,95,1,120,0]))&&WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,5,1,96,0,1,123,3,2,1,0,10,10,1,8,0,65,0,253,15,253,98,11]))&&!WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96,0,0,2,23,1,14,119,97,115,109,58,106,115,45,115,116,114,105,110,103,4,99,97,115,116,0,0]),{builtins:["js-string"]})&&WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96,0,0,3,2,1,0,10,13,1,11,0,2,64,31,64,1,2,0,11,11,11]));var _={blink:!0,gecko:!1,webkit:!1,unknown:!1},F=()=>navigator.vendor==="Google Inc."||navigator.userAgent.includes("Edg/")?"blink":navigator.vendor==="Apple Computer, Inc."?"webkit":navigator.vendor===""&&navigator.userAgent.includes("Firefox")?"gecko":"unknown",C=F(),K=()=>typeof ImageDecoder>"u"?!1:C==="blink",B=()=>typeof Intl.v8BreakIterator<"u"&&typeof Intl.Segmenter<"u",D=()=>typeof window.TextCluster<"u",$=()=>{let n=navigator.userAgent.match(/firefox\/(\d+)/i);return n?parseInt(n[1],10):-1},O=()=>C==="gecko"&&$()<147?!1:window._flutter?.supportsDart2Wasm??T(),M=()=>{let n=document.createElement("canvas");return n.width=1,n.height=1,n.getContext("webgl2")!=null?2:n.getContext("webgl")!=null?1:-1},H=()=>window.chrome&&chrome.runtime&&chrome.runtime.id,g={browserEngine:C,hasImageCodecs:K(),hasChromiumBreakIterators:B(),hasTextCluster:D(),get supportsDart2Wasm(){return O()},crossOriginIsolated:window.crossOriginIsolated,webGLVersion:M(),isChromeExtension:H()};function w(...n){return new URL(E(...n),document.baseURI).toString()}function E(...n){return n.filter(e=>!!e).map((e,s)=>s===0?I(e):z(I(e))).filter(e=>e.length).join("/")}function z(n){let e=0;for(;e<n.length&&n.charAt(e)==="/";)e++;return n.substring(e)}function I(n){let e=n.length;for(;e>0&&n.charAt(e-1)==="/";)e--;return n.substring(0,e)}function U(n,e){return n.canvasKitBaseUrl?n.canvasKitBaseUrl:e.engineRevision&&!e.useLocalCanvasKit?E("https://www.gstatic.com/flutter-canvaskit",e.engineRevision):"canvaskit"}var y=class{constructor(){this._scriptLoaded=!1}setTrustedTypesPolicy(e){this._ttPolicy=e}async loadEntrypoint(e){let{entrypointUrl:s=w("main.dart.js"),onEntrypointLoaded:r,nonce:t}=e||{};return this._loadJSEntrypoint(s,r,t)}async load(e,s,r,t,i){i??=d=>{d.initializeEngine(r).then(u=>u.runApp())};let{entrypointBaseUrl:a}=r,{entryPointBaseUrl:l}=r;if(!a&&l&&(console.warn("[deprecated] `entryPointBaseUrl` is deprecated and will be removed in a future release. Use `entrypointBaseUrl` instead."),a=l),e.compileTarget==="dart2wasm")return this._loadWasmEntrypoint(e,s,a,i,r?.wasmDeferredModulesLoader);{let d=e.mainJsPath??"main.dart.js",u=w(a,d);return this._loadJSEntrypoint(u,i,t)}}didCreateEngineInitializer(e){typeof this._didCreateEngineInitializerResolve=="function"&&(this._didCreateEngineInitializerResolve(e),this._didCreateEngineInitializerResolve=null,delete _flutter.loader.didCreateEngineInitializer),typeof this._onEntrypointLoaded=="function"&&this._onEntrypointLoaded(e)}_loadJSEntrypoint(e,s,r){let t=typeof s=="function";if(!this._scriptLoaded){this._scriptLoaded=!0;let i=this._createScriptTag(e,r);if(t)console.debug("Injecting <script> tag. Using callback."),this._onEntrypointLoaded=s,document.head.append(i);else return new Promise((a,l)=>{console.debug("Injecting <script> tag. Using Promises. Use the callback approach instead!"),this._didCreateEngineInitializerResolve=a,i.addEventListener("error",l),document.head.append(i)})}}async _loadWasmEntrypoint(e,s,r,t,i){if(!this._scriptLoaded){this._scriptLoaded=!0,this._onEntrypointLoaded=t;let{mainWasmPath:a,jsSupportRuntimePath:l}=e,d=w(r,a),u=w(r,l);this._ttPolicy!=null&&(u=this._ttPolicy.createScriptURL(u));let p=(await import(u)).compileStreaming(fetch(d)),o;e.renderer==="skwasm"?o=(async()=>{let h=await s.skwasm;return window._flutter_skwasmInstance=h,{skwasm:h.wasmExports,skwasmWrapper:h,ffi:{memory:h.wasmMemory}}})():o=Promise.resolve({});let f=await p,v=(h,R)=>Promise.all(h.map(L=>fetch(w(r,L)).then(j=>R(L,j))));await(await f.instantiate(await o,{loadDeferredModules:i||v})).invokeMain()}}_createScriptTag(e,s){let r=document.createElement("script");r.type="application/javascript",s&&(r.nonce=s);let t=e;return this._ttPolicy!=null&&(t=this._ttPolicy.createScriptURL(e)),r.src=t,r}};async function P(n,e,s){if(e<0)return n;let r,t=new Promise((i,a)=>{r=setTimeout(()=>{a(new Error(`${s} took more than ${e}ms to resolve. Moving on.`,{cause:P}))},e)});return Promise.race([n,t]).finally(()=>{clearTimeout(r)})}var b=class{setTrustedTypesPolicy(e){this._ttPolicy=e}loadServiceWorker(e){if(!e||!("serviceWorker"in navigator))return Promise.resolve();let s=()=>{console.warn(`Loading the service worker using Flutter bootstrap is deprecated and will stop working in a future release.
For more details, see: https://github.com/flutter/flutter/issues/156910`)},r=()=>{let{serviceWorkerVersion:t,serviceWorkerUrl:i=w(`flutter_service_worker.js?v=${t}`),timeoutMillis:a=4e3}=e,l=i;this._ttPolicy!=null&&(l=this._ttPolicy.createScriptURL(l));let d=navigator.serviceWorker.register(l).then(u=>this._getNewServiceWorker(u,t)).then(this._waitForServiceWorkerActivation);return P(d,a,"prepareServiceWorker")};return e.serviceWorkerUrl!=null?(s(),r()):navigator.serviceWorker.getRegistration().then(t=>t?r():Promise.resolve())}async _getNewServiceWorker(e,s){if(!e.active&&(e.installing||e.waiting))return console.debug("Installing/Activating first service worker."),e.installing||e.waiting;if(e.active.scriptURL.endsWith(s))return console.debug("Loading from existing service worker."),e.active;{let r=await e.update();return console.debug("Updating service worker."),r.installing||r.waiting||r.active}}async _waitForServiceWorkerActivation(e){if(!e||e.state==="activated")if(e){console.debug("Service worker already active.");return}else throw new Error("Cannot activate a null service worker!");return new Promise((s,r)=>{e.addEventListener("statechange",()=>{e.state==="activated"&&(console.debug("Activated new service worker."),s())})})}};var k=class{constructor(e,s="flutter-js"){let r=e||[/\.js$/,/\.mjs$/];window.trustedTypes&&(this.policy=trustedTypes.createPolicy(s,{createScriptURL:function(t){if(t.startsWith("blob:"))return t;let i=new URL(t,window.location),a=i.pathname.split("/").pop();if(r.some(d=>d.test(a)))return i.toString();console.error("URL rejected by TrustedTypes policy",s,":",t,"(download prevented)")}}))}};var S=(n,e)=>{let s=window._flutter?.buildConfig?.wasmHashes,r=s?.[e];if(!r&&e?.includes("/")){let c=e.split("/").pop();r=s?.[c]}let t=!!navigator.crossOriginStorage?.getFileHandle;t&&console.log("Cross-Origin Storage is supported. See https://wicg.github.io/cross-origin-storage/ for more details.");let i={headers:{"Content-Type":"application/wasm"}},a=async c=>{let p={algorithm:"SHA-256",value:c};try{let f=await(await navigator.crossOriginStorage.getFileHandle(p)).getFile();return new Response(f.stream(),i)}catch(o){o&&o.name!=="NotFoundError"&&o.name!=="NotAllowedError"&&console.warn("Unexpected error during retrieval of "+e+" (hash: "+c+").",o)}},l=(c,p)=>{let o={algorithm:"SHA-256",value:c};(async()=>{try{let v=await(await navigator.crossOriginStorage.getFileHandle(o,{create:!0,origins:"*"})).createWritable();await p.pipeTo(v)}catch(f){p.cancel().catch(()=>{}),console.warn(`Error storing ${e} (hash: ${c}):`,f)}})()},d=async()=>{if(t&&r){let p=await a(r);if(p)return p}let c=await fetch(n);if(t&&r&&c.ok&&c.body){let[p,o]=c.body.tee();return l(r,o),new Response(p,i)}return c},u=WebAssembly.compileStreaming(d());return(c,p)=>((async()=>{let o=await u,f=await WebAssembly.instantiate(o,c);p(f,o)})(),{})};var A=(n,e,s,r)=>(window.flutterCanvasKitLoaded=(async()=>{if(window.flutterCanvasKit)return window.flutterCanvasKit;let t=s.hasChromiumBreakIterators&&s.hasImageCodecs;if(!t&&e.canvasKitVariant=="chromium")throw"Chromium CanvasKit variant specifically requested, but unsupported in this browser";let i=t&&e.canvasKitVariant!=="full",a=i&&e.preferWebParagraph&&s.hasTextCluster,l=r;a?l=w(l,"webparagraph"):i&&(l=w(l,"chromium"));let d=w(l,"canvaskit.js");n.flutterTT.policy&&(d=n.flutterTT.policy.createScriptURL(d));let u="canvaskit.wasm";a?u="webparagraph/canvaskit.wasm":i&&(u="chromium/canvaskit.wasm");let c=S(w(l,"canvaskit.wasm"),u),p=await import(d);return window.flutterCanvasKit=await p.default({instantiateWasm:c}),window.flutterCanvasKit})(),window.flutterCanvasKitLoaded);var x=async(n,e,s,r)=>{let t=!s.hasImageCodecs||!s.hasChromiumBreakIterators;t&&e.enableWimp&&console.error("Flutter Web: wimp_heavy is required but it hasn't been implemented yet.");let i=t?"skwasm_heavy":e.enableWimp?"wimp":"skwasm",a=w(r,`${i}.js`),l=a;n.flutterTT.policy&&(l=n.flutterTT.policy.createScriptURL(l));let d=S(w(r,`${i}.wasm`),`${i}.wasm`),u=await import(l);return!s.crossOriginIsolated&&!e.forceSingleThreadedSkwasm&&!e.suppressMultithreadingWarning&&console.warn(`Flutter Web: Skwasm uses multi-threading and web workers for better performance, but your page needs to be cross-origin isolated to support multi-threading. Skwasm will run in single-threaded mode.
To enable multithreading, serve your app with these HTTP response headers:
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
See https://web.dev/articles/coop-coep for guidance.
To silence this warning, set \`suppressMultithreadingWarning: true\` in your Flutter configuration.`),await u.default({skwasmSingleThreaded:!s.crossOriginIsolated||s.isChromeExtension||e.forceSingleThreadedSkwasm,instantiateWasm:d,locateFile:(c,p)=>c.endsWith(".ww.js")?URL.createObjectURL(new Blob([`
"use strict";

let eventListener;
eventListener = (message) => {
    const pendingMessages = [];
    const data = message.data;
    data["instantiateWasm"] = (info,receiveInstance) => {
        const instance = new WebAssembly.Instance(data["wasm"], info);
        return receiveInstance(instance, data["wasm"])
    };
    import(data.js).then(async (skwasm) => {
        await skwasm.default(data);

        removeEventListener("message", eventListener);
        for (const message of pendingMessages) {
            dispatchEvent(message);
        }
    });
    removeEventListener("message", eventListener);
    eventListener = (message) => {

        pendingMessages.push(message);
    };

    addEventListener("message", eventListener);
};
addEventListener("message", eventListener);
`],{type:"application/javascript"})):w(r,c),mainScriptUrlOrBlob:a})};var W=class{async loadEntrypoint(e){let{serviceWorker:s,...r}=e||{},t=new k,i=new b;i.setTrustedTypesPolicy(t.policy),await i.loadServiceWorker(s).catch(l=>{console.warn("Exception while loading service worker:",l)});let a=new y;return a.setTrustedTypesPolicy(t.policy),this.didCreateEngineInitializer=a.didCreateEngineInitializer.bind(a),a.loadEntrypoint(r)}async load({serviceWorkerSettings:e,onEntrypointLoaded:s,nonce:r,config:t}={}){t??={};let i=_flutter.buildConfig;if(!i)throw"FlutterLoader.load requires _flutter.buildConfig to be set";let a=g.supportsDart2Wasm,l=t.wasmAllowList?.[g.browserEngine]??_[g.browserEngine],d=m=>{switch(m){case"skwasm":return a?g.webGLVersion>0?null:"Skwasm requires WebGL support; this browser does not provide it.":"Skwasm requires WebAssembly features (WasmGC, SIMD, js-string builtins, try_table) that this browser does not support.";default:return null}},u=m=>{if(m.compileTarget==="dart2wasm"){if(!a)return"dart2wasm requires WebAssembly features (WasmGC, SIMD, js-string builtins, try_table) that this browser does not support.";if(!l)return t.wasmAllowList?.[g.browserEngine]===!1?`WebAssembly is disabled by your wasmAllowList configuration for browser engine "${g.browserEngine}".`:`WebAssembly is disabled by default for browser engine "${g.browserEngine}".`}return t.renderer&&t.renderer!=m.renderer?`The application is configured to use the "${t.renderer}" renderer; this build targets "${m.renderer}".`:d(m.renderer)},c,p=[];for(let m of i.builds){let h=u(m);if(h===null){c=m;break}p.push({candidate:m,reason:h})}if(t.verboseBuildSelection)for(let m of p)console.warn(`Flutter Web: build ${m.candidate.compileTarget}/${m.candidate.renderer} was skipped: ${m.reason}`);if(!c)throw console.warn("Flutter Web: no compatible build found for this browser."+(t.verboseBuildSelection?"":" Set `verboseBuildSelection: true` in your Flutter configuration to see why each candidate was rejected.")),new Error("FlutterLoader could not find a build compatible with configuration and environment.");let o={};o.flutterTT=new k,e&&(o.serviceWorkerLoader=new b,o.serviceWorkerLoader.setTrustedTypesPolicy(o.flutterTT.policy),await o.serviceWorkerLoader.loadServiceWorker(e).catch(m=>{console.warn("Exception while loading service worker:",m)}));let f=U(t,i);c.renderer==="canvaskit"?o.canvasKit=A(o,t,g,f):c.renderer==="skwasm"&&(o.skwasm=x(o,t,g,f));let v=new y;return v.setTrustedTypesPolicy(o.flutterTT.policy),this.didCreateEngineInitializer=v.didCreateEngineInitializer.bind(v),v.load(c,o,t,r,s)}};window._flutter||(window._flutter={});window._flutter.loader||(window._flutter.loader=new W);})();
//# sourceMappingURL=flutter.js.map

if (!window._flutter) {
  window._flutter = {};
}
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","main.dart_module91.wasm":"03971f06737f930bf0b1447b8765bcc6b62237040e0bbd9ef9104441c3509f5f","main.dart_module124.wasm":"d033db7299aaa8c6857d4f34f2b6d463f47ce5e6be354476fdb13b0a58f576ba","main.dart_module14.wasm":"284c9269424d8b777e5a899f5905e650fda2c3b1b2c6903fbbf2f8d572e32c38","main.dart_module35.wasm":"62733accae42d3d014151c769d37d1152d083f8feb66176d0f3a95819a16d6c6","main.dart_module128.wasm":"7dd791a6fe3130a81c8e1aa206ee4d2b095bd24e427222f2a681bc410b55e987","main.dart_module86.wasm":"40b17701b1e9eef6f206209eb08d4015f3674cb1a9c5a7317e6bdc51e72cde90","main.dart_module90.wasm":"9c87ef94bb4efb488f9634f7201289d39084f3d9ff6c8ddc50e210a7590c96b7","main.dart_module89.wasm":"e78e856f161881d5f3822b2ab8e9f7f16f065c165d45c48a9f2d4bba2435dea4","main.dart_module111.wasm":"e2c00aa76f96fe69ea49c6afe063c86a7dcdf257b5a593c534b6f33816b5afa8","main.dart_module46.wasm":"b4e2665535c45a129f34568526f7790417eb4d5f4eeb12a047782cadea16de93","main.dart_module42.wasm":"1d3eba68dd4623f7b96b6df35e09ba2226a43f1c74b5ef8db4725fb49439fcc5","main.dart_module54.wasm":"b19a5c14a320d460d2efef97e133c91fcda43a187399c1d85d8309c41dc097fd","main.dart_module77.wasm":"5e32fd2f69e3d7b59533f553893806b7ee69b0a9362e56282338b7a8567eb485","main.dart_module78.wasm":"6414efad6c16d93c8175f24867e9fc638ebb2f6f025fa730c9ad0fd63bbd4674","main.dart_module126.wasm":"406e175c53c1a1a907e4f87639bff606105499b236d1835fe9b78baf3ee850da","main.dart_module68.wasm":"ec8956e382451faa6ca07e3c34c9af6db1faeedc59904e2582708a75f97102be","main.dart_module39.wasm":"78251009eb3468d59531b44a5e641c26e1d0aeebfa874808e19bf61695977976","main.dart_module59.wasm":"d2158df1d4e43c76f295b5d27522ca33c4ae86969752efe153a076814b2f424c","main.dart_module104.wasm":"aa6e1530c82a19a97202ff255269f68649b221472f96cca12cf213689500b6c2","main.dart_module123.wasm":"194d1c3709b557f0de33010cafa88574b9187aacc420ac656d51e189c94fdcd5","main.dart_module119.wasm":"e080a7d9dfb9a44d4f21945279e372acad72910271cdad8947233212426e19e9","main.dart_module37.wasm":"7f81128ca38a4c16187735c7ef2d807f0d48f32c5eb132a489d179e16f365c1b","main.dart_module2.wasm":"0eec7d8b670c1731de750a99a0087f4f845f6f026ec6cb81d6695db5172e92cb","main.dart_module117.wasm":"af15e1c10a0b8ddd7972577eccbaef89ee483586dabe6f9ffa2333ff0e29eff6","main.dart_module7.wasm":"c2dc420f607167cbf9e475dfceb800c0c454785e2b4b314c6f8e8c2569c424c3","main.dart_module61.wasm":"35192cffe41aeecc9e8c31576b362c0513548809c3b409edb7dfb49b605b4ae9","main.dart_module74.wasm":"5d87de51762822d1ce95ad9406d1a32c4ee0d75029261ffb41ce1892e1ee5255","main.dart_module95.wasm":"0aceacab9580d013fa5e3720e44e6b3fd6b936878506344b78ae24acae844204","main.dart_module17.wasm":"5e36e3952ff09665f8653956cfd0a2103e6870ebfc02d724b71617df09a3d879","main.dart_module85.wasm":"ad8dee089929fa5f5327a7efd2e6ed2ea2b26f76488f9482e4b43b34d80f44af","main.dart_module26.wasm":"b58f57513b7c788df3984ee9b7f599cfc936489950bf366371a21136b31b27ec","main.dart_module40.wasm":"f973ecc290df80a6c79c9510db74bc3a472dd41fa61d2433fef9489d567d9761","main.dart_module116.wasm":"ba6f13f6ace9f7310b60c7425cb5315e7b2847eed9f1f6df8211d0723699358e","main.dart_module32.wasm":"da09cb6f85055d6552d628ba57e61325262ae90870afb326f07b1bc2c9829893","main.dart_module98.wasm":"8fe2281d3fbba6bf364b5ee7183a023d4d0bcccf80033ba52274873afdbea9b3","main.dart_module1.wasm":"b6f82e306db1544dce8f4f42c601bae51da6bc02587b33be19fa005263eecff9","main.dart_module109.wasm":"84f410ceebdb436958e68e8eba9dae3e3bc4f586e9c8f5d3556f58bf5ef00d78","main.dart_module62.wasm":"4a3e69131b184de47e56b5e371e26113635e834cc88d0fca0d9f9b4fa13060b9","main.dart_module27.wasm":"fe80e970badf62f0a330ee156446c1f644af51b6cf6e116b9dbb814e5016400c","main.dart_module115.wasm":"27a15d81b18a3dd53e19f6277ba500dbf0c7de9d006a4a1b02d4b0936ab53a4d","main.dart_module56.wasm":"d81f1544e28aa80db115eec0301d2d2ffc44f237e64973254d17ce2d39d9ba0c","main.dart_module87.wasm":"d82167fc4e90a7b387f46a79278456ab4fa4f82eb429d9fbdda31c8fe2426cd8","main.dart_module6.wasm":"2487a74ea1e287eeff0aa8e945f9d0e589b7c52d92fe89972045e83e126c8cd6","main.dart_module45.wasm":"c19f6b189700075f95c731c548fb0b36a80602d3815c613da683436ba97d47a2","main.dart_module100.wasm":"65c259828327d6445accabfe67ea6544c83655ec45bf09657cd7b83bdd2d5e44","main.dart_module113.wasm":"85d248031305bda4d2ed4bc4a90b6b18cbb476adc924a0b246328b59ab63936f","main.dart_module82.wasm":"e13c92764540d867778114a23ab1186e8c41f534f0a490ea651f8890c99a4842","main.dart_module25.wasm":"41cfaf3b5d7b9f49a1a17879de3adef560c74ac68c0bc540269c403f3f052ac1","main.dart_module81.wasm":"625511d85451ee0753e43e4b32aba0be20fdcabe83e8044486812992e5616e99","main.dart_module51.wasm":"51ae57be8409ef08050cf3ab9a7355aa03d0338bc12fd25a705c5b4483839c90","main.dart_module43.wasm":"479fcec769d6cf43f80f510d34e8a2f06009fa585bfe31eac5b0278c13d57b62","main.dart_module4.wasm":"9f5d67c53548e70b58045fc59aae9583e4cc0cd0ed6af1a9782f21ef18953f27","main.dart_module49.wasm":"1be1e1717ba9d62b08a067a0183c81178e1307f0303110f4c881df6c3b22c1c0","main.dart_module47.wasm":"327fcdf7508570c096a78622de81c171704e104cd18c4e798935381ff47c7391","main.dart.wasm":"847bd503869205874e66242190dd854485b6c5b0e04759dc716f4dff73c8e806","main.dart_module12.wasm":"28d4967a725bc4ce3c9e9b00b62d283690d9a1060363c09411ba90760594483c","main.dart_module106.wasm":"de653f7a57f226527ed84834cc586ecbdec02e80c37964b025dd60c8d8a1552f","main.dart_module22.wasm":"9e852b21126a0fcdaa475d7ccf2dfc59777050a91ccb0287428d8436c7c1733c","main.dart_module105.wasm":"02f8fb68d40f742fc7890be3e25e517774d22a03074d8cea214672073a18fbf5","main.dart_module3.wasm":"5d64eb7cf5a7c66b6f95f98ea8823c574f1b1c7c489eb83931c40161956418bf","main.dart_module121.wasm":"2fdc8d103fbc264e6b9aa59b2ddf4641b9e426f9a32a18a54208fa87b11aef94","main.dart_module94.wasm":"7397f212a29f1438e7258e4753541c45df6b30049e504a0de3d2e4077c183db5","main.dart_module8.wasm":"10055ce1d3245db21aae10a30f904424a5a99dbe9901b2289050c5f4ba750477","main.dart_module108.wasm":"692915551395d6c37d49f15c6fd26af123064f47ac0f5088de052076deaf638d","main.dart_module118.wasm":"f847336c7eb731c029079cf26de301a48ad897a89c41b4f83cca8a97479cd667","main.dart_module33.wasm":"b3ab0741be9b1da63c3ecff9651d91ac941670568b65e1352b878c9340ab9c5c","main.dart_module31.wasm":"5d08d1bfb3e4c91d0fb621c1ed4587e93d0185950077704eb8f99a47c679f0d7","main.dart_module130.wasm":"ab506f15032991034cef271c3ec7e591fd0afe9e507b91764c409dfb92be4ad6","main.dart_module58.wasm":"1dd2b0c343feb472553933aedaad5c5d12914f6a56b86fc02c3e7d76fc38528f","main.dart_module103.wasm":"aa011d2d0b28faf0ddc693cd8b081134ec0a0d25eadc8543d3cf3d9640ea5c7c","main.dart_module69.wasm":"e005bcf4a427e2f4bc89c8783ff67ca3786f5c8ad7e5fc3c1c1c4b79877c9c91","main.dart_module70.wasm":"a52c2f941abb43e7cbd2c2dc7d629900dd819f0af26ce1ec23db7e1c3793b773","main.dart_module11.wasm":"79f171eb4303ef00605f39a237c6ea33abcfcce95aa198915a0d8f57e20c7203","main.dart_module38.wasm":"31be5c5251e846e712f83e246c6f467b96cca8e556930a409d2cc16dea6f39f8","main.dart_module102.wasm":"3842ab557b5e8596e95b247985a4be44f60da765606414e0985842237daabed4","main.dart_module75.wasm":"355393a998eccf78a249ae6b51923d24021a3caa8da17e63e23753039596816a","main.dart_module120.wasm":"c2c9b4396c5ca0d6661d253b24f081d78dda76c5f61ab838f2bf499ed3c12fd6","main.dart_module110.wasm":"20747afc680b9517b959672fa77f001042224e61fec210728fb61710935176f4","main.dart_module65.wasm":"2e66ddff19a8ceb786897d083e0f7f37922dceb2832346e6bba66a880aa44da9","main.dart_module63.wasm":"fcdabf753164cde17cb52bd65969da3d7b85304d51e575c164c38afc61a68dbf","main.dart_module107.wasm":"feda1b96458d23025a0b60664266a5926a1d83bc0d289ecc9d4d3ed84ca0d12a","main.dart_module122.wasm":"e69ddbb742a924ca68baec86f95084a16097f800bc1b787e0c69950cdbf1b5fe","main.dart_module21.wasm":"40c6111b1cb1676be502bed395ee046fbf64b073e16ecf679a3f28c9309cc192","main.dart_module76.wasm":"3dd49604711fd369a9b725af388c0af37fcbe9a1b6bd466ac8583cc6dc8ab6aa","main.dart_module52.wasm":"daacd42f67790c8bf46a84d86fae8faa1e5f5fa85c0666d5d84ac63a566def8f","main.dart_module112.wasm":"99b646d0168b4d4bb2f2696f36f1b598dee7456ebf790d8b9fa6adfa32ea9857","main.dart_module99.wasm":"81d7938f5d4533a940a4ef94f820428ec8f1e4d25fa004f386d544516757e316","main.dart_module55.wasm":"71506dde8469b1c6e4c4e873bee9579e2615e104351a520bd2c31844e16ed6fe","main.dart_module18.wasm":"f01c6478baf0716e2122b71472d52932358cf64acb8fd0b9205bdaf0c5f0ef4f","main.dart_module41.wasm":"5055c545f5a09adbf9ad0e7677af0d36dcd0b6a1b0a66962c1390757002eca76","main.dart_module80.wasm":"53c054b347b9e0d94ac39fd15a284a807c4de39795b6920305725939f4b40c82","main.dart_module10.wasm":"3c9d4ae6a72cd64b07ab656d43fe405edba1ce1b4fe9950bf17a5ec59e14a6ba","main.dart_module84.wasm":"4712550bc0c206f5f6b12e63ff32bb431d979be71169a0d407fbf2443450ca27","main.dart_module53.wasm":"8e9a41003d8606702fc54d4274bfde1c1cfc60a234a81d424dcfbc7670b69a96","main.dart_module9.wasm":"0e050ab1124f1e072fc22d8f1bddb0befd5c4eb6c9e244f876a7ca2d48466463","main.dart_module50.wasm":"da647c3326e7efcdc1632a942aec2c4a84794d7db83619e23638ba37ff824c8f","main.dart_module64.wasm":"8e84b3ea02c4de523e7c80bb1e440b2729a1e680d25fe6c28d676ee98d8f7408","main.dart_module57.wasm":"b977aa4dd71a1a2c947007bb0acf464d343e5a3f0b43444e6b4c501c17ca0ab6","main.dart_module93.wasm":"cdb282a86d2928d2f612f26187642127430f295407d0851f2bd646ef35bed3ab","main.dart_module72.wasm":"b9bc4edbe61d16bf2a43388a247e79dcdcac3d92c879126ba9fb6703e8193b7c","main.dart_module66.wasm":"54c1b05b9d1552df128dfb21aa003c16694b2f79634b6024117bb503ffde04e0","main.dart_module60.wasm":"c7d30a100dc8c2a0966eb75adf873e5206a50e4c45a3262040f571e98ed93829","main.dart_module28.wasm":"cbc7f214d6a54d1923062f84d8d4e41f2097a9da6f9b41baca4f8e6d60a71c6c","main.dart_module73.wasm":"ee495154b78fad40c0fa4913ae1f26afbda83f3e68ea27f3a2d4036ee2d4062d","main.dart_module129.wasm":"edd526458f4a985df3897bfa196b00de6d2c58c5ed5e44132bd635ef2ff12a27","main.dart_module101.wasm":"49d811236492b4df63015c0c72be821699a1f67fc67250b30b48c93a90373a9e","main.dart_module30.wasm":"ba10e262fdbcc81b42129b043ebfcaafaf7e76d1bbcd37bb9927a175eb44398d","main.dart_module29.wasm":"6d9cca8094e4823863e5d7bfa897bdd849ce9e201d4ca216fe8f7cc542ddb2e5","main.dart_module83.wasm":"2617a81360a3489345667a0d52dc3071e5328b86ba49634cc19623f0c1dc3d3c","main.dart_module5.wasm":"60bb1407497e48b54b1961384cecf3c1c03ddf4bea4964d7c26fd5cb79d39bf0","main.dart_module96.wasm":"52971f3e4b896099999fdeb927a7b57b3d3441a5b6dfc4e7262c2aa53ad62362","main.dart_module88.wasm":"592aeb90075438a89d159ab3d64f34b392f73adeb52e1611587af780f214497e","main.dart_module23.wasm":"81cfe2f05d6a001379c5cd50bd719cc4156a4c34a41dacbe139dc37df2b04949","main.dart_module125.wasm":"090ecbfea0045dc8adf9b22ecd64d50619e78e503d6614a43cfcd4951fabb2bf","main.dart_module71.wasm":"39a49900b3d184adcdb81f00038560d81e5c16774ff67d49aefdcd913fb3e611","main.dart_module79.wasm":"07e45ace92a10f05091898e6c08552495ee8a4e8aa7d7a33f9c1b0aee35490a1","main.dart_module127.wasm":"83f122c8a574ea6192b98692276791f3d0e5bee57ea8070b43663e03d3dbabca","main.dart_module44.wasm":"6f204d4480aee71e17a955e7edb4c9388c5d01c48f13a3f837f29dec897a87b9","main.dart_module131.wasm":"ac18f8746c62b8c3ca1e043be38ed120f59812b498e09b54bcbe64a30a72e934","main.dart_module20.wasm":"c6eee8c863af86cf4b2d95fd3db12dc695cf1f0a4bb6ed98db8521a1c2185d24","main.dart_module13.wasm":"67f16da903e1bcb5e9fc3d8b1d3ed443898c2e62e70ced7c86d3339475211a30","main.dart_module92.wasm":"d73cdd1b59b8e40679cb78540abb02973e184136510e619907a354a91a344166","main.dart_module36.wasm":"b38b1f8ab4a3d6f0e9f8f12f1aba1d91059e4b7a25c007cc1bd2ba8015f47566","main.dart_module34.wasm":"d47fbbb80491abbb321da80496dd99769ee745063851c0855a3f004b6bea43b4","main.dart_module24.wasm":"7778fc806aead85afc32176ff7194fb49852d31f93ee0d44b48cd55ed578d75d","main.dart_module97.wasm":"006b264077eea6f9ab402eea21456df01130ca9f44c9b69ecd2adf358a2ccd0e","main.dart_module114.wasm":"26733d500336b61b616a0f5f9ef859b9a6d6ae4803567d7e5ba4fc395d44a656","main.dart_module48.wasm":"8aa012489d87003ccb9087702a05295183c5d5f6b72f4c6ef82493600cd4c3b6","main.dart_module15.wasm":"b26e5b8f0487ee6c0b70ffec599a2b428bb1fb974dff35abe89b45cc0a3e9682","main.dart_module16.wasm":"1a6be1e31c296a3b623f9a62da4c4ed0a3517f4736b2ce64899cf8c43198418a","main.dart_module67.wasm":"cb5dec6c73b6e14f9328aaa10959e896d2d5f7782cf7f59c9738f5c2d496e471","main.dart_module19.wasm":"78681702397790c35b99e69cf441115f95f8ad771d406cf7e034d264b0e5b8a7"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
_flutter.supportsDart2Wasm = (WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,5,1,95,1,120,0]))&&WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,5,1,96,0,1,123,3,2,1,0,10,10,1,8,0,65,0,253,15,253,98,11]))&&!WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96,0,0,2,23,1,14,119,97,115,109,58,106,115,45,115,116,114,105,110,103,4,99,97,115,116,0,0]),{"builtins":["js-string"]})&&WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96,0,0,3,2,1,0,10,13,1,11,0,2,64,31,64,1,2,0,11,11,11])));


// Everything the app needs comes with it. Without this line Flutter would load
// missing characters from Google and so tell Google what is being read.
const config = { fontFallbackBaseUrl: "fallback-fonts/" };
// Compare the compiled JS/Wasm with the HTML actually in this window. A
// network version.json can be newer than both while offline tabs are open.
window.addEventListener('flutter-first-frame', () => {
  const dataset = document.documentElement.dataset;
  let offered = false;
  function checkBuild() {
    if (!offered && mixedReaderBuild(dataset)) {
      offered = true;
      readerNotice(document.baseURI, true);
    }
  }
  checkBuild();
  const workers = navigator.serviceWorker;
  if (!workers) return;
  function inspectController() {
    workers.controller?.postMessage('crispfolio-build');
  }
  workers.addEventListener('message', event => {
    if (!event.source || event.source !== workers.controller || event.data?.type !== 'crispfolio-build') return;
    dataset.readerController = event.data.build;
    checkBuild();
  });
  // An explicit reset in another tab can replace the controller while this
  // window is editing. Offer a reset here too, without navigating it.
  workers.addEventListener('controllerchange', inspectController);
  inspectController();
}, {once: true});
_flutter.loader.load({
  config,
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine(config);
    await appRunner.runApp();
    // Register the offline-first PWA service worker scoped to the deployment
    // path (including GitHub Pages subpaths like /CrispFolio/) after startup so
    // precaching never competes with cold first-frame rendering.
    if ("serviceWorker" in navigator) {
      registerReader().then(watchReaderUpdates).catch(() => {});
    }
  },
});

async function registerReader() {
  const workers = navigator.serviceWorker;
  const scope = new URL('./', document.baseURI).href;
  const registration = await workers.getRegistration(scope);
  // Registering the bare URL again would supersede a manual reload while
  // it is waiting for other windows, or reinstall immediately afterwards.
  if (registration?.scope === scope &&
      [registration.active, registration.installing, registration.waiting].some(worker =>
        worker?.scriptURL === scope + 'sw.js?reload=1' ||
        worker?.scriptURL?.startsWith(scope + 'sw.js?reset=') ||
        worker?.scriptURL === scope + 'sw.js?reload=0')) return registration;
  return workers.register('./sw.js', {scope: './', updateViaCache: 'none'});
}

// A normal reload still belongs to the old worker while reader windows are
// open. Offer a deliberate handoff instead of reloading an editor mid-session.
function watchReaderUpdates(registration) {
  let announced;
  function showUpdate() {
    const waiting = registration.waiting;
    if (!waiting || !registration.active || announced === waiting) return;
    announced = waiting;
    if (mixedReaderBuild(document.documentElement?.dataset)) return;
    const notice = readerNotice(registration.scope, false);
    waiting.addEventListener('statechange', () => notice.remove(), {once: true});
  }
  function observe() {
    registration.installing?.addEventListener('statechange', showUpdate);
    showUpdate();
  }
  registration.addEventListener('updatefound', observe);
  observe();
  let checked = Date.now();
  function check() {
    if (!navigator.onLine || registration.installing || registration.waiting) return;
    checked = Date.now();
    registration.update().catch(() => {});
  }
  if (navigator.serviceWorker.controller) check();
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden && Date.now() - checked > 3600000) check();
  });
}

function mixedReaderBuild(dataset) {
  const shell = dataset?.readerShell;
  if (!shell || shell.startsWith('__')) return false;
  return shell !== dataset.readerApp || (!!dataset.readerController && shell !== dataset.readerController);
}

function readerNotice(scope, mixed) {
  const language = navigator.language.split('-')[0];
  const [label, dismiss, reset] = {
    de: ['Neue Version öffnen', 'Schließen', 'Zurücksetzen'],
    fr: ['Ouvrir la nouvelle version', 'Fermer', 'Réinitialiser'],
  }[language] || ['Open updated reader', 'Dismiss', 'Hard reset'];
  const notice = document.createElement('aside');
  notice.setAttribute('role', 'status');
  notice.style.cssText = 'position:fixed;bottom:1rem;right:1rem;z-index:2147483647;' +
    'display:flex;align-items:center;gap:1em;padding:.6em 1em;border-radius:.5em;' +
    'background:#26506e;color:white;font:16px system-ui;box-shadow:0 2px 6px #0004';
  const link = document.createElement('a');
  link.target = mixed ? '_self' : '_blank';
  link.rel = 'noopener';
  link.style.color = 'inherit';
  link.textContent = mixed ? reset : label;
  const updateLink = () => {
    const url = new URL('readings/update/index.html', scope);
    url.searchParams.set(mixed ? 'reset' : 't', Date.now());
    url.hash = location.hash;
    link.href = url.href;
  };
  updateLink();
  link.onclick = updateLink;
  const close = document.createElement('button');
  close.textContent = dismiss;
  close.onclick = () => notice.remove();
  notice.append(link, close);
  document.body.append(notice);
  return notice;
}
