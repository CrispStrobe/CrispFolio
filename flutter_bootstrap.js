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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","main.dart_module91.wasm":"d9d7562c3b38fc822c52c5b8ce3c6e341d58d137ec829331bfc7f80d530692f4","main.dart_module124.wasm":"705c7eb0a6021c390fdd0d2a61209ff6bd272c679b9386ed8a9dc0dbf0305242","main.dart_module14.wasm":"3025acf3edcce0c74c066d6fcadb4d48e32d0dabd5ca9b67f4767cb80fcc4c2b","main.dart_module35.wasm":"9578d4fd2bb8b1b93df1a06f5d983b3a9da2b708247318bf9b4a1459356e71dd","main.dart_module128.wasm":"bfb79e7600e7380ced4265b6e59b545f038d23bdb253024388c21cbc70fb9717","main.dart_module86.wasm":"bf1885eb2fe04b4697453f4addcfe05fe0c0799cb604ef002b4539013bd75c88","main.dart_module90.wasm":"0be9c0b42eb689ea13bcc86372932b735455ac2a8529d2c11509b00f0fe4fbca","main.dart_module89.wasm":"744810667f944f59359e1571e1d0feb12db018da1bbaf9b5d1628ad9ad3064ae","main.dart_module111.wasm":"adf87e8183b5e7bf4e71c69a5fc154e8f18721652a7c9f836a8ca4ae640cacf8","main.dart_module46.wasm":"8eee200f04ddd7f1365f0faaba0109b1bc24c84f0d20b94e1baaaa1564a0f4f6","main.dart_module42.wasm":"e1857bb584b0039e5efdf109f79b37cbdade0162943b46291423a07ab76bc4d1","main.dart_module54.wasm":"85f11f1660969f530edfaadd1ce55c33f26bda36e47519ce04fa47b78ba2cabe","main.dart_module77.wasm":"1cc70ff2a8779697984691263e5bc2639bc8ab87cd44ccc6aa61731f58edcac2","main.dart_module78.wasm":"bc63673e2f9091f8e490f0142bcb0f6ae38e8274c923e243dd212d6de2e32137","main.dart_module126.wasm":"ad6ded1bda4bdb9b44d459201eb7d70cbc60c19bf83b6f90344dd0ea67c23db8","main.dart_module68.wasm":"bd9afddd6302cd4a4f072af0a13a7a3bf8544c699cdfeba7b0d3ad919f1667f6","main.dart_module39.wasm":"2502f04bc54d0c59be8398d2a8004f944bbabdb82bcf5bab73cdb9d54438358f","main.dart_module59.wasm":"b149d17ef3f5afdce3990ee7e96ea74608527e321860d4e2ffb87ee6f6a17fd9","main.dart_module104.wasm":"0d6f3a5cc4855c771677e2b6b53bd3de6fc05ea93aa8dd62baa19b97a89a26c4","main.dart_module123.wasm":"6dae147e946a3cdb9a01f9c20991bc3037f25c52d8d34285db2a02fda8af8c99","main.dart_module119.wasm":"42597725e7123238ac7898ac7f55ac7d69d3561e1153fd16a5f4e595755d4934","main.dart_module37.wasm":"73bcf70c3b317d47fc6d3a3b21138cceec1538edfc6b9e3d417cae54d70ba78a","main.dart_module2.wasm":"36ba67697415c195746d76db2a6567e13ebdd5e88ab81c5488977badc73f8978","main.dart_module117.wasm":"b3140ce5c8eeb696f872e22a84146acb46328d5c21edf893e95a7bb6c93daf31","main.dart_module7.wasm":"f619ff36ac7c3ca88649989a1dd2f934f21267b1e1778b0cadaac9d9be15f7b4","main.dart_module61.wasm":"b6d3bf526171b1dfc283bbfbf57efd33802a520057ceadb22bf72a00a657d45e","main.dart_module74.wasm":"3a0e9a16a75edc16cb05bc8ac9e662923a37eb1456c200907523a848f877c34f","main.dart_module95.wasm":"aa58255ac8060308de19afbd2965558952148d76d3809ee16d56a6ad7020df15","main.dart_module17.wasm":"04a0f4e5a4f14bd2d3abc1a12c5681700698d66d9ffee9babfbab70b7327e4d7","main.dart_module85.wasm":"5e58752f9f4d42404eaffd5b413242a9180d7c57048276eceacef1eb6a14fe7b","main.dart_module26.wasm":"140867ad280c9717d41a9868530ef560c658fe4915ff24ad464f16dd476a2a5a","main.dart_module40.wasm":"220d9e2da499fa47077ada9d1d57e9a003a92be3af0c80bfcc83b640828ddd38","main.dart_module116.wasm":"2946e1aabb2bc01a75adf227208aa10240c89fdcadf463b07e6f73603af89861","main.dart_module32.wasm":"61a9df07b0238aab16333b39a0cbf0b0ad23e08fe1f442545c7bf466257c0403","main.dart_module98.wasm":"0cdbfb34e17951c64537a8b06d6259f60b470f57e8b9d131185e69c8cc211de5","main.dart_module1.wasm":"09a1bdea1350c9f11aed49e4c7c8ee86d8103924d2a09fc529816305e2033340","main.dart_module109.wasm":"7c12251fd39cc1dd746db8463f8b4378c3fd7d658b2f1c368347518865b60a4c","main.dart_module62.wasm":"4550cacea4d79126d6b611d17ebf1a792479e5ea2e98e5d94731c01cc7dcf73e","main.dart_module27.wasm":"0d1e504239f215741a8f44c98eb36df5e0f53629da32d31c8a404411e0777fea","main.dart_module115.wasm":"b239fa6f38ddfb5763c1c2d9a36350ae89224b7645f8e3209373705eb568f91f","main.dart_module56.wasm":"b5e8a42f3efd5f0478ea8466b520201415209e823d87e3208b9e32111159d321","main.dart_module87.wasm":"4af25fbcbf847a857c01d56ae4d8420776610909a82d73988a5b59d23cbee22d","main.dart_module6.wasm":"2dede3ff68fa855d1109f300faeae86958bbc41036dd4de5b0697f25fcf3c5d2","main.dart_module45.wasm":"1c0cf9cb2c43e07550741c249b7951a7cc5689f911238bc0a510f82a813a23a5","main.dart_module100.wasm":"f1d822135ebc32fdd43742f9fd8ad0ecdc7711a711184e21bea5f3042276588a","main.dart_module113.wasm":"45412b2bc6d103da06e217180e9db470693370c1888db165751be11b1c82ce90","main.dart_module82.wasm":"746776a67bb7b978f36751181513fecd3e82801de24ab9480fe513591696d51f","main.dart_module25.wasm":"70b4450d59e75e091db344953eb4906f04f97643b1b0938513dcb96ec321f9e8","main.dart_module81.wasm":"7aded511c550926d414228efa1b3fdcc3874030fd8fee4f8860797d72e89edf6","main.dart_module51.wasm":"b39a3e6ec3bc26d71cff23453ce11ba9d2e013702fb70fdf5880ad02bd3dcac8","main.dart_module43.wasm":"aab4877835054abc146e5a3d5ac1939dc7f80bf85edd5a6d950b28b5b1772b53","main.dart_module4.wasm":"b3f4f3c16d8486b1ee485675342d2fff13a0f4d4b3bf6804fcdc99a00c955167","main.dart_module49.wasm":"326cd67c4fd202ef1d19395a3b819e4b93d45689468bf939239acc8eeeea76d5","main.dart_module47.wasm":"3ae5cc7abee5961fdc53f6686d98371e258f5ec22e05254e5dbf8a589ddd3a65","main.dart.wasm":"e7ace9e427f04c77feae1b30b89010c9b27f727b9eeb84d323acba2d56b2c7d6","main.dart_module12.wasm":"4b48e75bbd8cb1ef6e2955d4bff5ed29d11f1470f528a817e6a9d58a85f84b79","main.dart_module106.wasm":"4cbfed646868d3d99c1fcdc862844b14e11974a9283bbeae56eb90b35359bac8","main.dart_module22.wasm":"d20d0de55067dc6174c0aed752b26f38d8804f482647e6d692ccc61dbc45721e","main.dart_module105.wasm":"6e5b8f91eedc82000b036ee033262f8abb8e8272bdd2ff990b9ce95cfa1d7f70","main.dart_module3.wasm":"c2a5ea782782c4e9bebd9cd8619978517a23a1118d6412a21cb1894abdeb8ae8","main.dart_module121.wasm":"2b242b6bed84ddd21c0c9ccffab9455367cb7e2c5d7b66a8048d2a0fb1ce5312","main.dart_module94.wasm":"03c30709f52048746020fac0885f980ccc7f83d70688be6d0312856c861ff2ab","main.dart_module8.wasm":"86e2ed7d0ebd0d8865b9fc4cc0918a54526a122936b741a9a71268eab866630d","main.dart_module108.wasm":"4add736fd9923385f3a85dde5defd0c0bfcb86d1acbfee793fb17903d00b8dee","main.dart_module118.wasm":"635af72bc667143bb4d89b022cd0008d03827ae753db882f9db2603670e0e7f0","main.dart_module33.wasm":"4123afd0950d9d7bfa186b5531720e9fc85989e768219d9a8f3514f463fa820d","main.dart_module31.wasm":"db8e83ba74d1d07d68c35e2bef2a8e3297dc143738589fe0523d0fffd9b44f9d","main.dart_module130.wasm":"26a5e13a5a77774186184cc90180a53ee53448b81f83cb18c819bc214ec8d0fd","main.dart_module58.wasm":"7b4b94ca3614733bc6a0a815d848847b53e61fd3bbb8b138bb1b7c13a98028d6","main.dart_module103.wasm":"4de456fa71b342bc3f97486956b6bca4a3a03e8296fcd3c4c82900135d77f530","main.dart_module69.wasm":"8210541dff622c3ee2b99d16bc02d62729bccfa669f82ff92bbc9a440bb2f0d9","main.dart_module70.wasm":"23898b777599de4686df921444b8717bc0ee2770e39cd256f37d1c632869303a","main.dart_module11.wasm":"8900643ddc423282baa9b05b8cb25449349be0ebdd8cd43ade6d62e611a35d26","main.dart_module38.wasm":"4adc825b61fae0d4b242cb9c181c82bf40a13c861ac80e06692ad231503fb7c1","main.dart_module102.wasm":"0b83c7f78f9379a2649e96bdd77eb68b03bb07a55eecbb0bf4be4ba06c7f8d9e","main.dart_module75.wasm":"b33b4f96495b65ab7409ff04c91966a909be8147513bff48ffac90836335599b","main.dart_module120.wasm":"ff2e8b054c1f614e8f8bf7aa01df81fe5334f94c7e93a0e9ebd09269947637b3","main.dart_module110.wasm":"3fea16b0a78774ad6ffc8cf5ee40715382d28912dca9585b6391717dfa1af4f6","main.dart_module65.wasm":"74f161bbc4c28821d1cf75d7f5c55c7172f0ddbb01e9b002c48b003f02c8f113","main.dart_module63.wasm":"61fbd86c971920133be8e0bdfc0700e0e3e0bf3f20974c5248866884323e1cae","main.dart_module107.wasm":"c7c44f9029f363dba60f962a58c0d22ebe5c4dad4a8ab3cf7b59b97f83a46bb7","main.dart_module122.wasm":"9b9cbd4dfa3ba69f31c148b5c8b5a0be1df4eeeadc9edc25f5d6b815a8a4b455","main.dart_module21.wasm":"c4d220afa34cb824cb5059611fedd245c4e8f114ce6c617a45d9a85f4bf93ea5","main.dart_module76.wasm":"8300b3102b956b464575fa004267bd52229839845f499d192a3d289c1ce43542","main.dart_module52.wasm":"8d3171b5d26ab7775ae9426590c7281cbe2d7316895d0434b72bd5be887d75ed","main.dart_module112.wasm":"f34896c6afd0e87a957d0cc5383f615a07a71981a156f42561919c4732d9c1a8","main.dart_module99.wasm":"785b2f3dc5867380f26065dd9988dad0eb29e0ad5830e70d8ef008068d665c3e","main.dart_module55.wasm":"3fe592b062765ecbd27899d788402be24746daf2a1dcc968d1c078a13058c2df","main.dart_module18.wasm":"2ec06c55ebc7e9f74901994539fde1f201ccb3c6840559fe0e4fa8ad3dabec82","main.dart_module41.wasm":"f13c82d60e864fd6d092aa9a53b8a6041348d653071d5f5fd4c55910e1bff842","main.dart_module80.wasm":"9984162f464132da3d8b6d1c280a94ed473d4acc40a7d971ce87f6a3e7e526b2","main.dart_module10.wasm":"59352a251a9ad3ab51a4ec43259b5c7c1d849d82f5e53f06cb99a1d9552f5465","main.dart_module84.wasm":"50f0b1cc9ad4f9aa44af63abb89195070ffd7044f515e18a13d9bac0331dd1a9","main.dart_module53.wasm":"38d714c240fac8b054ace9ab9c302fd1957c90af27ac455b6bfa9494ca3d5de2","main.dart_module9.wasm":"83ef399d175dc332e91b099ee02c0bdf543238474ca64d6c63ffb70882214e48","main.dart_module50.wasm":"34e7feb16e2e53877b181fac3ea846fc31c3305f049bdf3dfa40a4dcc397da06","main.dart_module64.wasm":"b81bbe1a02ba81ac19b86731e8820fcf0e9f0241762bc03a65e515a1e26debb3","main.dart_module57.wasm":"f3a02ef44156aeaeefce3bf7239bdb506c4e04c6a2304690981e320af7521e91","main.dart_module93.wasm":"345778eff76f5675513faf097f4a5fd16cc46529c41d648bafda41207ed1221c","main.dart_module72.wasm":"dca7312160eec4d136b0520e929280ab4d6d3f52388566fc15faf6a6646ea7c1","main.dart_module66.wasm":"4676d72780c5889f813f41906d7a35db08fc0c18929d71f6ae885653cdb8a0ab","main.dart_module60.wasm":"337b1e2c58054d6aa9e82d0e6b8ae6e697d9996ef77a5c9faaa5c4c03ef961f0","main.dart_module28.wasm":"a3f9f0e274ed7c3d31bd23d28a2ef87a3b4d605142b80dd7c82c839a52221724","main.dart_module73.wasm":"68eac2300767d09251dca9c63951f5a2ed0a81db86dbd7470ff30c0b892b4de2","main.dart_module129.wasm":"c910734d4337521d45bb168723af0c1bd2dbcff5bc68d992d85904321e4bbd6d","main.dart_module101.wasm":"eb8659b25961ba0c7bd2cfdbbc3435ddde6ddd6354fc78ea35113d90409ae585","main.dart_module30.wasm":"887d0aefcf0fc1743ea3cb3ec3505bef31bcd1ea7dc420c41b831a049ff738e4","main.dart_module29.wasm":"52e6e7abca3faaa754377b158df98167e3bf0ba301a79cf146982615442908f0","main.dart_module83.wasm":"ae21b4b3c46f43baf07ffd5fff24b36c2b93193095c6b7cd61ca492fcc9501f1","main.dart_module5.wasm":"ed912e5e29ea98e93a3f8ad471dd8f4ec988f3c2c8470071230ae04a75f9d814","main.dart_module96.wasm":"3849180ae24259a8d79f7ae65bcb61552b89d517321f0b5a43337401b00c0bf6","main.dart_module88.wasm":"743d029b7735f1493eec2877e42153d442ca06f661702e7ee20173b4b48b8349","main.dart_module23.wasm":"b845f487bf0dcb04d7bed8025d25e5e2eba18cfa5eeb3285d706aeeb78738e9f","main.dart_module125.wasm":"b7ac88c970f2a0b16be3aedf57fa2f0d77edd056774802af1a8a3f5ae8e8cc21","main.dart_module71.wasm":"48999c86a730b412d7f8bbc8a26693c28a1417c5e939ef4c3927d780a1405012","main.dart_module79.wasm":"f27867fb9113d041fc14bbc5d4c5e6a396f6b9a36086f946f9b8909aa09b11b6","main.dart_module127.wasm":"44c008c39e77938278ebaf11d5b654bea734d5df648337c1b2395f05aefc046e","main.dart_module44.wasm":"00b506d9667bd424c9738ade0114e366713736545805e30929d333e0aa02baaf","main.dart_module131.wasm":"7efb870fb16eed29dc537f1141fd68779582170c3201d1cd67bcf1d877c945fc","main.dart_module20.wasm":"92392a548d514ba343364fbac196c3fe3b311a5bc79ecbcf315c341d717f3d07","main.dart_module13.wasm":"e150d92d1d8f5ce2751762efb84f8d46e55ac4ce53cc852e2f994909ab875882","main.dart_module92.wasm":"08e0156172ca4ee3b4023a39b71860930390094ee3701801f4ce84ed52448b00","main.dart_module36.wasm":"bbd20dbf193518aea349513866815af173603a34b440ec3fbaf8fb7d1c2720c8","main.dart_module34.wasm":"d2af74ac4645e221dfe4fe326c22f5700b7d5e81da1aca841af600930b86cfe4","main.dart_module24.wasm":"1db147f596fa89b41e50aaeefb2517bf1ca9e5cd2e2fb171aa693e36655b0d42","main.dart_module97.wasm":"6ae225e33e38a8040d4235014d98fb1883d20606cfb6387d7f9b9f3196d4053c","main.dart_module114.wasm":"482e993f86b590b80673bb0f7806a774fff30a598c9235c32127fd3f317e2e10","main.dart_module48.wasm":"0fdd96a4e5936392ab7ac7a023c30b39706395bd81fac216779d378193cfd276","main.dart_module15.wasm":"24d8f0604cb9003bd971b3bd1581da241f735a7d5e337727f266564afaaf3f66","main.dart_module16.wasm":"a28a44f3b7fa0b9906b11901c1a42ba35db4d8692f705ac7a9286bec18270b8d","main.dart_module67.wasm":"8f471f95939f47898085e33f2e9ad70ef4d502c4b10b36098667a6f825868f3d","main.dart_module19.wasm":"bf88754ad563ad320979b51c1ebb04ec0aec3b0daedce1fbc593753b3b2ea175"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
