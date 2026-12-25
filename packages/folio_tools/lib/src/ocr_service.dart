import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'library.dart' show UserError;
import 'services.dart';

/// Detects the MIME type of an image from its leading magic bytes.
String detectImageMediaType(Uint8List bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  if (bytes.length >= 6 && bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) {
    return 'image/gif';
  }
  return 'image/jpeg';
}

/// Runs scholarly diplomatic OCR on [imageBytes] via the user's configured BYOK
/// LLM service (supports both OpenAI-compatible `/chat/completions` — OpenAI,
/// Gemini, Ollama, Mistral, OpenRouter — and Anthropic Claude `/messages`).
Future<String> ocrWithByokService(
  TranslationService service,
  Uint8List imageBytes, {
  required String language,
  required String title,
  required String ref,
  http.Client? client,
}) async {
  if (!service.kind.listens) {
    throw UserError(
      '${service.kind.title} does not support Vision OCR. '
      'Choose OpenAI, Claude, Gemini, or local Ollama in Settings.',
    );
  }
  final mediaType = detectImageMediaType(imageBytes);
  final b64 = base64Encode(imageBytes);
  final prompt =
      'Transcribe the exact diplomatic text of this historical scan in '
      '$language ($title, passage $ref). '
      'Preserve original spelling, script, and diacritics; output only the transcription.';
  final base = service.address.replaceAll(RegExp(r'/+$'), '');
  final ownClient = client == null;
  final httpClient = client ?? http.Client();
  try {
    if (service.kind == ServiceKind.claude) {
      final resp = await httpClient.post(
        Uri.parse('$base/messages'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': service.key,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': service.model,
          'max_tokens': 2048,
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image',
                  'source': {'type': 'base64', 'media_type': mediaType, 'data': b64},
                },
                {'type': 'text', 'text': prompt},
              ],
            },
          ],
        }),
      );
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw UserError('Anthropic Vision OCR HTTP ${resp.statusCode}');
      }
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, Object?>;
      final blocks = decoded['content'] as List<Object?>? ?? const [];
      final text = [
        for (final b in blocks)
          if (b is Map<String, Object?> && b['type'] == 'text') '${b['text'] ?? ''}',
      ].join('\n').trim();
      return text;
    }

    // OpenAI-compatible Vision API (OpenAI, Gemini OpenAI endpoint, Ollama, Mistral, OpenRouter).
    final resp = await httpClient.post(
      Uri.parse('$base/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        if (service.key.isNotEmpty) 'Authorization': 'Bearer ${service.key}',
      },
      body: jsonEncode({
        'model': service.model,
        'messages': [
          {
            'role': 'user',
            'content': [
              {'type': 'text', 'text': prompt},
              {
                'type': 'image_url',
                'image_url': {'url': 'data:$mediaType;base64,$b64'},
              },
            ],
          },
        ],
      }),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw UserError('Vision OCR HTTP ${resp.statusCode}');
    }
    final decoded = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, Object?>;
    final choices = decoded['choices'] as List<Object?>?;
    final first = choices?.firstOrNull as Map<String, Object?>?;
    final message = first?['message'] as Map<String, Object?>?;
    return '${message?['content'] ?? ''}'.trim();
  } finally {
    if (ownClient) httpClient.close();
  }
}

/// Runs OCR via an external CrispFolio-compatible OCR HTTP endpoint
/// (e.g. `https://crispstro.be/api/ocr`).
Future<String> ocrWithServer(
  String endpoint,
  Uint8List imageBytes, {
  required String language,
  required String ref,
  http.Client? client,
}) async {
  final ownClient = client == null;
  final httpClient = client ?? http.Client();
  try {
    final resp = await httpClient.post(
      Uri.parse(endpoint),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'image_base64': base64Encode(imageBytes),
        'media_type': detectImageMediaType(imageBytes),
        'language': language,
        'ref': ref,
      }),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw UserError('OCR server HTTP ${resp.statusCode}');
    }
    final decoded = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, Object?>;
    return '${decoded['text'] ?? ''}'.trim();
  } finally {
    if (ownClient) httpClient.close();
  }
}
