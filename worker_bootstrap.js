// The main app queues jobs until the worker sends its ready message. Keep
// startup failures here so a blocked Wasm module can use the JS worker.
(async () => {
  const version = self.location.search;
  try {
    const dart = await import('./worker.mjs' + version);
    const module = await dart.compileStreaming(fetch('./worker.wasm' + version));
    const app = await module.instantiate({});
    app.invokeMain();
  } catch (error) {
    console.warn('Using the JavaScript worker', error);
    try {
      importScripts('./worker.js' + version);
    } catch (fallbackError) {
      // Trigger Worker.onerror in the page so it can process jobs locally.
      setTimeout(() => { throw fallbackError; });
    }
  }
})();
