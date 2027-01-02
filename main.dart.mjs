// Compiles a dart2wasm-generated main module from `source` which can then
// be instantiated via the `instantiate` method.
//
// `source` needs to be a `Response` object (or promise thereof) e.g. created
// via the `fetch()` JS API.
export async function compileStreaming(source) {
  const builtins = {builtins: ['js-string'], importedStringConstants: ''};
  return new CompiledApp(
      await _compileStreaming(source, builtins), builtins);
}

// Compiles a dart2wasm-generated wasm module from `bytes` which is then
// instantiable via the `instantiate` method.
export async function compile(bytes) {
  const builtins = {builtins: ['js-string'], importedStringConstants: ''};
  return new CompiledApp(await WebAssembly.compile(bytes, builtins), builtins);
}

let _isCompileStreamingSupported;
async function _compileStreaming(source, builtins) {
  _isCompileStreamingSupported ??= WebAssembly.compileStreaming(
    new Response(
      new Uint8Array([0,97,115,109,1,0,0,0,1,4,1,96,0,0,2,23,1,14,119,97,115,109,58,106,115,45,115,116,114,105,110,103,4,99,97,115,116,0,0]),
      {headers: {'Content-Type': 'application/wasm'}},
    ),
    builtins,
  ).then(() => false, (e) => e instanceof WebAssembly.CompileError);
  if (await _isCompileStreamingSupported) {
    return WebAssembly.compileStreaming(source, builtins);
  }
  return WebAssembly.compile(await (await source).arrayBuffer(), builtins);
}

class CompiledApp {
  constructor(module, builtins) {
    this.module = module;
    this.builtins = builtins;
  }

