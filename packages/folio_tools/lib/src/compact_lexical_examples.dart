import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'cancel.dart';
import 'library.dart';

/// A printed occurrence. An identical spelling is not evidence for a particular
/// dictionary sense, root or grammatical analysis.
class CompactLexicalExample {
  const CompactLexicalExample._({
    required this.info,
    required this.passage,
    required this.ref,
    required this.text,
    required this.source,
    required this.credit,
    required this.licence,
    this.translation,
    this.translationCredit,
    this.translationLanguage,
    this.translationId,
    this.sentenceId,
  });

  final PackInfo info;
  final int passage;
  final String ref, text, source, credit, licence;
  final String? translation, translationCredit, translationLanguage, translationId, sentenceId;

  String get id => info.id;
  String get citation => [
    ?info.author,
    info.title,
    if (info.edition case final edition? when edition != info.title) edition,
    ref,
    ?info.revision,
  ].join(' · ');
}

bool _arabic(String? language) => const {'ar', 'ara', 'arb'}.contains(language?.split('-').first);

bool _tatoeba(PackInfo info) {
  final host = Uri.tryParse(info.source)?.host ?? '';
  return info.id.startsWith('tatoeba-') || host == 'tatoeba.org' || host.endsWith('.tatoeba.org');
}

/// Search a bounded number of installed editions using posting lists only.
/// Prefer the open edition, then bilingual sentences. No downloads, dictionary
/// definitions, machine translations or live, ND or unreviewed sources.
Future<List<CompactLexicalExample>> compactLexicalExamples(
  Library library,
  String word, {
  String? preferredId,
  bool allowTierB = false,
  bool exact = false,
  int limit = 3,
  int maxPacks = 5,
  CancellationToken? cancel,
}) async {
  cancel ??= CancellationToken.current;
  cancel?.throwIfCancelled();
  word = word.trim();
  if (limit <= 0 ||
      maxPacks <= 0 ||
      word.length > 128 ||
      !isArabicWord(word) ||
      wordPattern.matchAsPrefix(word)?.end != word.length) {
    return const [];
  }
  final key = compactLexicalFold('ar', word);
  if (key.isEmpty) return const [];
  bool eligible(PackInfo info) =>
      info.licence.availableInCorpus(forStore: storeBuild || !allowTierB) &&
      info.source.trim().isNotEmpty &&
      info.attribution.trim().isNotEmpty &&
      const {'plain', 'bible'}.contains(info.references) &&
      !info.id.endsWith('-machine') &&
      (_arabic(info.language) || (_tatoeba(info) && info.id.split('-').any(_arabic)));

  final candidates = library.packs.where(eligible).toList();
  final order = [
    for (final p in candidates)
      if (p.id == preferredId) p,
    for (final p in candidates)
      if (p.id != preferredId && _tatoeba(p)) p,
    for (final p in candidates)
      if (p.id != preferredId && !_tatoeba(p)) p,
  ];
  final examples = <CompactLexicalExample>[], more = <CompactLexicalExample>[];
  final seen = <String>{};
  for (final info in order.take(maxPacks)) {
    await Future<void>.delayed(Duration.zero);
    cancel?.throwIfCancelled();
    try {
      final pack = await openOnce(library, info.id);
      cancel?.throwIfCancelled();
      if (pack.info.id != info.id || !eligible(pack.info)) continue;
      var count = 0;
      for (final hit in _matches(pack, word, key, exact)) {
        if (!seen.add(hit.text)) continue;
        // Show more than one source when possible.
        (count++ == 0 ? examples : more).add(hit);
        if (count >= limit) break;
      }
    } on CancelledException {
      rethrow;
    } on Exception {
      // An optional edition may have been removed or damaged since listing.
    }
    cancel?.throwIfCancelled();
    if (examples.length == limit) break;
  }
  return [...examples, ...more.take(limit - examples.length)];
}

Iterable<CompactLexicalExample> _matches(Pack pack, String word, String key, bool exact) sync* {
  final info = pack.info, text = pack.layer('text');
  if (text == null) return;
  final bilingual = pack.hasLayer('tatoeba-credit~') || _tatoeba(info);
  final seen = <int>{};
  for (final (layer, value) in [(text, word), (pack.layer('form'), fold(word, info.language))]) {
    if (layer == null || !layer.indexed || value.isEmpty) continue;
    final at = layer.terms.lowerBound(value);
    if (at >= layer.terms.length || layer.terms[at] != value) continue;
    for (final token in layer.firstPositions(at, 32)) {
      // Corpus folding is broader than dictionary folding. Check the original
      // spelling again so e.g. أ and ا remain distinct.
      final surface = text.value(token);
      if (exact ? surface != word : compactLexicalFold('ar', surface) != key) continue;
      final p = pack.passageOf(token);
      if (!seen.add(p)) continue;
      if (bilingual) {
        if (_pair(pack, p) case final pair?) yield pair;
        continue;
      }
      final excerpt = _excerpt(pack, p, token);
      if (excerpt == null) continue;
      yield CompactLexicalExample._(
        info: info,
        passage: p,
        ref: pack.refs[p],
        text: excerpt,
        source: info.source,
        credit: '${info.attribution} · ${info.licence.name} · ${info.source}',
        licence: info.licence.id,
      );
    }
  }
}

