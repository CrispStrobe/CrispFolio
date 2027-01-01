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
_flutter.buildConfig = {"engineRevision":"9cd60c2018612c4602571f959abc20236181c996","wasmHashes":{"wimp.wasm":"ff8c68c4930436f8b0e9e18d75e8dd643c4f0c6fc26acb52de6ed7196b05d113","skwasm.wasm":"eee8d9962314004a929380cfcc44ccdec7319710647529265fb9abd3a05cc2a7","canvaskit.wasm":"f3c2ff164f324217ebe1d84900110e425c0195fc63f34e8b58de842a047e0c1c","chromium/canvaskit.wasm":"e269e717aad848981ed07db8573b4f7923ccd557d2e696f2944f541f4ff3df9f","skwasm_heavy.wasm":"7f038b46cf04e0237a80a506cfab62af7195d487a4a00949c99274737a88373b","webparagraph/canvaskit.wasm":"01f0337c620a2afe20b92578ab5ec8db8e5bb6eccdef751d30bac9d1d683988e","main.dart_module91.wasm":"4b3076114da58374b5269f0788ec9e5ccce1a6fb3f4e217a0c9600165028289c","main.dart_module124.wasm":"b4ee8bcd2b4228ae9254245e73e487f45f86e1650520a5d59972b15acfbe4eb4","main.dart_module14.wasm":"58dfb11e471ca0c22cb2d5789c3f72924567144e9eec4469e05cdbcc50ebc85c","main.dart_module35.wasm":"edc04633f60b97c6dbfae8476283068ceecc138e77fa9d09405ddafe90a55e24","main.dart_module128.wasm":"08ef0ac0e2de40e58651714cd62f52639fe0c6109875218b13452b6e5e596bb1","main.dart_module86.wasm":"f5e00a594b3bc7dba0ea6eb3b922ad220bb8e649ab28a826c62ea2ca3279e907","main.dart_module90.wasm":"d8c9962ab2c45653b37e65942b256318017a4ea0ed452834e6061d524f01f021","main.dart_module89.wasm":"bf56ade9296941563ae5e1bc1c7f6e140f47671e23ef9fa3fa4252bd43c69804","main.dart_module111.wasm":"9c883044d08b27a68ba1703b8861d580f1240b0956dce67beaf62c8b13c8eb28","main.dart_module46.wasm":"8a138d585f0dd5233ac29fe76227e827e39aed07659da28da4ca245ce62317ce","main.dart_module42.wasm":"1a66f815f2a8c34f3a806b139c94fa8acfebe1e3f58b3a4e7f1a1e5e0ba1f5fe","main.dart_module54.wasm":"82daaa3aec2fd579faae57bdd6c4cc2e9d819116bfddc9e6ea7afa592f717754","main.dart_module77.wasm":"c3704efdec79bff8a6cf6f25c28c8b2becb27e1a5a6ddb434b288ab0043b7941","main.dart_module78.wasm":"bb6500fb29d7467174696a08ac52ae2bd9d4766fdaa20390fa46c979288d30ee","main.dart_module126.wasm":"31eade712d835048ed0d87141139d316c649a89cdfed506dc28ea5778b43a9f4","main.dart_module68.wasm":"d55675122c33e3d846e554fe59fd5e476b8b5059b4dd93e7b3abbf8584f6b478","main.dart_module39.wasm":"c30460f9b0f7dacf4d6c4e14b344c8ec990f125517eb8b5eb98d12f1dcfc8590","main.dart_module59.wasm":"45b1234cbf3164c9d7e244b53fa18c5a6f0737af92e38a75e2c009111054ce16","main.dart_module104.wasm":"5961f858b5a20a964c2bade2149165f59aae43eab594c78715b7ca2393e69692","main.dart_module123.wasm":"f6dfe8d84dbac29121035354cfb6b09ee0a8a1874df93562691c439ab3c9f173","main.dart_module119.wasm":"eaeb1a4aa48c129e174e327bd07568cde98683292acc9830b16220bc8d1cae12","main.dart_module37.wasm":"ab2cb193b2125672a361c065c46fbb29baf2be4d3a1403956b8451d8e60354c4","main.dart_module2.wasm":"09ca327d4106498c5bc5d96102d41868b8350f7d18c8144fcbf39012a75fd233","main.dart_module117.wasm":"5ed5a1782bb0e808c911f224ca9a3a1e12b6d227cf822dd080d05696630ba76c","main.dart_module7.wasm":"07346b85ecb8d46d60ef69f3e730a5e66a3f63a3db89b4faa3e69d8d6f2828bd","main.dart_module61.wasm":"bb0f31c36d52ee940a0d60fd160b932da8d629701181707913408b55efa207bd","main.dart_module74.wasm":"8940649b87f226fd3809dd19796e5166012290f12e798adcfd36bcb7d9975277","main.dart_module95.wasm":"2f0a322c7fbefda48eddace710f9778d4f8e88705681170c649040e3d5d07bad","main.dart_module17.wasm":"4034493a73b44b0556d8a332974583e4afa5cdb90386e0f0dafae6de162ca28f","main.dart_module85.wasm":"ed02896589fb28c2a02ab5887d66fb537077e7743c379f0b157b14f251523527","main.dart_module26.wasm":"52abf2f1a9ae305c66d012458e88a1943b05d2709791dffef7f4c5ffb9963371","main.dart_module40.wasm":"f69e160c07f64cb05b7ab0be6c2d021abba677f8a81237feaecbc324a20a0cbb","main.dart_module116.wasm":"0a2b79d9ecf009c8b55bb0a59d747a9928b52d23726d431dcae110bb1c3650ae","main.dart_module32.wasm":"01fd53283c8a092b73da8306c85c2149c4abdaccd85ab9a2deade41973d1efc7","main.dart_module98.wasm":"91f2aa6568bae6c533635043d289b2220f2d16a3fb9ddf8f6817e78e2d4c18d6","main.dart_module1.wasm":"bf2ec730712b1f9bfa9fb5cc981e7a956b63a3e1f23de8e1fd94fab7e05a409b","main.dart_module109.wasm":"6aafc834950d0a404e82e6976de6f51d8423e5e5f5c800b2191de75298487b4a","main.dart_module62.wasm":"1618166596a2a59f275e3fe63c742b1d76ba9593d2b6d33ea2514d7eb16fb05b","main.dart_module27.wasm":"653f41e01d311b4c5a44487a3af897bc2cc8f3be3f9c9fce2412008ca618a9a6","main.dart_module115.wasm":"e22c444974b427d04fe25b08234c284453b5e3b361a85dd7b920c22613776eeb","main.dart_module56.wasm":"8f8f764e12bf2e08eedb317738db251b791fa6cc6b35cdb2d4557bc9d011e8e4","main.dart_module87.wasm":"47400168a2101d236788c6c86dd3ee07195bc9b9ec50be94ce69bf5f7921de13","main.dart_module6.wasm":"bc6e410f6c9782b4484368c4416645d4c8eda9c6ea1adeb7584132c6997d5819","main.dart_module45.wasm":"a22441fc874d8870c37ef48bc461b2a2a474cd53dbe3c6438814bfd006f68508","main.dart_module100.wasm":"0fc717ea51774897ab76d8e4bc1e4e67a89aadc34838e8fff8e6183bb8813053","main.dart_module113.wasm":"7b2fc578f98854c68a4c37865c0b28dbcf75cf0c2f515111e2862f2eddacea06","main.dart_module82.wasm":"680cc9dc564d342038145ff03da9cbbd9eb760cc89fd8f3388159d0688e1c942","main.dart_module25.wasm":"cfd1b39bbcadc1ab1c7a540c5799a76ea842477a7989ccb380dc49a98d92c17c","main.dart_module81.wasm":"30cde59e1b361c48bd6b4ead0628dddc20acd4a3026946ca1dff2ef9da06b95f","main.dart_module51.wasm":"fd207f29ab401c3b05746bd4a803a608ed900bba7d1c9023220968ee35b083a6","main.dart_module43.wasm":"c8251f72aac095801c3da3038fd75aac635e32c4f0002646a4180e2d14318116","main.dart_module4.wasm":"48987b126fe0f1dfec774d019fc24deedcc238cd03fcd611914f3314f5eb1dfe","main.dart_module49.wasm":"c71c0adb4a9e5dcc71ec7872d7c14c3b5da164b1d020902979e251a108a0c456","main.dart_module47.wasm":"5e56d75be26c96b853c7892432d127917f5e45681477c897e3f4ffe3237cfb00","main.dart.wasm":"67975e1b6b8bf453420a1175a3bdf857468b905bda9a26b4eda377e2dbbcd2ed","main.dart_module12.wasm":"c2eb2e3de95a9e2385a3cf2476775d04d557d6646b3de75a0e19eb8f80971c96","main.dart_module106.wasm":"d32dcbcc6d0f310eea16160b3e48b9798dc152cef6afef4d9788f33f91124974","main.dart_module22.wasm":"cb2546346b6246f2874228acaae8de6db1a49fc7676794be821c37b1ebaf4d0b","main.dart_module105.wasm":"39ce2e0569b0408e67b97d4680ac652b0370cad94b3f4d9c2e47eafbf8cd23cf","main.dart_module3.wasm":"f007387b71c6f973635669b2284d38d64b61c9ed41262199f00b1f66ef7e7cf1","main.dart_module121.wasm":"ec3d2f36f63638e5cd61d5c49f63aa6f1c0c8cffeb4e9fbbeaa419bb87ff9c39","main.dart_module94.wasm":"a1ac3e0c50da02d7f20cb7bb52d40889e0f9cf5b80662ec35a3a241297393cb8","main.dart_module8.wasm":"4aaca459f169ff8bb52793822a0a3ee5952328c4042ddbdecda9a9025501eca1","main.dart_module108.wasm":"0a235e5afe25e2e55f7d4c8a9e571ae7d228d9fad16819b7cdb64076d98329d0","main.dart_module118.wasm":"48ce74a6bd9b353e9ce567fa3508428dc6c967f366c55c3bad735a5bd0c09b14","main.dart_module33.wasm":"7bdce047df49de9985b1786e44236ea9865889164fc8da61d0b9507ed6487be1","main.dart_module31.wasm":"bb587b1231d6edb3ded1156cbfee8bd98d49cad959098149dd12af14b6276b8d","main.dart_module130.wasm":"dac2af6f9e22c0cf98f83f80d53019310067ac69de29eab7166d385f9d568f4f","main.dart_module58.wasm":"4b617fe43f15af01fff37dcaef1d32f74ae04064d57ea4ccb22b97ca45ae3513","main.dart_module103.wasm":"2c58838535cc2cbd45eb056e8e27b2a39b9a14337b2956ed815ae9a3f0dd6291","main.dart_module69.wasm":"74b7913b7d6582fa40b11d063385ba842085ac973a1d1287f7f5251ca117744d","main.dart_module70.wasm":"2aba68e54322ba3b27a745708d455ce2ae33051769c8797ec0e85008c8208ac2","main.dart_module11.wasm":"530b15ddfd17939c306d2f32a124891bd5ded9661fd9daa42a089c8091b65106","main.dart_module38.wasm":"df43a293725d554ec6bdbd77ad7fcad0431fc78b2523cd72374d23e4281b1e78","main.dart_module102.wasm":"33c3abe3a1a52141cfafdcc6f752c1dc7682c4c0875a695209f76c666c96f015","main.dart_module75.wasm":"0aa3777327740bc46e9e58532d72786d76c0081ef7f6eb3db45cf1f6029a72ab","main.dart_module120.wasm":"b870883c34cbbadcdcd8fc88a574fbd368869b915b2f47f1ff9e2c639f707404","main.dart_module110.wasm":"33763f852a3f95b1a56578c28757887b43b083bb7b1bccc5e595fb476d322e33","main.dart_module65.wasm":"03053b04fbc269015615725f84d1835d8be134016b5700c47f42c811cd914336","main.dart_module63.wasm":"89eac750fabeb646d21b65ee3ca4e929eca084314dcc00325d4a0083d56e2ce2","main.dart_module107.wasm":"629f1207d7d14768b93734677270b9a25f5dd458e3b1b4b3f3d752afa0c89835","main.dart_module122.wasm":"aa1aeeb6ea49f8f58e8198aeb739a9d6c1b2b3d40efa4e0de16588623352aac6","main.dart_module21.wasm":"8105f3b669ba98e3d5fcb227dfa9139c6e91569e85a614723b83537b38757634","main.dart_module76.wasm":"7b9a2da0c763c6479951eb365bcc2ab33bfc7ae7f7f649462846b0d776d6c590","main.dart_module52.wasm":"2191735c7699ca3558cb140d646013ce4c15121fc2c463ac49c8bd327552107e","main.dart_module112.wasm":"d3e2ee861d9a4c8ed0648e7e34134b13721f3116d9b4610d5e2a6993181e26d0","main.dart_module99.wasm":"34546e989ae74713a679089665313192bf1796bff4af64250dccb9fe4a23b58e","main.dart_module55.wasm":"51f7c5068ce8731bacc11ee0d1fd7dc0a77e6ae47220adebd90e26b777c6b1c8","main.dart_module18.wasm":"233abe704bce66abfb67624e9392b938c801cdbec7daa835ffb9fe2e80c5b9bb","main.dart_module41.wasm":"7ce3f1a8b881c0f815d18769dbbc150f0a3ad436c97832bb85032335602974b9","main.dart_module80.wasm":"c03bc154a3cb4581e50a0f0000ccfbb26ddd0d9211c85e193c87084628f4babc","main.dart_module10.wasm":"71a48fac132373049a6216986c08b328427b79b139a36bf3f7dd5b8eb1cd754a","main.dart_module84.wasm":"a584f43b832def27564cca057ef73b02374299c324179f9a8e46a68a168b512c","main.dart_module53.wasm":"b8691d6d556637d95863e742e5d3ee8bf786cf4d82a46a97d5fdcfd35dae5bd6","main.dart_module9.wasm":"4affe1e89ce3c3060b385496f95d3fdfb7b8a566c425a9aa980012dfb3ecac7d","main.dart_module50.wasm":"c485487922ce122f1edcf8b0428e89943b084adc2c56f1b7456e299c7204716e","main.dart_module64.wasm":"1608c1ed814912e04c87ef06ff256a91e4d5f4969cff71d22cc866dc16d4e06c","main.dart_module57.wasm":"986f3007b7a26e55a2d3196366426462956e9a20de91cdc3d311e7e4791229e0","main.dart_module93.wasm":"478bafd29a19998635ec969416deafab6e0d8dd57880c79c041c526431550221","main.dart_module72.wasm":"c001e68d8a61f184bc92ac77bbf10a71e25042a422037e0cd73677ce453af974","main.dart_module66.wasm":"2f31cc75cf71b387adb75a4703a318840ff92f321ae320a684e716206701212c","main.dart_module60.wasm":"f46e1faa44ae1df175a23493a229cddb1faa24ff03d44e90b7e783363f9ef364","main.dart_module28.wasm":"00836ad68fa795f4c19fe7f5d8610c5ec4006082dfbea8997fa9eb3825fa952d","main.dart_module73.wasm":"066bd6d9c0e3850c28c22854393e12ddf20e0c69e6b74fccb2cd99e68491ee96","main.dart_module129.wasm":"d1ce75a269e063271b6a0f4f6ab384978ef06f7cc7058fa5c91f7a9d1a3fab1a","main.dart_module101.wasm":"08b9ebd06cb3c63a595db130d66039d603d59bd49a59d0775e16294a0cad9704","main.dart_module30.wasm":"51c49d28d3003d9c465c30f09e011fc0af7203498e436fa94eb23105a6f961e4","main.dart_module29.wasm":"85f0fc0bb8f1f8aa145a18a446993b079e595889267db850da51b40f6cd32b3f","main.dart_module83.wasm":"860e5c12264b0a44ff03124782266e6039573f8e3645f05d833fb1ac39aab701","main.dart_module5.wasm":"73b1419bbc84ca24bffd5c396b64a8fce047747ef4256ef0d0f3f02f02110382","main.dart_module96.wasm":"9874a230ac787f612964b8d49885d4ae52b3ab991b2807db5e2101c1de10b6b9","main.dart_module88.wasm":"013e587dcfdcbffea0d642d33f8b64478920ed09b6fd303d98f1e7c0d341dd59","main.dart_module23.wasm":"24d387dbfb6acef719b7808f3822741e63e6ef8500faa20893a910b8fb55c0ef","main.dart_module125.wasm":"23de4ebb926738ed1bfe8c985da8596d020eb703e7ca1b2efafdc7c21d745ba8","main.dart_module71.wasm":"fce75a910ed9d450737ec944d0f44dc607ff18641799b55b11b0fc9436049b60","main.dart_module79.wasm":"a573348fd485928fea2af9a2e2d29a9feb8bb17f7c38c87a8f1905327cfd78ba","main.dart_module127.wasm":"ce659c8bc5d2303e23862f42ff73e3e7521efa770931a6b5eb4f1c8781a50dc0","main.dart_module44.wasm":"c8b00cf1a21f6f8f8ed38df6e1fdd306117dda5b958b8e25c6399201b2102e9b","main.dart_module131.wasm":"d30b347618cecce45f43056ca0595e9bb309e76ff0fb25175e86be7a8396391d","main.dart_module20.wasm":"ef44af6930fd10d61827471d02d9634fe052b8e09f79aa5f86e77037039fdb80","main.dart_module13.wasm":"377f2efbece0e370ac27ffac93f20b84f20d876e45700dc0e57c3ee4ba893907","main.dart_module92.wasm":"9a9e8e1795b66bd5fb843812cfc55e53c9e1ec72348b4239f201c1bccd484633","main.dart_module36.wasm":"3cb557f9dd4a6f585291d7a2c1046141694c4caf7d416a389adcaa7d5e021798","main.dart_module34.wasm":"7ce84b42a2529a4685e449dd5f73f38d4393f6d7858610674f412731df11a919","main.dart_module24.wasm":"b4e2a5b8323096fd2f471405f658d9570c156b5f6dccbe97e43b62ac20350b4f","main.dart_module97.wasm":"0549f0cf2156d1154491d7d4d4f22f886b692a81d0e8e88c962a0ea3bc168bc5","main.dart_module114.wasm":"2c339d765758f4e5f0c26b529c56324a1e2d9a8747af749398f1de84cf237652","main.dart_module48.wasm":"6051254e1edb1b39ad4f5f90d34f0c59d7298029a42f3e0abd44d13e528ffde3","main.dart_module15.wasm":"1690576973a654cc84015a9ed98e59d8d50683719c926b5e81c7ddfcd76b0df2","main.dart_module16.wasm":"5afe935363722d2c84f06d0b61843e842d19eac4ecb05507f863da23039a653e","main.dart_module67.wasm":"9b5699641b42cddd096594861227d95776af9c9bf1e2053800fc830f1450f376","main.dart_module19.wasm":"64fa051dfce0237083f68ce8dfe8089c1f37d09199cd38c685ebafb6f399a6af"},"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}],"useLocalCanvasKit":true};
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
