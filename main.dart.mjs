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
      AC: Function.prototype.call.bind(DataView.prototype.setInt16),
      AD: x0 => x0.height,
      AE: x0 => x0.documentElement,
      AF: x0 => x0.clientY,
      AG: x0 => x0.next(),
      AH: x0 => x0.selectionDirection,
      AI: (a, i) => a.splice(i, 1)[0],
      AJ: x0 => x0.selectedTrack,
      AK: x0 => x0.done,
      AL: x0 => x0.length,
      AM: (x0,x1,x2,x3,x4,x5,x6,x7,x8,x9) => x0.drawImage(x1,x2,x3,x4,x5,x6,x7,x8,x9),
      B: s => printToConsole(s),
      BB: () => globalThis.document,
      BC: Function.prototype.call.bind(DataView.prototype.setUint16),
      BD: x0 => x0.width,
      BE: x0 => x0.computedStyleMap(),
      BF: x0 => x0.clientX,
      BG: x0 => x0.current(),
      BH: x0 => x0.selectionStart,
      BI: (x0,x1,x2) => x0.insertBefore(x1,x2),
      BJ: x0 => x0.completed,
      BK: x0 => x0.cancel(),
      BL: x0 => x0.children,
      BM: (x0,x1) => x0.getContext(x1),
      C: Function.prototype.call.bind(Number.prototype.toString),
      CB: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      CC: Function.prototype.call.bind(DataView.prototype.setUint8),
      CD: x0 => x0.screen,
      CE: (x0,x1) => x0.get(x1),
      CF: x0 => x0.changedTouches,
      CG: (x0,x1) => new Intl.v8BreakIterator(x0,x1),
      CH: x0 => x0.selectionEnd,
      CI: x0 => x0.id,
      CJ: x0 => x0.ready,
      CK: x0 => x0.body,
      CL: (x0,x1) => x0.createElement(x1),
      CM: (x0,x1) => { x0.height = x1 },
      D: Function.prototype.call.bind(BigInt.prototype.toString),
      DB: (x0,x1) => x0.focus(x1),
      DC: Function.prototype.call.bind(DataView.prototype.setInt8),
      DD: o => {
        if (o === null || o === undefined) return 0;
        if (typeof(o) === 'string') return 1;
        return 2;
      },
      DE: (o, p) => p in o,
      DF: x0 => x0.key,
      DG: x0 => x0.v8BreakIterator,
      DH: x0 => x0.value,
      DI: x0 => x0.offsetHeight,
      DJ: x0 => x0.tracks,
      DK: x0 => x0.headers,
      DL: (x0,x1) => { x0.download = x1 },
      DM: (x0,x1) => { x0.width = x1 },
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
      ED: x0 => x0.tabIndex,
      EE: (x0,x1) => { x0.textContent = x1 },
      EF: x0 => x0.identifier,
      EG: () => globalThis.Intl,
      EH: x0 => x0.selectionDirection,
      EI: x0 => x0.offsetWidth,
      EJ: () => globalThis.window.ImageDecoder,
      EK: x0 => x0.signal,
      EL: (x0,x1) => { x0.href = x1 },
      EM: (x0,x1) => x0.transferFromImageBitmap(x1),
      F: () => new Error().stack,
      FB: (o, p, v) => o[p] = v,
      FC: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int8Array) return 1;
        return 2;
      },
      FD: (x0,x1) => x0.contains(x1),
      FE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      FF: x0 => x0.touches,
      FG: (x0,x1) => x0.segment(x1),
      FH: x0 => x0.selectionStart,
      FI: x0 => x0.stopPropagation(),
      FJ: Function.prototype.call.bind(DataView.prototype.getBigUint64),
      FK: () => {
        return typeof process != "undefined" &&
               Object.prototype.toString.call(process) == "[object process]" &&
               process.platform == "win32"
      },
      FL: () => globalThis.document,
      FM: x0 => x0.rasterEndMilliseconds,
      G: s => JSON.stringify(s),
      GB: () => [],
      GC: (o, start, length) => new Float64Array(o.buffer, o.byteOffset + start, length),
      GD: x0 => x0.activeElement,
      GE: x0 => x0.matches,
      GF: x0 => x0.pressure,
      GG: x0 => x0.index,
      GH: x0 => x0.selectionEnd,
      GI: x0 => x0.disabled,
      GJ: x0 => x0.terminate(),
      GK: () => {
        // On browsers return `globalThis.location.href`
        if (globalThis.location != null) {
          return globalThis.location.href;
        }
        return null;
      },
      GL: (x0,x1) => x0.querySelector(x1),
      GM: x0 => x0.rasterStartMilliseconds,
      H: Function.prototype.call.bind(Number.prototype.toString),
      HB: (a, i) => a.push(i),
      HC: (o, start, length) => new Float32Array(o.buffer, o.byteOffset + start, length),
      HD: x0 => x0.parentNode,
      HE: (x0,x1) => x0.matchMedia(x1),
      HF: x0 => x0.tiltY,
      HG: x0 => x0.next(),
      HH: (x0,x1) => { x0.name = x1 },
      HI: (x0,x1) => { x0.min = x1 },
      HJ: (x0,x1,x2) => x0.postMessage(x1,x2),
      HK: (o, p) => p in o,
      HL: x0 => x0.body,
      HM: x0 => x0.imageBitmaps,
      I: Function.prototype.call.bind(String.prototype.indexOf),
      IB: x0 => new Int8Array(x0),
      IC: (o, start, length) => new Uint32Array(o.buffer, o.byteOffset + start, length),
      ID: x0 => x0.tagName,
      IE: x0 => x0.matches,
      IF: x0 => x0.tiltX,
      IG: x0 => x0.value,
      IH: (x0,x1) => { x0.placeholder = x1 },
      II: (x0,x1) => { x0.max = x1 },
      IJ: (x0,x1) => x0.postMessage(x1),
      IK: x0 => x0.groups,
      IL: (x0,x1) => { x0.id = x1 },
      IM: x0 => x0.canvasKitMaximumSurfaces,
      J: (s, p, i) => s.lastIndexOf(p, i),
      JB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI8ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      JC: (o, start, length) => new Int32Array(o.buffer, o.byteOffset + start, length),
      JD: x0 => x0.target,
      JE: o => typeof o === 'function' && o[jsWrappedDartFunctionSymbol] === true,
      JF: x0 => x0.pointerType,
      JG: x0 => x0.done,
      JH: (x0,x1) => { x0.autocomplete = x1 },
      JI: (x0,x1) => { x0.disabled = x1 },
      JJ: (o) => Array.isArray(o) || o instanceof Array,
      JK: x0 => new Worker(x0),
      JL: x0 => globalThis.URL.createObjectURL(x0),
      JM: x0 => x0.nextSibling,
      K: o => o,
      KB: x0 => new Uint8Array(x0),
      KC: (o, start, length) => new Uint16Array(o.buffer, o.byteOffset + start, length),
      KD: x0 => x0.clientY,
      KE: f => f.dartFunction,
      KF: x0 => x0.pointerId,
      KG: (o, m, a) => o[m].apply(o, a),
      KH: (x0,x1) => { x0.type = x1 },
      KI: (x0,x1) => { x0.scrollLeft = x1 },
      KJ: (o) => {
        return o instanceof Object.getPrototypeOf(Int8Array);
      },
      KK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      KL: x0 => new Blob(x0),
      KM: (x0,x1) => x0.debug(x1),
      L: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'number') return 1;
        return 2;
      },
      LB: x0 => new Uint8ClampedArray(x0),
      LC: (o, start, length) => new Int16Array(o.buffer, o.byteOffset + start, length),
      LD: x0 => x0.clientX,
      LE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      LF: x0 => x0.getCoalescedEvents(),
      LG: x0 => x0.iterator,
      LH: (x0,x1) => { x0.name = x1 },
      LI: (x0,x1) => { x0.spellcheck = x1 },
      LJ: (x0,x1,x2,x3) => x0.activate(x1,x2,x3),
      LK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      LL: x0 => ({type: x0}),
      LM: x0 => x0.hostElement,
      M: x0 => x0.index,
      MB: x0 => new Int16Array(x0),
      MC: (o, start, length) => new Uint8ClampedArray(o.buffer, o.byteOffset + start, length),
      MD: (x0,x1,x2) => x0.addEventListener(x1,x2),
      ME: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      MF: s => s.trimLeft(),
      MG: () => globalThis.Symbol,
      MH: (x0,x1) => { x0.placeholder = x1 },
      MI: (x0,x1) => { x0.disabled = x1 },
      MJ: x0 => new WebAssembly.Instance(x0),
      MK: (x0,x1) => { x0.onerror = x1 },
      ML: (x0,x1) => new Blob(x0,x1),
      MM: x0 => x0.location,
      N: o => String(o),
      NB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI16ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      NC: (o, start, length) => new Uint8Array(o.buffer, o.byteOffset + start, length),
      ND: (x0,x1,x2) => x0.setAttribute(x1,x2),
      NE: (p, s, f) => p.then(s, (e) => f(e, e === undefined)),
      NF: s => s.toUpperCase(),
      NG: (x0,x1) => new Intl.Segmenter(x0,x1),
      NH: (x0,x1) => { x0.scrollTop = x1 },
      NI: (a, i) => a.splice(i, 1),
      NJ: x0 => x0.exports,
      NK: x0 => x0.preventDefault(),
      NL: (x0,x1,x2,x3) => x0.ocrImage(x1,x2,x3),
      NM: (x0,x1) => x0.getModifierState(x1),
      O: o => o === undefined,
      OB: x0 => new Uint16Array(x0),
      OC: (o, start, length) => new Int8Array(o.buffer, o.byteOffset + start, length),
      OD: (x0,x1) => x0.closest(x1),
      OE: (o, i) => o[i],
      OF: x0 => x0.pop(),
      OG: x0 => x0.Segmenter,
      OH: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      OI: a => a.pop(),
      OJ: x0 => new WebAssembly.Module(x0),
      OK: (x0,x1) => { x0.onmessage = x1 },
      OL: (m) => import(m),
      OM: x0 => x0.metaKey,
      P: (x0,x1) => x0.exec(x1),
      PB: x0 => new Int32Array(x0),
      PC: (x0,x1) => x0.querySelector(x1),
      PD: (ms, c) =>
      setTimeout(() => dartInstance.exports.$invokeCallback(c),ms),
      PE: o => o.length,
      PF: x0 => x0.flags,
      PG: x0 => x0.buffer,
      PH: (x0,x1,x2) => x0.setSelectionRange(x1,x2),
      PI: x0 => new WeakRef(x0),
      PJ: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.multiply8(x1,x2,x3,x4,x5,x6,x7,x8),
      PK: x0 => x0.data,
      PL: (x0,x1,x2) => x0.openScan(x1,x2),
      PM: x0 => x0.altKey,
      Q: (x0,x1) => { x0.lastIndex = x1 },
      QB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      QC: (x0,x1) => x0.item(x1),
      QD: (handle) => clearTimeout(handle),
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
      QG: x0 => x0.wasmMemory,
      QH: s => {
        if (/[[\]{}()*+?.\\^$|]/.test(s)) {
            s = s.replace(/[[\]{}()*+?.\\^$|]/g, '\\$&');
        }
        return s;
      },
      QI: x0 => x0.deref(),
      QJ: o => o.byteLength,
      QK: () => new FileReader(),
      QL: x0 => x0.close(),
      QM: x0 => x0.ctrlKey,
      R: o => o,
      RB: x0 => new Uint32Array(x0),
      RC: x0 => x0.length,
      RD: x0 => x0.maxTouchPoints,
      RE: x0 => x0.language,
      RF: (x0,x1) => x0.error(x1),
      RG: () => globalThis.window._flutter_skwasmInstance,
      RH: x0 => x0.keyCode,
      RI: () => globalThis.WeakRef,
      RJ: (x0,x1) => x0.grow(x1),
      RK: (x0,x1) => x0.readAsArrayBuffer(x1),
      RL: (x0,x1) => x0.render(x1),
      RM: x0 => x0.isComposing,
      S: (s, m) => {
        try {
          return new RegExp(s, m);
        } catch (e) {
          return String(e);
        }
      },
      SB: x0 => new Float32Array(x0),
      SC: (x0,x1) => x0.querySelectorAll(x1),
      SD: x0 => x0.platform,
      SE: (x0,x1,x2,x3) => x0.register(x1,x2,x3),
      SF: () => globalThis.console,
      SG: () => new TextDecoder(),
      SH: (x0,x1) => x0.scrollIntoView(x1),
      SI: (o, offsetInBytes, lengthInBytes) => {
        var dst = new ArrayBuffer(lengthInBytes);
        new Uint8Array(dst).set(new Uint8Array(o, offsetInBytes, lengthInBytes));
        return new DataView(dst);
      },
      SJ: x0 => x0.buffer,
      SK: x0 => x0.result,
      SL: x0 => x0.count,
      SM: x0 => x0.code,
      T: o => o instanceof RegExp,
      TB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      TC: (x0,x1) => x0.getAttribute(x1),
      TD: s => new Date(s * 1000).getTimezoneOffset() * 60,
      TE: () => globalThis.window.FinalizationRegistry,
      TF: s => s.trimRight(),
      TG: (map, o, v) => map.set(o, v),
      TH: x0 => x0.multiViewEnabled,
      TI: (a, s, e) => a.slice(s, e),
      TJ: x0 => x0.memory,
      TK: (x0,x1,x2,x3) => x0.addEventListener(x1,x2,x3),
      TL: x0 => globalThis.Object.keys(x0),
      TM: x0 => x0.repeat,
      U: (string, times) => string.repeat(times),
      UB: x0 => new Float64Array(x0),
      UC: x0 => x0.remove(),
      UD: Date.now,
      UE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      UF: x0 => x0.blur(),
      UG: (map, o) => map.get(o),
      UH: (x0,x1) => x0.replaceWith(x1),
      UI: x0 => x0.naturalHeight,
      UJ: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.attend(x1,x2,x3,x4,x5,x6,x7,x8),
      UK: (x0,x1,x2,x3) => x0.removeEventListener(x1,x2,x3),
      UL: (x0,x1) => x0.append(x1),
      UM: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      V: o => o,
      VB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF64ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      VC: (x0,x1) => x0.appendChild(x1),
      VD: (x0,x1) => x0.contains(x1),
      VE: x0 => new window.FinalizationRegistry(x0),
      VF: x0 => x0.button,
      VG: () => new WeakMap(),
      VH: (x0,x1) => { x0.className = x1 },
      VI: x0 => x0.naturalWidth,
      VJ: (x0,x1,x2,x3,x4,x5,x6) => x0.multiply(x1,x2,x3,x4,x5,x6),
      VK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      VL: (x0,x1,x2) => x0.insertRule(x1,x2),
      VM: (x0,x1,x2,x3) => x0.open(x1,x2,x3),
      W: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'boolean') return 1;
        return 2;
      },
      WB: x0 => new ArrayBuffer(x0),
      WC: (x0,x1) => x0.append(x1),
      WD: (decoder, codeUnits) => decoder.decode(codeUnits),
      WE: (x0,x1) => x0.unregister(x1),
      WF: (x0,x1) => x0.prepend(x1),
      WG: (d, digits) => d.toFixed(digits),
      WH: (x0,x1) => { x0.tabIndex = x1 },
      WI: (x0,x1) => x0.createElement(x1),
      WJ: (x0,x1,x2,x3) => x0.pack(x1,x2,x3),
      WK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      WL: (x0,x1) => x0.add(x1),
      WM: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      X: x0 => x0.dotAll,
      XB: (x0,x1,x2) => new Uint8Array(x0,x1,x2),
      XC: (x0,x1,x2,x3) => x0.setProperty(x1,x2,x3),
      XD: () => new TextDecoder("utf-8", {fatal: true}),
      XE: x0 => x0.preventDefault(),
      XF: x0 => x0.parentElement,
      XG: x0 => x0.maxHeight,
      XH: (x0,x1) => { x0.action = x1 },
      XI: (x0,x1) => { x0.pointerEvents = x1 },
      XJ: (x0,x1,x2) => x0.share(x1,x2),
      XK: () => new XMLHttpRequest(),
      XL: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      XM: (x0,x1,x2) => x0.addEventListener(x1,x2),
      Y: x0 => x0.unicode,
      YB: (x0,x1,x2) => new DataView(x0,x1,x2),
      YC: x0 => x0.style,
      YD: () => new TextDecoder("utf-8", {fatal: false}),
      YE: x0 => x0.parent,
      YF: x0 => x0.innerHeight,
      YG: x0 => x0.maxWidth,
      YH: (x0,x1) => { x0.method = x1 },
      YI: (x0,x1) => { x0.height = x1 },
      YJ: (a, l) => a.length = l,
      YK: (x0,x1,x2,x3) => x0.open(x1,x2,x3),
      YL: x0 => x0.preventDefault(),
      YM: x0 => x0.remove(),
      Z: x0 => x0.ignoreCase,
      ZB: (o, p) => o[p],
      ZC: x0 => x0.debugShowSemanticsNodes,
      ZD: (a, i, v) => a[i] = v,
      ZE: x0 => x0.timeStamp,
      ZF: x0 => x0.innerWidth,
      ZG: x0 => x0.minHeight,
      ZH: (x0,x1) => { x0.noValidate = x1 },
      ZI: (x0,x1) => { x0.width = x1 },
      ZJ: x0 => x0.abort(),
      ZK: x0 => x0.send(),
      ZL: x0 => x0.createRange(),
      ZM: x0 => x0.message,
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
      aG: x0 => x0.minWidth,
      aH: x0 => x0.click(),
      aI: x0 => x0.style,
      aJ: (x0,x1,x2) => x0.transaction(x1,x2),
      aK: x0 => x0.type,
      aL: (x0,x1) => x0.selectNode(x1),
      aM: x0 => x0.lastModified,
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
      bG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      bH: (x0,x1) => x0.getElementsByClassName(x1),
      bI: (x0,x1) => { x0.src = x1 },
      bJ: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      bK: x0 => x0.response,
      bL: x0 => x0.getSelection(),
      bM: x0 => x0.name,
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
      cG: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF64ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      cH: (x0,x1) => x0.dispatchEvent(x1),
      cI: () => globalThis.document,
      cJ: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      cK: (x0,x1) => { x0.responseType = x1 },
      cL: x0 => x0.removeAllRanges(),
      cM: x0 => x0.type,
      d: (x0,x1) => x0.didCreateEngineInitializer(x1),
      dB: o => o.buffer,
      dC: (o, c) => o instanceof c,
      dD: (s) => +s,
      dE: x0 => x0.buttons,
      dF: x0 => x0.clientWidth,
      dG: Function.prototype.call.bind(DataView.prototype.getBigInt64),
      dH: (x0,x1) => x0.createEvent(x1),
      dI: x0 => x0.src,
      dJ: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      dK: x0 => x0.vendor,
      dL: (x0,x1) => x0.addRange(x1),
      dM: (x0,x1) => x0.item(x1),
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
      eG: Function.prototype.call.bind(DataView.prototype.setBigInt64),
      eH: (x0,x1,x2,x3) => x0.initEvent(x1,x2,x3),
      eI: x0 => x0.close(),
      eJ: (x0,x1) => x0.objectStore(x1),
      eK: x0 => x0.navigator,
      eL: () => globalThis.window,
      eM: x0 => x0.length,
      f: (wasmFunction,f) => finalizeWrapper(f, function() { return wasmFunction(f,arguments.length) }),
      fB: (b, o) => new DataView(b, o),
      fC: x0 => x0.length,
      fD: s => s.trim(),
      fE: x0 => x0.getBoundingClientRect(),
      fF: x0 => x0.head,
      fG: (o, start, length) => new BigInt64Array(o.buffer, o.byteOffset + start, length),
      fH: x0 => x0.readText(),
      fI: x0 => x0.height,
      fJ: (x0,x1) => { x0.onerror = x1 },
      fK: () => globalThis.window,
      fL: (x0,x1) => { x0.innerText = x1 },
      fM: x0 => x0.files,
      g: (x0,x1) => ({initializeEngine: x0,autoStart: x1}),
      gB: (b, o, l) => new DataView(b, o, l),
      gC: (string, token) => string.split(token),
      gD: x0 => x0.classList,
      gE: x0 => x0.y,
      gF: (x0,x1) => { x0.content = x1 },
      gG: (x0,x1,x2,x3) => x0.pushState(x1,x2,x3),
      gH: x0 => x0.clipboard,
      gI: x0 => x0.width,
      gJ: (x0,x1) => { x0.onabort = x1 },
      gK: x0 => x0.size,
      gL: x0 => x0.offsetY,
      gM: (x0,x1) => { x0.multiple = x1 },
      h: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      hB: Function.prototype.call.bind(DataView.prototype.getFloat64),
      hC: o => o instanceof Array,
      hD: x0 => x0.relatedTarget,
      hE: x0 => x0.x,
      hF: (x0,x1) => { x0.name = x1 },
      hG: x0 => x0.history,
      hH: (x0,x1) => x0.writeText(x1),
      hI: (x0,x1,x2,x3,x4,x5) => x0.createImageBitmap(x1,x2,x3,x4,x5),
      hJ: (x0,x1) => { x0.oncomplete = x1 },
      hK: x0 => x0.decode(),
      hL: x0 => x0.offsetX,
      hM: (x0,x1) => { x0.accept = x1 },
      i: x0 => new Promise(x0),
      iB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float64Array) return 1;
        return 2;
      },
      iC: (a, i) => a[i],
      iD: x0 => x0.hasFocus(),
      iE: x0 => x0.top,
      iF: (x0,x1) => x0.removeChild(x1),
      iG: x0 => x0.search,
      iH: x0 => x0.unlock(),
      iI: (x0,x1) => x0.createImageBitmap(x1),
      iJ: x0 => x0.message,
      iK: (x0,x1,x2,x3) => x0.open(x1,x2,x3),
      iL: x0 => x0.button,
      iM: (x0,x1) => { x0.type = x1 },
      j: (x0,x1,x2) => x0.call(x1,x2),
      jB: Function.prototype.call.bind(DataView.prototype.setFloat64),
      jC: a => a.length,
      jD: x0 => x0.shiftKey,
      jE: x0 => x0.left,
      jF: x0 => x0.firstChild,
      jG: x0 => x0.location,
      jH: (x0,x1) => x0.lock(x1),
      jI: x0 => new Blob(x0),
      jJ: x0 => x0.error,
      jK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      jL: x0 => x0.classList,
      jM: x0 => x0.extraAssets,
      k: (constructor, args) => {
        const factoryFunction = constructor.bind.apply(
            constructor, [null, ...args]);
        return new factoryFunction();
      },
      kB: (t, s) => t.set(s),
      kC: (x0,x1) => x0.test(x1),
      kD: x0 => x0.body,
      kE: x0 => x0.scrollTop,
      kF: x0 => x0.viewConstraints,
      kG: x0 => x0.pathname,
      kH: x0 => x0.orientation,
      kI: x0 => x0.close(),
      kJ: (x0,x1) => x0.delete(x1),
      kK: (x0,x1,x2) => x0.addEventListener(x1,x2),
      kL: x0 => x0.sheet,
      kM: x0 => x0.fontManifest,
      l: x0 => new Array(x0),
      lB: Function.prototype.call.bind(DataView.prototype.setFloat32),
      lC: x0 => x0.userAgent,
      lD: x0 => x0.visibilityState,
      lE: x0 => x0.offsetTop,
      lF: x0 => x0.hostElement,
      lG: (x0,x1,x2,x3) => x0.replaceState(x1,x2,x3),
      lH: (x0,x1) => x0.querySelector(x1),
      lI: x0 => x0.naturalHeight,
      lJ: (x0,x1,x2,x3) => globalThis.IDBKeyRange.bound(x0,x1,x2,x3),
      lK: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      lL: x0 => x0.head,
      lM: x0 => x0.assetManifest,
      m: o => [o],
      mB: Function.prototype.call.bind(DataView.prototype.getFloat32),
      mC: x0 => x0.navigator,
      mD: (x0,x1,x2) => x0.removeEventListener(x1,x2),
      mE: x0 => x0.scrollLeft,
      mF: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      mG: o => {
        const proto = Object.getPrototypeOf(o);
        return proto === Object.prototype || proto === null;
      },
      mH: (x0,x1) => { x0.title = x1 },
      mI: x0 => x0.naturalWidth,
      mJ: (x0,x1,x2) => x0.put(x1,x2),
      mK: x0 => x0.send(),
      mL: (x0,x1,x2) => x0.open(x1,x2),
      mM: x0 => x0.buildConfig,
      n: (o0, o1) => [o0, o1],
      nB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float32Array) return 1;
        return 2;
      },
      nC: Function.prototype.call.bind(String.prototype.toLowerCase),
      nD: (a, l) => a.length = l,
      nE: x0 => x0.offsetLeft,
      nF: x0 => ({runApp: x0}),
      nG: o => Object.keys(o),
      nH: (x0,x1) => x0.vibrate(x1),
      nI: (x0,x1) => { x0.src = x1 },
      nJ: () => new AbortController(),
      nK: x0 => x0.status,
      nL: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      nM: x0 => x0.length,
      o: (o0, o1, o2) => [o0, o1, o2],
      oB: Function.prototype.call.bind(DataView.prototype.getUint32),
      oC: Object.is,
      oD: x0 => x0.disconnect(),
      oE: x0 => x0.offsetParent,
      oF: () => typeof dartUseDateNowForTicks !== "undefined",
      oG: x0 => x0.state,
      oH: x0 => x0.arrayBuffer(),
      oI: x0 => x0.displayHeight,
      oJ: (x0,x1,x2,x3,x4,x5) => ({method: x0,headers: x1,body: x2,credentials: x3,redirect: x4,signal: x5}),
      oK: x0 => x0.response,
      oL: x0 => x0.persist(),
      oM: x0 => x0.getReader(),
      p: (o0, o1, o2, o3) => [o0, o1, o2, o3],
      pB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint32Array) return 1;
        return 2;
      },
      pC: x0 => x0.vendor,
      pD: x0 => new Intl.Locale(x0),
      pE: x0 => x0.offsetY,
      pF: () => Date.now(),
      pG: x0 => x0.hash,
      pH: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof ArrayBuffer) return 1;
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
          return 2;
        }
        return 3;
      },
      pI: x0 => x0.displayWidth,
      pJ: (x0,x1) => globalThis.fetch(x0,x1),
      pK: (x0,x1,x2) => x0.setRequestHeader(x1,x2),
      pL: x0 => x0.storage,
      pM: x0 => x0.value,
      q: (x0,x1,x2) => { x0[x1] = x2 },
      qB: Function.prototype.call.bind(DataView.prototype.getInt32),
      qC: (x0,x1) => x0.createTextNode(x1),
      qD: x0 => x0.region,
      qE: x0 => x0.offsetX,
      qF: () => 1000 * performance.now(),
      qG: x0 => x0.state,
      qH: x0 => x0.status,
      qI: x0 => x0.duration,
      qJ: (x0,x1) => x0.get(x1),
      qK: (x0,x1) => { x0.responseType = x1 },
      qL: (x0,x1) => x0.get(x1),
      qM: x0 => x0.done,
      r: (o, p) => o[p],
      rB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int32Array) return 1;
        return 2;
      },
      rC: (x0,x1) => { x0.id = x1 },
      rD: x0 => x0.script,
      rE: (o, p, r) => o.replace(p, () => r),
      rF: (x0,x1) => x0.requestAnimationFrame(x1),
      rG: (x0,x1) => x0.go(x1),
      rH: (x0,x1) => x0.fetch(x1),
      rI: (x0,x1) => ({frameIndex: x0,completeFramesOnly: x1}),
      rJ: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1,x2) { return wasmFunction(f,arguments.length,x0,x1,x2) }),
      rK: () => new XMLHttpRequest(),
      rL: (o, t) => typeof o === t,
      rM: x0 => x0.read(),
      s: () => globalThis,
      sB: o => o instanceof Uint16Array,
      sC: (x0,x1) => { x0.nonce = x1 },
      sD: x0 => x0.language,
      sE: (o, p, r) => o.replaceAll(p, () => r),
      sF: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      sG: (x0,x1) => x0.querySelectorAll(x1),
      sH: x0 => x0.content,
      sI: (x0,x1) => x0.decode(x1),
      sJ: (x0,x1) => x0.forEach(x1),
      sK: x0 => x0.hardwareConcurrency,
      sL: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      sM: x0 => x0.body,
      t: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      tB: Function.prototype.call.bind(DataView.prototype.getUint16),
      tC: x0 => x0.nonce,
      tD: x0 => x0.languages,
      tE: x0 => x0.deltaMode,
      tF: x0 => x0.now(),
      tG: (x0,x1) => x0.removeProperty(x1),
      tH: x0 => x0.document,
      tI: x0 => x0.image,
      tJ: x0 => x0.name,
      tK: x0 => x0.maxTouchPoints,
      tL: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      tM: (x0,x1) => new OffscreenCanvas(x0,x1),
      u: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      uB: o => o instanceof Int16Array,
      uC: () => globalThis.window.flutterConfiguration,
      uD: (x0,x1) => x0.observe(x1),
      uE: x0 => x0.deltaY,
      uF: x0 => x0.performance,
      uG: (x0,x1) => x0.add(x1),
      uH: x0 => x0.debugSkipFontRetryDelay,
      uI: x0 => x0.close(),
      uJ: x0 => x0.statusText,
      uK: x0 => x0.userAgent,
      uL: (x0,x1) => { x0.onerror = x1 },
      uM: x0 => x0.assetBase,
      v: (x0,x1) => ({addView: x0,removeView: x1}),
      vB: Function.prototype.call.bind(DataView.prototype.getInt16),
      vC: (x0,x1) => x0.attachShadow(x1),
      vD: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      vE: x0 => x0.deltaX,
      vF: x0 => new Uint8Array(x0),
      vG: x0 => x0.data,
      vH: (x0,x1,x2) => x0.set(x1,x2),
      vI: (x0,x1,x2,x3,x4) => ({type: x0,data: x1,premultiplyAlpha: x2,colorSpaceConversion: x3,preferAnimation: x4}),
      vJ: x0 => x0.url,
      vK: (d, precision) => d.toPrecision(precision),
      vL: x0 => x0.error,
      vM: x0 => x0.loader,
      w: (l, r) => l === r,
      wB: o => o instanceof Uint8ClampedArray,
      wC: (x0,x1) => x0.createElement(x1),
      wD: x0 => new ResizeObserver(x0),
      wE: x0 => x0.wheelDeltaY,
      wF: (x0,x1,x2) => x0.slice(x1,x2),
      wG: (x0,x1) => x0.removeAttribute(x1),
      wH: x0 => x0.fontFallbackBaseUrl,
      wI: x0 => new window.ImageDecoder(x0),
      wJ: x0 => x0.status,
      wK: (x0,x1) => x0.item(x1),
      wL: (x0,x1) => { x0.onsuccess = x1 },
      wM: () => globalThis._flutter,
      x: x0 => x0.random(),
      xB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint8Array) return 1;
        return 2;
      },
      xC: x0 => x0.scale,
      xD: (x0,x1) => x0.getPropertyValue(x1),
      xE: x0 => x0.wheelDeltaX,
      xF: (x0,x1) => x0.decode(x1),
      xG: (x0,x1) => { x0.value = x1 },
      xH: (handle) => clearInterval(handle),
      xI: x0 => x0.name,
      xJ: x0 => x0.getReader(),
      xK: (x0,x1) => x0.removeChild(x1),
      xL: x0 => x0.result,
      y: () => globalThis.Math,
      yB: Function.prototype.call.bind(DataView.prototype.setInt32),
      yC: x0 => x0.visualViewport,
      yD: x0 => globalThis.parseFloat(x0),
      yE: x0 => x0.bottom,
      yF: (x0,x1) => x0.adoptText(x1),
      yG: (x0,x1) => { x0.value = x1 },
      yH: (ms, c) =>
      setInterval(() => dartInstance.exports.$invokeCallback(c), ms),
      yI: x0 => x0.repetitionCount,
      yJ: x0 => x0.read(),
      yK: (x0,x1) => x0.appendChild(x1),
      yL: (x0,x1) => { x0.onupgradeneeded = x1 },
      z: (x0,x1,x2,x3) => x0.addEventListener(x1,x2,x3),
      zB: Function.prototype.call.bind(DataView.prototype.setUint32),
      zC: x0 => x0.devicePixelRatio,
      zD: (x0,x1) => x0.getComputedStyle(x1),
      zE: x0 => x0.right,
      zF: x0 => x0.first(),
      zG: x0 => x0.value,
      zH: () => Date.now(),
      zI: x0 => x0.frameCount,
      zJ: x0 => x0.value,
      zK: x0 => x0.click(),
      zL: (x0,x1) => x0.createObjectStore(x1),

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
