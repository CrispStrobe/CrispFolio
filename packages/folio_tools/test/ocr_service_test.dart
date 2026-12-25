import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  final pngHeader = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  final jpgHeader = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);

  test('detectImageMediaType identifies PNG, WebP, GIF, and defaults to JPEG', () {
    expect(detectImageMediaType(pngHeader), 'image/png');
    expect(detectImageMediaType(jpgHeader), 'image/jpeg');
    expect(
      detectImageMediaType(
        Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]),
      ),
      'image/webp',
    );
  });

  test('ocrWithByokService formats Anthropic Claude Messages Vision API correctly', () async {
    Uri? hitUrl;
    Map<String, String>? hitHeaders;
    Map<String, Object?>? hitBody;
    final client = MockClient((req) async {
      hitUrl = req.url;
      hitHeaders = req.headers;
      hitBody = jsonDecode(req.body) as Map<String, Object?>;
      return http.Response(
        jsonEncode({
          'content': [
            {'type': 'text', 'text': 'In principio erat Verbum.'},
          ],
        }),
        200,
      );
    });

    final service = TranslationService(
      ServiceKind.claude,
      key: 'sk-ant-test',
      model: 'claude-sonnet-4-5',
    );
    final text = await ocrWithByokService(
      service,
      pngHeader,
      language: 'la',
      title: 'Vulgata',
      ref: '1r.1',
      client: client,
    );

    expect(text, 'In principio erat Verbum.');
    expect(hitUrl.toString(), 'https://api.anthropic.com/v1/messages');
    expect(hitHeaders?['x-api-key'], 'sk-ant-test');
    expect(hitHeaders?['anthropic-version'], '2023-06-01');
    final msgs = hitBody?['messages'] as List<Object?>;
    final content = (msgs.first as Map<String, Object?>)['content'] as List<Object?>;
    final imageBlock = content.first as Map<String, Object?>;
    expect(imageBlock['type'], 'image');
    expect((imageBlock['source'] as Map<String, Object?>)['media_type'], 'image/png');
  });

  test('ocrWithByokService formats OpenAI/Ollama/Gemini chat completions Vision API', () async {
    Uri? hitUrl;
    Map<String, Object?>? hitBody;
    final client = MockClient((req) async {
      hitUrl = req.url;
      hitBody = jsonDecode(req.body) as Map<String, Object?>;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Ἐν ἀρχῇ ἦν ὁ λόγος.'},
              },
            ],
          }),
        ),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final service = TranslationService(
      ServiceKind.chat,
      address: 'http://localhost:11434/v1',
      model: 'qwen2.5vl',
    );
    final text = await ocrWithByokService(
      service,
      jpgHeader,
      language: 'grc',
      title: 'GNT',
      ref: 'JHN 1:1',
      client: client,
    );

    expect(text, 'Ἐν ἀρχῇ ἦν ὁ λόγος.');
    expect(hitUrl.toString(), 'http://localhost:11434/v1/chat/completions');
    expect(hitBody?['model'], 'qwen2.5vl');
  });

  test('ocrWithServer posts base64 scan and media type to custom endpoint', () async {
    Map<String, Object?>? hitBody;
    final client = MockClient((req) async {
      hitBody = jsonDecode(req.body) as Map<String, Object?>;
      return http.Response(jsonEncode({'text': 'Docta ignorantia'}), 200);
    });
    final text = await ocrWithServer(
      'https://crispstro.be/api/ocr',
      pngHeader,
      language: 'la',
      ref: '1r.2',
      client: client,
    );
    expect(text, 'Docta ignorantia');
    expect(hitBody?['media_type'], 'image/png');
    expect(hitBody?['language'], 'la');
  });
}
