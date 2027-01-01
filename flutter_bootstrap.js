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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","main.dart_module91.wasm":"b6eaea812e6758125388cbb6d9e3f7824fd549565d087249a9a2aec5fef3367d","main.dart_module124.wasm":"03823cd7a28ee1b2108d906dd8a6a468f9031b8f2dcee63ec049b4c819d2a3cc","main.dart_module14.wasm":"b017ed62b4d54c9930d4f5501f54bfc8557822be655a82ac776da9ae563a660c","main.dart_module35.wasm":"9e1543e08dbf6252c193b8a8ae367951afb3c60efecf8cb4f47c903dfc2a73f2","main.dart_module128.wasm":"c73bc6b8ac5d11579575bc9434416335d449d535ba7731d9a3a361d8ff75e5e7","main.dart_module86.wasm":"ff4fd273120b2085f4d24eb5c7b9453106fa2e4b691d2423512125d29e909429","main.dart_module90.wasm":"0a12387dbad023f4d762965529b1766000fbd531ca612f578d1752681c7a0b06","main.dart_module89.wasm":"26a08d3c7a8493e5c8fdabdaaa158ebe48ae0551ca997b6df9e9f9e18f0fd0e2","main.dart_module111.wasm":"280b263dd2e066710d8daae7b58e2fd4e8573c5bdb9f294974387be3e99818a2","main.dart_module46.wasm":"27d78e437b55cd29ddb83256e4551377350e01af53268374558058de547f42c2","main.dart_module42.wasm":"fc4983fc199d88c423f8557ee5ff89ab9581eb1c2baf0f45724f5ff9b188eaa0","main.dart_module54.wasm":"a84dada0cf828629fb42d52a8a13ff1e2afdfe092fd518099066a23bc839dc7c","main.dart_module77.wasm":"1ac07332d8218ae7d4b3b02bc8c6fcbd251e2844379fc7c5ad1ed45cc62cdeb0","main.dart_module78.wasm":"33069578e131922a52c712a869bd17ed29aa5053263ae83eaa436b6f466c236b","main.dart_module126.wasm":"f2ad5c50a7136df7cf4b8f7127f17614c5cb1fc68f653cb5c4d403a5860b0624","main.dart_module68.wasm":"0ecb33c8f25e8a218cdb9acc75e0b767b744de6dea57d9e7d285597b892746ba","main.dart_module39.wasm":"f8081eb42b81cf10f1653d2fc2bfecb03e2a067cbb7e0bd526cbe6a2b5855938","main.dart_module59.wasm":"6c5d61eb4b54a6c49516fc96e949be4beebc3395857d36819a357b02fe9d6e50","main.dart_module104.wasm":"24a899b8fb7e1388bfb16dffd4d1f8133a048cacdc761e71910d908dbcf79ca7","main.dart_module123.wasm":"3b49327f38c24076bee942f32b05ba0fdf7f74b543a37d3f20f7f7808e5d9331","main.dart_module119.wasm":"e09c7897dcf79af208f81f559b5239f3edb30f684c87981994108dbdd38f56db","main.dart_module37.wasm":"42faaac43a70467900ab070d7b953b1f15b6aee3553731f3fe0fa29df4cb3de3","main.dart_module2.wasm":"3cac1a22aaba965fd983b552fb0d01e7e79a925eb69551a8f22042eed938ac92","main.dart_module117.wasm":"6d898707d5eba584e39c0ca437b9839abd84caaefca34072618b114159231e45","main.dart_module7.wasm":"9aa2d776ea0f6a67fe562c7aaa465d223ec62395c8f17177208b2d92d60009b4","main.dart_module61.wasm":"c5214af1495f1feb8c54ee27146d0ac2498be0c52b51c22218c8192816328ab3","main.dart_module74.wasm":"2f9cb2abaef62f85cbdac0ee8d7bc3b97bc9db697df1de4c9dcb1eb5968b26dc","main.dart_module95.wasm":"761a2483a553b2a7958f29209533c6073bc9e5dfdaa7ea3e2177a97f2b154cea","main.dart_module17.wasm":"4a6ad148843645d215754f9faa4e48e39efc2c88209ec6fbc0e98ea2a8bad434","main.dart_module85.wasm":"adb8d14264ca46d74bcdf2460b101e0e627c50dc381a41efaa72e73552ff0862","main.dart_module26.wasm":"ac5284865b9a006ff5565a7b9083f6d02c6079339951fd3a16b05dca7e847ba5","main.dart_module40.wasm":"51e09c23077c580813faebef07a9ab1129f3cd5a6c4c111d01d55db486a9a992","main.dart_module116.wasm":"eee787f4e286fe34f3960b4439d99bb0c3fc2a1b0eb35cc3eb63f32f86ba670e","main.dart_module32.wasm":"fea77ba88db9ab580eb4cf945d80af1e47129b8bfdd8b76c8fd73b15f4372a6e","main.dart_module98.wasm":"5bb50fda40fb90a811b9ffd7083e324f56dfb636d48c8e0b3453a2a7b28aed41","main.dart_module1.wasm":"fdd134e3f5cedcd21c37dfbdd771eff97faaab5401bdeae0832b4040ee9c59a6","main.dart_module109.wasm":"0b1cfb31b4a092c788562c64f654598f245b3bd7f8eb60c410defb75df04ba8f","main.dart_module62.wasm":"25af25599cb9099c16e7855e4855bfa83418ea6d2b36c6a08841db25347320cc","main.dart_module27.wasm":"cbb48e7cbc38e916022e0cd1f6f90d3413861f3a5301dc9958b51b99c61bc4d6","main.dart_module115.wasm":"a1d3ce2fd0faadfd5fc8e3057c7ae3ab4fc66e9b2635c318e0aa02e2cfbb1d17","main.dart_module56.wasm":"fc7f7037507ca0e86a8d0c05c303bfc1587d085ce863792ffdb49ffbbdbe6d0c","main.dart_module87.wasm":"042d3a4a21a2cd4dc927c258c90895be8e5e04645505b8230a01f61877299f86","main.dart_module6.wasm":"215d013820eabbf09635bfec25e19bbf399837fac23a92df4398f69a083834cc","main.dart_module45.wasm":"1c55b7ee9ad039ec0eff0b1e2ad3a6859a338a95ea995b7a1aa2e58c87b427d3","main.dart_module100.wasm":"0912bbbae2178ee14741f110b24549723b56a25b32bef29f9204f1278105a840","main.dart_module113.wasm":"b301bc5ea58604f786c9b4037f15b10355deaf75f234865a3e6f442466cb656d","main.dart_module82.wasm":"a1c29b76279fa5143819c7a56adf0a98a82351739d3da53f60b0671e2ad13017","main.dart_module25.wasm":"f819295c20132a91e84979b58fd2549e210e355d6d138266e5b5983bfe90ff36","main.dart_module81.wasm":"b9cd4d1a47afb0da4d5a698ec23fb6d344d20610c0624da6631723fd94f553ae","main.dart_module51.wasm":"063e72150ddaa10e316737d486b90c1211e3756d1247c77b5cb8aa533a2e1bcf","main.dart_module43.wasm":"8e45ebcfa8b2ed0b54e99ea08b31f7aba0093c2bc9d5d6c4e8b03e983ad4ad12","main.dart_module4.wasm":"3b85ab3314f70688330e2a9e0809d763c61c2512d8b5f65d95723f486086b164","main.dart_module49.wasm":"413a09dc46d2aba39ca6bb3c824f8b0d03ef05d72ffac463ae61045c7d2e871c","main.dart_module47.wasm":"25908b4e4fafded5d0e9e974135bee60b80d7feb6eb03691eba47175ac9e0af5","main.dart.wasm":"d8e6071912e36364de75a6524f010a8e9b7e654eb47e34fdc1d838c68e097a43","main.dart_module12.wasm":"e35784bc077d17c221e3594d8d0d9e650b0b568f3dd0453a8ea7fae46b4e9e58","main.dart_module106.wasm":"10edeee2ae5bd0a478b61e47fc78313e626ae328db647649b78c9a97375c9990","main.dart_module22.wasm":"1a677e61bc66f2401dcd8e4f972bf6acf70d3dcad254a01ceaca0efd34ca3cf3","main.dart_module105.wasm":"01c2d00eba10db0ac7d8e74257ee8c9a15a0edc64aa68a591b847459cd54b088","main.dart_module3.wasm":"3fe06fc1b9ae2958f6a9db0f2af228409ba1ca46a28bace3b0d4bea966212388","main.dart_module121.wasm":"d2129c8d015d5c1cb8270ade09d4aa396709e2941cd90315f8067951e99cf034","main.dart_module94.wasm":"4a73c42f06edc402969935de9ab6aa0e287f882da5e36749c5081a6f6ae9b397","main.dart_module8.wasm":"1918d08540907139c39553c160de4a1bc770ca5f94abf6d993f955b076f4e90e","main.dart_module108.wasm":"cb8e4e0af04670cb32521e71513c44d32d618fc61a62d8b35d99f0e3e8bcba0c","main.dart_module118.wasm":"6fe3ca0de19675ff8de13ba49ca1b635460b3b842fc353b234968f8735f5faf7","main.dart_module33.wasm":"5d163bbd967210f998528cfc3d2e8a79eb331c860a8bae9e07d02516122b9dda","main.dart_module31.wasm":"2219c9a617b3fa4f13d847b0b7f4813a67e92d1bb2718b757e1f41a6e8528f68","main.dart_module130.wasm":"d2a51bdf046a69e9a69cc9c891e72af54e71e32dd7007b4d9ee6472b08e89837","main.dart_module58.wasm":"de3a40c9355b79644133453f747e37ae403a08be468c28bb80cdc858e7ff6e8e","main.dart_module103.wasm":"2f3911f3e18bf236758e47c24f1697935c7a934858e094f5b4dca92197b03014","main.dart_module69.wasm":"dfaf733294458fe21a939c9fa2991d59b3e3be213458a7d782028c23dc3f5d4e","main.dart_module70.wasm":"57ee8842e23e98e06e98bc3d57d8a7afc7a8a7b5f1a24ff88aaac02ccbd8040a","main.dart_module11.wasm":"308d0854b491bc5569fb263d54d7ede177eac5f009322fc192b13fae498d19af","main.dart_module38.wasm":"5f1c96e50ce254ab3b1d996c44e0c44d67fe874fc3cfc22662a2516fa8409a7f","main.dart_module102.wasm":"dfbc13f5b8afc6e30d0a578e9b67d69a977088c7b8685d460cc9ef2be8d06b35","main.dart_module75.wasm":"6f66760a7b6733a984afd68216ece4f7e25b4687c7fe37f873fe515529c6d663","main.dart_module120.wasm":"15811219c1103430327729d1a75f52e05a3df56dbce15134aaf37edf3dde7f6d","main.dart_module110.wasm":"62a7f662026f47511015950df31cf500a7b2a51d6b589d5f4312ce8f85a541b1","main.dart_module65.wasm":"f1c13e0113b9a59014a177704d60ce6176844011a6970ce38bc2486e289eee98","main.dart_module63.wasm":"8490a516ec0e940c08d3777510d6dcb11b74eb1dbc5d66bf6848899f769c2cc2","main.dart_module107.wasm":"809745e3234cedb7af6d526c98b1045c5114fa314e0b3bfb111123b4916f47ba","main.dart_module122.wasm":"09a50a1c93840a25332f2bc28ecad182655fc5803321b369c6c28b2dca755a1e","main.dart_module21.wasm":"aaacdcf5eb3703a85b8e36e53ce7e65cee636097577ceef9ff9a6dea39132af3","main.dart_module76.wasm":"bb97319f5b87048b2e7f9978498902be4b9d6ec17e183302cf550fca0f011f36","main.dart_module52.wasm":"31da6b00e5bc5a9e20fd43c3c7ec63f0d10041dc96e3020542231c90ec1bc2eb","main.dart_module112.wasm":"66cfbbacf2855fb5b878469c43dca03b73edea3691219e6d9110c8f497772c73","main.dart_module99.wasm":"468523719715d22036b404dc1dc1ef1ba7484263b8fcfd6cbe0b524a39e01369","main.dart_module55.wasm":"faf378e01b63579b81f5f6affef5152b04baa1dd3e7a96592530c8a57f17fc72","main.dart_module18.wasm":"aaa942e44e530e8f2ee66eb1bb367ce8de3ec57f4316916d83bdd7abe544f506","main.dart_module41.wasm":"3feb6e8d9de3b5608597bcd97ed3283fe1362d9e2d1a0557dcfaf2c51f044ae4","main.dart_module80.wasm":"08f02cac2344a3613aa8e45cbd1ed290db30474cc8b1e522e398507a9581c883","main.dart_module10.wasm":"e8792507c4aa4aa7b2513108707610667eb3ae7f9221e53d4138992e9ad61e9c","main.dart_module84.wasm":"b3eaf78ea43f03d0187f3c2df28b1371b59d63744258a494851c47a4688f6c10","main.dart_module53.wasm":"35341c9d7d6fdfef31923358507b9438770d518b6331cd0b44b36b161fed3821","main.dart_module9.wasm":"5a1a43e25fb7f4a653eacf78a479e97b3e098b6ff414335b5834ab8f3796d1be","main.dart_module50.wasm":"b11c362038f5c4030145b2fdc8c9f9791a61db30923dae7eb590302f98470509","main.dart_module64.wasm":"ce7229e4aa6fe0f4cd76f708c379b4d2034292823e892ff74503c0b06ecee916","main.dart_module57.wasm":"4f056fa43daa2d3adf5cec5e6ec2b91fdce9f6ae48eb4142ba8e3bff8e6da855","main.dart_module93.wasm":"a8e491f6c609b8243e86ca051d5406d019d1d03ee1a4545d6da01f223443960f","main.dart_module72.wasm":"d26c815e27cf704417dbe2426cf3659ee7bf568fc7d5da46cfdb92d7bd6f0f83","main.dart_module66.wasm":"42ceaec9481d33ee4df8acf206a17abc2e57c14327f6c830ab2a0fa6306fdfab","main.dart_module60.wasm":"d79cf78fb1a3b13c00b6fb89c1603de57499199dd33c6dd7da2719a52a74dd41","main.dart_module28.wasm":"e632a3b31315cbd4e536eddd1434504973183c76d85af0fb9522c9e904371f2c","main.dart_module73.wasm":"0186dc96de513d5c00f176f34e64e7e28eaf7e78294a6367bb3fbf19a75fa5ba","main.dart_module129.wasm":"14659c12254f24cb52d25cb70afafab32516083c790185b4f95b7b83526cf12f","main.dart_module101.wasm":"df00e0e2058f76556e4ddf9f13b3e86849cf38935e1c101deb0d392d61e2588d","main.dart_module30.wasm":"543d500dbfef53d682c27ee34a1ecc6a6d49d71371150a4540b1b9553ec76a23","main.dart_module29.wasm":"b0d598f8c965514767acb994d5397c4e97561b97e38aba3c277db34f454f1b0b","main.dart_module83.wasm":"f463869362f8b4f15b416341d2a1a4539c2c6e388f8153dbacff22cca97e2f45","main.dart_module5.wasm":"6bb6664bc5635fcf83961c441dfb41723ed2cb0403342904160a3eaa5c8a3f0e","main.dart_module96.wasm":"bcebcda932d6f01193151441fe16ab45941ff321fd79d595b397661feb6c5ba2","main.dart_module88.wasm":"2c2dbe08eae4a2745d23fba5f8b5a57a88abfb3d75aa7000ff3573e4f38e8dae","main.dart_module23.wasm":"5543f4e3bf4390e2581af0cbc84ee2c5c03a6eee559f03c3aeefe4aeb0dc6a9b","main.dart_module125.wasm":"5be017e72c605560f8263e097ad31666e67ed307a650647c09988dd50c27221e","main.dart_module71.wasm":"9d67758b41a344ca999f5633dbc6d89cb532b138f2a523816cc9b782a1ce9afc","main.dart_module79.wasm":"bbc8837a042a58396696904173d548e459945298b60483fde0af5f914cd81d37","main.dart_module127.wasm":"7690146909fd1fb17850f38b5c903d014fcc1080308e803d88266ded5c50ede9","main.dart_module44.wasm":"e4514598f879413522c29f1198f3ffa5f255ff71933bd6e731f824753ba8a51d","main.dart_module131.wasm":"7cf84d53c84ca5105646408559ff2389491d74c5da82da70eced4ce4676fa563","main.dart_module20.wasm":"f5e6cf1d73c32a6662f8c1b2e516519ae17665da9cfffd7f970404ea6e1d5a37","main.dart_module13.wasm":"004abedb353fdd87ba10647e92532abb538095ed279af1d1d104e4322ec76e64","main.dart_module92.wasm":"2beb1171331d0dcd096521bcaaf4ce630ae838fef9b0c743d500da2c3c6b4ae2","main.dart_module36.wasm":"fad3eaa75505d7162ad09b552b2460bde0b0f2f53f29015de84dd0925366bc37","main.dart_module34.wasm":"7c90883c67a844d3c685e6e418ec25c726b77e934bf3dfce63bf2aa5334a0216","main.dart_module24.wasm":"36d06598ad4b4d840309504bdeff627b989872a951dfa6f047735ea0f5f77555","main.dart_module97.wasm":"bdd861536137f055e5ba7dab904c18abb0411fd5284d395307a8d4b0514a599d","main.dart_module114.wasm":"cc22f60b03bbf8a10b4c4a38d1144b4fb7e86952fae9cd5a900fd66ddf5eabb3","main.dart_module48.wasm":"a2f96b34f2a48f9ae7e99668563b46e7404e8989b2588079b39726b273b2e3ff","main.dart_module15.wasm":"f18425600cab79de530bac15ef26ce42e3726f9ab4393e9ac8433c6803341892","main.dart_module16.wasm":"731be01d3cf87edd0e2e0e19199ac48963ac0da45585baa85bede09ac86d3255","main.dart_module67.wasm":"9a9ff9c1eda456f00c028adff273413261bdad2dd057a095cf5e99bdad95df63","main.dart_module19.wasm":"60624af429b4f24e8ce27ff098990f84bfa0f2f966cff220ec1836e8a81a7b21"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