  // The second argument is an options object containing:
  // `loadDeferredModules` is a JS function that takes an array of module names
  //   matching wasm files produced by the dart2wasm compiler. It also takes a
  //   callback that should be invoked for each loaded module with 2 arguments:
  //   (1) the module name, (2) the loaded module in a format supported by
  //   `WebAssembly.compile` or `WebAssembly.compileStreaming`. The callback
  //   returns a Promise that resolves when the module is instantiated.
  //   loadDeferredModules should return a Promise that resolves when all the
  //   modules have been loaded and the callback promises have resolved.
  // `loadDeferredId` is a JS function that takes load ID produced by the
  //   compiler when the `use-load-ids` option is passed. Each load ID maps to
  //   one or more wasm files as specified in the emitted JSON file. It also
  //   takes a callback that should be invoked for each loaded module with 2
  //   arguments: (1) the module name, (2) the loaded module in a format
  //   supported by `WebAssembly.compile` or `WebAssembly.compileStreaming`.
  //   The callback returns a Promise that resolves when the module is
  //   instantiated.
  //   loadDeferredId should return a Promise that resolves when all the
  //   modules have been loaded and the callback promises have resolved.
  async instantiate(additionalImports, {loadDeferredModules, loadDeferredId} = {}) {
    let dartInstance;

    // Prints to the console
    function printToConsole(value) {
      if (typeof dartPrint == "function") {
        dartPrint(value);
        return;
      }
      if (typeof console == "object" && typeof console.log != "undefined") {
        console.log(value);
        return;
      }
      if (typeof print == "function") {
        print(value);
        return;
      }

      throw "Unable to print message: " + value;
    }

    // A special symbol attached to functions that wrap Dart functions.
    const jsWrappedDartFunctionSymbol = Symbol("JSWrappedDartFunction");

    function finalizeWrapper(dartFunction, wrapped) {
      wrapped.dartFunction = dartFunction;
      wrapped[jsWrappedDartFunctionSymbol] = true;
      return wrapped;
    }

    // Imports
    const dart2wasm = {
            AB: b => !!b,
      AC: Function.prototype.call.bind(DataView.prototype.getInt16),
      AD: x0 => x0.devicePixelRatio,
      AE: x0 => x0.documentElement,
      AF: x0 => x0.clientY,
      AG: (x0,x1,x2,x3) => x0.replaceState(x1,x2,x3),
      AH: (x0,x1) => x0.dispatchEvent(x1),
      AI: (a, b) => a == b ? 0 : (a > b ? 1 : -1),
      AJ: x0 => x0.close(),
      AK: (x0,x1) => { x0.onerror = x1 },
      AL: (x0,x1) => x0.appendChild(x1),
      AM: x0 => x0.speechSynthesis,
      AN: x0 => x0.rasterStartMilliseconds,
      AO: (x0,x1) => { x0.loop = x1 },
      B: s => printToConsole(s),
      BB: () => globalThis.document,
      BC: o => o instanceof Uint8ClampedArray,
      BD: x0 => x0.height,
      BE: x0 => x0.computedStyleMap(),
      BF: x0 => x0.clientX,
      BG: o => {
        const proto = Object.getPrototypeOf(o);
        return proto === Object.prototype || proto === null;
      },
      BH: (x0,x1) => x0.createEvent(x1),
      BI: (a, i) => a.splice(i, 1)[0],
      BJ: x0 => x0.height,
      BK: (x0,x1) => { x0.onabort = x1 },
      BL: x0 => x0.click(),
      BM: (x0,x1) => { x0.rate = x1 },
      BN: x0 => x0.imageBitmaps,
      BO: (x0,x1) => { x0.crossOrigin = x1 },
      C: Function.prototype.call.bind(Number.prototype.toString),
      CB: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      CC: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint8Array) return 1;
        return 2;
      },
      CD: x0 => x0.width,
      CE: (x0,x1) => x0.get(x1),
      CF: x0 => x0.changedTouches,
      CG: o => Object.keys(o),
      CH: (x0,x1,x2,x3) => x0.initEvent(x1,x2,x3),
      CI: (x0,x1,x2) => x0.insertBefore(x1,x2),
      CJ: x0 => x0.width,
      CK: (x0,x1) => { x0.oncomplete = x1 },
      CL: x0 => x0.length,
      CM: (x0,x1) => { x0.lang = x1 },
      CN: x0 => x0.canvasKitMaximumSurfaces,
      CO: (x0,x1) => { x0.preload = x1 },
      D: Function.prototype.call.bind(BigInt.prototype.toString),
      DB: (x0,x1) => x0.focus(x1),
      DC: Function.prototype.call.bind(DataView.prototype.setInt8),
      DD: x0 => x0.screen,
      DE: (o, p) => p in o,
      DF: x0 => x0.key,
      DG: x0 => x0.state,
      DH: x0 => x0.readText(),
      DI: x0 => x0.id,
      DJ: (x0,x1,x2,x3,x4,x5) => x0.createImageBitmap(x1,x2,x3,x4,x5),
      DK: x0 => x0.message,
      DL: x0 => x0.children,
      DM: x0 => x0.lang,
      DN: x0 => x0.nextSibling,
      DO: x0 => x0.extraAssets,
      E: (exn) => {
        let stackString = exn.toString();
        let frames = stackString.split('\n');
        let drop = 4;
        if (frames[0].startsWith('Error')) {
            drop += 1;
        }
        return frames.slice(drop).join('\n');
      },
      EB: () => ({}),
      EC: Function.prototype.call.bind(DataView.prototype.getInt8),
      ED: o => {
        if (o === null || o === undefined) return 0;
        if (typeof(o) === 'string') return 1;
        return 2;
      },
      EE: (x0,x1) => { x0.textContent = x1 },
      EF: x0 => x0.identifier,
      EG: x0 => x0.hash,
      EH: x0 => x0.clipboard,
      EI: x0 => x0.offsetHeight,
      EJ: (x0,x1) => x0.createImageBitmap(x1),
      EK: x0 => x0.error,
      EL: (x0,x1) => x0.createElement(x1),
      EM: (x0,x1) => { x0.voice = x1 },
      EN: (x0,x1) => x0.debug(x1),
      EO: x0 => x0.fontManifest,
      F: () => new Error().stack,
      FB: (o, p, v) => o[p] = v,
      FC: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int8Array) return 1;
        return 2;
      },
      FD: x0 => x0.tabIndex,
      FE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      FF: x0 => x0.touches,
      FG: x0 => x0.state,
      FH: (x0,x1) => x0.writeText(x1),
      FI: x0 => x0.offsetWidth,
      FJ: x0 => new Blob(x0),
      FK: (x0,x1) => x0.delete(x1),
      FL: (x0,x1) => { x0.download = x1 },
      FM: x0 => x0.voiceURI,
      FN: x0 => x0.hostElement,
      FO: x0 => x0.assetManifest,
      G: s => JSON.stringify(s),
      GB: () => [],
      GC: (o, start, length) => new Float64Array(o.buffer, o.byteOffset + start, length),
      GD: (x0,x1) => x0.contains(x1),
      GE: x0 => x0.matches,
      GF: x0 => x0.pressure,
      GG: (x0,x1) => x0.go(x1),
      GH: x0 => x0.unlock(),
      GI: x0 => x0.stopPropagation(),
      GJ: x0 => x0.close(),
      GK: (x0,x1,x2,x3) => globalThis.IDBKeyRange.bound(x0,x1,x2,x3),
      GL: (x0,x1) => { x0.href = x1 },
      GM: x0 => x0.getVoices(),
      GN: x0 => x0.location,
      GO: x0 => x0.buildConfig,
      H: Function.prototype.call.bind(Number.prototype.toString),
      HB: (a, i) => a.push(i),
      HC: (o, start, length) => new Float32Array(o.buffer, o.byteOffset + start, length),
      HD: x0 => x0.activeElement,
      HE: (x0,x1) => x0.matchMedia(x1),
      HF: x0 => x0.tiltY,
      HG: (x0,x1) => x0.querySelectorAll(x1),
      HH: (x0,x1) => x0.lock(x1),
      HI: x0 => x0.disabled,
      HJ: x0 => x0.naturalHeight,
      HK: (x0,x1,x2) => x0.put(x1,x2),
      HL: () => globalThis.document,
      HM: x0 => x0.localService,
      HN: (x0,x1) => x0.getModifierState(x1),
      HO: x0 => x0.length,
      I: Function.prototype.call.bind(String.prototype.indexOf),
      IB: x0 => new Int8Array(x0),
      IC: (o, start, length) => new Uint32Array(o.buffer, o.byteOffset + start, length),
      ID: x0 => x0.parentNode,
      IE: x0 => x0.matches,
      IF: x0 => x0.tiltX,
      IG: x0 => x0.now(),
      IH: x0 => x0.orientation,
      II: (x0,x1) => { x0.min = x1 },
      IJ: x0 => x0.naturalWidth,
      IK: (a, i, v) => a.splice(i, 0, v),
      IL: (x0,x1) => x0.querySelector(x1),
      IM: x0 => x0.name,
      IN: x0 => x0.metaKey,
      IO: x0 => x0.getReader(),
      J: (s, p, i) => s.lastIndexOf(p, i),
      JB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI8ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      JC: (o, start, length) => new Int32Array(o.buffer, o.byteOffset + start, length),
      JD: x0 => x0.tagName,
      JE: o => typeof o === 'function' && o[jsWrappedDartFunctionSymbol] === true,
      JF: x0 => x0.pointerType,
      JG: x0 => x0.performance,
      JH: (x0,x1) => x0.querySelector(x1),
      JI: (x0,x1) => { x0.max = x1 },
      JJ: (x0,x1) => { x0.src = x1 },
      JK: (o, p) => p in o,
      JL: x0 => x0.body,
      JM: () => globalThis.folioStop(),
      JN: x0 => x0.altKey,
      JO: x0 => x0.value,
      K: o => o,
      KB: x0 => new Uint8Array(x0),
      KC: (o, start, length) => new Uint16Array(o.buffer, o.byteOffset + start, length),
      KD: x0 => x0.target,
      KE: f => f.dartFunction,
      KF: x0 => x0.pointerId,
      KG: (d, digits) => d.toFixed(digits),
      KH: (x0,x1) => { x0.title = x1 },
      KI: (x0,x1) => { x0.disabled = x1 },
      KJ: x0 => x0.displayHeight,
      KK: x0 => x0.groups,
      KL: (x0,x1) => { x0.id = x1 },
      KM: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      KN: x0 => x0.ctrlKey,
      KO: x0 => x0.done,
      L: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'number') return 1;
        return 2;
      },
      LB: x0 => new Uint8ClampedArray(x0),
      LC: (o, start, length) => new Int16Array(o.buffer, o.byteOffset + start, length),
      LD: x0 => x0.clientY,
      LE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      LF: x0 => x0.getCoalescedEvents(),
      LG: x0 => x0.maxHeight,
      LH: (x0,x1) => x0.vibrate(x1),
      LI: (x0,x1) => { x0.scrollLeft = x1 },
      LJ: x0 => x0.displayWidth,
      LK: x0 => new Worker(x0),
      LL: x0 => globalThis.URL.createObjectURL(x0),
      LM: (x0,x1,x2,x3) => globalThis.folioRead(x0,x1,x2,x3),
      LN: x0 => x0.isComposing,
      LO: x0 => x0.read(),
      M: x0 => x0.index,
      MB: x0 => new Int16Array(x0),
      MC: (o, start, length) => new Uint8ClampedArray(o.buffer, o.byteOffset + start, length),
      MD: x0 => x0.clientX,
      ME: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      MF: s => s.trimLeft(),
      MG: x0 => x0.maxWidth,
      MH: x0 => x0.arrayBuffer(),
      MI: (x0,x1) => { x0.spellcheck = x1 },
      MJ: x0 => x0.duration,
      MK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      ML: x0 => new Blob(x0),
      MM: (x0,x1) => x0.append(x1),
      MN: x0 => x0.code,
      MO: x0 => x0.body,
      N: o => String(o),
      NB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI16ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      NC: (o, start, length) => new Uint8Array(o.buffer, o.byteOffset + start, length),
      ND: (x0,x1,x2) => x0.addEventListener(x1,x2),
      NE: (p, s, f) => p.then(s, (e) => f(e, e === undefined)),
      NF: s => s.toUpperCase(),
      NG: x0 => x0.minHeight,
      NH: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof ArrayBuffer) return 1;
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
          return 2;
        }
        return 3;
      },
      NI: (x0,x1) => { x0.disabled = x1 },
      NJ: (x0,x1) => ({frameIndex: x0,completeFramesOnly: x1}),
      NK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      NL: x0 => ({type: x0}),
      NM: (x0,x1,x2) => x0.insertRule(x1,x2),
      NN: x0 => x0.repeat,
      NO: (x0,x1) => new OffscreenCanvas(x0,x1),
      O: o => o === undefined,
      OB: x0 => new Uint16Array(x0),
      OC: (o, start, length) => new Int8Array(o.buffer, o.byteOffset + start, length),
      OD: (x0,x1,x2) => x0.setAttribute(x1,x2),
      OE: (o, i) => o[i],
      OF: x0 => x0.pop(),
      OG: x0 => x0.minWidth,
      OH: x0 => x0.status,
      OI: (a, i) => a.splice(i, 1),
      OJ: (x0,x1) => x0.decode(x1),
      OK: (x0,x1) => { x0.onerror = x1 },
      OL: (x0,x1) => new Blob(x0,x1),
      OM: (x0,x1) => x0.add(x1),
      ON: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      OO: x0 => x0.assetBase,
      P: (x0,x1) => x0.exec(x1),
      PB: x0 => new Int32Array(x0),
      PC: (x0,x1) => x0.querySelector(x1),
      PD: (x0,x1) => x0.closest(x1),
      PE: o => o.length,
      PF: x0 => x0.flags,
      PG: (x0,x1) => x0.removeProperty(x1),
      PH: (x0,x1) => x0.fetch(x1),
      PI: a => a.pop(),
      PJ: x0 => x0.image,
      PK: x0 => x0.preventDefault(),
      PL: (a, s, e) => a.splice(s, e),
      PM: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      PN: (x0,x1,x2,x3) => x0.open(x1,x2,x3),
      PO: x0 => x0.loader,
      Q: (x0,x1) => { x0.lastIndex = x1 },
      QB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      QC: (x0,x1) => x0.item(x1),
      QD: (ms, c) =>
      setTimeout(() => dartInstance.exports.$invokeCallback(c),ms),
      QE: o => {
        if (o === undefined) return 1;
        var type = typeof o;
        if (type === 'boolean') return 2;
        if (type === 'number') return 3;
        if (type === 'string') return 4;
        if (o instanceof Array) return 5;
        if (ArrayBuffer.isView(o)) {
          if (o instanceof Int8Array) return 6;
          if (o instanceof Uint8Array) return 7;
          if (o instanceof Uint8ClampedArray) return 8;
          if (o instanceof Int16Array) return 9;
          if (o instanceof Uint16Array) return 10;
          if (o instanceof Int32Array) return 11;
          if (o instanceof Uint32Array) return 12;
          if (o instanceof Float32Array) return 13;
          if (o instanceof Float64Array) return 14;
          if (o instanceof DataView) return 15;
        }
        if (o instanceof ArrayBuffer) return 16;
        // Feature check for `SharedArrayBuffer` before doing a type-check.
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
            return 17;
        }
        if (o instanceof Promise) return 18;
        return 19;
      },
      QF: (a, s) => a.join(s),
      QG: (x0,x1) => x0.add(x1),
      QH: x0 => x0.content,
      QI: x0 => new WeakRef(x0),
      QJ: x0 => x0.close(),
      QK: (x0,x1) => { x0.onmessage = x1 },
      QL: (x0,x1) => x0.getRandomValues(x1),
      QM: x0 => x0.preventDefault(),
      QN: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      QO: () => globalThis._flutter,
      R: o => o,
      RB: x0 => new Uint32Array(x0),
      RC: x0 => x0.length,
      RD: (handle) => clearTimeout(handle),
      RE: x0 => x0.language,
      RF: (x0,x1) => x0.error(x1),
      RG: x0 => x0.data,
      RH: x0 => x0.document,
      RI: x0 => x0.deref(),
      RJ: (x0,x1,x2,x3,x4) => ({type: x0,data: x1,premultiplyAlpha: x2,colorSpaceConversion: x3,preferAnimation: x4}),
      RK: x0 => x0.data,
      RL: () => globalThis.crypto,
      RM: x0 => x0.createRange(),
      RN: (x0,x1,x2) => x0.addEventListener(x1,x2),
      S: (s, m) => {
        try {
          return new RegExp(s, m);
        } catch (e) {
          return String(e);
        }
      },
      SB: x0 => new Float32Array(x0),
      SC: (x0,x1) => x0.querySelectorAll(x1),
      SD: x0 => x0.maxTouchPoints,
      SE: (x0,x1,x2,x3) => x0.register(x1,x2,x3),
      SF: () => globalThis.console,
      SG: (x0,x1) => x0.removeAttribute(x1),
      SH: () => typeof dartUseDateNowForTicks !== "undefined",
      SI: () => globalThis.WeakRef,
      SJ: x0 => new window.ImageDecoder(x0),
      SK: () => new FileReader(),
      SL: l => new DataView(new ArrayBuffer(l)),
      SM: (x0,x1) => x0.selectNode(x1),
      SN: x0 => x0.remove(),
      T: o => o instanceof RegExp,
      TB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      TC: (x0,x1) => x0.getAttribute(x1),
      TD: x0 => x0.platform,
      TE: () => globalThis.window.FinalizationRegistry,
      TF: s => s.trimRight(),
      TG: (x0,x1) => { x0.value = x1 },
      TH: () => Date.now(),
      TI: (o, offsetInBytes, lengthInBytes) => {
        var dst = new ArrayBuffer(lengthInBytes);
        new Uint8Array(dst).set(new Uint8Array(o, offsetInBytes, lengthInBytes));
        return new DataView(dst);
      },
      TJ: x0 => x0.name,
      TK: (x0,x1) => x0.readAsArrayBuffer(x1),
      TL: (x0,x1) => x0.delete(x1),
      TM: x0 => x0.getSelection(),
      TN: x0 => x0.message,
      U: (string, times) => string.repeat(times),
      UB: x0 => new Float64Array(x0),
      UC: x0 => x0.remove(),
      UD: s => new Date(s * 1000).getTimezoneOffset() * 60,
      UE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      UF: x0 => x0.blur(),
      UG: (x0,x1) => { x0.value = x1 },
      UH: () => 1000 * performance.now(),
      UI: (a, s, e) => a.slice(s, e),
      UJ: x0 => x0.repetitionCount,
      UK: x0 => x0.result,
      UL: (x0,x1) => x0.open(x1),
      UM: x0 => x0.removeAllRanges(),
      UN: x0 => x0.lastModified,
      V: o => o,
      VB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF64ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      VC: (x0,x1) => x0.appendChild(x1),
      VD: Date.now,
      VE: x0 => new window.FinalizationRegistry(x0),
      VF: x0 => x0.button,
      VG: x0 => x0.value,
      VH: (x0,x1,x2) => x0.slice(x1,x2),
      VI: () => {
        // On browsers return `globalThis.location.href`
        if (globalThis.location != null) {
          return globalThis.location.href;
        }
        return null;
      },
      VJ: x0 => x0.frameCount,
      VK: (x0,x1,x2,x3) => x0.addEventListener(x1,x2,x3),
      VL: x0 => x0.caches,
      VM: (x0,x1) => x0.addRange(x1),
      VN: x0 => x0.name,
      W: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'boolean') return 1;
        return 2;
      },
      WB: x0 => new ArrayBuffer(x0),
      WC: (x0,x1) => x0.append(x1),
      WD: (x0,x1) => x0.contains(x1),
      WE: (x0,x1) => x0.unregister(x1),
      WF: (x0,x1) => x0.prepend(x1),
      WG: x0 => x0.selectionDirection,
      WH: (x0,x1) => x0.decode(x1),
      WI: () => {
        return typeof process != "undefined" &&
               Object.prototype.toString.call(process) == "[object process]" &&
               process.platform == "win32"
      },
      WJ: x0 => x0.selectedTrack,
      WK: (x0,x1,x2,x3) => x0.removeEventListener(x1,x2,x3),
      WL: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      WM: () => globalThis.window,
      WN: x0 => x0.type,
      X: x0 => x0.dotAll,
      XB: (x0,x1,x2) => new Uint8Array(x0,x1,x2),
      XC: (x0,x1,x2,x3) => x0.setProperty(x1,x2,x3),
      XD: (decoder, codeUnits) => decoder.decode(codeUnits),
      XE: x0 => x0.preventDefault(),
      XF: x0 => x0.parentElement,
      XG: x0 => x0.selectionStart,
      XH: (x0,x1) => x0.adoptText(x1),
      XI: x0 => x0.abort(),
      XJ: x0 => x0.completed,
      XK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      XL: x0 => ({pull: x0}),
      XM: (x0,x1) => { x0.innerText = x1 },
      XN: (x0,x1) => x0.item(x1),
      Y: x0 => x0.unicode,
      YB: (x0,x1,x2) => new DataView(x0,x1,x2),
      YC: x0 => x0.style,
      YD: () => new TextDecoder("utf-8", {fatal: true}),
      YE: x0 => x0.parent,
      YF: x0 => x0.innerHeight,
      YG: x0 => x0.selectionEnd,
      YH: x0 => x0.first(),
      YI: () => new AbortController(),
      YJ: x0 => x0.ready,
      YK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      YL: x0 => new ReadableStream(x0),
      YM: x0 => x0.offsetY,
      YN: x0 => x0.length,
      Z: x0 => x0.ignoreCase,
      ZB: (o, p) => o[p],
      ZC: x0 => x0.debugShowSemanticsNodes,
      ZD: () => new TextDecoder("utf-8", {fatal: false}),
      ZE: x0 => x0.timeStamp,
      ZF: x0 => x0.innerWidth,
      ZG: x0 => x0.value,
      ZH: x0 => x0.next(),
      ZI: (x0,x1,x2,x3,x4,x5) => ({method: x0,headers: x1,body: x2,credentials: x3,redirect: x4,signal: x5}),
      ZJ: x0 => x0.tracks,
      ZK: () => new XMLHttpRequest(),
      ZL: x0 => new Response(x0),
      ZM: x0 => x0.offsetX,
      ZN: x0 => x0.files,
      a: x0 => x0.multiline,
      aB: (o) => new DataView(o.buffer, o.byteOffset, o.byteLength),
      aC: (x0,x1) => x0.warn(x1),
      aD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI8ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      aE: (x0,x1) => x0.hasAttribute(x1),
      aF: x0 => x0.height,
      aG: x0 => x0.selectionDirection,
      aH: x0 => x0.current(),
      aI: (x0,x1) => globalThis.fetch(x0,x1),
      aJ: () => globalThis.window.ImageDecoder,
      aK: (x0,x1,x2,x3) => x0.open(x1,x2,x3),
      aL: (x0,x1,x2) => x0.put(x1,x2),
      aM: x0 => x0.button,
      aN: (x0,x1) => { x0.multiple = x1 },
      b: (exn) => {
        if (exn instanceof Error) {
          return exn.stack;
        } else {
          return null;
        }
      },
      bB: Function.prototype.call.bind(Object.getOwnPropertyDescriptor(DataView.prototype, 'byteLength').get),
      bC: x0 => x0.console,
      bD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI16ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      bE: x0 => x0.type,
      bF: x0 => x0.width,
      bG: x0 => x0.selectionStart,
      bH: (x0,x1) => new Intl.v8BreakIterator(x0,x1),
      bI: (x0,x1) => x0.get(x1),
      bJ: x0 => x0.terminate(),
      bK: x0 => x0.send(),
      bL: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      bM: x0 => x0.classList,
      bN: (x0,x1) => { x0.accept = x1 },
      c: (c) =>
      queueMicrotask(() => dartInstance.exports.$invokeCallback(c)),
      cB: o => o.byteOffset,
      cC: () => globalThis.window,
      cD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      cE: (x0,x1) => x0.getModifierState(x1),
      cF: x0 => x0.clientHeight,
      cG: x0 => x0.selectionEnd,
      cH: x0 => x0.v8BreakIterator,
      cI: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1,x2) { return wasmFunction(f,arguments.length,x0,x1,x2) }),
      cJ: (x0,x1,x2) => x0.postMessage(x1,x2),
      cK: x0 => x0.type,
      cL: (o, p, v) => o[p] = v,
      cM: x0 => x0.sheet,
      cN: (x0,x1) => { x0.type = x1 },
      d: (x0,x1) => x0.didCreateEngineInitializer(x1),
      dB: o => o.buffer,
      dC: (o, c) => o instanceof c,
      dD: (s) => +s,
      dE: x0 => x0.buttons,
      dF: x0 => x0.clientWidth,
      dG: (x0,x1) => { x0.name = x1 },
      dH: () => globalThis.Intl,
      dI: (x0,x1) => x0.forEach(x1),
      dJ: (x0,x1) => x0.postMessage(x1),
      dK: x0 => x0.response,
      dL: (o,s,v) => o[s] = v,
      dM: x0 => x0.head,
      dN: x0 => x0.close(),
      e: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      eB: Function.prototype.call.bind(DataView.prototype.getUint8),
      eC: (x0,x1) => x0[x1],
      eD: s => {
        if (!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(s)) {
          return NaN;
        }
        return parseFloat(s);
      },
      eE: x0 => x0.ctrlKey,
      eF: x0 => x0.isConnected,
      eG: (x0,x1) => { x0.placeholder = x1 },
      eH: (x0,x1) => x0.segment(x1),
      eI: x0 => x0.name,
      eJ: (o) => Array.isArray(o) || o instanceof Array,
      eK: (x0,x1) => { x0.responseType = x1 },
      eL: () => Symbol("jsBoxedDartObjectProperty"),
      eM: (x0,x1) => x0.get(x1),
      eN: x0 => x0.disconnect(),
      f: (wasmFunction,f) => finalizeWrapper(f, function() { return wasmFunction(f,arguments.length) }),
      fB: (b, o) => new DataView(b, o),
      fC: x0 => x0.length,
      fD: s => s.trim(),
      fE: x0 => x0.getBoundingClientRect(),
      fF: x0 => x0.head,
      fG: (x0,x1) => { x0.autocomplete = x1 },
      fH: x0 => x0.index,
      fI: x0 => x0.statusText,
      fJ: (o) => {
        return o instanceof Object.getPrototypeOf(Int8Array);
      },
      fK: x0 => x0.vendor,
      fL: (x0,x1) => x0.call(x1),
      fM: (o, t) => typeof o === t,
      fN: (x0,x1) => { x0.src = x1 },
      g: (x0,x1) => ({initializeEngine: x0,autoStart: x1}),
      gB: (b, o, l) => new DataView(b, o, l),
      gC: (string, token) => string.split(token),
      gD: x0 => x0.classList,
      gE: x0 => x0.y,
      gF: (x0,x1) => { x0.content = x1 },
      gG: (x0,x1) => { x0.type = x1 },
      gH: x0 => x0.next(),
      gI: x0 => x0.url,
      gJ: (x0,x1,x2,x3) => x0.activate(x1,x2,x3),
      gK: x0 => x0.navigator,
      gL: (x0,x1) => x0.enqueue(x1),
      gM: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      gN: x0 => x0.pause(),
      h: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      hB: Function.prototype.call.bind(DataView.prototype.getFloat64),
      hC: o => o instanceof Array,
      hD: x0 => x0.relatedTarget,
      hE: x0 => x0.x,
      hF: (x0,x1) => { x0.name = x1 },
      hG: (x0,x1) => { x0.name = x1 },
      hH: x0 => x0.value,
      hI: x0 => x0.status,
      hJ: x0 => new WebAssembly.Instance(x0),
      hK: () => globalThis.window,
      hL: x0 => x0.close(),
      hM: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      hN: x0 => x0.currentTime,
      i: x0 => new Promise(x0),
      iB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float64Array) return 1;
        return 2;
      },
      iC: (a, i, v) => a[i] = v,
      iD: x0 => x0.hasFocus(),
      iE: x0 => x0.top,
      iF: (x0,x1) => x0.removeChild(x1),
      iG: (x0,x1) => { x0.placeholder = x1 },
      iH: x0 => x0.done,
      iI: x0 => x0.getReader(),
      iJ: x0 => x0.exports,
      iK: x0 => x0.size,
      iL: (x0,x1) => x0.error(x1),
      iM: (x0,x1) => { x0.onerror = x1 },
      iN: x0 => x0.resume(),
      j: (x0,x1,x2) => x0.call(x1,x2),
      jB: Function.prototype.call.bind(DataView.prototype.setFloat64),
      jC: (a, i) => a[i],
      jD: x0 => x0.shiftKey,
      jE: x0 => x0.left,
      jF: x0 => x0.firstChild,
      jG: (x0,x1) => { x0.scrollTop = x1 },
      jH: (o, m, a) => o[m].apply(o, a),
      jI: x0 => x0.read(),
      jJ: x0 => new WebAssembly.Module(x0),
      jK: x0 => x0.decode(),
      jL: (x0,x1) => x0.match(x1),
      jM: x0 => x0.error,
      jN: x0 => x0.play(),
      k: (constructor, args) => {
        const factoryFunction = constructor.bind.apply(
            constructor, [null, ...args]);
        return new factoryFunction();
      },
      kB: Function.prototype.call.bind(DataView.prototype.setUint8),
      kC: a => a.length,
      kD: x0 => x0.body,
      kE: x0 => x0.scrollTop,
      kF: x0 => x0.viewConstraints,
      kG: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      kH: x0 => x0.iterator,
      kI: x0 => x0.value,
      kJ: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.multiply8(x1,x2,x3,x4,x5,x6,x7,x8),
      kK: (x0,x1,x2,x3) => x0.open(x1,x2,x3),
      kL: x0 => new ReadableStreamDefaultReader(x0),
      kM: (x0,x1) => { x0.onsuccess = x1 },
      kN: (x0,x1) => { x0.currentTime = x1 },
      l: x0 => new Array(x0),
      lB: (t, s) => t.set(s),
      lC: (x0,x1) => x0.test(x1),
      lD: x0 => x0.visibilityState,
      lE: x0 => x0.offsetTop,
      lF: x0 => x0.hostElement,
      lG: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      lH: () => globalThis.Symbol,
      lI: x0 => x0.done,
      lJ: o => o.byteLength,
      lK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      lL: x0 => x0.keys(),
      lM: x0 => x0.result,
      lN: x0 => x0.state,
      m: o => [o],
      mB: Function.prototype.call.bind(DataView.prototype.setFloat32),
      mC: x0 => x0.userAgent,
      mD: (x0,x1,x2) => x0.removeEventListener(x1,x2),
      mE: x0 => x0.scrollLeft,
      mF: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      mG: s => {
        if (/[[\]{}()*+?.\\^$|]/.test(s)) {
            s = s.replace(/[[\]{}()*+?.\\^$|]/g, '\\$&');
        }
        return s;
      },
      mH: (x0,x1) => new Intl.Segmenter(x0,x1),
      mI: x0 => x0.cancel(),
      mJ: (x0,x1) => x0.grow(x1),
      mK: (x0,x1,x2) => x0.addEventListener(x1,x2),
      mL: x0 => x0.url,
      mM: (x0,x1,x2) => x0.open(x1,x2),
      mN: () => new AudioContext(),
      n: (o0, o1) => [o0, o1],
      nB: Function.prototype.call.bind(DataView.prototype.getFloat32),
      nC: x0 => x0.navigator,
      nD: (a, l) => a.length = l,
      nE: x0 => x0.offsetLeft,
      nF: x0 => ({runApp: x0}),
      nG: x0 => x0.keyCode,
      nH: x0 => x0.Segmenter,
      nI: x0 => x0.body,
      nJ: x0 => x0.buffer,
      nK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      nL: (x0,x1,x2,x3) => x0.ocrImage(x1,x2,x3),
      nM: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      nN: (x0,x1) => x0.createMediaElementSource(x1),
      o: (o0, o1, o2) => [o0, o1, o2],
      oB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float32Array) return 1;
        return 2;
      },
      oC: Function.prototype.call.bind(String.prototype.toLowerCase),
      oD: x0 => x0.disconnect(),
      oE: x0 => x0.offsetParent,
      oF: (x0,x1) => x0.requestAnimationFrame(x1),
      oG: (x0,x1) => x0.scrollIntoView(x1),
      oH: () => new TextDecoder(),
      oI: x0 => x0.headers,
      oJ: x0 => x0.memory,
      oK: x0 => x0.send(),
      oL: (m) => import(m),
      oM: x0 => x0.persist(),
      oN: x0 => x0.createGain(),
      p: (o0, o1, o2, o3) => [o0, o1, o2, o3],
      pB: Function.prototype.call.bind(DataView.prototype.setUint32),
      pC: Object.is,
      pD: x0 => new Intl.Locale(x0),
      pE: x0 => x0.offsetY,
      pF: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      pG: x0 => x0.multiViewEnabled,
      pH: (map, o, v) => map.set(o, v),
      pI: x0 => x0.signal,
      pJ: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.attend(x1,x2,x3,x4,x5,x6,x7,x8),
      pK: x0 => x0.status,
      pL: (x0,x1,x2) => x0.openScan(x1,x2),
      pM: x0 => x0.storage,
      pN: x0 => x0.createStereoPanner(),
      q: (x0,x1,x2) => { x0[x1] = x2 },
      qB: Function.prototype.call.bind(DataView.prototype.getUint32),
      qC: x0 => x0.vendor,
      qD: x0 => x0.region,
      qE: x0 => x0.offsetX,
      qF: x0 => new Uint8Array(x0),
      qG: (x0,x1) => x0.replaceWith(x1),
      qH: (map, o) => map.get(o),
      qI: x0 => x0.naturalHeight,
      qJ: (x0,x1,x2,x3,x4,x5,x6) => x0.multiply(x1,x2,x3,x4,x5,x6),
      qK: x0 => x0.response,
      qL: x0 => x0.close(),
      qM: (x0,x1) => { x0.onupgradeneeded = x1 },
      qN: (x0,x1) => x0.connect(x1),
      r: (o, p) => o[p],
      rB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint32Array) return 1;
        return 2;
      },
      rC: (x0,x1) => x0.createTextNode(x1),
      rD: x0 => x0.script,
      rE: (o, p, r) => o.replace(p, () => r),
      rF: (x0,x1,x2) => x0.set(x1,x2),
      rG: (x0,x1) => { x0.className = x1 },
      rH: () => new WeakMap(),
      rI: x0 => x0.naturalWidth,
      rJ: (x0,x1,x2,x3) => x0.pack(x1,x2,x3),
      rK: (x0,x1,x2) => x0.setRequestHeader(x1,x2),
      rL: (x0,x1) => x0.render(x1),
      rM: (x0,x1) => x0.createObjectStore(x1),
      rN: x0 => x0.load(),
      s: () => globalThis,
      sB: Function.prototype.call.bind(DataView.prototype.setInt32),
      sC: (x0,x1) => { x0.id = x1 },
      sD: x0 => x0.language,
      sE: (o, p, r) => o.replaceAll(p, () => r),
      sF: x0 => x0.buffer,
      sG: (x0,x1) => { x0.tabIndex = x1 },
      sH: x0 => x0.debugSkipFontRetryDelay,
      sI: (x0,x1) => x0.createElement(x1),
      sJ: Function.prototype.call.bind(DataView.prototype.getBigUint64),
      sK: (x0,x1) => { x0.responseType = x1 },
      sL: x0 => x0.count,
      sM: (x0,x1,x2) => x0.setAttribute(x1,x2),
      sN: x0 => x0.destination,
      t: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      tB: Function.prototype.call.bind(DataView.prototype.getInt32),
      tC: (x0,x1) => { x0.nonce = x1 },
      tD: x0 => x0.languages,
      tE: x0 => x0.deltaMode,
      tF: x0 => x0.wasmMemory,
      tG: (x0,x1) => { x0.action = x1 },
      tH: x0 => x0.fontFallbackBaseUrl,
      tI: (x0,x1) => { x0.pointerEvents = x1 },
      tJ: (x0,x1,x2) => x0.share(x1,x2),
      tK: () => new XMLHttpRequest(),
      tL: x0 => ({type: x0}),
      tM: x0 => x0.documentElement,
      tN: (x0,x1) => { x0.value = x1 },
      u: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      uB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int32Array) return 1;
        return 2;
      },
      uC: x0 => x0.nonce,
      uD: (x0,x1) => x0.observe(x1),
      uE: x0 => x0.deltaY,
      uF: () => globalThis.window._flutter_skwasmInstance,
      uG: (x0,x1) => { x0.method = x1 },
      uH: (handle) => clearInterval(handle),
      uI: (x0,x1) => { x0.height = x1 },
      uJ: (a, l) => a.length = l,
      uK: x0 => x0.hardwareConcurrency,
      uL: (x0,x1) => new Worker(x0,x1),
      uM: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9) => x0.drawImage(x1,x2,x3,x4,x5,x6,x7,x8,x9),
      uN: x0 => x0.gain,
      v: (x0,x1) => ({addView: x0,removeView: x1}),
      vB: o => o instanceof Uint16Array,
      vC: () => globalThis.window.flutterConfiguration,
      vD: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      vE: x0 => x0.deltaX,
      vF: (x0,x1,x2,x3) => x0.pushState(x1,x2,x3),
      vG: (x0,x1) => { x0.noValidate = x1 },
      vH: (ms, c) =>
      setInterval(() => dartInstance.exports.$invokeCallback(c), ms),
      vI: (x0,x1) => { x0.width = x1 },
      vJ: (x0,x1,x2) => x0.transaction(x1,x2),
      vK: x0 => x0.maxTouchPoints,
      vL: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      vM: (x0,x1) => x0.getContext(x1),
      vN: x0 => x0.code,
      w: (l, r) => l === r,
      wB: Function.prototype.call.bind(DataView.prototype.setUint16),
      wC: (x0,x1) => x0.attachShadow(x1),
      wD: x0 => new ResizeObserver(x0),
      wE: x0 => x0.wheelDeltaY,
      wF: x0 => x0.history,
      wG: x0 => x0.click(),
      wH: () => Date.now(),
      wI: x0 => x0.style,
      wJ: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      wK: x0 => x0.userAgent,
      wL: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      wM: (x0,x1) => { x0.height = x1 },
      wN: x0 => x0.message,
      x: x0 => x0.random(),
      xB: Function.prototype.call.bind(DataView.prototype.getUint16),
      xC: (x0,x1) => x0.createElement(x1),
      xD: (x0,x1) => x0.getPropertyValue(x1),
      xE: x0 => x0.wheelDeltaX,
      xF: x0 => x0.search,
      xG: (x0,x1) => x0.getElementsByClassName(x1),
      xH: Function.prototype.call.bind(DataView.prototype.getBigInt64),
      xI: (x0,x1) => { x0.src = x1 },
      xJ: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      xK: (d, precision) => d.toPrecision(precision),
      xL: x0 => new SpeechSynthesisUtterance(x0),
      xM: (x0,x1) => { x0.width = x1 },
      xN: x0 => x0.error,
      y: () => globalThis.Math,
      yB: o => o instanceof Int16Array,
      yC: x0 => x0.scale,
      yD: x0 => globalThis.parseFloat(x0),
      yE: x0 => x0.bottom,
      yF: x0 => x0.location,
      yG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      yH: Function.prototype.call.bind(DataView.prototype.setBigInt64),
      yI: () => globalThis.document,
      yJ: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      yK: (x0,x1) => x0.item(x1),
      yL: x0 => x0.cancel(),
      yM: (x0,x1) => x0.transferFromImageBitmap(x1),
      yN: x0 => x0.duration,
      z: (x0,x1,x2,x3) => x0.addEventListener(x1,x2,x3),
      zB: Function.prototype.call.bind(DataView.prototype.setInt16),
      zC: x0 => x0.visualViewport,
      zD: (x0,x1) => x0.getComputedStyle(x1),
      zE: x0 => x0.right,
      zF: x0 => x0.pathname,
      zG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF64ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      zH: (o, start, length) => new BigInt64Array(o.buffer, o.byteOffset + start, length),
      zI: x0 => x0.src,
      zJ: (x0,x1) => x0.objectStore(x1),
      zK: (x0,x1) => x0.removeChild(x1),
      zL: (x0,x1) => x0.speak(x1),
      zM: x0 => x0.rasterEndMilliseconds,
      zN: (x0,x1) => { x0.playbackRate = x1 },

    };

    const baseImports = {
      _: dart2wasm,
      Math: Math,
      Date: Date,
      Object: Object,
      Array: Array,
      Reflect: Reflect,
      WebAssembly: {
        JSTag: WebAssembly.JSTag,
      },
      "": new Proxy({}, { get(_, prop) { return prop; } }),

    };

        async function handleDeferredModuleBytes(moduleName, source) {
      const builtins = this.builtins;
      source = await source;
      const module = await ((typeof Response != 'undefined' && source instanceof Response)
          ? _compileStreaming(source, builtins)
          : WebAssembly.compile(source, builtins));
      let moduleInstance = await WebAssembly.instantiate(module, {
        ...baseImports,
        ...additionalImports,
        "M": dartInstance.exports,
      });
    }
    const moduleLoadingHelper = {
      "loadDeferredModules": async (moduleNames) => {
        if (!loadDeferredModules) {
          throw "No implementation of loadDeferredModules provided.";
        }
        await loadDeferredModules(moduleNames, handleDeferredModuleBytes.bind(this));
      },
      "loadDeferredId": async (loadId) => {
        if (!loadDeferredId) {
          throw "No implementation of loadDeferredId provided.";
        }
        await loadDeferredId(loadId, handleDeferredModuleBytes.bind(this));
      },
    };


    dartInstance = await WebAssembly.instantiate(this.module, {
      ...baseImports,
      ...additionalImports,
      "moduleLoadingHelper": moduleLoadingHelper,
    });

    return new InstantiatedApp(this, dartInstance);
  }
}

class InstantiatedApp {
  constructor(compiledApp, instantiatedModule) {
    this.compiledApp = compiledApp;
    this.instantiatedModule = instantiatedModule;
  }

  // Call the main function with the given arguments.
  invokeMain(...args) {
    this.instantiatedModule.exports.$invokeMain(args);
  }
}
