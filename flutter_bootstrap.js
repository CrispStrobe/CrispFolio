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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","main.dart_module91.wasm":"f8e907a8c32c1ee178bd84a8c65cd2eb81033c9f49c82735722f863121fc3215","main.dart_module124.wasm":"6e1963fba7201a8e331df0d1bbfb7714d2c1e8393f835742c673875b834f171a","main.dart_module14.wasm":"081ba69057f7a1b01829a86bea01c469042efb44444ab515c83348ed1e092b07","main.dart_module35.wasm":"758dab56d23682a1706fdfde7c0f1b89fcf3b3f94b0e98513270282373f492d4","main.dart_module128.wasm":"9dc289eddcea6aaad7b9b2402e27af0aae86be98ac6294c80e00e90ea748c48b","main.dart_module86.wasm":"24f776372c9ac964114c8e375d900a70ad3f9152142f2ed564e1d567773aadde","main.dart_module90.wasm":"b34763a35bd08104ff859b500ea173c2e066bb549115a91a61b513867914733d","main.dart_module89.wasm":"c36d4bac0f56b6adc9e31314b0b335509879aaebdd816ba7f983d021f944df60","main.dart_module111.wasm":"fb4628e5d9ff916ba64324488aed39178f59a0b054b900e3ad8b0f77fee7e3fe","main.dart_module46.wasm":"41c10c7e5af9d1233dacdce44b506b7e503fb72389831068023efbff84398fab","main.dart_module42.wasm":"9304ebe93c0b4e29dea4ba728d177cf0db34d5b7061b66382f087f92bed23f25","main.dart_module54.wasm":"8c219f976b0bd19c9e14f18806cd81db8c4f0e38435f9667f770bae8e5e824f6","main.dart_module77.wasm":"409b0e02103b85128e94fc736a11a95df417b6feadbb09baefeb315667ff670d","main.dart_module78.wasm":"9a69bd7f9411cebb6853a40c487c31aeadb3987d54b71e3b1dd78b778aa646c9","main.dart_module126.wasm":"e1042feab8d71903734879fe9a8fb438e27c6b31a322598b9abf02db5971c02c","main.dart_module68.wasm":"ea3099c4b826b5f782fe3a054d66b921db561494e2fe4ffb1d8f737aa6259d66","main.dart_module39.wasm":"79483f40394133677aeded6b4d40c02fbe37136996606e942cfb642b465fdffd","main.dart_module59.wasm":"0ce333240f1fb89515f9582030fc64e7aac1f7716e82551acfaeb0d41163ee9e","main.dart_module104.wasm":"f369de199b750c66a0ca7a9c19885559004447941998f92f1f87282e91358281","main.dart_module123.wasm":"81b970c02fbc47dfd4698598c0c34e16170324f8b1634248d87c6d98272d950f","main.dart_module119.wasm":"a21e28c69c5d80c4ec962e836a5630f509e3562ff07f7f3e6dbe719bd949d752","main.dart_module37.wasm":"dcf20931b84b8cb6854ed9e2d4e281160ce4da0291373dde5a3998d03e4a3cb9","main.dart_module2.wasm":"0c55e747f8da79313c7d3b6890d8279860db4a522f107631c6460c9d6e896bda","main.dart_module117.wasm":"b5175ea88165dcb2091961e2dd8db2a22a8ddc3ac6cf77d4d3d6a79f1b743dc4","main.dart_module7.wasm":"1a298f77abc296ad33917716b01bc18adb92de47855f9abbac4d7c93940252b9","main.dart_module61.wasm":"737cfea753e3d5a3c6c6d808f148f59522466d7c671cc058b4412aed3459be4a","main.dart_module74.wasm":"b9cec96f940f8f8467723c2d0926bab7ee9abbdfb0e5e4ba3139c90ee76ee756","main.dart_module95.wasm":"1bef53f0daa28f1580326f6a7fc909a1136b93629466f513f10c710c92db7c34","main.dart_module17.wasm":"cbf6160010f8d46bbf76d488550480756c0695bf196b13d85d75bd85ec6c0395","main.dart_module85.wasm":"8456b1b10cbab920f68772b395309183fe9b4c93f4c5523cc3de6b3e0af9850a","main.dart_module26.wasm":"14d8d4beadfaf7237c542a70c884da6a2dbbf6646290b6b8592c620865c55f71","main.dart_module40.wasm":"309817f0adf8c88bf984402c37827d3a3cdbdcb2e6c4dbb851b0a7560a7d7515","main.dart_module116.wasm":"aac49a979434b4423bfe2dedd2a3c86034f1885d21113a48f301b1798b24b393","main.dart_module32.wasm":"f0627b055549ee02b87c3f63aafc87b19de122aea17249bc64a954c7a07bb015","main.dart_module98.wasm":"92f072e49d4134300fc61a1ce7a6bc51faaf943e159eac63f902a7410a38d687","main.dart_module1.wasm":"05f4357e66ddd484ed8ca45ee8222f5b3d108cba5f1082b615043970c0111d9f","main.dart_module109.wasm":"75ac8cf0bd3c4e88b571418e5c9deac8c012b4512e3b8a1a32d08ffc84f91208","main.dart_module62.wasm":"fa4f7444960746a4fbd8c23e052d4e89416522c4d84d989cf2b42b68d97ecd39","main.dart_module27.wasm":"3d8ad2af363317fe8a126d916e4c6dda1558e76b6d19acf4d140a39646a3c9f9","main.dart_module115.wasm":"65397a0b8fb3b31ff3cd5f50b6184ef0cbda65c927fddc23e8868fdc93f4106e","main.dart_module56.wasm":"5731effcd4d85d511833f5a9d95e0b8f18c894dca046f201840ea77f882117bf","main.dart_module87.wasm":"d818d6bee94c0bc6fadb7c367799017bd76c1ab691d2271c9de69d42c0409279","main.dart_module6.wasm":"48e274e602a268a379c63c5c473ad9f42c328a773d425b7de067e082f3ad92ed","main.dart_module45.wasm":"dd84228fa21ca887102130d5b72ccd983447c42c509117041ad84f7c7dd768f0","main.dart_module100.wasm":"080bf031748f4f5bbc8917a3649b5c59ec725be9162e79ce6d38993f44e936ba","main.dart_module113.wasm":"e4b02a8895a5b480e39c7278d822e240def950341e8d7588ea7012aec3070d2b","main.dart_module82.wasm":"133d7847620b8f18643f8391d4d57ba013202c2ce0f456e73707c1a5f1d2873e","main.dart_module25.wasm":"c4c68182a3893459aedd79530d541703474d208dbc5e07788bcde67f434f8d76","main.dart_module81.wasm":"8495f2ee44490700d1190ea8484203feae4300f9515ff088fcffce01cd2390be","main.dart_module51.wasm":"c821d11415f699316f87181975fdef5e801def1e0ff4129e98e8b8ac1260b4c3","main.dart_module43.wasm":"1e979a30408ca0a007c526edbe7731bb42e7dffaabb4a4b3010efdbf89c43e06","main.dart_module4.wasm":"9bcbc82246bedfb25bc7cfadcfe794cfd269fbe869c0db71b101747893c3e03c","main.dart_module49.wasm":"46fc64c91efb4d22b843d2f71ee76b877fd313e47d9376e2bf0f80549152947b","main.dart_module47.wasm":"c17f804595b46446b53a78ac4bfb339663f1059fe0154703f90f38a28340e79e","main.dart.wasm":"1517e450ed5ae24eefbb2a61e837e279e4e3b9b19a6738a9887b180d45d981b1","main.dart_module12.wasm":"8ca6c8443c6839cd899b5bbfcb98052eb78a881ed1fc35cd69aec5464c7bc80e","main.dart_module106.wasm":"5d31af47752e67a050f09d4fc1b27e5f19c1a5a625b2a60092905c1a67caff1d","main.dart_module22.wasm":"2df4508aa7bec38828b354f02a24267b9ca51547b20e0b9bbf66d96441009a64","main.dart_module105.wasm":"e4a7d9fc647f3b165a347694a1177af615080d697d8c1fdfc3d4624993416b9e","main.dart_module3.wasm":"54e1165e24dc3100e2fff1118e0059475d2510e2ffd02c93a2115b7835df2a16","main.dart_module121.wasm":"d7a7b27b9a537d25783727b831282fda9b14023b410f849a8c547d3d32b1aab0","main.dart_module94.wasm":"fe6a119b65bf15fed6b74f15531ae80e13d4783aaa46d783aa774ed21fe28202","main.dart_module8.wasm":"bd2fe784fea7db56fd5e7d0278db72987eab404c269c90f8c11021f233cf8310","main.dart_module108.wasm":"e2cfa04002582f6bfda135c94323860223872902d16d72909645486f5f482adb","main.dart_module118.wasm":"4dde8bc75c4c5f4a98aa1349bbb382bdc112e80f3292593f4d4a10ad3461437f","main.dart_module33.wasm":"c79ec36ead4f131ba9e3714c13bca27f317251e713710a11b5ae1d19bf2e2604","main.dart_module31.wasm":"0454d386ae9a0bbeb44d2bebb7a7685f42bbfd6d46a11518e458c4229b5c75b7","main.dart_module130.wasm":"9f47fecc54075fb801ded0e8f345ea10d8a37f5765cf5f0572c869a7995b477d","main.dart_module58.wasm":"44cd6f8d97f5f14b9646dd84073f31881b390c591f6c18880ff378cd25f02531","main.dart_module103.wasm":"3c397d80e60e2539e5e8c59fcf1eb52267559d4de7b05206597795593a285a0e","main.dart_module69.wasm":"6f20a4ecc7c646109ca1c73968475581cdaa20ed91ba09beffac40f27359d813","main.dart_module70.wasm":"6a6e6e43a8228e44e5b4a22d29bad9f244bfdb00dd799076b27d7d1706acf4a8","main.dart_module11.wasm":"c9963fda149ab725d7395b3aa07eeec583d06381b5bebe4baee753f5d5827e94","main.dart_module38.wasm":"5827ed1e8726be6283d67eb9bade491710101aa4858a34b853036c797c2e3149","main.dart_module102.wasm":"c5516fbd463a12cbb239a640eb4f9c930927398be651ece2f6819206b453a77c","main.dart_module75.wasm":"23f2808c22074846018220a0cf9a26d1c6faf5568bc59dd562fbb51821e8fb02","main.dart_module120.wasm":"6e2b9de5fa4a51190dec26d3f53d44b798cadb3e86c5f8e9b5f59923f76f3487","main.dart_module110.wasm":"83cba3d661e9178c421ef16016ff09b67dc637429af668143fa160356ad7cfb6","main.dart_module65.wasm":"21bdc69a1e2a94cb07f069c396b3d143bff259d33bda32c6d6c620e4a736ad35","main.dart_module63.wasm":"bfa4951117b6e957964da724279536c48fd9b223824ea94e024b25d086e31738","main.dart_module107.wasm":"f8472108942ee34865f63ce34c04a7ee073a55294adf6442022fe49aaa59e96e","main.dart_module122.wasm":"f78ba58c7ec949fc34cff5a7fad5fd75db344c2612773ae30dab8b0c1c1b4731","main.dart_module21.wasm":"62e7ab6e462b27220de5f29f023372d141ad31714d7fcdd8e9ab17a87530c1c4","main.dart_module76.wasm":"ac491fe602035783d9dcd993a8c7ce878ce788860f82ead71ea90904c797a60f","main.dart_module52.wasm":"e9204f9bd2b5d1b9b9a49b69581b50c49c64f48ed512ea384e016aa78cba89e3","main.dart_module112.wasm":"f2241ca7118eb54ec945b395027a6933ae7faf2f23d30b2494e6fca14550f692","main.dart_module99.wasm":"dfe4e485f8f127d7dc98ab07f1605c5da0a746742d585163b57a83f6118b8dfa","main.dart_module55.wasm":"9303e7daf47f4b14372cbbaea7973e139d19a56c529201a5088b019ad5237cdf","main.dart_module18.wasm":"cb8c3cf802acdbc1d1e3ca3854f75b188fdb90535a50723165619a5a8af28d01","main.dart_module41.wasm":"15d8bc6a81943681b08aa22c1409ef108325122d4f2653f578d3d37bfe184a93","main.dart_module80.wasm":"c179fe883a05345021c391b0f521c8df68c14f171cdaa00bb9da091e31bf070d","main.dart_module10.wasm":"2ae882967247c4ccd1bc66b57eb051c1c925eb981a7f7caf5fbf40ba4d28de9b","main.dart_module84.wasm":"6538cb636b6542499fbf79dc06d8f0e4886dbe4ca847311631c8ee23093087fc","main.dart_module53.wasm":"48ec18c09d32fd6631084a75edbfc058dfde6226f48e9b4b7d6ff592ce205de3","main.dart_module9.wasm":"74bfb8807080efe49cee3f0b8387467ebc6651880434bc882d8d2c20a6f0d2bd","main.dart_module50.wasm":"a511fad9ea42f5ec7c1f28714b8b26639dd2b304a8c7964dd31eb9e15837cf72","main.dart_module64.wasm":"4053184fecd1ab18186e164e722f65fb6ca6967d5bd787eecaf25465e9e47084","main.dart_module57.wasm":"4d99a51539b5395f0743ae70e09a9ed22309f528ba734233bb87458f8f16d970","main.dart_module93.wasm":"c6a9e2c0502bbaeaca3891ec55737beff5f1a1c31a4e30b6cbb50b1f94deab90","main.dart_module72.wasm":"66371ffc5f8886db45140efa06abb8967a7a0e0bb56fd88db207dcb45379d865","main.dart_module66.wasm":"8472e9fb6cd28450878b513b9d495c78627944e26dc1f7e1c7de2e127ce42e9f","main.dart_module60.wasm":"b15723fce228ad99935ce3e07660cefe6828596e3d72ce9d677d4d57496fa75d","main.dart_module28.wasm":"90f6518cac6f98d658b8a65259714614d42acd8456f281fee30781a772286b97","main.dart_module73.wasm":"4b272dc13f772c910ebcffcc0ca41ee772a0e7ccd15fdaaba45852db21246f94","main.dart_module129.wasm":"69bf96e4fac805d5d57dbaf4924ba17fb6f8ffbd9b1a4fb272c2fc840c4efd2d","main.dart_module101.wasm":"42816cf6d9da9a6127b0d8da85b33f3542ed06a9734af37209129320054f454a","main.dart_module30.wasm":"bf11ff5464c0ee21c9e6492dabb9b464aa22409939f48ab3c4929029a99fdb00","main.dart_module29.wasm":"716035a9e6cba19fa81c3dcbbd539aa73c9f80f7b459f73297a93445ae8bfafa","main.dart_module83.wasm":"68964f8f661eac4536b1992930b1425649bc526eb768cd8e91f04cc033e42048","main.dart_module5.wasm":"0898cb334284d4f2017a6b35056aeda579f57c0f3c343326483928a7ca7e9773","main.dart_module96.wasm":"4e2e954cb44bc258a77cf0477d860ae8ca529866e16ab146f74d2f065a056229","main.dart_module88.wasm":"e9340db61f140f37932e48211e5f2404d843d950df4ba0ab68cf5f55f2fe60af","main.dart_module23.wasm":"6947c4f1a9e2ce37f5db7600cea7d21ecf1ff936dd971f5c59fa133ba6bbffc0","main.dart_module125.wasm":"827ad1b33446b2f95be1f42fd088b55315e1affeabcfdd38239e07a4b0dc3ae5","main.dart_module71.wasm":"8c4398a325970e2bfb5e49ea7ba03a91c4d40fc6f2dd1af9f8e94294744ba242","main.dart_module79.wasm":"a558a4a9a51c0fedb48395f41204e0625fd6cc0cf031b7577b9a6ed5db788c9a","main.dart_module127.wasm":"8c9f67715b365142fc84bb1e3a99f95a2fee50a377514cc73183cc5e5136747c","main.dart_module44.wasm":"170044290fcbbb87eab8d79323019ca5cd14e1a2a571e2c6b6d6575716e7d8e9","main.dart_module131.wasm":"3c14ec790ee11e56d6e8caf8cb7038706acb71829e42ffe7ecd97415e2d6c9c4","main.dart_module20.wasm":"54ddbaad174832239207cf50cd634f8ce9fbe747fd688a778adfd3535ec966ed","main.dart_module13.wasm":"f5f397b4d226e0c39e547bbedfcd15428651b6da4eb4a5bf0886d2d5b4df7ba9","main.dart_module92.wasm":"94228f922183341a5de919a7302c4877d3a586446fe2df39945ea1fcf4282f77","main.dart_module36.wasm":"de7159ab94513608594c83e51cf351f09e2851612f1cd4077da0843c6c432884","main.dart_module34.wasm":"9b829955d04d1c5f6fc5123323677b413d8efdc30e49228e450bb28cda32a166","main.dart_module24.wasm":"c97279890d442a256c14240887c99543a77de97f3781184fe2a56e01dd251443","main.dart_module97.wasm":"f45ce5cf499621623c74f589c9fe136d9485c5569c1bcab7d9d7c40bae0b3a07","main.dart_module114.wasm":"4acbea0960becc1e46d5e3f95af99d9dd60fad772b6e16181cf6375ca4f00080","main.dart_module48.wasm":"04a12373baae8dc668c3d76826e0e8205e0d46470d2ad36d49aa41b84d6e7d7c","main.dart_module15.wasm":"93e90fbca8616cfcc3e7ebc642a1561f8877c5efb8d28ef1fe5210f73d306766","main.dart_module16.wasm":"0857393e02fdb738a77b59fe544a79fe23c193e98b633e382ff534e82cc21da3","main.dart_module67.wasm":"19216de41370016d3f50e8b0907c06243c87cde36dc9eac507ed5f1a9e007258","main.dart_module19.wasm":"26337e3bcea6fbbc90d7bd7255e8569687989603e93d02c4cee304741ed94ecd"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
