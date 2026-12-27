// Imported on the first local OCR request. No image, crop or file name leaves
// this tab. The only network requests are for fixed same-origin assets.
import Tesseract from './ocr-codecs/tesseract.esm.min.js';

const root = new URL('./ocr-codecs/', import.meta.url).href;
const revision = '87416418657359cb625c412a48b6e1d6d41c29bd';
const languages = new Set('eng deu deu_latf lat fra spa ita por grc ell ara heb syr fas'.split(' '));
const aliases = new Map(Object.entries({
  '': 'eng', und: 'eng', en: 'eng', de: 'deu', ger: 'deu', frk: 'deu_latf',
  la: 'lat', fr: 'fra', fre: 'fra', es: 'spa', it: 'ita', pt: 'por',
  el: 'ell', gre: 'ell', ar: 'ara', he: 'heb', fa: 'fas', per: 'fas',
}));

function language(tag) {
  const [base, script] = tag.trim().toLowerCase().split(/[-_]/);
  const code = aliases.get(base) ?? base;
  if (!languages.has(code)) throw new Error('Unsupported browser OCR language');
  return code === 'deu' && script === 'latf' ? 'deu_latf' : code;
}

let engine, current, idle;
let queue = Promise.resolve();

function reset() {
  clearTimeout(idle);
  engine?.terminate();
  engine = current = undefined;
}

// A crashed worker must not block subsequent pages in the queue.
async function bounded(job) {
  let timer;
  try {
    return await Promise.race([job, new Promise((_, reject) => {
      timer = setTimeout(() => reject(new Error('Browser OCR timed out')), 120000);
    })]);
  } finally {
    clearTimeout(timer);
  }
}

async function start(code) {
  if (current === code) return;
  reset();
  // Tesseract.js reports some initialization errors only via errorHandler.
  const loading = new Promise((resolve, reject) => {
    Tesseract.createWorker(code, Tesseract.OEM.LSTM_ONLY, {
      workerPath: root + 'worker.min.js', workerBlobURL: false, corePath: root,
      langPath: root + revision, gzip: false, cacheMethod: 'none', errorHandler: reject,
    }).then(resolve, reject);
  });
  try {
    engine = await bounded(loading);
    current = code;
  } catch (error) {
    loading.then(late => late.terminate(), () => {});
    throw error;
  }
}

const score = value => Number.isFinite(value) && value >= 0 ? Math.min(value / 100, 1) : -1;
const corners = ([l, t, r, b]) => [[l, t], [r, t], [r, b], [l, b]];

function layout(page, blocks, sx, sy) {
  const box = ({x0, y0, x1, y1}) => [x0 * sx, y0 * sy, x1 * sx, y1 * sy];
  for (const block of blocks) {
    const id = 'r' + (page.regions.length + 1);
    const bbox = box(block.bbox);
    page.regions.push({id, type: 'text', bbox, polygon: corners(bbox), score: score(block.confidence)});
    for (const paragraph of block.paragraphs) {
      for (const line of paragraph.lines) {
        const bounds = box(line.bbox);
        const base = line.baseline;
        page.lines.push({
          id: 'l' + (page.lines.length + 1), region_id: id,
          bbox: bounds, boundary: corners(bounds),
          baseline: base ? [[base.x0 * sx, base.y0 * sy], [base.x1 * sx, base.y1 * sy]] : [],
          text: line.text.trimEnd(), confidence: score(line.confidence),
        });
      }
    }
  }
}

async function run(bytes, code, supplied) {
  const image = await createImageBitmap(new Blob([bytes]));
  const {width, height} = image;
  const canvas = document.createElement('canvas');
  const page = {width, height, regions: [], lines: [],
    recognizer: 'Tesseract.js 7.0.0 tessdata_fast@' + revision + '/' + code,
    segmenter: supplied.length ? 'supplied' : 'Tesseract.js 7.0.0 PSM_AUTO'};
  try {
    await start(code);
    await bounded(engine.setParameters({tessedit_pageseg_mode: supplied.length ? '7' : '3'}));
    // Draw only the selected area. Keep original pixel coordinates in every
    // result, including very large pages that require downsampling.
    function draw(left, top, right, bottom) {
      const w = right - left, h = bottom - top;
      if (!(left >= 0 && top >= 0 && right <= width && bottom <= height && w > 0 && h > 0)) {
        throw new Error('Invalid OCR line bounds');
      }
      const scale = Math.min(1, 3072 / Math.max(w, h));
      canvas.width = Math.max(1, Math.round(w * scale));
      canvas.height = Math.max(1, Math.round(h * scale));
      const ctx = canvas.getContext('2d');
      ctx.fillStyle = 'white';
      ctx.fillRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(image, left, top, w, h, 0, 0, canvas.width, canvas.height);
    }
    if (supplied.length) {
      for (const line of supplied) {
        draw(...line.bbox);
        const {data} = await bounded(engine.recognize(canvas));
        page.lines.push({...line, text: data.text.trimEnd(), confidence: score(data.confidence)});
      }
    } else {
      draw(0, 0, width, height);
      const {data} = await bounded(engine.recognize(canvas, {}, {blocks: true}));
      layout(page, data.blocks ?? [], width / canvas.width, height / canvas.height);
    }
    return JSON.stringify(page);
  } finally {
    image.close();
    canvas.width = canvas.height = 0;
  }
}

export function ocrImage(bytes, tag, lines) {
  const job = queue.then(async () => {
    clearTimeout(idle);
    try {
      return await run(bytes, language(tag), JSON.parse(lines));
    } catch (error) {
      reset();
      throw error;
    } finally {
      if (engine) idle = setTimeout(reset, 60000);
    }
  });
  queue = job.then(() => {}, () => {});
  return job;
}
