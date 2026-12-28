import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// A single Tatoeba sentence record parsed from either a 3-column export
/// (`id\tlang\ttext`), a detailed attributed export
/// (`id\tlang\ttext\tusername\tcreated\tmodified`), or a 7-column attributed
/// export with an explicit per-sentence licence column.
class _TatoebaSentence {
  const _TatoebaSentence({
    required this.id,
    required this.language,
    required this.text,
    this.author = '',
    this.created = '',
    this.modified = '',
    this.licence = '',
  });

  final String id;
  final String language;
  final String text;
  final String author;
  final String created;
  final String modified;
  final String licence;
}

/// Parses sentence IDs from a Tatoeba `sentences_CC0.tsv` export (first tab-
/// separated column per non-empty line).
Set<String> parseTatoebaCc0Ids(String source) {
  final ids = <String>{};
  for (final raw in source.split('\n')) {
    final line = raw.trimRight();
    if (line.isEmpty) continue;
    final tab = line.indexOf('\t');
    final id = (tab == -1 ? line : line.substring(0, tab)).trim();
    if (id.isNotEmpty) ids.add(id);
  }
  return ids;
}

/// Imports linked sentence pairs from Tatoeba.
///
/// [source] and [translation] are the two languages' sentence files — either
/// 3-column (`id`, `language`, `text`), Tatoeba's 6-column detailed export
/// (`id`, `language`, `text`, `username`, `created`, `modified`), or a 7-column
/// attributed export adding a per-sentence SPDX/licence column. [links] lists
/// pairs of sentence IDs. Each source sentence is followed by its translations
/// under its own id: `123.en`, `123.de`, `123.de~2`. Every passage receives a
/// `tatoeba` annotation preserving both sentence IDs, individual contributor
/// credit (when supplied), and per-sentence licence.
///
/// Supply [cc0SentenceIds] (e.g. via [parseTatoebaCc0Ids]) and/or
/// [sentenceLicences] to record per-sentence licences alongside [defaultLicence]
/// (which defaults to `info.licence.id`). When [allowedLicences] is provided,
/// any pair whose source or translation licence falls outside [allowedLicences]
/// is skipped (fail-closed). When [requireAttribution] is true, any non-CC0
/// sentence lacking a contributor username is skipped.
///
/// At most [limit] pairs are taken, in the order of the links file, because a
/// whole language pair is larger than a phone can hold.
ImportResult importTatoeba(
  PackInfo info, {
  required String source,
  required String translation,
  required String links,
  required String sourceLanguage,
  required String translationLanguage,
  int limit = 20000,
  String? defaultLicence,
  Set<String> cc0SentenceIds = const {},
  Map<String, String> sentenceLicences = const {},
  Set<String>? allowedLicences,
  bool requireAttribution = false,
}) {
  final one = _sentences(source), two = _sentences(translation);
  final pack = PackBuilder(info);
  final warnings = <String, int>{};
  void warn(String problem) => warnings.update(problem, (n) => n + 1, ifAbsent: () => 1);

  final fallbackLicence = (defaultLicence ?? info.licence.id).trim();
  String licenceOf(_TatoebaSentence s) {
    final explicit = sentenceLicences[s.id]?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;
    if (s.licence.isNotEmpty) return s.licence;
    if (cc0SentenceIds.contains(s.id)) return 'CC0-1.0';
    return fallbackLicence;
  }

  bool isCc0(String licence) => licence.toUpperCase().startsWith('CC0');

  final normalizedAllowed = allowedLicences == null
      ? null
      : {for (final l in allowedLicences) l.trim().toLowerCase()};

  final translations = <String, List<_TatoebaSentence>>{};
  final seenPairs = <String>{};
  var taken = 0;
  for (final raw in links.split('\n')) {
    if (taken >= limit) break;
    final line = raw.trimRight();
    if (line.isEmpty) continue;
    final ids = line.split('\t');
    if (ids.length < 2) continue;
    final a = ids[0].trim(), b = ids[1].trim();
    // The file is named for a pair, but its columns are not in a fixed order.
    final (from, to) = one.containsKey(a) && two.containsKey(b)
        ? (a, b)
        : one.containsKey(b) && two.containsKey(a)
        ? (b, a)
        : (null, null);
    if (from == null || to == null) {
      warn('link to a sentence that is not in the files');
      continue;
    }
    if (!seenPairs.add('$from\t$to')) continue;

    final src = one[from]!, dst = two[to]!;
    final srcLicence = licenceOf(src), dstLicence = licenceOf(dst);
    if (normalizedAllowed != null) {
      if (srcLicence.isEmpty ||
          dstLicence.isEmpty ||
          !normalizedAllowed.contains(srcLicence.toLowerCase()) ||
          !normalizedAllowed.contains(dstLicence.toLowerCase())) {
        warn('sentence licence outside allowed list');
        continue;
      }
    }
    if (requireAttribution) {
      if ((!isCc0(srcLicence) && src.author.isEmpty) ||
          (!isCc0(dstLicence) && dst.author.isEmpty)) {
        warn('sentence missing contributor attribution');
        continue;
      }
    }
    translations.putIfAbsent(from, () => []).add(dst);
    taken++;
  }

  translations.forEach((id, sentences) {
    final src = one[id]!;
    final srcLicence = licenceOf(src);
    final srcStart = pack.tokenCount;
    addPassage(pack, '$id.$sourceLanguage', src.text);
    pack.annotations.add(
      Annotation('tatoeba', srcStart, pack.tokenCount, {
        'id': src.id,
        'language': sourceLanguage,
        'role': 'source',
        'links': [for (final s in sentences) s.id].join(' '),
        if (src.language.isNotEmpty) 'source_language': src.language,
        if (src.author.isNotEmpty) 'author': src.author,
        if (srcLicence.isNotEmpty) 'licence': srcLicence,
        if (src.created.isNotEmpty) 'created': src.created,
        if (src.modified.isNotEmpty) 'modified': src.modified,
      }),
    );
    for (final s in sentences) {
      final dstLicence = licenceOf(s);
      final dstStart = pack.tokenCount;
      addPassage(pack, '$id.$translationLanguage', s.text);
      pack.annotations.add(
        Annotation('tatoeba', dstStart, pack.tokenCount, {
          'id': s.id,
          'source_id': src.id,
          'language': translationLanguage,
          'role': 'translation',
          if (s.language.isNotEmpty) 'source_language': s.language,
          if (s.author.isNotEmpty) 'author': s.author,
          if (dstLicence.isNotEmpty) 'licence': dstLicence,
          if (s.created.isNotEmpty) 'created': s.created,
          if (s.modified.isNotEmpty) 'modified': s.modified,
        }),
      );
    }
  });
  return ImportResult(pack, warnings);
}

