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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","main.dart_module91.wasm":"4cd08aabcfe81ec3fba521668ad0d2f2fc84904b7049e501997f708c2f5f77c3","main.dart_module124.wasm":"69ec36afa137de2089828b2bf40bb42f1a019f4a4a6aaaa41bd74854355b82c1","main.dart_module14.wasm":"3463372036ecae8f9a1357e5734c5f0aa27adc1156481aa877020208849867ef","main.dart_module35.wasm":"b6a1ef63a7629c63d948e1e8d7d082cfca54faac55e228e67f8f9449a1fddcee","main.dart_module128.wasm":"952acb215f372ebb96ecaca27a1d434bda62fbd0b3ab775f661875e4112da3f4","main.dart_module86.wasm":"844c78868a0ae876a51ee1cde1f674dedc945302818ec0258582e95b875672cf","main.dart_module90.wasm":"304a424a9b59079a017a5ea02a0c38d14c2e0f803c7556ba5ae1761d70d38951","main.dart_module89.wasm":"ad92ae47330b36d226e7e00147f0c9e703a55a9ecac4a993380b19f14d0482b2","main.dart_module111.wasm":"29f81cdbe3521648ab5d6267150297e7ff97348b9763ee866b3b1fd843a095ae","main.dart_module46.wasm":"f13c62498c28a8f6951031165ddea2b3f7acdd16540ae98c4ca171530a81a55a","main.dart_module42.wasm":"2c045d5da98c4e6210b81d26ccd6c5315cb03d0d4a9ab1d39d21ea142dbb928c","main.dart_module54.wasm":"b175d60b488bda780526892f9708089c42c35fad43642a03394e7661902249e3","main.dart_module77.wasm":"4c983b7bf78ef8c5e44762b927322bfc7e1449785e9a7e997f24024193894536","main.dart_module78.wasm":"ac2dd591ce55ee9dc894e1b52fa51c81752e4b52dc7de14533f1eab93910454a","main.dart_module126.wasm":"80c79af3cfa7bd4640d77b2726dcfd214e2c871818d7d7124de80d7fe0a231ba","main.dart_module68.wasm":"02c2930f7c3b725f49caa44d700528d4f7296f8d94dc50618352b5b43146d3e0","main.dart_module39.wasm":"51a0df24bdfc449b38c8cabb082448137ac32da0782a78a5afa8aa36687877ec","main.dart_module59.wasm":"4db704c3f95d705e4f5b5b3975289b8c153b07e822176c6de645546f2cb7db7c","main.dart_module104.wasm":"c05391de96575526717a1784c100c584d54808a57b498b51cc4efde65d5223ff","main.dart_module123.wasm":"cecd8311557e4974c66dab6ab7f1f693cba7d727477549224f99e11fcee8e2c0","main.dart_module119.wasm":"b008c7d3a16fee4077cf1449564a2a68786615a78e742c97221504da129fba71","main.dart_module37.wasm":"7e1ee7a4250f357b5fef09a178d4661423dc074a53bc9d87f4d9db07020a2acc","main.dart_module2.wasm":"4d05430388d544651b3e95e78f0d6a3c57e6361b7251e48d880314af2a5519b6","main.dart_module117.wasm":"8dd69aa57a8c7ba93865b1d6141f9c52b6390f73388a57d9183f64c2bfe85cf2","main.dart_module7.wasm":"c8cd51367856a6ae69d1a4035313e2b35c4b0a278e5929003ef3290caa3a83ae","main.dart_module61.wasm":"9c712d93ae06201cb5cb62b499304141eb3b09b23c90882c0dd16837b43c2abc","main.dart_module74.wasm":"d17d4b57780aa9312b768d3bc6d910eb30f6c9071d9049f0c68abf750e7e47c1","main.dart_module95.wasm":"d13ff4f9b2ad32704217105001428583209091355b9351cc59cac911e6ccdbc5","main.dart_module17.wasm":"c29626b1c59da05883d89f5f8ab750fd728aa48f453dd2f8a1af11ed57020920","main.dart_module85.wasm":"c3476ab1685f945d631a067982d888809c6026367aa87f26d98d59b5663f190f","main.dart_module26.wasm":"78b8101423c84753904f3ad3d00ffa282c320ee051ca3b8c5754b3a5881b9b1f","main.dart_module40.wasm":"16a756d1b270b0fd20971e8b03c9808c434e0833cc0a63b3c8fc12868c83bec0","main.dart_module116.wasm":"9b2955096492b68ec66820de60a4148296fa8ac0c6f42fab2ef2c4ff5764b513","main.dart_module32.wasm":"e077f0b4420c1107ea5a291d3683ee8804b9d492dc2c2413b5b2fc4d09f77406","main.dart_module98.wasm":"0cf5574c37fccc48298d3f172e33e285867126dfe0f38b544ed1bddbacf6a8ad","main.dart_module1.wasm":"b37e3ec36f9bfc0896651309f5249f665fc5d2fea16ecd7318fc48c6c0a1ca44","main.dart_module109.wasm":"be1b14f4073d8855807b24db0c743cfdfd27100787fe45c64d0436b3ce031342","main.dart_module62.wasm":"7341c7135a916082af4113735673a4ee693a00cea7023d6fa93ac0779f1cf149","main.dart_module27.wasm":"1b8d82f6324916d0660498cd7b2e5a0d52711d664b875858ddecc56bcc7f5724","main.dart_module115.wasm":"20d71e9bf4ad52deea2859e19a2a3b128210b3d1736848af4a6e4966c51c93f4","main.dart_module56.wasm":"0fd6f3c062251caf43ed64c7dfa11c8abb608c745249cefd468833742c84ceeb","main.dart_module87.wasm":"36448f4f8c86a3f5e40631876da602e6f52593f60811683738d5b0d04d210d1b","main.dart_module6.wasm":"544d8bb07b8e2de570c4478bf45d8b1c546092dff83db9b59856ca607f694222","main.dart_module45.wasm":"5f5f4948376fb741ed5f7bad0b082608cd64c29de48695d42829c42254788277","main.dart_module100.wasm":"6f81fb7123ff9301a6b89129738e897eadae2bee733e77ff5b0d4ea125d12ba1","main.dart_module113.wasm":"88eee76ecd205de0aabdc06ea3d0e2d9d0e75e40cbe6c75002f0d7f2fcab687c","main.dart_module82.wasm":"098fb9edfdd1f8c5b53778ad7949e816e87dfd6995057240a32e66a73759021e","main.dart_module25.wasm":"b636dd3030f76f1f125a35d1b21a9861b4366eefec56af12dce0aea1f73482f6","main.dart_module81.wasm":"f61448ec260e825027c3e4b8bb6c8b8062a23d5a9eb57f030d4232469e3e7a7d","main.dart_module51.wasm":"2a5137edb8190e2e9f7d6e3821ba31856129668feb6a1efd8820410a7fc29cc4","main.dart_module43.wasm":"82e909d8aa1fcf7bb14dd2704374ec3496555e6caa1a1d61a51089831216c4ab","main.dart_module4.wasm":"8e1c9f76d516eef894df5dbc68b1bec2a894198b04a7ae6ab46cbe792a083710","main.dart_module49.wasm":"a74aab2c32bbfd20c7c8c168c3f1136fe6393243de03be9850cac3eca3d35737","main.dart_module47.wasm":"13f910d51b47bb2e3500b1481eb0a6c69cbcfbfe0401e5c0dae2d26f785f12ed","main.dart.wasm":"ac1a1d1e3bc3c68d0ecccc91c55817e5a905e32ab558b9e278e29739a200f1c9","main.dart_module12.wasm":"0ce67f6ab18767a5e8311a43927812a5b6d0fa720a5d6f0450da03b841032cee","main.dart_module106.wasm":"9ff1a0d5b94583347a13d43addbab6ff4bbeb56f410513d743f192ecb1de97bd","main.dart_module22.wasm":"aea5b25772ed826e896cf6bdaa214dc09bbab8ee702cbf712084e81d673e77ec","main.dart_module105.wasm":"6c2d53e0fe5bfce06648900ecf416cd46b6606abdf06df9a4d06ee7e2e715fea","main.dart_module3.wasm":"05c53e63f4b019a9bf5882c40e8425354370a8310a3909476b5f58934c0ab05b","main.dart_module121.wasm":"be3bf33372167422e5aad2ef587f437657caa678294b6f8d24dfba63ee91b7b1","main.dart_module94.wasm":"09b95ba6e5cdf240e6ad5a143b9aef48b6da5ccaaa36cfb0456c9a8b6d6f67cb","main.dart_module8.wasm":"14755e786f1d3c83e670e4edc81b9b823e8eb397910015becbcc4010a7d012e9","main.dart_module108.wasm":"078a5fab83d6a5cfa65dfdbd5e7f72a4fbcb2d4ca64534c3e806dcbfcf7df629","main.dart_module118.wasm":"48d18099843985686ea65faa963582c338078abef67f8a42df4ad58f0af7c0ca","main.dart_module33.wasm":"276d08d70eff29579e559366e773739bb2cdb004688ac7ffcf1ed85020e6de89","main.dart_module31.wasm":"659eebd4c39b6903ea189c66e72343c64c919acac93bf0759388e5d947b8be7d","main.dart_module130.wasm":"12940911ed41ca2906fd9be1138eb29e9d09e61896cbfa2f11d3a5e7467a1781","main.dart_module58.wasm":"580ae8ec275e0c41ff8139a238151d5af95e614670a4d227ddb0157799135f1a","main.dart_module103.wasm":"998969673eb1e7e07f389fbe4c832bb61e2a6ff06d4c0fbc83c4c40d189cdb4b","main.dart_module69.wasm":"62c12ae552913fc9f0defd0ebade1de5993f4e638f20936cef3d906f8dbeb722","main.dart_module70.wasm":"54f3107a9a8728debf9282ddb7773663c6b41717cc01b8c195e748ebc5090921","main.dart_module11.wasm":"22596aacfda81ac77e9dd391fb306b5d5d129a8cc413c1b1614042a860235588","main.dart_module38.wasm":"d14522aaa9a4ac5c6771d3d9f18abcfabef190cec696635cc507c58941851cfc","main.dart_module102.wasm":"f9639e089988aa121e32e645c295ff6b1a493977d025c5a9552baabecc6da3cb","main.dart_module75.wasm":"8cbe4c352c4aa3fa1db17ef8b47d60b53dbf3c6b91ab54c942c7708c15833609","main.dart_module120.wasm":"67691cf0b36883338943cd3ddd98a51b9cd74b44eb7afdae3301d141eb933b71","main.dart_module110.wasm":"fe0d2f1d0c65cce05e460b1c8290ef2ba49b1e5378355cebced411ec5db23b23","main.dart_module65.wasm":"adc7c2c4c93c020dcef11c9403e0a1868665ddb88648e3c3cc611c0b67e8a7e4","main.dart_module63.wasm":"ea41d9baa130dce9afe8c725bc5ce1b68b0434e0c7112e7e3614c52005e75ca0","main.dart_module107.wasm":"c7c94f34b5a165291f954e92548c6c8f4259c984b2c6adc8311739f8dd57d752","main.dart_module122.wasm":"eecdfe3c83f143f6f80873ab118e323c61a03ac73f52b52e66ed4efeaf8c2353","main.dart_module21.wasm":"2e0d46ffb6fbf962976ec56ff24b4b1f361de12b1921248ab8d021e28e765a4a","main.dart_module76.wasm":"b9a4976eb807fafc161d18d0691611ddbf75e656caa7b538f3ea87c0fc3490f8","main.dart_module52.wasm":"c67f3085c5ef690109a83c3facf5420fc21e741ad430638e25a4e15fcfe57256","main.dart_module112.wasm":"886e45e05e27312f4936dbfac88817303a0dbe6055f53047cf606ed3ebff1fd3","main.dart_module99.wasm":"85be79f0f985daed1bdda82891d4815420b9afb06d5064ee6becc9c97869dc11","main.dart_module55.wasm":"4a665918c57d595641fb2095e183515ab440d2b1e752a8724f60042cec81d7d6","main.dart_module18.wasm":"b60597b80056e6c95294e25875ee116012f57e515f26caaf594fb0655a34309d","main.dart_module41.wasm":"73f5db7bb780b209e73de56b4fa74e7e6712fa190086fac30d01d473c4f484c3","main.dart_module80.wasm":"0a1502e68cd27b08f523402dc70e505b5ee5ba5626f6d3a866e3f4f4c2097958","main.dart_module10.wasm":"2f75c87192dc489ff615df0e85632d306db7d76c4357c2a302c8ba4349cc56e5","main.dart_module84.wasm":"b2f8ad087897930db0fbf0d3a9e7d3491d751c035a93a5bd0f968c940b4e7c0f","main.dart_module53.wasm":"31aa850bccfa4a075621512c844633a5b52e91891a784fd47337c10d475e6f7c","main.dart_module9.wasm":"2c2974f4e15283c87528382647c65aad8e22580b92df310f19f2bd72002f1993","main.dart_module50.wasm":"94fc8fc06d11e2a36a0de575dcf8f1d03479bce7256000b98736bc038e8fa627","main.dart_module64.wasm":"df5cc7d455577c00796c4c2f9b473018bb0c62019d0cfe748678df6a90543a7e","main.dart_module57.wasm":"74895099eea0cb2242833f5dc75adfb2bcd299242883b937c2b81ec3a6b58785","main.dart_module93.wasm":"cb81e644029d884a8e4823d64c2b08f3f09bcb649f65c2064e79d2b0a952cec2","main.dart_module72.wasm":"bf3d30f66a06ae8172ace9b947cc894d4e3313b28281a29dd4e7eb599fe585d7","main.dart_module66.wasm":"3792187a461ca39786c746c387667182e25b41d09e6e811f7db2348738b3a19d","main.dart_module60.wasm":"0f672665d659133ced99832d6dbc52bf56a6b705a6f391899e85c61f877e05f9","main.dart_module28.wasm":"a0fc45782147b570710a3b055f8170669341aba67c372c62d80e2493732d7b83","main.dart_module73.wasm":"49d708f38f86086e917c597354c8cc6d65b4eff168f81aec69957333dba52daa","main.dart_module129.wasm":"50a170f967346ca8f309aa7e749ffd100d058ce1bcb89e53bec753e506958d3c","main.dart_module101.wasm":"c8c6bdd25a1fab7affd3e1ef5f19edd50144f921845cdd1ef3b7415f53b35741","main.dart_module30.wasm":"c21192023da7568bda4fbaf169c82e1e10854fb142c8b332479f2c089bb7ed3c","main.dart_module29.wasm":"df0a3d7b97b3b4cca907e5de1388fb479e73b2ccb13ac20b51f0647a4d9b7cec","main.dart_module83.wasm":"5bb5af1d5fc580e5b58349abe1f8af04f381f6e9e3b7d40f9db3430aa65bce69","main.dart_module5.wasm":"5850afe769281d3d58e5b0422ce52c88ef528753c9dfd73962fb902882b16ce9","main.dart_module96.wasm":"102025f5a593778f2eeb8625ddc835c6ca734e94678963d425025d67c09dab88","main.dart_module88.wasm":"e1b7daef46b3b87282a1bca1d4d4c543db75eac1f02941bf243c0b79261ac88a","main.dart_module23.wasm":"456697969a5a6d9136326943e9d0ea6eaa714fc5e8ca9835e256eee3faee134e","main.dart_module125.wasm":"450ac9d5c3aa951246e1923685cdd88d05365f8b6527d3fafc1e3baac866ac63","main.dart_module71.wasm":"ae69c140c1571a39176ba667b216aa13d4a3c27d1cfc6c0724652f2b9408f9c9","main.dart_module79.wasm":"ea139444bc998cb21ba53036b3521b12556578f3680013197458945f1134fbdd","main.dart_module127.wasm":"d8696067c74eee5d7ed6a0c888333e44dec70bb753e98c8e0c4dc01d824e797c","main.dart_module44.wasm":"8618b0e955096f30bd1595d8a5fde7ddd1fc67abfd275127ef17e4562be9e522","main.dart_module131.wasm":"76db97ef87e16bc7955bd7e6cfea0353128868c51fab4757052525f2c47d1559","main.dart_module20.wasm":"e8937f8ede214fb29287145241adb773fbe700990252c3307c2d10eeaf21d7e5","main.dart_module13.wasm":"96d9409653a4691dff1e2d5f9b9985b7c04c13bf5a6f612c17863a4728176da8","main.dart_module92.wasm":"60c0645e1bc1e5355a74ab67e9ccec6e79e12c2a1f4dbfbdc3dfa3e6a1d05ada","main.dart_module36.wasm":"db69fba97d3b28b36e6ab8c491436556272ed8fce7d0afb423dd6d986ef85295","main.dart_module34.wasm":"1bc8e4004033bbc720a2959a7aa15c2501fb048a0bcd1fdfd26347529448d55b","main.dart_module24.wasm":"5b4aed7f22c0ca053d0d4cde22be5f671261f7f569f51b91791b661975a7831c","main.dart_module97.wasm":"b2617912eeff006f6811ff5a2d612da7e2df4c71cb8fc2cd16cdbc8f815886ab","main.dart_module114.wasm":"73395f520b6475d83c021aad3449118396bd7a19f065fbf1a848cb4acc3a1ef5","main.dart_module48.wasm":"3fb97d140857c5874fe7dd78f4d1fc3376bd306f6e22a89c1e27d78f695ac5ed","main.dart_module15.wasm":"12e850fedda03f109e69382f65e6e52c680259e5b69aa127779d6023628dabcd","main.dart_module16.wasm":"23fcf1b7b1c40d509e094c59ba5cf6c77a45628750a76893609bb9a136d5a543","main.dart_module67.wasm":"e1c2bf8da8bbfb710586f45a76bb965b4f41650334758316d7b11c73d40067b4","main.dart_module19.wasm":"747128c461e69b858ebd1825157cc07fa9d42b45cc4e82edc492e8d383765826"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
