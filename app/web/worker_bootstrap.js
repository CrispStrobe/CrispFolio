// The main app queues jobs until the worker sends its ready message. Keep
// startup failures here so a blocked Wasm module can use the JS worker.
(async () => {
  const version = self.location.search;
  try {
    const [dart, response] = await Promise.all([
      import('./worker.mjs' + version),
      fetch('./worker.wasm' + version),
    ]);
    const module = await dart.compileStreaming(response);
    const app = await module.instantiate({}, {
      loadDeferredModules: async (moduleNames, handleModule) => {
        await Promise.all(moduleNames.map(async name => {
          const res = await fetch('./' + name + version);
          if (!res.ok) throw new Error('Failed to load worker module ' + name);
          await handleModule(name, res);
        }));
      },
    });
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