final _tatoebaTimestamp = RegExp(r'^(?:\\N|\d{4}-\d{2}-\d{2}(?:[ T]\d{2}:\d{2}:\d{2})?)$');

String _cleanTatoebaField(String raw) {
  final value = raw.trim();
  return value == r'\N' ? '' : value;
}

/// Parses Tatoeba sentence rows (3-column `id\tlang\ttext`, 6-column detailed
/// `id\tlang\ttext\tusername\tcreated\tmodified`, or 7-column attributed with
/// trailing per-sentence licence).
Map<String, _TatoebaSentence> _sentences(String source) {
  final out = <String, _TatoebaSentence>{};
  for (final raw in source.split('\n')) {
    final line = raw.endsWith('\r') ? raw.substring(0, raw.length - 1) : raw;
    if (line.isEmpty) continue;
    final columns = line.split('\t');
    if (columns.length < 3) continue;
    final id = columns[0].trim();
    if (id.isEmpty) continue;
    final lang = columns[1].trim();
    if (columns.length >= 6 &&
        _tatoebaTimestamp.hasMatch(columns[4].trim()) &&
        _tatoebaTimestamp.hasMatch(columns[5].trim())) {
      out[id] = _TatoebaSentence(
        id: id,
        language: lang,
        text: columns[2],
        author: _cleanTatoebaField(columns[3]),
        created: _cleanTatoebaField(columns[4]),
        modified: _cleanTatoebaField(columns[5]),
        licence: columns.length >= 7 ? _cleanTatoebaField(columns[6]) : '',
      );
    } else {
      out[id] = _TatoebaSentence(id: id, language: lang, text: columns.sublist(2).join('\t'));
    }
  }
  return out;
}
