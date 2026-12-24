import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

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
      // Translators have left some of their placeholders.
      if (text.isNotEmpty && !text.startsWith('NEW NOTE')) line('Note: $text');
    }
    pack.append('\n');
  }
  return result;
}

/// Reads the report of the Hebrew Old Testament Text Project: for each place
/// in doubt the readings, which one a committee of the United Bible Societies
/// preferred and how sure it was, and why others came up. [info] says whether
/// in English or French.
ImportResult importHottp(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), french = info.language == 'fr';
  final reasons = french ? _facteurs : _factors;
  for (final e in XmlDocument.parse(_plain(source)).findAllElements('HOTTP_Entry')) {
    String text(XmlElement e, String name) =>
        e.getElement(name)?.innerText.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '';
    final verses = [
      for (final r in e.findAllElements('Reference'))
        if (int.tryParse(r.innerText.padRight(9).substring(0, 9)) case final code?) ?verseRef(code),
    ];
    if (verses.isEmpty) {
      result.warn('entry without a verse left out');
      continue;
    }
    final lines = [
      for (final a in e.findAllElements('Alternative'))
        [
          [
            text(a, 'Source'),
            if (text(a, 'Rating') case final rating when rating.isNotEmpty)
              '– ${rating[0].toUpperCase()}${rating.substring(1)}',
          ].join(' '),
          [
            if (text(a, french ? 'LiteralFR' : 'Literal') case final literal
                when literal.isNotEmpty)
              '"$literal"',
            for (final v in a.findAllElements('Version'))
              if (text(v, 'Content').isNotEmpty) '${text(v, 'Text')}: ${text(v, 'Content')}',
          ].join('; '),
          if ([
                for (final f in a.findAllElements('Factor'))
                  reasons[f.innerText.trim()] ?? f.innerText,
              ]
              case final why when why.isNotEmpty)
            '${french ? 'Causes' : 'Reasons'}: ${why.join(', ')}',
        ].where((l) => l.isNotEmpty).join('\n'),
      if (text(e, french ? 'SuggestionFR' : 'Suggestion') case final advice when advice.isNotEmpty)
        '${french ? 'Traduction proposée' : 'Suggested translation'}: $advice',
      text(e, french ? 'Remark-FR' : 'Remark'),
    ];
    _note(
      result.pack,
      verses.first == verses.last ? verses.first : '${verses.first}-${verses.last}',
      french ? 'Le texte hébreu' : 'The Hebrew text',
      lines.where((l) => l.isNotEmpty).join('\n'),
    );
  }
  return result;
}

/// Reads the database of parallel passages: for each verse the places that
/// tell or quote the same.
ImportResult importParallels(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final others = <String, Set<String>>{};
  for (final p in XmlDocument.parse(_plain(source)).findAllElements('Passage')) {
    final refs = <String>[];
    for (final v in p.findElements('Verse')) {
      final m = RegExp(r'^(\w{3}) (\d+):(\d+)(?:-(\d+))?').firstMatch(v.innerText.trim());
      if (m == null) {
        result.warn('place that is not a verse left out');
        continue;
      }
      final from = '${m[1]}.${m[2]}.${m[3]}';
      refs.add(m[4] == null ? from : '$from-${m[1]}.${m[2]}.${m[4]}');
    }
    for (final ref in refs) {
      (others[ref] ??= {}).addAll(refs.where((r) => r != ref));
    }
  }
  int order(String ref) => verseCode(ref.split('-').first) ?? 0;
  for (final ref in others.keys.toList()..sort((a, b) => order(a).compareTo(order(b)))) {
    final places = others[ref]!.toList()..sort((a, b) => order(a).compareTo(order(b)));
    if (places.isEmpty) continue;
    _note(
      result.pack,
      ref,
      'Parallel passages',
      [for (final p in places) displayRef(p, 'bible')].join('\n'),
    );
  }
  return result;
}

void _note(PackBuilder pack, String ref, String title, String text) {
  pack.passage(ref);
  pack.token(title, after: '\n', layers: {'lemma': title});
  for (final m in RegExp(r'(\S+)(\s*)').allMatches(text)) {
    pack.token(m[1]!, after: m[2]!.contains('\n') ? '\n' : m[2]!);
  }
}

/// The factors in the decisions of the committee, by their numbers.
const _factors = {
  '1': 'in one tradition only',
  '2': 'in several traditions that follow one interpretation',
  '3': 'several forms that go back to one earlier form',
  '4': 'made easier',
  '5': 'made like a parallel passage',
  '6': 'adjusted in translating',
  '7': 'changed to interpret',
  '8': 'grammar or word no longer understood',
  '9': 'history no longer understood',
  '10': 'something left out by mistake',
  '11': 'something written twice by mistake',
  '12': 'other error of a scribe',
  '13': 'two readings joined',
  '14': 'conjecture',
  '15': 'text that cannot be explained',
};
const _facteurs = {
  '1': 'dans une seule tradition',
  '2': 'dans plusieurs traditions qui suivent une même interprétation',
  '3': 'plusieurs formes issues d’une forme plus ancienne',
  '4': 'texte simplifié',
  '5': 'assimilé à un passage parallèle',
  '6': 'adapté en traduisant',
  '7': 'modifié pour interpréter',
  '8': 'langue mal comprise',
  '9': 'histoire mal comprise',
  '10': 'omission accidentelle',
  '11': 'répétition accidentelle',
  '12': 'autre erreur de scribe',
  '13': 'deux leçons réunies',
  '14': 'conjecture',
  '15': 'texte inexplicable',
};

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
