@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:test/test.dart';

/// The start of a model file that has only these texts as metadata.
Uint8List _gguf(Map<String, String> texts) {
  final out = BytesBuilder()..add(utf8.encode('GGUF'));
  void number(int value, int bytes) =>
      out.add([for (var i = 0; i < bytes; i++) (value >> (8 * i)) & 255]);
  void text(String value) {
    number(utf8.encode(value).length, 8);
    out.add(utf8.encode(value));
  }

  number(3, 4);
  number(0, 8);
  number(texts.length, 8);
  texts.forEach((key, value) {
    text(key);
    number(8, 4);
    text(value);
  });
  return out.toBytes();
}

Future<String> _library(Directory folder) async {
  final lib = '${folder.path}/libocr.so';
  final source = File('${folder.path}/mock.c')..writeAsStringSync(_mock);
  final result = await Process.run('cc', [
    Platform.isMacOS ? '-dynamiclib' : '-shared',
    '-fPIC',
    source.path,
    '-o',
    lib,
  ]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return lib;
}

final _noCompiler =
    !(Platform.isLinux || Platform.isMacOS) || Process.runSync('which', ['cc']).exitCode != 0;

void main() {
  test('Eynollah finds lines, reads them by outline and says where they stand', () async {
    final folder = await Directory.systemTemp.createTemp('folio-htr-test-');
    addTearDown(() => folder.delete(recursive: true));
    final lib = await _library(folder);
    final seg = '${folder.path}/seg.gguf', rec = '${folder.path}/rec.gguf';
    File(seg).writeAsBytesSync(_gguf({'general.architecture': 'eynollah_seg'}));
    File(rec).writeAsBytesSync(_gguf({'general.architecture': 'eynollah_ocr'}));
    expect(NativeHtrEngine.resolveKind(HtrRecognizerKind.auto, rec), HtrRecognizerKind.eynollah);
    // The mock has no segmenter of Kraken.
    expect(NativeHtrEngine.supports(lib, recognizer: HtrRecognizerKind.eynollah), isFalse);
    expect(
      NativeHtrEngine.supports(lib, recognizer: HtrRecognizerKind.eynollah, segmenterModel: seg),
      isTrue,
    );
    final engine = NativeHtrEngine(lib, segmenterModel: seg, recognizerModel: rec);
    addTearDown(engine.close);
    final page = await engine.transcribeImage(Uint8List.fromList([42]));
    expect(page.regions.single.id, 'r0');
    final line = page.lines.single;
    expect((line.text, line.regionId), ('ſo 3', 'r0'));
    expect(line.confidence, closeTo(.9, .001));
    expect(line.baseline.map((p) => (p.x, p.y)), [(0, 3), (2, 3.5), (4, 3)]);

    HtrLine again(List<HtrPoint> baseline, List<HtrPoint> outline) => HtrLine(
      id: 'l',
      type: 'default',
      regionId: 'r0',
      column: 0,
      baseline: baseline,
      boundary: outline,
      bbox: const [0, 0, 4, 4],
      score: 1,
      text: '',
      confidence: -1,
    );
    // Keeps a corrected baseline, and takes the box where there is no outline.
    final lines = await engine.recognizeLines(Uint8List.fromList([42]), [
      again(const [HtrPoint(0, 2), HtrPoint(4, 2)], const []),
    ]);
    expect(lines.single.text, 'ſo 4');
    expect(lines.single.baseline.map((p) => p.y), [2, 2]);
  }, skip: _noCompiler);

  test('Greek Compact auto detection preserves UTF-8 lines and unavailable confidence', () async {
    final folder = await Directory.systemTemp.createTemp('folio-htr-test-');
    addTearDown(() => folder.delete(recursive: true));
    final lib = await _library(folder);
    final seg = '${folder.path}/seg.gguf', rec = '${folder.path}/greek.gguf';
    File(seg).writeAsBytesSync(_gguf({'general.architecture': 'eynollah_seg'}));
    File(rec).writeAsBytesSync(_gguf({'general.architecture': 'greek_compact'}));
    final kind = NativeHtrEngine.resolveKind(HtrRecognizerKind.auto, rec);
    expect(kind, HtrRecognizerKind.greekCompact);
    expect(NativeHtrEngine.supports(lib, recognizer: kind, segmenterModel: seg), isTrue);
    final engine = NativeHtrEngine(lib, segmenterModel: seg, recognizerModel: rec);
    addTearDown(engine.close);
    final page = await engine.transcribeImage(Uint8List.fromList([42]));
    expect(page.lines.single.text, 'λόγος');
    expect(page.lines.single.confidence, -1);
  }, skip: _noCompiler);

  test('Kraken models read a corrected line along its baseline', () async {
    final folder = await Directory.systemTemp.createTemp('folio-htr-test-');
    addTearDown(() => folder.delete(recursive: true));
    final lib = await _library(folder);
    HtrLine line(List<HtrPoint> baseline) => HtrLine(
      id: 'l',
      type: 'default',
      regionId: '',
      column: 0,
      baseline: baseline,
      boundary: const [HtrPoint(0, 0), HtrPoint(4, 0), HtrPoint(4, 4), HtrPoint(0, 4)],
      bbox: const [0, 0, 5, 5],
      score: 1,
      text: '',
      confidence: -1,
    );
    final lines = [
      line(const [HtrPoint(0, 3), HtrPoint(4, 3)]),
      line(const []),
    ];
    Future<List<String>> read(String format, HtrCropMode mode) async {
      final rec = '${folder.path}/$format.gguf';
      File(rec).writeAsBytesSync(
        _gguf({'general.architecture': 'ppocrv6', 'ppocrv6.source_format': format}),
      );
      final engine = NativeHtrEngine(lib, recognizerModel: rec);
      try {
        final read = await engine.recognizeLines(Uint8List.fromList([42]), lines, cropMode: mode);
        return [for (final l in read) l.text];
      } finally {
        await engine.close();
      }
    }

    // The mock straightens to 7 x 2 pixels. The box has 5 x 5.
    expect(await read('kraken', HtrCropMode.baseline), ['7x2', '5x5']);
    expect(await read('kraken', HtrCropMode.band), ['5x5', '5x5']);
    expect(await read('paddle', HtrCropMode.baseline), ['5x5', '5x5']);
  }, skip: _noCompiler);

  test('partial library handles two pages, Heron regions and native Lector prompt', () async {
    final folder = await Directory.systemTemp.createTemp('folio-htr-test-');
    addTearDown(() => folder.delete(recursive: true));
    final lib = await _library(folder);
    expect(NativeHtrEngine.isIn(lib), isTrue);
    expect(NativeHtrEngine.supports(lib), isFalse);
    for (final kind in [
      HtrRecognizerKind.minicpm,
      HtrRecognizerKind.lector2b,
      HtrRecognizerKind.qwen2vl,
    ]) {
      final worker = NativeHtrEngine(
        lib,
        recognizerKind: kind,
        recognizerModel: 'test.gguf',
        layoutModel: 'heron.gguf',
      );
      try {
        final pages = await Future.wait([
          for (var i = 0; i < 2; i++) worker.transcribeImage(Uint8List.fromList([42])),
        ]);
        expect(pages.map((page) => page.lines.single.text), ['one', 'two']);
        expect(pages.first.lines.single.confidence, closeTo(0.75, 0.001));
        final regions = pages.last.regions;
        expect(regions.map((r) => r.id), ['layout-1', 'layout-2', 'layout-3']);
        expect(regions.map((r) => r.type), ['footnote', 'text', 'footnote']);
        final region = regions.first;
        expect(region.bbox, [1, 2, 3, 4]);
        expect(region.type, 'footnote');
        expect(pages.last.segmenter, 'heron.gguf');
        if (kind == HtrRecognizerKind.qwen2vl) {
          final damaged = await worker.transcribeImage(Uint8List.fromList([42]));
          expect(damaged.lines.single.text, 'a�z');
          final next = await worker.transcribeImage(Uint8List.fromList([42]));
          expect(next.lines.single.text, 'two');
        }
      } finally {
        await worker.close();
      }
    }
  }, skip: _noCompiler);
}

// A small ABI fixture exercises the actual isolate and FFI without model weights.
const _mock = r'''
#include <stdio.h>
#include <stdlib.h>
unsigned char *stbi_load_from_memory(unsigned char *p, int n, int *w, int *h, int *c, int want) {
  *w = *h = 5; *c = 3; return calloc(75, 1);
}
void stbi_image_free(void *p) { free(p); }
void *minicpm_ocr_init(const char *s, int n) { return calloc(1, sizeof(int)); }
void minicpm_ocr_free(void *p) { free(p); }
const char *minicpm_ocr_recognize_raw(void *p, void *b, int w, int h, int c, int *n) {
  *n = 3; return (*(int *)p)++ ? "two" : "one";
}
const float *minicpm_ocr_confidences(void *p, int *n) {
  static float probs[] = {.5f, 1.f}; *n = 2; return probs;
}
const char *minicpm_ocr_last_error(void *p) { return "error"; }
void *qwen35_ocr_init(const char *s, int n) { return minicpm_ocr_init(s,n); }
void qwen35_ocr_free(void *p) { free(p); }
int qwen35_ocr_lector_size(void *p) { return 2; }
int qwen35_ocr_last_stop(void *p) { return 1; }
float qwen35_ocr_mean_confidence(void *p) { return .75f; }
const char *qwen35_ocr_recognize_raw(void *p, void *b, int w, int h, int c, char *prompt, int *n) {
  return prompt ? NULL : minicpm_ocr_recognize_raw(p,b,w,h,c,n);
}
void *qwen2vl_ocr_init(const char *s, int n) { return minicpm_ocr_init(s,n); }
void qwen2vl_ocr_free(void *p) { free(p); }
float qwen2vl_ocr_mean_confidence(void *p) { return .75f; }
const char *qwen2vl_ocr_recognize_raw(void *p, void *b, int w, int h, int c, int *n) {
  if (*(int *)p == 2) { (*(int *)p)++; *n = 3; return "a\x9e" "z"; }
  return minicpm_ocr_recognize_raw(p,b,w,h,c,n);
}
void *crispembed_layout_init(const char *s, int n) { return malloc(1); }
void crispembed_layout_free(void *p) { free(p); }
struct region { float x1, y1, x2, y2, score; int label; const char *name; };
struct region *crispembed_layout_detect(void *p, const char *file, float threshold, int *n) {
  static struct region r[] = {
    {1,2,3,4.1f,.6f,1,"footnote"}, {1,2,3,4,.9f,1,"footnote"},
    {1,2,3,4,.8f,2,"text"}, {1,2,2,3,.8f,1,"footnote"},
    {1,2,1,2,.8f,1,"footnote"}
  };
  FILE *f = fopen(file,"rb");
  if (!f) return NULL;
  *n = fgetc(f) == 42 && threshold == .5f ? 5 : 0;
  fclose(f);
  return r;
}
void *eynollah_seg_init(const char *s, int n) { return malloc(1); }
void eynollah_seg_free(void *p) { free(p); }
const char *eynollah_seg_last_error(void *p) { return "error"; }
const char *eynollah_seg_lines(void *p, void *b, int w, int h, int c, int width) {
  return "{\"width\":5,\"height\":5,\"regions\":[{\"id\":\"r0\",\"type\":\"text\",\"score\":1,"
    "\"bbox\":[0,0,4,4],\"polygon\":[[0,0],[4,0],[4,4]]}],\"lines\":[{\"id\":\"l0\","
    "\"type\":\"default\",\"region_id\":\"r0\",\"score\":1,\"bbox\":[0,0,4,4],\"baseline\":[],"
    "\"boundary\":[[0,0],[4,0],[4,4]]}]}";
}
void *eynollah_ocr_init(const char *s, int n) { return calloc(1, sizeof(int)); }
void eynollah_ocr_free(void *p) { free(p); }
const char *eynollah_ocr_last_error(void *p) { return "no page"; }
int eynollah_ocr_set_page(void *p, void *b, int w, int h, int c) { return *(int *)p = 1; }
const char *eynollah_ocr_line(void *p, float *xy, int n, float *confidence) {
  static char text[16];
  if (!*(int *)p) return NULL;
  snprintf(text, sizeof text, "\xc5\xbfo %d", n);
  *confidence = .9f;
  return text;
}
int eynollah_ocr_baseline_path(void *p, const float **xy) {
  static const float path[] = {0,3,2,3.5f,4,3};
  *xy = path;
  return 3;
}
void *greek_compact_ocr_init(const char *s, int n) { return malloc(1); }
void greek_compact_ocr_free(void *p) { free(p); }
const char *greek_compact_ocr_recognize_raw_with_confidence(void *p, void *b, int w, int h, int c,
                                                            int *n, float *confidence) {
  static const char text[] = "λόγος";
  if (c != 3 || !b || w < 1 || h < 1) return NULL;
  *n = sizeof(text) - 1;
  *confidence = -1;
  return text;
}
void *ppocrv6_ocr_init(const char *s, int n) { return malloc(1); }
void ppocrv6_ocr_free(void *p) { free(p); }
const char *ppocrv6_ocr_recognize_raw_with_confidence(void *p, void *b, int w, int h, int c,
                                                      int *n, float *confidence) {
  static char text[16];
  *n = snprintf(text, sizeof text, "%dx%d", w, h);
  *confidence = 1;
  return text;
}
unsigned char *crispembed_line_image(void *b, int w, int h, int c, float *line, int n, float *edge,
                                     int m, int *cw, int *ch) {
  if (n < 2 || m < 3) return NULL;
  *cw = 7; *ch = 2;
  return calloc(42, 1);
}
void crispembed_line_image_free(unsigned char *p) { free(p); }
''';
