import 'package:flutter/foundation.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

import 'compact_dictionaries.dart';

// Desktop installations retain the original four-file descriptor. The app
// authenticates the additional, independently attributed generation table.
final arabicStudyAssets = [
  for (final a in reviewedCompactLexicalAssets)
    if (a.id == chainBankId)
      CompactLexicalAsset(
        id: a.id,
        language: a.language,
        licence: a.licence,
        sourceSha256: a.sourceSha256,
        sourceRevision: a.sourceRevision,
        datasetRevision: 'f6386aedea224dd6841c7654f9348eeb32c6523b',
        files: {
          ...a.files,
          'forms.tsv': const CompactAssetDigest(
            2705697,
            'f62134833d4f7638b5e6e453c88d8f73920613fab8c09c1bb86c6e9ed8ed90bd',
          ),
          'forms-ATTRIBUTION.txt': const CompactAssetDigest(
            3293,
            '8b611b50e8ffffb306c75812445fcb817098277bbd184fa4b9fd65cf94cc70f8',
          ),
          'forms-NOTICE.txt': const CompactAssetDigest(
            1799,
            'ce2f9c051786a37e4eb72367e6a6c9ea256b702137d4187bb0bfbda38f860efd',
          ),
          'forms-LICENSE.txt': const CompactAssetDigest(
            442,
            '214965747a90efe3e5268d367192bb077f1101620662cba71d59d902000b2d94',
          ),
        },
      )
    else if (a.id == 'arabic-wordnet-v4.1')
      a,
];

/// A displayed word may include adjacent punctuation from its edition.
String arabicStudyTerm(String display) {
  final words = wordPattern.allMatches(display).take(2).toList();
  return words.length == 1 && isArabicWord(words.single[0]!) ? words.single[0]! : display;
}

typedef ArabicReading = ({
  CompactLexicalJson entry,
  Map<String, List<String>> forms,
  List<CompactLexicalJson> masdars,
});
typedef ArabicPage = ({List<ArabicReading> readings, int total, String term});

/// One per shelf. No I/O until the dictionary view is opened. Every action
/// except a manual installation operates exclusively on the local library.
class ArabicStudy extends ChangeNotifier {
  ArabicStudy(this.store);
  final CompactDictionaries store;
  final _installed = <String>{};
  bool has(CompactLexicalAsset asset) => _installed.contains(asset.id);
  bool get available => _installed.isNotEmpty;
  bool loaded = false, _loading = false, _closed = false;
  CompactLexicalAsset? busy;
  Object? error;
  double? progress;
  CancellationToken? _cancel;
  Future<ArabicPrincipalForms>? _table;

  void cancel() => _cancel?.cancel();

  @override
  void dispose() {
    _closed = true;
    cancel();
    super.dispose();
  }

  void _changed() {
    if (!_closed) notifyListeners();
  }

  Future<void> load() async {
    if (_loading || loaded || _closed) return;
    _loading = true;
    try {
      error = null;
      for (final a in arabicStudyAssets) {
        if (await store.installed(a)) _installed.add(a.id);
      }
      loaded = true;
    } catch (e) {
      error = e;
    } finally {
      _loading = false;
      _changed();
    }
  }

  Future<void> change(CompactLexicalAsset a, {required bool install}) async {
    if (busy != null || !loaded || _closed) return;
    busy = a;
    error = null;
    _changed();
    try {
      if (install) {
        await store.install(
          a,
          cancel: _cancel = CancellationToken(),
          onProgress: (done, total) {
            progress = done / total;
            _changed();
          },
        );
        _installed.add(a.id);
      } else {
        if (a.id == chainBankId) _table = null;
        await store.remove(a);
        _installed.remove(a.id);
      }
    } on CancelledException {
      // Cancellation rolls back staged files before returning.
    } catch (e) {
      error = e;
      // A broken storage provider may also reject reads. Keep the original
      // failure visible and let the next explicit refresh recheck readiness.
      if (!install) {
        try {
          if (!await store.installed(a)) _installed.remove(a.id);
        } catch (_) {
          loaded = false;
        }
      }
    } finally {
      _cancel = null;
      busy = null;
      progress = null;
      _changed();
    }
  }

  static const pageSize = 4;

  // A stripped spelling such as كتب can also be a verb. Filter before
  // paginating, keeping only the requested nominal readings in memory.
  static Future<CompactLexicalPage> _nominals(
    int offset,
    Future<CompactLexicalPage> Function(int start) fetch,
  ) async {
    final entries = <CompactLexicalJson>[];
    var start = 0, total = 0;
    while (true) {
      final hits = await fetch(start);
      for (final entry in hits.entries) {
        if (entry['pos'] != 'noun' && entry['pos'] != 'adj') continue;
        if (total >= offset && entries.length < pageSize) {
          entries.add({...entry, 'articleSuggestion': true});
        }
        total++;
      }
      if (!hits.hasMore) break;
      start += hits.entries.length;
    }
    return CompactLexicalPage(entries, total, offset);
  }

  Future<ArabicPage> lookup(
    CompactLexicalAsset a,
    String word, {
    bool root = false,
    bool exact = false,
    int offset = 0,
    List<String> lemmas = const [],
  }) async {
    final pack = await store.open(a);
    final forms = a.id != chainBankId
        ? null
        : await (_table ??= store.text(a, 'forms.tsv').then(ArabicPrincipalForms.parse));
    Future<CompactLexicalPage> search(String query, {int? start, int limit = pageSize}) =>
        forms != null && !root
        ? forms.lookup(pack, query, fold: !exact, offset: start ?? offset, limit: limit)
        : pack.lookupPage(
            'ar',
            query,
            field: root ? CompactLexicalQuery.root : CompactLexicalQuery.form,
            fold: !exact,
            offset: start ?? offset,
            limit: limit,
          );
    var term = word;
    var page = await search(word);
    if (!root && !exact) {
      for (final lemma in lemmas) {
        if (page.total > 0) break;
        if (lemma.isEmpty || lemma == word) continue;
        page = await search(lemma);
        if (page.total > 0) term = lemma;
      }
      if (page.total == 0) {
        final candidate = arabicArticleCandidate(compactLexicalFold('ar', word));
        if (candidate != null) {
          page = await _nominals(offset, (start) => search(candidate, start: start, limit: 64));
          if (page.total > 0) term = candidate;
        }
      }
    }
    final readings = <ArabicReading>[];
    for (final entry in page.entries) {
      readings.add((
        entry: entry,
        forms: forms?.formsFor(entry) ?? const <String, List<String>>{},
        masdars: await arabicMasdarCandidates(pack, entry),
      ));
    }
    return (readings: readings, total: page.total, term: term);
  }
}