final _stop = RegExp(r'[.!?؟۔…]');

String? _excerpt(Pack pack, int p, int token) {
  final first = pack.start(p), last = pack.end(p), after = pack.layer('after')!;
  bool stop(int i) => _stop.hasMatch(after.value(i));
  var from = token, to = token + 1;
  while (from > first && token - from < 16 && !stop(from - 1)) {
    from--;
  }
  while (to < last && to - token <= 16 && !stop(to - 1)) {
    to++;
  }
  if (to - from < 2) return null;
  final lead = from == first
      ? pack.lead(p)
      : stop(from - 1)
      ? ''
      : '… ';
  final tail = to < last && !stop(to - 1) ? ' …' : '';
  final excerpt = '$lead${pack.text(from, to)}$tail';
  return excerpt.length <= 512 ? excerpt : null;
}

const _terms = {
  'CC-BY-2.0-FR': 'https://creativecommons.org/licenses/by/2.0/fr/',
  'CC0-1.0': 'https://creativecommons.org/publicdomain/zero/1.0/',
};
final _sentenceId = RegExp(r'^[1-9][0-9]*$');

Map<String, String>? _metadata(Pack pack, int p) {
  if (p < 0 || p >= pack.passageCount) return null;
  final start = pack.start(p), end = pack.end(p);
  if (end <= start || end - start > 80) return null;
  Map<String, String>? data;
  if (pack.layer('tatoeba-credit~') case final index?) {
    // Created from the annotation by tool/arabic_tatoeba.dart. Decode only
    // the two rows we need, even in a pack with 40,000 sentence annotations.
    final raw = index.value(start);
    if (raw.isEmpty || raw.length > 4096) return null;
    final value = jsonDecode(raw);
    if (value is! Map<String, Object?> || value.values.any((v) => v is! String)) return null;
    data = value.cast<String, String>();
  } else {
    // Legacy small imports have no random-access credit column. Avoid decoding
    // an unbounded JSON annotation table on a phone's UI thread.
    if (pack.bytes.length > 1024 * 1024) return null;
    for (final a in pack.annotationsOf(p)) {
      if (a.type != 'tatoeba' || a.start != start || a.end != end) continue;
      if (data != null) return null;
      data = a.data;
    }
  }
  if (data == null ||
      !_sentenceId.hasMatch(data['id'] ?? '') ||
      !_terms.containsKey(data['licence']) ||
      (data['language'] ?? '').isEmpty) {
    return null;
  }
  final author = data['author']?.trim() ?? '';
  if (data['licence'] != 'CC0-1.0' && (author.isEmpty || author == r'\N')) return null;
  return data;
}

String _url(Map<String, String> row) => 'https://tatoeba.org/en/sentences/show/${row['id']}';

String _credit(Map<String, String> row) => [
  if (row['author'] case final author? when author.isNotEmpty) author,
  _url(row),
  row['licence']!,
  _terms[row['licence']]!,
].join(' · ');

CompactLexicalExample? _pair(Pack pack, int p) {
  final ar = _metadata(pack, p);
  if (ar == null ||
      !_arabic(ar['language']) ||
      (ar.containsKey('source_language') && !_arabic(ar['source_language']))) {
    return null;
  }
  final isSource = ar['role'] == 'source';
  // importTatoeba lays translations immediately after their source. Check
  // both directions of the explicit link before quoting either sentence.
  for (var n = 1; n <= 8; n++) {
    final q = p + (isSource ? n : -n);
    final other = _metadata(pack, q);
    if (other == null || _arabic(other['language']) || _arabic(other['source_language'])) {
      continue;
    }
    final (src, dst) = isSource ? (ar, other) : (other, ar);
    if (src['role'] != 'source' ||
        dst['role'] != 'translation' ||
        dst['source_id'] != src['id'] ||
        src['id'] == dst['id'] ||
        !(src['links'] ?? '').split(' ').contains(dst['id'])) {
      continue;
    }
    final text = pack.passageText(p), translation = pack.passageText(q);
    if (text.length > 512 || translation.length > 512) continue;
    return CompactLexicalExample._(
      info: pack.info,
      passage: p,
      ref: pack.refs[p],
      text: text,
      sentenceId: ar['id'],
      source: _url(ar),
      credit: _credit(ar),
      licence: ar['licence']!,
      translation: translation,
      translationCredit: _credit(other),
      translationLanguage: other['language'],
      translationId: other['id'],
    );
  }
  return null;
}
