// One analysis per dedicated worker. The reader supplies the installed bytes
// and terminates the worker after a result, error or cancellation.
import createModule from './crispnlp/crispnlp.mjs';

self.onmessage = async ({ data: [bytes, expected, text, language] }) => {
  try {
    if (language !== 'ar' && language !== 'la') throw Error('Unsupported CrispNLP language.');
    const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
    if (Array.from(digest, b => b.toString(16).padStart(2, '0')).join('') !== expected) {
      throw Error('CrispNLP model checksum mismatch.');
    }
    const engine = await createModule();
    const path = '/model.gguf';
    engine.FS.writeFile(path, bytes);
    const error = engine._malloc(1024);
    function call(name, types, args) {
      const result = engine.ccall(name, 'number', [...types, 'number', 'number'],
        [...args, error, 1024]);
      if (!result) throw Error(engine.UTF8ToString(error) || 'CrispNLP analysis failed.');
      return result;
    }
    const handle = call('crispembed_nlp_init', ['string', 'string', ...Array(6).fill('number')],
      [language, path, 0, 0, 0, 0, 0, 1]);
    engine.FS.unlink(path);
    const output = call('crispembed_arabic_process', ['number', 'string'], [handle, text]);
    self.postMessage([true, engine.UTF8ToString(output)]);
  } catch (e) {
    self.postMessage([false, String(e.message || e)]);
  }
};
