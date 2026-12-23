import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Reads a dictionary of the United Bible Societies: of the Greek New
/// Testament (after Louw and Nida) or of Biblical Hebrew. [entries] and
/// [domains] are its two JSON files.
///
/// Each article is one passage. The annotation `sense` marks a meaning in it
/// and lists the places where a word has that meaning, see [SensePlaces].
ImportResult importUbs(String entries, String domains, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  final labels = <String, String>{
    for (final d in _list(jsonDecode(_plain(domains))))
      d['Code'] as String: _local(d['SemanticDomainLocalizations'])?['Label'] as String? ?? '',
  };

  /// `Communication › Speak, Talk` for `033006`: a label for every level.
  String path(String code) => [
    for (var to = 3; to <= code.length; to += 3)
      if (labels[code.substring(0, to)] case final label? when label.isNotEmpty) label,
  ].join(' › ');

  void write(String text) {
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(text)) {
      pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
    }
  }

  void line(String text) {
    pack.append('\n');
    write(text);
  }

  for (final e in _list(jsonDecode(_plain(entries)))) {
    final lemma = _composed(e['Lemma'] as String);
    final strong = [for (final s in (e['StrongCodes'] as List? ?? const [])) s as String];
    pack.passage(strong.firstOrNull ?? 'N${e['MainId']}');
    pack.annotations.add(Annotation('head', pack.tokenCount, pack.tokenCount, {'text': lemma}));
    pack.token(lemma, after: '', layers: {'lemma': lemma, 'strong': strong.join(' ')});
    for (final form in _list(e['BaseForms'])) {
      final kind = (form['PartsOfSpeech'] as List? ?? const []).join(', ');
      if (kind.isNotEmpty) line(kind);
      var number = 0;
      for (final m in _list(form['LEXMeanings'])) {
        number++;
        final sense = _local(m['LEXSenses']);
        final glosses = _marks(
          // Words such as the mark of the object have none.
          (sense?['Glosses'] as List? ?? const []).where((g) => g != '-').join(', '),
        );
        final definition = _marks(sense?['DefinitionShort'] as String? ?? '');
        final codes = {for (final d in _list(m['LEXSubDomains'])) d['DomainCode'] as String};
        // The larger domain is part of the path of the smaller one.
        for (final d in _list(m['LEXDomains'])) {
          final code = d['DomainCode'] as String;
          if (!codes.any((c) => c.startsWith(code))) codes.add(code);
        }
        final domain = {
          for (final c in codes)
            if (path(c) case final p when p.isNotEmpty) p,
        }.join('; ');
        if (domain.isEmpty) result.warn('meaning without a domain');
        final places = [
          for (final r in (m['LEXReferences'] as List? ?? const [])) ?_place(r as String),
        ]..sort();
        pack.append('\n');
        final start = pack.tokenCount;
        write(
          '$number. ${[glosses, definition].where((s) => s.isNotEmpty).join(': ')}'
          '${domain.isEmpty ? '' : ' [${[?m['LEXEntryCode'] as String?, domain].join(' ')}]'}',
        );
        pack.annotations.add(
          Annotation('sense', start, pack.tokenCount, {
            'gloss': glosses,
            if (domain.isNotEmpty) 'domain': domain,
            if (places.isNotEmpty) 'places': SensePlaces.write(places),
          }),
        );
        if (sense?['Comments'] case final String comment when comment.trim().isNotEmpty) {
          line(_marks(comment));
        }
      }
    }
    for (final n in _list(e['Notes'])) {
      final text = _marks(n['Content'] as String? ?? '');
      if (text.isNotEmpty) line('Note: $text');
    }
    pack.append('\n');
  }
  return result;
}

String _plain(String file) => file.startsWith('\uFEFF') ? file.substring(1) : file;

Iterable<Map<String, Object?>> _list(Object? list) => (list as List? ?? const []).cast();

Map<String, Object?>? _local(Object? list) => _list(list).firstOrNull;

/// Hebrew points come in another order than in the Bible text; searching folds
/// them, so only stray spaces matter here.
String _composed(String lemma) => lemma.trim();

/// `BBBCCCVVVSSWWW` to [SensePlaces] numbers. Words are counted in twos.
int? _place(String code) {
  if (!RegExp(r'^\d{14}').hasMatch(code)) return null;
  int part(int from, int to) => int.parse(code.substring(from, to));
  return SensePlaces.number(
    part(0, 3) * 1000000 + part(3, 6) * 1000 + part(6, 9),
    part(11, 14) ~/ 2,
  );
}

/// Replaces the marks for links, places and footnotes with readable text.
String _marks(String text) => text
    .replaceAllMapped(RegExp(r'\{(\w):([^{}]*)\}'), (m) {
      final value = m[2]!;
      return switch (m[1]) {
        'N' => '',
        'S' => _reference(value),
        'L' => value.split('<').first,
        _ => value,
      };
    })
    .replaceAll('|', '\n')
    .replaceAll(RegExp(r'[ \t]+'), ' ')
    .trim();

String _reference(String code) {
  final place = _place(code);
  final ref = place == null ? null : verseRef(place ~/ 1000);
  return ref == null ? code : displayRef(ref, 'bible');
}
