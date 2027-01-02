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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","main.dart_module16.wasm":"ed91878a2dab3d43e1a78a341668858c7eb3270d8fb2b89cb1555cfd552f66c4","main.dart_module99.wasm":"7bfc21b15c763018247bc4859ebea322a824a731a8c4fd2029a3b96b623cbb99","main.dart_module89.wasm":"3a81ece976c2a84dbb8e46ef08b3eb23971042db2c24ae4144e25991d2721e85","main.dart_module53.wasm":"fdae68508748c54a765dd3efd30aa6f8ffd0bc1f721393b791af3604e289c7e9","main.dart_module47.wasm":"a8ec494a32d2afd8700b43e1fb4adf6030301b2a01d37bf28ca7e39f8767e622","main.dart_module77.wasm":"127b7f85113a64d3170cfa9113e7d8363be61ac65c6ed54e7fb15548c9949461","main.dart_module20.wasm":"4ab28ae0615fa889f7971e67437234eedeff677718de298b811c9fd553779338","main.dart_module118.wasm":"96922ec0eb47186b1eb4315df2bf26071b715343ef6418874c2fd6a94a0def95","main.dart_module60.wasm":"2e492a301f017587c8e31bce2355c7301d65b8f110bfd799e0f3f47fab050654","main.dart_module25.wasm":"f08fe787606702372d326ae3f61cfc84b8cf34e38fc0759b1fb45f89ebe999e0","main.dart_module6.wasm":"8bb706ef5884e1600b7bfff6a56654692e1bde85cb879eb2b1275ef2f71e48f5","main.dart_module109.wasm":"8e21efc10ef07a0911753bd9a44bd213ffd75b367fb06df7b70a5627459f80e0","main.dart_module40.wasm":"d8069ce1752a5e87508b3954d7fd2a5b089caf0e85ed1a48eb282dddacdacf43","main.dart_module13.wasm":"2817e1081fe514c47bfa844ee22c8de7750d4cede918a8367c9fc591c6474146","main.dart_module57.wasm":"c6d719734e8a31874c91cc4bfa599191d277d19a500dda89d6fb95472b72301d","main.dart_module80.wasm":"b7e59b155c5bcced47c0fd17eb9aa7079b26647cbe8dae7b34ca72a8b072726c","main.dart_module116.wasm":"cb74d2feca1fd82eb83da43d4a88fc309ea2653737316ae85f0dba860f69e9e1","main.dart_module111.wasm":"a17df16006e82e14253ba71a517a5365d5b8c690b8237c60cd8d2e99985c4f0b","main.dart_module67.wasm":"1f89831e0deb1aa4c117db4a9a2bcf2f92f321a98098227378598f37a90c1030","main.dart_module127.wasm":"4f06b2d71a14576a7ba6957d78d398626aaa530a9a2a73d21bbaa3546bb39418","main.dart_module66.wasm":"0815d9b4d060a36e182b665d2725937a9448c29ef2503a6273ac5b12eb32a112","main.dart_module5.wasm":"1d485abfebccb9bf2b7dbc987ac70da0a8065783599c3629465f801b418981e8","main.dart_module115.wasm":"6c28cd8a29edb99f77774e17c06caec12a6a6d442787bcd741a9b83b05e61911","main.dart_module85.wasm":"8952c0d7a68e19caeb5a407f41cc5f96e4a2dd4d5c350069bcf314ecf0ab5ad1","main.dart_module39.wasm":"9878ef18de1fa7d0dddefdd2fb0783eb92f6b46ec4582adfc63dff8584022aa5","main.dart_module22.wasm":"eb1a1772cbd5e7a5c5f3a4ed1dc2f342ef0ecef29ac43406d9ec3d44b02ef465","main.dart_module117.wasm":"fa293e6748680e19abe5d187121791546f71f8c9c47988a91c491ef170e12a7f","main.dart_module7.wasm":"01f44ff1e282e00b71e355b43b0ae8cf399e273837b6f4bfc631846b985cc77d","main.dart_module14.wasm":"35a3151bf83da72244b906f3618df540345709032ef7f9ddb1b51de1ecb4d951","main.dart_module83.wasm":"002f7c62e2c8b132c1e10af663859491b5782237d6e3659f14609954972372bb","main.dart_module36.wasm":"266fff40035fad2bde4790da8c20341d2231ace8638adf4565dc400f141f5f0a","main.dart.wasm":"048edae889016fb8952713d473781c3655c393d33e0d534357dce48f4e8e1245","main.dart_module59.wasm":"8d6c703f74e55b75a199618babcb91414fcf2e3bb931199d4f62f3e761e8c3b2","main.dart_module11.wasm":"bedea41c23b8af4d37557021d2ac92ff0637858a7fd9479c54598333ca0f50f9","main.dart_module44.wasm":"3268e6dbf3d3bab5fe7816e000bb7d2a189f95916bb527b51f1df9be219d9395","main.dart_module51.wasm":"8985d0f3636cfc89589be1875a9f008e2da050a35e5ff37c28cc9b4fc47c5519","main.dart_module4.wasm":"8ff2fd20ac7e9356b98363918e56e9451c7a1351abf18a56a0aa6443037350e6","main.dart_module98.wasm":"62a10b13704a29211e9f029a393d06d7de1f5754d5d934f5a1e46f52a6d15a4b","main.dart_module32.wasm":"14f8bd8bc6bc36241cf8b3d2aa1e7216725d2f62663f56a1c501923c8c254567","main.dart_module96.wasm":"f91543b4366f66199c38f6cd511f24c074dd4a383da0ac53ada2a7dcf607cdcc","main.dart_module12.wasm":"1fd57ca0258872222dcb754323306d13ae71eb4ef8f8edbf0e164276fb23e16f","main.dart_module24.wasm":"3c8bc2b4a6061296432cd798547a2e53028b3e4ebb2b528b1606e8c9e7c98fd1","main.dart_module21.wasm":"79335abdd3f9b07ebb51d9d18adefda970e26b2a264eab85ef067bd77fd52cd8","main.dart_module75.wasm":"c6d5bc6e52eea00f553652af237e5aa0415765b958aad3029a37c34765510cc4","main.dart_module38.wasm":"ecff885e29026c94afd8c1b762c4158337708f27cc258f58b0b349cb1d00dd4d","main.dart_module74.wasm":"6b35afb3451b28fdbade5481d8be412638d42e521339a046c0b14ea8facade12","main.dart_module68.wasm":"92bbf8652e8760223bdc4e0858380ecfd34549f8b462237968f095f8912b856c","main.dart_module3.wasm":"bf8bb0c13ab7f1a7e1333ac8c960a4907bb4b859fe4d3cd9ef5b4319cda2b8e5","main.dart_module62.wasm":"69149697fba23d86be4d243b1e21f9018e9c100fd2ef7e9d3302a48ed7bcb0c1","main.dart_module52.wasm":"b679799839aab3391c3bf2a6f28e1a464c5954ee7d1131b656ca379d8aee8962","main.dart_module27.wasm":"b37be642dc03e9182cff922dde4ea9d53f9632af964628b3bf8d7fd712239cf7","main.dart_module17.wasm":"10fe56fb4a7352d407deb712f8a6e62c41593814d4b8fe37fbbfaf12d85f900e","main.dart_module72.wasm":"f3fe3d660f4dc9ab1dcfcc25a2e10640d5809922650d106361f5bee126cca144","main.dart_module56.wasm":"d9a0a9620081e914c4163289bc358fdce6613c477396ee66d79d4768ab51dd2c","main.dart_module19.wasm":"34cbc99ba76697e9a5de1626674b7662723794eb7960710f6f890746509b7974","main.dart_module110.wasm":"d49ae9ef0c720cb0b1a8c36f867ec61cbda1523d90910c13216f6c0a24ee8c40","main.dart_module58.wasm":"ba28d3c0e62eb41fdbbfa0e092798f3100fc13db8b7e3788b06910d0d75d9a9b","main.dart_module79.wasm":"27959cb99fb5525c73641f71d565458f2df688ac17c24fbf170b4a58efb2c7d9","main.dart_module31.wasm":"59f82b3802f84e9e2d5090189f3e98af4d7bb4bff29f85a964bee2a9a7705a24","main.dart_module15.wasm":"982613f9f01c8a5451cb1344f8dfde7ccd4b17ad0e162842f0555096745a512d","main.dart_module26.wasm":"8ebbac9ca39ab7dd9ee709c4d40ef19d18189a309fe32d9528cddae110a8e605","main.dart_module64.wasm":"27f2aec06f4147e71ab45adaf9ec6cdba4665f8d068e314a01bfb598d7883e27","main.dart_module114.wasm":"c9497f16ed63ca793390caa09a3a0ea4de809dfab6fcac6a87421707ef070d5c","main.dart_module125.wasm":"690c9cb071576707bb035b1fbe1a731cf70d35692605c14243bf0bac12612bf4","main.dart_module29.wasm":"21c64c52061b1b341b264eb81809570e40498be0277bc8650072aff6ee1c95f6","main.dart_module119.wasm":"015b569baf451bc1db3101b6898b644c93d34c7c825bd52da62d0550117ad210","main.dart_module37.wasm":"5e46346375259449fc42aa2e625975d972c0074c4f4391668f2c2e1b26b34e2c","main.dart_module35.wasm":"00fc03df4574656a0d47edcbbd442382c812ba1fa98a553cc56ee432a4eb1ac6","main.dart_module93.wasm":"b41af95b3198166a086a68e02f9f4e2ff1cef71abee91bd39b726492bc0b1598","main.dart_module43.wasm":"02a8f4c15db3a4714a9d57578413c9b41cfbe89a5d19d3e06fb85db242547c73","main.dart_module65.wasm":"abb7fa625b3d7ee79f67fb24479b873b5a374c934e5820820b9e39772fd49bb5","main.dart_module34.wasm":"6e8328abbec093f8605b1fd1334b1740bbecc6da77dd19bded62b4bd3102e069","main.dart_module105.wasm":"9d784bb0395d7ebd91b8a7d8de21020b8c85ff3ca7aad381658c56dee4e71a3d","main.dart_module130.wasm":"3dff5d9a0525dfee83923346d21b3db0e504dd6c66d00c0e0883626ade8ae603","main.dart_module90.wasm":"e0f7216f804737fc544ba14aa095d6dd1fdaa7356539b84285238795c9c2320e","main.dart_module1.wasm":"84325bdd7421c951cf1f0ed1169aec9861c9fcae61795b3e4fa454e15ea477b3","main.dart_module55.wasm":"4c113958be91cb3647ed47b8647a9ec474b76067b50f55395fca6eeb518ff1ab","main.dart_module106.wasm":"9b2707681dea32a033762964b7d46708aea0917c735f8899760d9d6aa3c14b13","main.dart_module78.wasm":"b09a02e95d589524115bab6ad15cfac2dded418c8758cb04ee1178980fc914e7","main.dart_module113.wasm":"774487113588c5c928b4dcabf1f328311114907dd7a944ff44f6cebb15e2ba24","main.dart_module123.wasm":"73e65a86e528cd2968d203f0784d63e744f598052cb1308d5636c796ec220238","main.dart_module54.wasm":"e1e512de36d82a1cb8f06bbe262ae410c8d0b36f15ceb7af72c4bf012209dac5","main.dart_module122.wasm":"70761fdab297c0429de85d2a91b66d689a15a5efbbee2f52f502444ead3b2b85","main.dart_module33.wasm":"35ec927e95dced11d406c7e755abe840fa51f20b2fd8914405330a826f3efbb4","main.dart_module10.wasm":"1a6d14fe2bb151c5213a531dfee224f0518b82291ebe84f75941be7cd90521b2","main.dart_module45.wasm":"817e7bb712cf5f492e455469c25c87f956530e9c7ad4cd463576086815867d4c","main.dart_module102.wasm":"5d3c7acc9595a004992545c4f89a031923f9d8761642dea5ffadfcf3c6f51a8b","main.dart_module49.wasm":"c846d5d42ba182a2cd5d9fa3fdcdc26580cfb64246cbeb08fc702a585f21d5fc","main.dart_module9.wasm":"110d0aaa384526fe7d785172f7eeda88aedbdf1de446421046626e5e4a6fd5f2","main.dart_module8.wasm":"989605c9b7348604a32476d5ac62e07842b4a7abb6e0dffa48b0bfd73f16d91d","main.dart_module71.wasm":"ab4ddd9fbb2d416ca377ab679e88f2fb97bd2d60702927c64f10dab4b641562e","main.dart_module128.wasm":"3e7affde4cf42e13c7d486fb9f42277292a88d56cd50067e3a91c8109484936b","main.dart_module61.wasm":"52c096299b2a1aa7646b18e5abab4458d1201a0c2949365ade43d939f532e112","main.dart_module131.wasm":"2260c6ebd380bdf7576e4caa9444c35be7f1a0f01cac60fd816990381b9fcb24","main.dart_module42.wasm":"5e217aac26867a8eff91f954273459d8fa0936defa6141245a83d85c3d6fbd68","main.dart_module108.wasm":"01051de17fedf4723e1da45f212092a92539e50db2f81174216fc1983b0ae425","main.dart_module92.wasm":"0e01da6ee3d08337000343e2e63ccda1370484a7d91c93b9c8a017fd024db4f0","main.dart_module84.wasm":"3d8018f10633953423e6501d00770d987086f0e09b3932169d24aeec50ce3d1f","main.dart_module2.wasm":"0740fa1997b3cdbb5e2c73b33092a5bacd3e3ad5b4e2a8d4527eb63c164f9d30","main.dart_module94.wasm":"a40b23da2c0d15425bd1c3dbe4ad88ac0f4d69d5614c91e1ac6ad51c057967e2","main.dart_module73.wasm":"b7a7e142673482ddb228bb2702c4b5d27b155e26d7f237706ddcd29f01c5b31d","main.dart_module107.wasm":"87356da11565a827a82e85f0f7b3673eea269a2122de85a27ac6a76ff52b07de","main.dart_module28.wasm":"5c3b89a6c5f6ec216ca62f2a587069abb43f668148415bf50ea2a9d23d32c885","main.dart_module30.wasm":"c3f35564ed5596dba456d099162ab4dd3b93648d33b3e01b651bfe9371d5ffbf","main.dart_module76.wasm":"c39ed6c85bfd66c05e0eccbd15f22d77b0e641fb61acb508501258d658e5a116","main.dart_module124.wasm":"d970886dba09920f06413c672c83a76fd9edb80228e12c55178c58a7f8e8a42e","main.dart_module70.wasm":"09b9dd7127f20893f0c9745674a7f8f2e23dd28005d9e949ef32b26960a758b3","main.dart_module121.wasm":"a9c73aa1adcb56bcda6d9f00fa3c4d055dc65f3fffcc75465500ad82726b9cf4","main.dart_module23.wasm":"e7c226c09a0943b2995dd228570546ce8896ba91fcbc3ef4f38b2e6c392bc85d","main.dart_module81.wasm":"00dd2fcdb88317c724a8960f9a1d25c7ff5601f31b1ca95de13c231f1f12787e","main.dart_module18.wasm":"ec2778d2a58dfd0fabbdca0dfc7a9cc42ef0fc0a59e364041f0f74c00990adfa","main.dart_module69.wasm":"a69632adee1b4c5a555f3ed21277d8f46b7fd420c5ff8480e097552c732c4b97","main.dart_module88.wasm":"8506c80db8cc956bde84f01c3fc3c1a9d498d5cf9306b85b47db2bde07292ad1","main.dart_module87.wasm":"9627d98c4c3bfd5742389d0ec3a08b3d378f7dd9aa7232bb522b50fa4bfe6b1b","main.dart_module50.wasm":"90721a553b9c505f3cc53f77a8a26dd28e2bc99c2d407b0cd24c4247de411ab3","main.dart_module41.wasm":"9a58c2681ea3938714a1b4a5b37466bf5ec19003e0cd9ff372f7e1ead95f0c7c","main.dart_module86.wasm":"ff44e3959c07ef1b87a9d15f3304785684b9e54b652261d72014aca140661cff","main.dart_module126.wasm":"9d15aa3a05d09044a8e5a5f2a651bff9315b46c4df92c5408aaccfc7f6d57b50","main.dart_module95.wasm":"a2239d45139bfa8f4a7f8d297f13c0220f6ac14903a853d44f324f0026049c1b","main.dart_module97.wasm":"ed4ebcac0215037a96d367030cd7c8d3a11e9e25a82eaa360733b3f0c787019f","main.dart_module129.wasm":"7120f43cd2116fa845b5add0b2273320d7f3b1fe2cb37a2379772e1bc8884d92","main.dart_module120.wasm":"10d738ac2a5c1367ebfdeba0ac0e74f59a4d7d98c84f0bbfadc09fd1824e5028","main.dart_module100.wasm":"bc971c26d8cc6e0b4c54960924d925561263fdd3c83424e381e0c67f4cb0cb91","main.dart_module101.wasm":"ab2b380e23bc254765c5582b3e3736276e6d84eae30897c311e6af6d09df3192","main.dart_module112.wasm":"a5d0556da50d9da24f47e46d0cb73b267c94d8d9dd72e2ff77d0a52c7b460355","main.dart_module46.wasm":"56df86e26643885df340c81cfb25dbc88e098782c58393b0339416840170839f","main.dart_module82.wasm":"da8b025e5a73d649fd29bded5e97c31a9eefe70ff73b16c626b6cd091bc4124c","main.dart_module104.wasm":"fd85884be3b20ade5de3805acfc4eff6923e2e589e216e00c4a7a99bef9119fa","main.dart_module48.wasm":"c89d11e6cc66291d5398f913bd03ea7d8e335f367be4b36639d40108f0f7937e","main.dart_module103.wasm":"a4b19b300d3607f5324b9eff8cd75a7e8c821a3ed129cc3a5ecb27dfffb73a21","main.dart_module63.wasm":"95ac0695a4e70d48751b393aaf157917d48799815a83c868179213d76ad11118","main.dart_module91.wasm":"7addf15c6ea647003b892041f5b4162e6e9c83a35284f0aecccba6d3c81cce5e"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
