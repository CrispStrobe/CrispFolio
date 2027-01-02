// One analysis per dedicated worker. The reader supplies the installed bytes
// and terminates the worker after a result, error or cancellation.
import createModule from './crispnlp/crispnlp.mjs';

self.onmessage = async ({ data: [bytes, expected, text, language, edition] }) => {
  try {
    if (!['ar', 'la', 'grc'].includes(language)) throw Error('Unsupported CrispNLP language.');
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
    const raw = engine.UTF8ToString(output);
    if (language === 'ar' && edition && engine._crispembed_nlp_rank_classical) {
      try {
        const document = JSON.parse(raw);
        rankEdition(engine, call, document.tokens, JSON.parse(edition));
        self.postMessage([true, JSON.stringify(document)]);
        return;
      } catch {
        // A missing or malformed optional layer must never hide syntax.
      }
    }
    self.postMessage([true, raw]);
  } catch (e) {
    self.postMessage([false, String(e.message || e)]);
  }
};

// Keep model and edition tokenization independent. The ranker receives
// contiguous matched words only and returns indices into the unchanged lists.
function rankEdition(engine, call, tokens, rows) {
  const starts = new Map(rows.map(row => [row[0], row]));
  let span = [], words = [], size = 0, prior = [];
  function flush(stop = '') {
    if (!span.length) {
      prior = [];
      return;
    }
    if (stop) span.at(-1).after = stop;
    if (prior.length) span[0].beforeComma = prior;
    const ptr = call('crispembed_nlp_rank_classical', ['string'], [JSON.stringify(span)]);
    try {
      const results = JSON.parse(engine.UTF8ToString(ptr));
      if (results.length !== span.length) throw Error('Unaligned ranking');
      results.forEach(([index, rule], i) => {
        if (Number.isInteger(index) && index >= 0 && index < span[i].analyses.length &&
            typeof rule === 'string' && rule.length) {
          words[i].editionRank = [index, rule];
        }
      });
    } finally {
      engine._crispembed_nlp_rank_free(ptr);
    }
    prior = stop === '،' ? span.slice(-5).map(t => t.text) : [];
    span = [];
    words = [];
    size = 0;
  }
  for (const token of tokens) {
    const row = starts.get(token.start);
    if (!row || row[1] !== token.end || row[2] !== token.text || token.pos === 'PUNCT') {
      flush(token.pos === 'PUNCT' ? token.text : '');
      continue;
    }
    const forms = JSON.parse(row[3]);
    if (!Array.isArray(forms) || !forms.length || forms.some(f => !f || typeof f.diac !== 'string')) {
      flush();
      continue;
    }
    // ccall copies UTF-8 strings onto the 4 MiB Wasm stack.
    if (size + row[3].length > 512 * 1024 || span.length >= 256) flush();
    size += row[3].length;
    // Mirror the native first pass for bare lexical words. Prefer a faithful
    // analysis with the model's class, keeping the edition indices stable.
    const entry = {text: token.text, upos: token.pos, analyses: forms};
    if (['NOUN', 'VERB', 'ADJ'].includes(token.pos)) {
      const pos = token.pos.toLowerCase();
      const selected = forms.findIndex(form =>
        form.pos === pos && form.diac.replace(/[\u064b-\u0652\u0670]/gu, '') === token.text);
      if (selected >= 0) entry.selected = selected;
    }
    span.push(entry);
    words.push(token);
  }
  flush();
}
