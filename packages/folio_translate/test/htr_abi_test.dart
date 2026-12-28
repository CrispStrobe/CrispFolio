@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart';
import 'package:test/test.dart';

void main() {
  test(
    'partial library handles two pages, Heron regions and native Lector prompt',
    () async {
      final folder = await Directory.systemTemp.createTemp('folio-htr-test-');
      addTearDown(() => folder.delete(recursive: true));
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
        } finally {
          await worker.close();
        }
      }
    },
    skip: !(Platform.isLinux || Platform.isMacOS) || Process.runSync('which', ['cc']).exitCode != 0,
  );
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
''';
