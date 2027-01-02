import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Sniffs a Shamela (`shamela.ws` / `ragaeeb/shamela` / Maktabah Al-Miftah)
/// JSON export containing book pages (`[{"page": 1, "part": 1, "body": "..."}]`
/// or `{"title": "...", "pages": [...]}`).
bool isShamelaJson(String source) {
  final head = source.substring(0, source.length.clamp(0, 4096)).trimLeft();
  if (!head.startsWith('{') && !head.startsWith('[')) return false;
  return head.contains('"pages"') && head.contains('"body"') ||
      (head.startsWith('[') && head.contains('"page"') && head.contains('"body"'));
}

/// Imports a private local Shamela JSON export (such as output from
/// `ragaeeb/shamela` or Maktabah Al-Miftah) preserving volume (`part`), page
/// numbers, footnotes (`foot`), and optional chapter headings (`title`/`toc`).
///
/// Users are responsible for verifying the copyright of individual Shamela
/// books; imported packs stay private on-device.
ImportResult importShamelaJson(String source, PackInfo info) {
  final decoded = jsonDecode(source);
  final List<Object?> pages;
  String? bookTitle;
  if (decoded is Map<String, Object?> && decoded['pages'] is List) {
    pages = decoded['pages']! as List<Object?>;
    if (decoded['title'] case final String t when t.trim().isNotEmpty) {
      bookTitle = t.trim();
    }
  } else if (decoded is List) {
    pages = decoded;
  } else {
    throw const FormatException('Expected Shamela JSON list or {"pages": [...]}');
  }

  final packInfo = PackInfo.fromJson({
    ...info.toJson(),
    if (info.title.isEmpty && bookTitle != null) 'title': bookTitle,
    'language': info.language.isEmpty ? 'ar' : info.language,
    'references': 'plain',
  });
  final result = ImportResult(PackBuilder(packInfo));
  var seq = 0;

  for (final raw in pages) {
    if (raw is! Map<String, Object?>) continue;
    final body = '${raw['body'] ?? raw['text'] ?? ''}'.trim();
    if (body.isEmpty) continue;
    final part = raw['part'] ?? raw['vol'] ?? raw['volume'] ?? 1;
    final page = raw['page'] ?? raw['id'] ?? (++seq);
    final ref = '$part.$page';
    final start = result.pack.tokenCount;
    addPassage(result.pack, ref, body);
    result.pack.annotations.add(
      Annotation('page', start, result.pack.tokenCount, {'n': '$part:$page'}),
    );
    if (raw['heading'] ?? raw['chapter'] case final String h when h.trim().isNotEmpty) {
      result.pack.annotations.add(Annotation('head', start, start, {'text': h.trim()}));
    }
    if (raw['foot'] ?? raw['footnote'] case final String fn when fn.trim().isNotEmpty) {
      result.pack.annotations.add(
        Annotation('note', start, result.pack.tokenCount, {'text': fn.trim()}),
      );
    }
  }
  if (result.pack.passageCount == 0) {
    throw const FormatException('No pages with body text found in Shamela JSON');
  }
  return result;
}
