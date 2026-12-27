// Self-hosted decoders, loaded only when opening a local document. Never pass
// file names or URLs to a parser. A PDF.js worker may take ownership of data.
const maxSide = 2560;
const maxPages = 10000;
const url = path => new URL('./scan-codecs/' + path, import.meta.url).href;

export async function openScan(format, bytes) {
  let book;
  if (format === 'pdf') book = await openPdf(bytes);
  else if (format === 'djvu' || format === 'djv') book = await openDjvu(bytes);
  else throw new Error('Unsupported scan format');
  if (book.count < 1 || book.count > maxPages) {
    await book.close();
    throw new Error('Expected 1 to 10000 pages');
  }
  // Serialize rapid preview changes. The worker and the PDF page cache only
  // need to hold one raster, and closing waits for the current page.
  let idle = Promise.resolve(), closing;
  return {
    count: book.count,
    async render(index) {
      if (closing) throw new Error('Document closed');
      const page = idle.then(() => book.render(index));
      idle = page.then(() => {}, () => {});
      return page;
    },
    close() {
      return closing ??= idle.then(() => book.close());
    },
  };
}

async function openPdf(bytes) {
  const pdf = await import(url('pdf/pdf.min.mjs'));
  pdf.GlobalWorkerOptions.workerSrc = url('pdf/pdf.worker.min.mjs');
  const task = pdf.getDocument({
    data: bytes.slice(),
    cMapUrl: url('pdf/cmaps/'),
    cMapPacked: true,
    useSystemFonts: true,
    standardFontDataUrl: url('pdf/standard_fonts/'),
    iccUrl: url('pdf/iccs/'),
    wasmUrl: url('pdf/wasm/'),
    enableXfa: false,
    stopAtErrors: true,
    canvasMaxAreaInBytes: 64 * 1024 * 1024,
  });
  let doc;
  try {
    doc = await task.promise;
  } catch (error) {
    await task.destroy();
    throw error;
  }
  return {
    count: doc.numPages,
    close: () => task.destroy(),
    async render(index) {
      const page = await doc.getPage(index + 1);
      const canvas = document.createElement('canvas');
      try {
        const {width, height} = page.getViewport({scale: 1});
        const scale = maxSide / Math.max(width, height);
        if (!Number.isFinite(scale) || scale <= 0) throw new Error('Invalid PDF page size');
        const viewport = page.getViewport({scale});
        canvas.width = Math.max(1, Math.round(viewport.width));
        canvas.height = Math.max(1, Math.round(viewport.height));
        await page.render({canvas, viewport}).promise;
        const png = await new Promise(resolve => canvas.toBlob(resolve, 'image/png'));
        if (!png) throw new Error('Could not encode PDF page');
        return new Uint8Array(await png.arrayBuffer());
      } finally {
        page.cleanup();
        canvas.width = canvas.height = 0;
      }
    },
  };
}

// A dedicated worker keeps synchronous DjVu decoding off the Flutter UI
// thread. Termination also releases all Wasm memory once the book closes.
async function openDjvu(bytes) {
  const worker = new Worker(import.meta.url, {type: 'module'});
  let pending;
  let closed = false;
  async function close() {
    closed = true;
    worker.terminate();
    pending?.reject(new Error('DjVu document closed'));
    pending = null;
  }
  worker.onerror = event => {
    pending?.reject(new Error(event.message || 'DjVu worker failed'));
    void close();
  };
  worker.onmessage = ({data}) => {
    if (data.error) pending?.reject(new Error(data.error));
    else pending?.resolve(data.result);
    pending = null;
  };
  function request(value, transfer = []) {
    if (closed || pending) throw new Error('DjVu document is closed or busy');
    return new Promise((resolve, reject) => {
      worker.postMessage(value, transfer);
      pending = {resolve, reject};
    });
  }
  try {
    const input = bytes.slice();
    const count = await request(input, [input.buffer]);
    return {count, render: index => request(index), close};
  } catch (error) {
    await close();
    throw error;
  }
}

if (typeof document === 'undefined') {
  let doc;
  self.onmessage = async ({data}) => {
    try {
      if (!doc) {
        const djvu = await import(url('djvu/djvu_rs.js'));
        await djvu.default();
        doc = djvu.WasmDocument.from_bytes(data);
        self.postMessage({result: doc.page_count()});
        return;
      }
      const page = doc.page(data);
      try {
        const source = page.dpi();
        const side = Math.max(page.width_at(source), page.height_at(source));
        const dpi = Math.floor(source * Math.min(1, maxSide / side));
        if (!dpi || !side) throw new Error('Invalid DjVu page size');
        const width = page.width_at(dpi), height = page.height_at(dpi);
        const canvas = new OffscreenCanvas(width, height);
        const image = new ImageData(page.render(dpi), width, height);
        canvas.getContext('2d').putImageData(image, 0, 0);
        const png = await canvas.convertToBlob({type: 'image/png'});
        const result = new Uint8Array(await png.arrayBuffer());
        self.postMessage({result}, [result.buffer]);
      } finally {
        page.free();
      }
    } catch (error) {
      self.postMessage({error: String(error)});
    }
  };
}
