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
            AB: (t, s) => t.set(s),
      AC: s => new Date(s * 1000).getTimezoneOffset() * 60,
      AD: x0 => x0.status,
      AE: (o, p) => p in o,
      B: s => printToConsole(s),
      BB: (o) => new DataView(o.buffer, o.byteOffset, o.byteLength),
      BC: Date.now,
      BD: x0 => x0.getReader(),
      BE: x0 => x0.groups,
      C: Function.prototype.call.bind(Number.prototype.toString),
      CB: Function.prototype.call.bind(Object.getOwnPropertyDescriptor(DataView.prototype, 'byteLength').get),
      CC: s => s.toUpperCase(),
      CD: x0 => x0.read(),
      CE: (x0,x1,x2) => x0.postMessage(x1,x2),
      D: Function.prototype.call.bind(BigInt.prototype.toString),
      DB: Function.prototype.call.bind(DataView.prototype.setUint8),
      DC: (map, o, v) => map.set(o, v),
      DD: x0 => x0.value,
      DE: (o) => Array.isArray(o) || o instanceof Array,
      E: (exn) => {
        let stackString = exn.toString();
        let frames = stackString.split('\n');
        let drop = 4;
        if (frames[0].startsWith('Error')) {
            drop += 1;
        }
        return frames.slice(drop).join('\n');
      },
      EB: o => o.byteOffset,
      EC: (map, o) => map.get(o),
      ED: x0 => x0.done,
      EE: (o) => {
        return o instanceof Object.getPrototypeOf(Int8Array);
      },
      F: () => new Error().stack,
      FB: o => o.buffer,
      FC: () => new WeakMap(),
      FD: x0 => x0.cancel(),
      FE: a => a.length,
      G: s => JSON.stringify(s),
      GB: (b, o) => new DataView(b, o),
      GC: s => s.trimRight(),
      GD: x0 => x0.body,
      GE: o => o instanceof Array,
      H: Function.prototype.call.bind(Number.prototype.toString),
      HB: (b, o, l) => new DataView(b, o, l),
      HC: s => {
        if (!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(s)) {
          return NaN;
        }
        return parseFloat(s);
      },
      HD: o => typeof o === 'function' && o[jsWrappedDartFunctionSymbol] === true,
      HE: (a, i) => a.splice(i, 1)[0],
      I: Function.prototype.call.bind(String.prototype.indexOf),
      IB: (o, start, length) => new Float32Array(o.buffer, o.byteOffset + start, length),
      IC: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float32Array) return 1;
        return 2;
      },
      ID: f => f.dartFunction,
      IE: a => a.pop(),
      J: (s, p, i) => s.lastIndexOf(p, i),
      JB: Function.prototype.call.bind(DataView.prototype.getFloat32),
      JC: () => Date.now(),
      JD: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      JE: (a, i) => a.splice(i, 1),
      K: o => o,
      KB: Function.prototype.call.bind(DataView.prototype.getUint8),
      KC: (ms, c) =>
      setTimeout(() => dartInstance.exports.$invokeCallback(c),ms),
      KD: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1) { return wasmFunction(f,arguments.length,x0,x1) }),
      KE: (a, i, v) => a[i] = v,
      L: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'number') return 1;
        return 2;
      },
      LB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint8Array) return 1;
        return 2;
      },
      LC: () => typeof dartUseDateNowForTicks !== "undefined",
      LD: (p, s, f) => p.then(s, (e) => f(e, e === undefined)),
      LE: (a, l) => a.length = l,
      M: x0 => x0.index,
      MB: (o, start, length) => new Uint8Array(o.buffer, o.byteOffset + start, length),
      MC: () => 1000 * performance.now(),
      MD: Function.prototype.call.bind(DataView.prototype.setFloat64),
      ME: (a, s) => a.join(s),
      N: o => String(o),
      NB: Function.prototype.call.bind(DataView.prototype.setFloat32),
      NC: x0 => new Float32Array(x0),
      ND: (o, start, length) => new Float64Array(o.buffer, o.byteOffset + start, length),
      NE: (a, s, e) => a.slice(s, e),
      O: o => o === undefined,
      OB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI8ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      OC: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      OD: Function.prototype.call.bind(DataView.prototype.setInt32),
      OE: x0 => x0.data,
      P: (x0,x1) => x0.exec(x1),
      PB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmI32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      PC: (s) => +s,
      PD: (o, start, length) => new Int32Array(o.buffer, o.byteOffset + start, length),
      PE: (x0,x1,x2) => x0.open(x1,x2),
      Q: (x0,x1) => { x0.lastIndex = x1 },
      QB: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.multiply8(x1,x2,x3,x4,x5,x6,x7,x8),
      QC: (x0,x1) => x0.get(x1),
      QD: Function.prototype.call.bind(DataView.prototype.setInt16),
      QE: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      R: o => o,
      RB: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const setValue = dartInstance.exports.$wasmF32ArraySet;
        for (let i = 0; i < length; i++) {
          setValue(wasmArray, wasmArrayOffset + i, jsArray[jsArrayOffset + i]);
        }
      },
      RC: (o, c) => o instanceof c,
      RD: (o, start, length) => new Int16Array(o.buffer, o.byteOffset + start, length),
      RE: x0 => x0.persist(),
      S: (s, m) => {
        try {
          return new RegExp(s, m);
        } catch (e) {
          return String(e);
        }
      },
      SB: o => o.byteLength,
      SC: (o, p) => o[p],
      SD: (o, start, length) => new Uint8ClampedArray(o.buffer, o.byteOffset + start, length),
      SE: x0 => x0.storage,
      T: o => o instanceof RegExp,
      TB: (x0,x1) => x0.grow(x1),
      TC: (o, t) => typeof o === t,
      TD: (o, i) => o[i],
      TE: x0 => x0.navigator,
      U: (string, times) => string.repeat(times),
      UB: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof ArrayBuffer) return 1;
        if (globalThis.SharedArrayBuffer !== undefined &&
            o instanceof SharedArrayBuffer) {
          return 2;
        }
        return 3;
      },
      UC: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      UD: o => o.length,
      UE: () => globalThis.window,
      V: o => o,
      VB: x0 => x0.buffer,
      VC: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      VD: o => {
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
      VE: (o, p) => p in o,
      W: o => {
        if (o === undefined || o === null) return 0;
        if (typeof o === 'boolean') return 1;
        return 2;
      },
      WB: x0 => x0.memory,
      WC: (x0,x1) => { x0.onerror = x1 },
      WD: o => {
        if (o === null || o === undefined) return 0;
        if (typeof(o) === 'string') return 1;
        return 2;
      },
      WE: (x0,x1) => { x0.onupgradeneeded = x1 },
      X: x0 => x0.dotAll,
      XB: (x0,x1,x2,x3,x4,x5,x6,x7,x8) => x0.attend(x1,x2,x3,x4,x5,x6,x7,x8),
      XC: x0 => x0.message,
      XD: x0 => x0.headers,
      XE: (x0,x1) => x0.createObjectStore(x1),
      Y: x0 => x0.unicode,
      YB: Function.prototype.call.bind(DataView.prototype.getInt8),
      YC: x0 => x0.error,
      YD: x0 => x0.signal,
      YE: () => globalThis,
      Z: x0 => x0.ignoreCase,
      ZB: Function.prototype.call.bind(DataView.prototype.setInt8),
      ZC: (x0,x1) => { x0.onsuccess = x1 },
      ZD: () => ({}),
      a: x0 => x0.multiline,
      aB: (o, start, length) => new Int8Array(o.buffer, o.byteOffset + start, length),
      aC: x0 => x0.result,
      aD: (o, p, v) => o[p] = v,
      b: (exn) => {
        if (exn instanceof Error) {
          return exn.stack;
        } else {
          return null;
        }
      },
      bB: Function.prototype.call.bind(DataView.prototype.getUint16),
      bC: (x0,x1,x2) => x0.transaction(x1,x2),
      bD: () => [],
      c: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      cB: (o, offsetInBytes, lengthInBytes) => {
        var dst = new ArrayBuffer(lengthInBytes);
        new Uint8Array(dst).set(new Uint8Array(o, offsetInBytes, lengthInBytes));
        return new DataView(dst);
      },
      cC: (x0,x1) => x0.objectStore(x1),
      cD: (a, i) => a.push(i),
      d: (x0,x1) => x0.postMessage(x1),
      dB: (x0,x1,x2,x3,x4,x5,x6) => x0.multiply(x1,x2,x3,x4,x5,x6),
      dC: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      dD: x0 => new Int8Array(x0),
      e: (c) =>
      queueMicrotask(() => dartInstance.exports.$invokeCallback(c)),
      eB: (x0,x1,x2,x3) => x0.pack(x1,x2,x3),
      eC: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      eD: x0 => new Uint8ClampedArray(x0),
      f: x0 => new Array(x0),
      fB: Function.prototype.call.bind(DataView.prototype.getFloat64),
      fC: (wasmFunction,f) => finalizeWrapper(f, function(x0) { return wasmFunction(f,arguments.length,x0) }),
      fD: x0 => new Int16Array(x0),
      g: o => [o],
      gB: Function.prototype.call.bind(DataView.prototype.getInt32),
      gC: (x0,x1) => { x0.onerror = x1 },
      gD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI16ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      h: (o0, o1) => [o0, o1],
      hB: Function.prototype.call.bind(DataView.prototype.getInt16),
      hC: (x0,x1) => { x0.onabort = x1 },
      hD: x0 => new Uint16Array(x0),
      i: (o0, o1, o2) => [o0, o1, o2],
      iB: (decoder, codeUnits) => decoder.decode(codeUnits),
      iC: (x0,x1) => { x0.oncomplete = x1 },
      iD: x0 => new Int32Array(x0),
      j: (o0, o1, o2, o3) => [o0, o1, o2, o3],
      jB: () => new TextDecoder("utf-8", {fatal: true}),
      jC: x0 => x0.error,
      jD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI32ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      k: (x0,x1,x2) => { x0[x1] = x2 },
      kB: () => new TextDecoder("utf-8", {fatal: false}),
      kC: (x0,x1,x2) => x0.put(x1,x2),
      kD: x0 => new Uint32Array(x0),
      l: (x0,x1) => { x0.onmessage = x1 },
      lB: Function.prototype.call.bind(DataView.prototype.getUint32),
      lC: (x0,x1) => x0.delete(x1),
      lD: x0 => new Float64Array(x0),
      m: (a, i) => a[i],
      mB: Function.prototype.call.bind(DataView.prototype.getBigUint64),
      mC: b => !!b,
      mD: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmF64ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      n: (l, r) => l === r,
      nB: (string, token) => string.split(token),
      nC: (x0,x1,x2,x3) => globalThis.IDBKeyRange.bound(x0,x1,x2,x3),
      nD: x0 => new ArrayBuffer(x0),
      o: x0 => x0.random(),
      oB: Function.prototype.call.bind(String.prototype.toLowerCase),
      oC: x0 => x0.abort(),
      oD: (x0,x1,x2) => new Uint8Array(x0,x1,x2),
      p: () => globalThis.Math,
      pB: Object.is,
      pC: s => {
        if (/[[\]{}()*+?.\\^$|]/.test(s)) {
            s = s.replace(/[[\]{}()*+?.\\^$|]/g, '\\$&');
        }
        return s;
      },
      pD: (x0,x1,x2) => new DataView(x0,x1,x2),
      q: (x0,x1) => x0[x1],
      qB: (o, p, r) => o.replace(p, () => r),
      qC: (handle) => clearTimeout(handle),
      qD: (o, p) => o[p],
      r: x0 => x0.length,
      rB: (o, p, r) => o.replaceAll(p, () => r),
      rC: () => new AbortController(),
      rD: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Float64Array) return 1;
        return 2;
      },
      s: x0 => x0.pop(),
      sB: (d, digits) => d.toFixed(digits),
      sC: (x0,x1,x2,x3,x4,x5) => ({method: x0,headers: x1,body: x2,credentials: x3,redirect: x4,signal: x5}),
      sD: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Uint32Array) return 1;
        return 2;
      },
      t: x0 => x0.flags,
      tB: s => s.trim(),
      tC: (x0,x1) => globalThis.fetch(x0,x1),
      tD: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int32Array) return 1;
        return 2;
      },
      u: (x0,x1,x2,x3) => x0.activate(x1,x2,x3),
      uB: (x0,x1,x2) => x0.share(x1,x2),
      uC: (x0,x1) => x0.get(x1),
      uD: o => o instanceof Uint16Array,
      v: x0 => new WebAssembly.Instance(x0),
      vB: (x0,x1) => x0.test(x1),
      vC: (wasmFunction,f) => finalizeWrapper(f, function(x0,x1,x2) { return wasmFunction(f,arguments.length,x0,x1,x2) }),
      vD: o => o instanceof Int16Array,
      w: x0 => x0.exports,
      wB: Function.prototype.call.bind(DataView.prototype.setUint16),
      wC: (x0,x1) => x0.forEach(x1),
      wD: o => o instanceof Uint8ClampedArray,
      x: x0 => new WebAssembly.Module(x0),
      xB: (o, start, length) => new Uint16Array(o.buffer, o.byteOffset + start, length),
      xC: x0 => x0.name,
      xD: o => {
        if (o === null || o === undefined) return 0;
        if (o instanceof Int8Array) return 1;
        return 2;
      },
      y: x0 => new Uint8Array(x0),
      yB: Function.prototype.call.bind(DataView.prototype.setUint32),
      yC: x0 => x0.statusText,
      yD: () => {
        // On browsers return `globalThis.location.href`
        if (globalThis.location != null) {
          return globalThis.location.href;
        }
        return null;
      },
      z: (jsArray, jsArrayOffset, wasmArray, wasmArrayOffset, length) => {
        const getValue = dartInstance.exports.$wasmI8ArrayGet;
        for (let i = 0; i < length; i++) {
          jsArray[jsArrayOffset + i] = getValue(wasmArray, wasmArrayOffset + i);
        }
      },
      zB: (o, start, length) => new Uint32Array(o.buffer, o.byteOffset + start, length),
      zC: x0 => x0.url,
      zD: s => s.trimLeft(),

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

    

    dartInstance = await WebAssembly.instantiate(this.module, {
      ...baseImports,
      ...additionalImports,
      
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
