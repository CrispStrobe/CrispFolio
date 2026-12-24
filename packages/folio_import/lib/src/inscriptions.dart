import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Cuts a JSON file that is one long list of objects into these objects, so
/// that hundreds of megabytes need not be in memory at once.
class ObjectReader {
  var _rest = Uint8List(0);
  int _depth = 0, _start = -1, _at = 0;
  bool _quoted = false, _escaped = false;

  /// The objects that end in [chunk], the next piece of the file.
  Iterable<Map<String, Object?>> add(Uint8List chunk) sync* {
    final bytes = Uint8List(_rest.length + chunk.length)
      ..setAll(0, _rest)
      ..setAll(_rest.length, chunk);
    for (; _at < bytes.length; _at++) {
      final b = bytes[_at];
      if (_escaped) {
        _escaped = false;
      } else if (_quoted) {
        if (b == 0x5C) _escaped = true;
        if (b == 0x22) _quoted = false;
      } else if (b == 0x22) {
        _quoted = true;
      } else if (b == 0x7B) {
        if (_depth++ == 0) _start = _at;
      } else if (b == 0x7D && _depth > 0) {
        if (--_depth > 0) continue;
        yield jsonDecode(utf8.decode(Uint8List.sublistView(bytes, _start, _at + 1)))
            as Map<String, Object?>;
        _start = -1;
      }
    }
    final from = _start < 0 ? bytes.length : _start;
    _rest = Uint8List.sublistView(bytes, from);
    _at -= from;
    if (_start >= 0) _start = 0;
  }
}

/// An inscription with the signs of its edition, and what is known about it.
typedef Inscription = ({String ref, String text, String heading});

String _text(Map<String, Object?> o, String key) => switch (o[key]) {
  final String s when s != 'NULL' => s.trim(),
  _ => '',
};

/// A name as one level of a reference: `Latium et Campania (Regio I)` becomes
/// `Latium_et_Campania`.
String nameAsRef(String name) =>
    name.replaceAll(RegExp(r'\s*[(\[].*'), '').trim().replaceAll(RegExp(r'[\s.,:/|]+'), '_');

/// A record of the Epigraphic Database Heidelberg, or null without a text.
Inscription? edhInscription(Map<String, Object?> o) {
  final text = _text(o, 'transcription');
  if (text.isEmpty) return null;
  final province = nameAsRef(_text(o, 'province_label_clean'));
  return (
    ref: '${province.isEmpty ? 'Incerta' : province}.${_text(o, 'id')}',
    text: text.replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&amp;', '&'),
    heading: [
      _text(o, 'findspot_ancient'),
      _text(o, 'type_of_inscription_clean'),
      _text(o, 'origdate_text'),
      _text(o, 'literature').split(RegExp(r'[;(]')).first.trim().replaceFirst(RegExp(r'\.$'), ''),
    ].where((s) => s.isNotEmpty).join(' · '),
  );
}

/// A record of the Epigraphik-Datenbank Clauss/Slaby, or null without a text.
Inscription? edcsInscription(Map<String, Object?> o) {
  final text = _text(o, 'inscription');
  if (text.isEmpty) return null;
  final from = _text(o, 'dating_from'), to = _text(o, 'dating_to');
  final years = {from, to}.where((s) => s.isNotEmpty);
  return (
    ref: _text(o, 'EDCS-ID').replaceFirst('EDCS-', ''),
    text: text,
    heading: [
      _text(o, 'place').replaceFirst(RegExp(r'^\?$'), ''),
      _text(o, 'inscr_type'),
      if (years.isNotEmpty) years.map(_year).join(' to '),
      _text(o, 'publication').split(' = ').first,
    ].where((s) => s.isNotEmpty).join(' · '),
  );
}

String _year(String s) => s.startsWith('-') ? '${s.substring(1)} BC' : '$s AD';

