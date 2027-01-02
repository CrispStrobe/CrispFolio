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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","main.dart_module91.wasm":"281fd7d728d1273ae442bdc29e81fc779fdf5c1e242a0beaf7ceabe14c1225d2","main.dart_module124.wasm":"3e6be5ce8451c333240cf59902ade7b2a9645a7ab7567c25382dc52a9fa14698","main.dart_module14.wasm":"af5aa25a98bf61757d10c157612884e1be68a506c8ae97af78c1b591dd49fbcb","main.dart_module35.wasm":"23adeed8b60e16f28382b44cdf2e593e3b794639e90998085f5aefe51cf875ed","main.dart_module128.wasm":"693bc7987c83f5b53300015ac477dc9869f8b125a74f5975c93e5bcfcbf7f63a","main.dart_module86.wasm":"6effe0e91d6a50743ef576d57e3264d60ad7cf3a437718b3c7e08e32123400af","main.dart_module90.wasm":"57e9d4e4cae8952b69c4a395279192d79af49894ed21b37922bf7ad8219a74ec","main.dart_module89.wasm":"4bc48c9ecd1aeb5517907f2e446554666a5eb002a5faf45b62a59767440cb3e8","main.dart_module111.wasm":"07c0b87542fef6831b41c5aa9764a4e5826351820f9ffd3c0ae2b9af780781cc","main.dart_module46.wasm":"b374159d51679986414812157e6ae0e3f53ad4d74b2f2c5391a7c60ca013f570","main.dart_module42.wasm":"be96b62afb0346e3a741be18bc25a0e694ad25d8fe1fab95cef0fe99bc1ed4a1","main.dart_module54.wasm":"edbc07ee4f0d80d40326ab01f2972f887b7b42ff00eb212183f6717081af03d7","main.dart_module77.wasm":"b4dd9ba6e76858e905f8ec1d79e9e53f7b5ad2f9b145fd295b6b8e2022d14a93","main.dart_module78.wasm":"237806e18e1bef1c4ba9f7575b4f254041d35f75444362da4e0a46d150b0acb1","main.dart_module126.wasm":"17b9783248b5e3de8e9a3fc6cc6303f028e75416d150ab44f6d31ca6c29c8918","main.dart_module68.wasm":"089d211660f71cb01af7f4c52598203a358d9343396a6bd0aabc9eeea2841df0","main.dart_module39.wasm":"5a565eab1cb2cfdb67875bf172c0e84356ebf15e0e92d393074acac489451500","main.dart_module59.wasm":"da776cc603c8c824ce7c07c75b6adc4a17025b37057a2ed4a421ab7f64d88fd8","main.dart_module104.wasm":"478c46843ba4c64dc8724fbcd9b310c243e8bf8ff81ce0203d0c6663f02759f7","main.dart_module123.wasm":"6e9ca204787a1466b65f3789c24a5cbb86a6ddf6aded54a842847dbf68dfdac6","main.dart_module119.wasm":"51ba8e485a5b0bb3e44e5b1dffddb4cb6095877312753a5958d7391ab65e06c5","main.dart_module37.wasm":"2a78e17f8516e0afc68dae4249e402db7bba400b2d71457f8adad20311ad27f0","main.dart_module2.wasm":"3bd2af7c9b420e7e7a09589096819bf0561509f5521a94fbff3d6d62113f8b78","main.dart_module117.wasm":"76233ed1ef3e4fc4a2206d20214bdf85a56c654dab6d8a76ffd265db59276925","main.dart_module7.wasm":"57382d34fa81fc0df55b21c5b8778cd3ad9c68d1e9c194570275e98bbe1f0559","main.dart_module61.wasm":"d74f249829d68d46972d68ec32b8785186c7cbe2fee70fafa2b6e5fb659513ff","main.dart_module74.wasm":"e6592a2291b43ed4c025086a8b9939cd3524c1f5a8df40f4e2decadf257ba8b9","main.dart_module95.wasm":"9a669f728f0a607069f8fbeee692017c0065f4e405b2766714aa5939c80c4edb","main.dart_module17.wasm":"49ef8c7434ab6e5aa53c4dc1fd3a0cfc124df0aa3b17bde1ae7a8991f942cb29","main.dart_module85.wasm":"6b5ca74f6dac2de2f7e0666ec322c26cf479b5ff46004cdf88fe098c88ed93e9","main.dart_module26.wasm":"37980b8d8475bb86fa89103a24f612027bf22e8ee9d6b2e061fcc2377ef3ac95","main.dart_module40.wasm":"945c57fe2e110a9b876182f4732cb881d3f19aea481eb15c0bac3a47eee718c8","main.dart_module116.wasm":"f82bb0cb2314a6538df6bf1091e5d585acc854df5bcebdfe5ece7c4e4fe025c4","main.dart_module32.wasm":"e0ea7676863df9282c6bf65fb9a13925d11f8e974193436a0d875a9fdaf02232","main.dart_module98.wasm":"036169dab0e944b33348214605fd891b06c85fb57543015dc7d05ab5729f80d6","main.dart_module1.wasm":"fa722459fd5ba93c2e41a6ac7efb1defae9d2a4e5b092b1be5ab10c9fe3db8a4","main.dart_module109.wasm":"66761352e8c900d7b14e60f297d697413bb997ee9065d1051e705c1502fd7a43","main.dart_module62.wasm":"ed01b65afa9e7399bc607a838212b1a80b3efa1b0a0d784ef8ba3c9c804073be","main.dart_module27.wasm":"0a09cd5570bf582aad20732de1504e7fefc59a7d435316dc639d075ba9220e3a","main.dart_module115.wasm":"7418374e0c4fded667260ad1fe68ef502a5125d607f284b91e145bb16c2be3f8","main.dart_module56.wasm":"75f7c0c23595c5845771c180dc5731b3ae4da35119c516dc7f7f50aeb03e9d51","main.dart_module87.wasm":"33ce782c58ff9d0ae504d0659e0987ae01e8251f4fe4f2eabd722c42986b84a6","main.dart_module6.wasm":"ed3eac3ac6dfae3d4d474e6e5222145ba9c13c382678a949e7f2a08759f31704","main.dart_module45.wasm":"67ee92f1050412a855ddfee7d32f9712e8be5491c7a7674f2f9bd949162b2fe4","main.dart_module100.wasm":"ad6d8c012b2d65b2e1f4029c6cc1dee35f6d1f1022979cdf0102415f52cd13f3","main.dart_module113.wasm":"f026a05715fa604c8c8081b9a45d0bb32c64499a42a356b630bbcb3342bae130","main.dart_module82.wasm":"7d07ec82bf7cc3c797ed380e8068dc0eb2b26f4e143d1bc44b970fb1587e1268","main.dart_module25.wasm":"55e68c7318b941755532829f7c4031035b80763f56b22868334ab3134c827e76","main.dart_module81.wasm":"e624c6599d5a272fe86bfbd5c54b6e7bcb0812ce2583df5c4f12e3c3ed3f7c29","main.dart_module51.wasm":"b365398760c692d804ab1c56eafe95a7d23dbc414460514dc4f4713058ad209b","main.dart_module43.wasm":"63a6e216af16ef31fab263691c826af6eedb19daf7eccdb3ef7e10e11e69b620","main.dart_module4.wasm":"b60022f0fe5f8cb59b2834adef4cb4ae800a227169cbcea75e0273402870b0e7","main.dart_module49.wasm":"ec66a6350b1b74c5e8a45af2fa6eaad5e3eb4836189fad444985e005aa4ea529","main.dart_module47.wasm":"546c404998a176cac2008b526b843bfaa631b564e79db37fe7d9971cc1d694f8","main.dart.wasm":"343611c3c366bb4738e390c7c2971e3e8244105f031794249c10500b33c9dedb","main.dart_module12.wasm":"13e420cf68fe87eaa75fa6f65d2f738aa733cc8cb5219882e558ad232388c07b","main.dart_module106.wasm":"a09750e9d7c39bac815d53f7bf51a491caadf5a80077c5111a15338408f29753","main.dart_module22.wasm":"fe32e28f4a4f54844eedec0f98df9ebc9146f2d10bdaaddddbc266739ce7eaae","main.dart_module105.wasm":"9ffc8f3133fd307b03be24da2ded1e6b7df7fd7a3be2b054ac66126b179e8a77","main.dart_module3.wasm":"e15012b8a105e06023c16c0a16cf48654a05eb2b10bb9fe70b7b60e0de9cf0d9","main.dart_module121.wasm":"97ebae51ade7b2fbe56dde11c4bed2badc75ddb25a54b050f48a3eaaffdbb7dc","main.dart_module94.wasm":"28a0556becebfeb77f3ae750eb2493db7fde070de8fc3cc0dceca9c8b9aaae8e","main.dart_module8.wasm":"8c9bc10ef9cd94032c8faeb696dcca6355a0df602999cf3b5aa508a9053dd003","main.dart_module108.wasm":"132813608323d9a98c4c718a8cdddb29eac5b314e8a32530c33644cac6983e52","main.dart_module118.wasm":"91d107c48b194e750ddc9d8b6953f691918a00c92e3781e621e985bc891919f6","main.dart_module33.wasm":"7d48c0354dfef504c860fddc658a098eadfccc46b906edbecfb089ab37125035","main.dart_module31.wasm":"927e23c0ed54cb8fb1bd1a383636b01d18a3fecf1d845bbb328fb32e4ce0a2ac","main.dart_module130.wasm":"a14b1d550fb8d0285946c2b666ba57aec95a90b741a4fe87bde2d354f0a5af9f","main.dart_module58.wasm":"af74db31fc1ceb0d5375acee0ee76b89cb158cafe3de7c3bc6d6805b7251ef2e","main.dart_module103.wasm":"f0b0334a45f4deca9b66d232d314d4604ea5551102b9762500e48a617fa10424","main.dart_module69.wasm":"39b5de2b02758ddb9e47a0062000d0fc27f37927f7814235aef41edfb74db304","main.dart_module70.wasm":"6c0a9e403d39306014b6073a686e8570219e932b024574b473e4f64e38cf4062","main.dart_module11.wasm":"28e9e80ee562fe7717a1ef4a3ebb33c71d52862ea2a39523012d5769b6a1ca55","main.dart_module38.wasm":"c49da6af70a1b41d91e5c0d780e1b1cc077162ebdcc5890cb50b0fb8a262b105","main.dart_module102.wasm":"082706a70449bc2219a640edba9832098b5d8d1a95beafcc93ee1b750608b8a1","main.dart_module75.wasm":"005c37a9719e381294a3f61130c6267583f30643dd4bdcf565aecfae8f39715b","main.dart_module120.wasm":"c612409da8b2139e7297f89355c27c09ebf23208c97068ff3cb9a07ad8ac9ec5","main.dart_module110.wasm":"cd38f00816f4db59d629204cc6fcb2872ef09862e85a8a00d8bd0653c711861f","main.dart_module65.wasm":"851b135d5683b5b72a3888b5d905eec5452ded9b51e8a4a3fe5fee1e02bf4a2d","main.dart_module63.wasm":"3a52b31cdcf13b8710b4013b61c91ff897bca4fa897990a729ee14d2bce30d0c","main.dart_module107.wasm":"91ef2aa3d1379c47d59428cdc2635d51d0a2e46713c7e1bab2e11dd306ecb42f","main.dart_module122.wasm":"3933978e8307a7784655438ff90c1af5b4b34339900aa5894ae5ee7090cbf263","main.dart_module21.wasm":"312cb1571f7c5a7f08b2ed128e47a168703c9254428361f050c5e4d7c9659350","main.dart_module76.wasm":"57bf463a6317882133a011485b3c2a1c9bb08f6c0c4288985a2884b5a1106c2b","main.dart_module52.wasm":"a5db0eb84b08532cfa7cbbab28f7ab819d33ffcbb59dac0bbc952d58436239fa","main.dart_module112.wasm":"48363184c448bb8d99d421c3fa350905cdf505b4bd698fc7a66acf3731dd74b0","main.dart_module99.wasm":"b0137ae47aaae4bbd7d52184943b45f5b817c8d8bfab1e151e76fdedf9820c72","main.dart_module55.wasm":"ec762c2b6786bb5f0effb6babdb6629f0b5af7bc191acadfeb5813d5e023d399","main.dart_module18.wasm":"be8797a08d2985910e527df9241996a6bc83463ef27de9785a1a914e799f7e83","main.dart_module41.wasm":"e157943409d93ee24425672903641e893ff3c0b89f998b8a9af9d7285c857e92","main.dart_module80.wasm":"265efd9187286fcaa0eba3b095eeccc8ecf5e5288a364c87316ac88998703cfe","main.dart_module10.wasm":"764021fa191909be6e5d1d4124ce18c90dd428f7f39bffe3ab4c1d3341a601ed","main.dart_module84.wasm":"c50e2c5c40be6af427710c9450aab373d12c84cab258a71c3825c205dba52f7a","main.dart_module53.wasm":"c865d9e29316ddabfced43ff882d2d88b861fbe5594a5f03d50db0e33f996c4e","main.dart_module9.wasm":"a473dbe27a119541d4c15081f10cc6af5fd78c884239a8d4b0eb3f4e80655b21","main.dart_module50.wasm":"e01c3d822163619f2b7ec998a3cfc3320298c7af8685f7de0c50cb7458e88bb9","main.dart_module64.wasm":"db35951a488024870c8bcdc4962fc9399fc74d4ec20eee0e8e5ccdf2d91a18a5","main.dart_module57.wasm":"59f9d245c83d0bedb9c14b31d036679119f435429ca31a6192c84fde6c175bbe","main.dart_module93.wasm":"37ec21ea8d3059b85e2ff14777523ad48fd0915059ccfd5e63bc79f6ec4c96be","main.dart_module72.wasm":"7f79f5c198933fd90e5f64c465187c53c19801b8333ac482d0724d7001f99e4e","main.dart_module66.wasm":"a1d533273629f50efa87157eb21602ce08a6d7d289e940fb01bb96c9bbfe12e0","main.dart_module60.wasm":"465afba1e35e3f28df3d4ad3224c10566afdd0169283493091fa09a596b7a246","main.dart_module28.wasm":"23a9151455fd01fc326ac834442f1bf6634ae204cf50c155884ed2b322c7fa46","main.dart_module73.wasm":"e6724c93f048cfd607c480ddf8c1c1a08b14fa317d22201f26453e1155a3b1bc","main.dart_module129.wasm":"3e6335420190ea972ff97682a303ff2f51c3d7aa09def30fd604f0fc366fdba7","main.dart_module101.wasm":"02e4454a64b0ce4909225b53d9458ac17c66c5f00446ca4263d9e54e63121d6d","main.dart_module30.wasm":"d0790c9a3ed34d9811ac7b1bfbbfb4c91f4ef3abe673d04d1347ce10f817da5f","main.dart_module29.wasm":"7f6c7886d829f79ccc7f0c3db3c127eefa0b626babcc8e668a611d4bed9d21bc","main.dart_module83.wasm":"f810fc3e283c78cf516f8ed3418f5373fcf82f2ec1c6ebcaf14823d0c0f4bc6f","main.dart_module5.wasm":"81b6a6ac23dbb93b09c957e354c2e670e3eba581eb0d81737d9e00d1591a855c","main.dart_module96.wasm":"a96beab982a44ba5ba7df32f888ef94fa50f298a587117757ae6e7e297ceab0a","main.dart_module88.wasm":"d96e584d07ddc981be5157637db5b5fa285e2f9e1d24fe7e66084f8e4d54d376","main.dart_module23.wasm":"7d338f3e36010da386e5a0c54bd734ada498ac4a13d3d8355fa386c9420da65a","main.dart_module125.wasm":"adc96c1b2b2946194bf1fd132a3a1aaf86248a15cae34f5799e315f792f93d19","main.dart_module71.wasm":"127137390afae05065a3758417cbe34618f90fe0345375cd236718595d9f50f6","main.dart_module79.wasm":"880fe2a50714cfa107bcf08503f7695b21dbc04b37729dc343df247fea79b6b7","main.dart_module127.wasm":"263815928243e521672f40d80a2c46638934bf10171c0f50d5060b76042c908b","main.dart_module44.wasm":"0fc32c100bd12a6c750f05dd004464cd66613d535aa6623d8cc5b86ffc17853f","main.dart_module131.wasm":"f1bd1ed7baafeee64f62661e1952f3be725b435d5f6ea3f40a9f3edeca910a4b","main.dart_module20.wasm":"1fbc543c57339c9c921ce8784c2ab58ea2b60740bfd352ae50cb0ad5636e275e","main.dart_module13.wasm":"540807f2792be7cc01e8db5741f6a8d91e840bfe88dfb42db69bb1076f0af8ac","main.dart_module92.wasm":"5854281eb4b8488d4bdc3bed1d420d16143b350dfb19e279faeb376b26adcdf8","main.dart_module36.wasm":"f9c369bc09b9a5dffefb64a8a0c1190baa29d46dc6197e4396b7ba3db8439d63","main.dart_module34.wasm":"e720479cbfa5dc17248bf56c8304526d78ff134582499aedc99b40bd40d6fa5d","main.dart_module24.wasm":"d4ddf34a5c823e0b4a849e85d586d8c106df6bdc4b38867056b581e40e0c1fa1","main.dart_module97.wasm":"3f3cac55fc0841c30042728162a46da1553a271a5cde052cc5bbefc47d1fe962","main.dart_module114.wasm":"67b4be0a2b986a1e6817f8bf31f9a69267e69713d39c790d831282e661ca260d","main.dart_module48.wasm":"50efd67a0f91f0fa9cc19c0482806bd41a13215f1708028d12368712980fe21b","main.dart_module15.wasm":"3094fa2842a845d7b3612f2a222ad6545899b71f77c917d359f6b1efa775329b","main.dart_module16.wasm":"9be3c5c0869310ef2a9af94998b85c3a93d97faaaca888301bb467c2780c6c73","main.dart_module67.wasm":"a02fb851e15679c5843d7da7bda288d3db58e8171a012d4a9caace44eb15014d","main.dart_module19.wasm":"0d9ccf8e131cfdde95354a9338fb210bba2c0c0ee418c72644d75ecd9147e943"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
