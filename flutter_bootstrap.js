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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","main.dart_module16.wasm":"90b859831f74f2c7ff6115920638804f04c8d5667b625ab77a4c8108506cebd2","main.dart_module99.wasm":"480109130f781bacffc0648733b5f3af05c3a0f3ca48cb64585a2482bc964705","main.dart_module89.wasm":"de4164b11edc587a91161ad608ee2556940431f967731f1d713dc7dad8daecc8","main.dart_module53.wasm":"db04c0cdd85b4c9206b658ef2a7521bc007da9a157360a54f8ab8fae00477a07","main.dart_module47.wasm":"1b4ab5f084cb413891208cb11f890998a46592b593c115a527eb070eed172fd2","main.dart_module77.wasm":"27b0c3a71f6caa94172c4d78afe27328d5121c281fca1f8dc82c87f1b6a61c93","main.dart_module20.wasm":"d2d1f31225be34a12a8ff56074541112f4f89019b7162c07be4e716065d6d59d","main.dart_module118.wasm":"421f92380e31aec8f08bfaa17c30ea15e513786a270bb1af0d8cdf745c6d608f","main.dart_module60.wasm":"04fc8d30a6e2ba9dcacdabd864f4196c0f4456e96c26b7beb727080d7cee0afe","main.dart_module25.wasm":"5b9641bf8a543dd320499bf0ada2476c6b4751aa52bbc5f02d3943cd6cedbcde","main.dart_module6.wasm":"159d40aa0a2dac661218acea268074f6c3ac71b9f4819edef5541718c7d0955b","main.dart_module109.wasm":"61379389027214d2115880475f97f8ddb9effecd3e5af0b13ae8f61138054197","main.dart_module40.wasm":"2e281193aaf668f529983ea5c390124eff2c35264bd96e40c7aa038a69b086ff","main.dart_module13.wasm":"7f8604eff54534a8600e5a824c455ac7c0ab03a7753eec3b24e347480f5d8d1f","main.dart_module57.wasm":"e25b5d4a638964ba6f2509e17317755f508919b835b2acc36c089371aff7bd73","main.dart_module80.wasm":"79e676b86ce6a7f90c76e157654213fb1e07f3ae2bf50b02b64e4af7f77fffba","main.dart_module116.wasm":"487362b62c59cc691b726846ced7deaf85e9488f341b0315451ecda27c5d04fd","main.dart_module111.wasm":"5181e7dd62289571bedcac9fd7f98fdfb12a727f31805a1af1032a7c039a8f65","main.dart_module67.wasm":"b880506c363c9991d87fb10ba8f07e6908cb54d1060191858222fbfaea5d9440","main.dart_module127.wasm":"fd4c8e0c5617961367bbcdffcb820d1ad10a2934255500876932430d1d6eba5c","main.dart_module66.wasm":"d116d62ca0d66f05094ed9301a4c3412bf9e44d314b5654c2ffc3794b7314a3b","main.dart_module5.wasm":"6d59331ed62bfa94d78014f16d866214316f4e7abb009b7f93110bda83de93b6","main.dart_module115.wasm":"f841d6e19562c28fa680506a7fcdf97a21ea306d9e6697f2a8e2bea985fb7899","main.dart_module85.wasm":"18b206ce336363b5e8d1e12ac2250d2d3f0d81a20d86de11ec09a0c6855026bd","main.dart_module39.wasm":"92a4cd7c09191315830ab82f956d85f4a40d6f0e67655196dffc1d4b8cbec89b","main.dart_module22.wasm":"7f063c36e91227cee17021faf866274402f2b566d3197b21834e610a6b32ef7c","main.dart_module117.wasm":"184debb735bb8ba15e2e9275c016b5f2e675dc112e860a6ce95d985871c49c7b","main.dart_module7.wasm":"675ddfcb2f953b3c52100735c809cb0e229186a31a819f10eabb645ff28924ea","main.dart_module14.wasm":"dc73a5e8c63d6657f7fbcc11bfb37b44e5e2e9dbdc3ccde0a43e1e8306a847f9","main.dart_module83.wasm":"854e974a3ae875ed19744e9b3266e7212de62af5d0641f36e22dfa9dfa8c85d3","main.dart_module36.wasm":"e80c8962f8075901424929864f6d72976df6bdcab257da96b88a195a20657658","main.dart.wasm":"71631cbb25781a149ed8a0a227634b4fa209a524a4622dc354ca9d3c72ab9457","main.dart_module59.wasm":"86ddb68ed393f4352d061ff4b8a195bd778ddbab2a1db85b953a1460067953ee","main.dart_module11.wasm":"b8341ff98412ae219ab1ed40388100532e4e1c422151ce0556235ad72b7eebe9","main.dart_module44.wasm":"18df4bf56711f7f5c3faf501b308087c189b469a3b31880de623abaa4ae77210","main.dart_module51.wasm":"69f6aaf7b770b0e95d58a68b2f89611d3b3e4e55d54ebd02345d1d7f0b9d4b05","main.dart_module4.wasm":"49f7643d981cbecd0325e012e8cadf8364a9c2eb708afcb17214ecca86949c29","main.dart_module98.wasm":"72c8a6836b677bfe6c3b6c26b9aeb078e524d1b687df1c17eb30b8575a266e85","main.dart_module32.wasm":"da935324e6bc98beaaa08eb455176fc7fd7efc4f6e98e2e9512f02367faae052","main.dart_module96.wasm":"8b89434660c6af7f3397e2197cb5bc172f198d0731dbcbfa47b0b0250b9fdb8c","main.dart_module12.wasm":"d290fdd361f2725ade936cb368e41b6db4098761f74df577ce4c535d7098c2d4","main.dart_module24.wasm":"8be6494bde799cd9ca7ae225fc4def957d264bc5e900ff4a2a176c2f4352d5f2","main.dart_module21.wasm":"0dec62d164195113607f5f4eaf97ec542fb750dbfc4fd951a60a47304380d7d0","main.dart_module75.wasm":"4cff1b458f9d84b9e892e8b300a26d597286b05bb7586406ab09c62ea0769e7c","main.dart_module38.wasm":"904a37869b33fa12d43724e73cfd7e4028addfa66f366a875719272cf9e170eb","main.dart_module74.wasm":"7e3d22384c5321dafef7d711c1ecca74c27c6f683a431606b87b6b3c4559fd28","main.dart_module68.wasm":"8e53b5e8b0b23de0ed8ada564b53e9c9a244735330534c17a930dea854aaac8e","main.dart_module3.wasm":"dc2fd58d052795f9f5f35b65ad755aa64cb498377db79e7111e1a8fc10862721","main.dart_module62.wasm":"6b3e564b3b70d87a0a4194c63afbbfce76fdef2ac8ed933174f28ec228b28b98","main.dart_module52.wasm":"1b2ab338008760cfa21773cc76f0153a2f491354e79f9d90c51f1f9d17e67544","main.dart_module27.wasm":"2b7ecacff74fd18ac63c8c46ded0e8cbb7d8fcdd5b55bab6bf3e3b3a9091503a","main.dart_module17.wasm":"f36797d3d63421b9734482baa7b081b7a1b8b97da45689832b196a0c0c1ab0cf","main.dart_module72.wasm":"1661d53c63590ea4ebef881488c734f40fa732ebdb1a7014c79b3aefdf8a4bf4","main.dart_module56.wasm":"35424254be78ee7c9db9c01fbc7f651cad4c8c06cb9e91e5921bb3a4fb95bc5c","main.dart_module19.wasm":"9c424e803cf386fb45de03fe11fbf2063773b6d7dc8a508e12b627768d774b75","main.dart_module110.wasm":"79c6f1ecf8461c46bd0dc24176bf2f437e721c337f76e69437cbe033a39831ff","main.dart_module58.wasm":"4829cf323c72970ba3d40c42758d9c0fb4d63d61e2c416b5770d428f4b9bbf85","main.dart_module79.wasm":"40548f87dbb864730971e6b6b581a046675f15f43ff3ccb26da90a917e47fae4","main.dart_module31.wasm":"4d739e07c98cf95a2a3a2c187ebeb76eef706eb7f6d9d301a8655fc9051fa222","main.dart_module15.wasm":"8bba77a677e286e3fb4d2fa973444955a6f20972b9d807d48c7e61524377b52d","main.dart_module26.wasm":"1e16e1202e8b1868bae3944ff30b90b5d327aaa0410b9c3579b316435b591ccb","main.dart_module64.wasm":"b52996c59d7ed02709e7dbe82a168be9823a3f20628fe3f3245d2bfc79263c10","main.dart_module114.wasm":"18e9e6c3884fa7f96c8c153fbdbb2cacda9088427437d1fe8bacf37b9bbb4465","main.dart_module125.wasm":"352f7fcc70d2fcfe4b850ed45304f8d1db37c5215f33546114b6f7b8e07d3850","main.dart_module29.wasm":"da483eb4ae565b2db7dc56154c79421e8b733bf0dd4519b6bd704757830bae0b","main.dart_module119.wasm":"745ff1db14dde80c2d44aafa786dd110df941bc3e05380be657c320fa60d6c0a","main.dart_module37.wasm":"71f38ec0e551a24c4ca3462eedc7754bac828d2fcc218bd7d70c90f37108a7f7","main.dart_module35.wasm":"42686ea1e3ab8fd14967b894a03a5a068d2612abf5a8f8c9ceca48fa8fe931cc","main.dart_module93.wasm":"089635b1c4054d32f78f45bc55356027a2a7c81d387ae0a4c14502ac27202514","main.dart_module43.wasm":"a9ff4bd9a2cfe150fe9b73b1ab7c3d4a75cf331901d597d0b08956fc167d55cc","main.dart_module65.wasm":"8be5086f237af698a2670085d755527c921791088b4e0350ea0e3ffbe13c56dc","main.dart_module34.wasm":"80763d27d1ed68abe306e4b44b891821adc9b1a29883e3d0d02a2594d1ea9033","main.dart_module105.wasm":"17c624dadc676498ade0578db90d479fac722906925cc920a2bfc2324c7ce40d","main.dart_module130.wasm":"88bf40fc63ded446237b23bccd8b0f1c64e45a9eaaf275c9f2b8e4dc413bd251","main.dart_module90.wasm":"a47ebf2767b838da5fdbb3e86228cd44a0d1ee01ba6eaf83d0f1051ddf9aedd5","main.dart_module1.wasm":"a340b8fa861ea9913e8c1bacdbd4641423cb17e9126b5e799d793b77d6850e8d","main.dart_module55.wasm":"4aa9d6396ad5a19bf50d05f6bbbab3ab5c467fa5f6277dafd17281290d3346cc","main.dart_module106.wasm":"f22d938d3d99d9a193e0923da80ec0ea603815ea374b20b836181aab33bf4048","main.dart_module78.wasm":"b23d9ef853ef8e2502e83dfa620c8f677e89049d3350ae797a3b23faa1bfbd11","main.dart_module113.wasm":"48c968b28cf39587c605e9c531f5a95f7fe1429a0d6f58f45880b472b88e2855","main.dart_module123.wasm":"7e1d4bc0c3f287ea00c8b20d741a43793c449ddde3d75d49bf687010639fb9b6","main.dart_module54.wasm":"0e7ac14a4a6cf26145540292ec30eab69647a4bab7fca27bd498065a11587000","main.dart_module122.wasm":"1029d85c7c8b64c08ebb6ac9f092958e007c98d89539d6ba33753a23c1c2903f","main.dart_module33.wasm":"f713e2f0195d68651a0941ea8c01fed6646b7910b00b48719f02fdd2d5f4db4f","main.dart_module10.wasm":"aba9e9c8520a7a9e1c99834ed91c2abef11af1ff691221a2d590db035e559e45","main.dart_module45.wasm":"b1997b9b1c8caaebe07b2a95ab39dc1d70d0d0bf4ba03b21c132d3932742dd60","main.dart_module102.wasm":"14a50748953eee5d6c7f81203d862cd8e7e1ce7212e003aeb814a7e23f971ecb","main.dart_module49.wasm":"2745e2ba2bfd9705a3d048a1dced4caf398a37ac0d9bac87cfc77cc6b292c0da","main.dart_module9.wasm":"9c6ed453c35aab2fbd4ef39b85d0e6316cf4e3a3970e08314f5b5e3e98161573","main.dart_module8.wasm":"95b94d3b314dbd67c024147d5023dcafd97ac699e1cd19120c237d86ea438988","main.dart_module71.wasm":"c9d41a5c0e5e2e98455e5eea5e543f13ed6063796d361e4285cd15a12e10b5fb","main.dart_module128.wasm":"c803e21d2c679b516a1d15b1dba3eff4c0d6031f89e678b2ab4a6c6ab0f089f1","main.dart_module61.wasm":"d546c371b1b74011c12e00c09d86f7d78f3710874e2cb618b356ffb9e89d1ecf","main.dart_module131.wasm":"3500257be9aab86b3aafd375f02659f023cfffd0a356dd8704c58a5a0103bbfa","main.dart_module42.wasm":"56c4d9d564caccc643186e0fd46e010f641edcf5a8d9a443ce43fe93ce3346ca","main.dart_module108.wasm":"245619b43a40aaf3bb9d602896f9486fb8460589ff8e64f9e9e19ce8b97b107f","main.dart_module92.wasm":"e88302cf1daf23c4c95973d58485e17f5d1b0da0314ea5a70b0421acd264b848","main.dart_module84.wasm":"36cc5372e954971e1045b05cf7b8e2b86ee2b0abe13e365dc1a0f5539901a710","main.dart_module2.wasm":"23d2b27c01f56cf1710bfe289532182e73823be16e39e6d60d097da5610d7218","main.dart_module94.wasm":"5bd3f3849598d17e21cd9fea8eb9d05c5423df6778f9c6a98b86e44517c3ec2f","main.dart_module73.wasm":"03f9b4d88106a8216c5ccec299f085a72bc6694be76881fd24178ed7e06bcfa5","main.dart_module107.wasm":"c0752438bfd2f6a22b90c17c146e9dd5d7fcebdecebe4abec76ab451bd48379b","main.dart_module28.wasm":"1fa16602730b807eff6eea38937af8ed530a922c94f91029d6ea431dadd0aaab","main.dart_module30.wasm":"38c205ff53bf6bf1e6060c9bf05e0b5239aac6b5f79b19ac18fd4f8c1e54974a","main.dart_module76.wasm":"e95e11f64843499c2ba8fc76ece7aae23743fd62f826f2f4f9317914bc01782b","main.dart_module124.wasm":"6f52b56ef265ac85729045b59221690aacb963c20cc0ddff856e7c1b0e1b00d8","main.dart_module70.wasm":"09a017301387ef484f3334932d1074578eff6ff2d81784482e2d83c6ab22fff4","main.dart_module121.wasm":"ae1ed5f4c7c5b68f86f4f16bf4886224f2dcf574dc3ec11ea80cc177517a0382","main.dart_module23.wasm":"62f926b58097d415771b1c24def2f4a9766edcd78be407a797fb3a57b00e1e4d","main.dart_module81.wasm":"9f4c8a2362f666c2fb9ed7c9e221216c1361e860da21c412ae98cdc76167858a","main.dart_module18.wasm":"2528e28c2f9a3c12deb1beaabc8f2d29185d8daf2c85cfa05c4d816470ef487d","main.dart_module69.wasm":"77b036eb7268ff8567f99c7fdeb9be6f39957e9b8c1cca567df4c76878e79e4e","main.dart_module88.wasm":"aafe91f64dd765f87a103c3c1048168a478439402defc42aac113e7066a348fe","main.dart_module87.wasm":"551f8f94d6a9e99924dbb126a26fd17f746fc40b72476aba3b49cc4b407525ec","main.dart_module50.wasm":"8ee5bd815ed88227ede0399788e12e3f25b0cd1b940419f2d29ca4b329414428","main.dart_module41.wasm":"b477f8053ec7bc7120633fcde8b12196f1a138f8cdb964dcc4c858a26d3c7c16","main.dart_module86.wasm":"5694def6435e79e377a46af5fd5abd3402ff9401eeeeaf49a16f86d6f23dc684","main.dart_module126.wasm":"2bd27724e55835efcdc2d25e652398130ee9809120550ef705c3c67d040f3a3c","main.dart_module95.wasm":"c14d0fc7031a244b2ebe1951b7729d9250f3cdf839c50d64c197f458fb0eb22a","main.dart_module97.wasm":"8dfec2b5ad678e8cd06e29ebec708bd5c2435f3b1623f835036cc7c9f23349c1","main.dart_module129.wasm":"5736d19d156eab184279f3c24cb4e6a0c9ea6cc69a80bebea71934dc5f46da11","main.dart_module120.wasm":"822e130449084b1bda7c434e0609e1532638a4c2e125d8c90f0172dfeb520fbb","main.dart_module100.wasm":"bebc999375432f2bb658c2a160aa00624e86405dd8338d7bfd8479b38c512d54","main.dart_module101.wasm":"545a5694c1a2348eadb3e23e51b714ef9e367d225da1bf50e416645f765ced60","main.dart_module112.wasm":"01e92edebe06f04c8d3841c6d8bc8bf0f4ff478e8dd177e6abf2db712e3498fb","main.dart_module46.wasm":"bb3b79a291b92639ac9910b2f99885fab673b413f003639d85ccaafb34f84a07","main.dart_module82.wasm":"b6b12dc31b61226a0909d0e10d3cf16e3b7bc50d0fd3c6f4fc7236a06dd9b883","main.dart_module104.wasm":"0b9e97a1ecc84c741cabcc0e2d51f2ad2278637f4129abacfd140455339f2595","main.dart_module48.wasm":"7261fa773542263e5f4d3705afe420aa0f94f9c60ceb6a9244c6cfb37d0aa878","main.dart_module103.wasm":"d50a75eb2f5c16a5f7a1f9d57e14e29a28b5f918765a2678ec9ddd525d2b450f","main.dart_module63.wasm":"cf749aa914ee9d441b74ed7c1c82c5fe8c939e2f3b746f0e4aabfc4d301100af","main.dart_module91.wasm":"758fb77b7c48c3d19eb040ac1f42f91f5e94ecab3e47e13d83522ae0c5d25f5b"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