/// Imports inscriptions written in the Leiden signs. Abbreviations are resolved,
/// ends of lines are written as `/`, gaps as `[…]`, and words that the editor
/// restored, in whole or in part, have `supplied:yes`.
ImportResult importInscriptions(Iterable<Inscription> inscriptions, PackInfo info) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  for (final i in inscriptions) {
    final (:text, :restored) = readLeiden(i.text);
    if (!wordPattern.hasMatch(text)) {
      result.warn('inscription without legible words left out');
      continue;
    }
    final from = pack.tokenCount;
    var next = 0;
    addPassage(
      pack,
      i.ref,
      text,
      fixed: [
        for (final m in wordPattern.allMatches(text))
          if (() {
            while (next < restored.length && restored[next].$2 <= m.start) {
              next++;
            }
            return next < restored.length && restored[next].$1 < m.end;
          }())
            (start: m.start, end: m.end, layers: const {'supplied': 'yes'}),
      ],
    );
    if (i.heading.isNotEmpty) {
      pack.annotations.add(Annotation('head', from, from, {'text': i.heading}));
    }
  }
  return result;
}

final _correction = RegExp('<([^=<>]*)=[^<>]*>');

/// Reads the signs that editors of inscriptions agreed on in Leiden. Gives the
/// text with abbreviations resolved, and which parts of it are restored.
({String text, List<(int, int)> restored}) readLeiden(String signs) {
  final source = signs
      .replaceAll(RegExp(r'\((?:\?|!|---?)\)|[?!]'), '')
      .replaceAllMapped(_correction, (m) => m[1]!)
      .replaceAll(RegExp(r'-{2,}'), '…')
      .replaceAll(RegExp(r'\{[^{}]*\}'), '');
  final out = StringBuffer(), restored = <(int, int)>[];
  var lost = 0, from = -1, space = true, waiting = false;
  void write(String s) {
    out.write(s);
    space = s.endsWith(' ');
  }

  // A line that ends inside a word is marked after the word.
  void endLine() {
    if (!waiting) return;
    waiting = false;
    if (out.isNotEmpty && !'$out'.endsWith('/ ')) write(space ? '/ ' : ' / ');
  }

  void gap() {
    if (!space || !'$out'.endsWith('[…] ')) write('[…]');
  }

  bool stops(int i) => i < 0 || i >= source.length || ' []/'.contains(source[i]);

  for (var i = 0; i < source.length; i++) {
    final c = source[i];
    switch (c) {
      case '[' when i + 1 < source.length && source[i + 1] == '[':
        // Double brackets hold what was erased, not what is lost.
        while (i + 1 < source.length && source[i + 1] == '[') {
          i++;
        }
      case ']' when i + 1 < source.length && source[i + 1] == ']' && lost == 0:
        while (i + 1 < source.length && source[i + 1] == ']') {
          i++;
        }
      case '[':
        if (lost++ == 0) from = out.length;
      case ']':
        if (lost > 0 && --lost == 0) restored.add((from, out.length));
      case '…':
        gap();
      // Between brackets, a digit counts the letters that are lost.
      case '-' when lost > 0 && stops(i - 1) && stops(i + 1):
        gap();
      case '1' || '2' || '3' || '4' || '5' || '6' || '7' || '8' || '9' when lost > 0:
        gap();
      case '/':
        if (i + 1 < source.length && source[i + 1] == '/') i++;
        final inside =
            !space && i + 1 < source.length && !' /'.contains(source[i + 1]) && out.isNotEmpty;
        waiting = true;
        if (!inside) endLine();
      case ' ':
        if (waiting) {
          endLine();
        } else if (!space) {
          write(' ');
        }
      case '(' || ')' || '<' || '>' || '|' || '«' || '»' || '{' || '}' || '*' || '^':
        break;
      default:
        write(c);
    }
  }
  if (lost > 0) restored.add((from, out.length));
  return (text: out.toString().replaceFirst(RegExp(r'[\s/]+$'), ''), restored: restored);
}
