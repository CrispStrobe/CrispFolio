import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei.dart';

/// Imports a volume of the *Monumenta Germaniae Historica* as openMGH has it: with the works in it
/// and the lines and pages of the print, but without books or chapters, so that a chronicle of
/// 140,000 words would be one passage. It is cited by its pages, as everybody does: `55`, and
/// `55.2` for the second part that begins on page 55.
///
/// Charters are cited by their numbers, `5`. Where a volume counts those of several rulers apart,
/// they are named: `Lo_II.5`. The heading says what the edition calls it, and when it was given.
ImportResult importMgh(String source, PackInfo info) {
  _Volume? volume;
  final result = importTei(
    source,
    info,
    paragraphs: true,
    starts: const {'part'},
    prepare: (text) {
      _joinDivided(text);
      (volume ??= _Volume(text.root)).divide(text);
    },
  );
  final lost = volume?.lost ?? 0;
  if (lost > 0) result.warn('charter of which the edition has no text', lost);
  return result;
}

class _Volume {
  _Volume(XmlNode root) {
    for (final e in root.descendantElements.where((e) => e.localName == 'idno')) {
      if (e.getAttribute('type') != 'charternum') continue;
      final bibl = e.parentElement!;
      final tei = e.ancestorElements.where((a) => a.localName == 'TEI').firstOrNull;
      final text = tei?.childElements.where((c) => c.localName == 'text').firstOrNull;
      if (text == null) continue;
      if (text.innerText.trim().isEmpty) {
        lost++;
        continue;
      }
      String words(String name, XmlElement within) =>
          _words(within.descendantElements.where((d) => d.localName == name).firstOrNull);
      final written = _words(e), title = words('title', tei!).replaceFirst(RegExp('^MGH '), '');
      final number = RegExp(r'\d+(?: ?[a-z]+(?![a-z ]))?').firstMatch(written)?[0];
      if (number == null) continue;
      // `D Lo II 5`: what is before the number says whose it is. An addition such as
      // `D F I (add) 316a` is his, too.
      final whose = title
          .replaceFirst(RegExp(r'^DD? '), '')
          .replaceAll(RegExp(r'\([^)]*\)'), '')
          .replaceFirst(RegExp(r'[\s*]*\d+ ?[a-z]*\s*$'), '')
          .trim();
      final date = words('date', bibl);
      _charters[text] = (
        number: number.replaceAll(' ', ''),
        whose: whose.replaceAll('.', '').replaceAll(RegExp(r'\s+'), '_'),
        head: [title.isEmpty ? written : title, if (date.isNotEmpty) date].join(' · '),
      );
    }
    final whose = <String, String>{};
    for (final c in _charters.values) {
      if ((whose[c.number] ??= c.whose) != c.whose) _several = true;
    }
  }

  final _charters = <XmlElement, ({String number, String whose, String head})>{};

  /// Those that it only records, because nothing or no more than a mention is left of them.
  int lost = 0;

  /// Whether two rulers have charters of the same number.
  bool _several = false;

  final _parts = <String, int>{};
  String _page = '';

  void divide(XmlElement text) {
    final charter = _charters[text];
    if (charter != null) {
      final body = text.descendantElements.where((e) => e.localName == 'div').firstOrNull;
      body?.children.insert(0, _start(_place(charter)));
      body?.children.insert(0, _head(charter.head));
      return;
    }
    // Whether the last page or part has no words yet.
    var fresh = false;
    for (final node in text.descendants.toList()) {
      if (node is XmlText) {
        if (node.value.trim().isNotEmpty) fresh = false;
      } else if (node is XmlElement && node.localName == 'pb') {
        // Numbers that are not printed are in brackets.
        final n = node.getAttribute('n')?.replaceAll(RegExp(r'[()\[\]\s]'), '') ?? '';
        if (n.isEmpty) continue;
        _page = n;
        final siblings = node.parentElement!.children;
        siblings.insert(siblings.indexOf(node), _start(_next()));
        fresh = true;
      } else if (node is XmlElement && node.localName == 'ab') {
        if (_page.isEmpty || fresh || _beginsPage(node)) continue;
        node.children.insert(0, _start(_next()));
        fresh = true;
      } else if (node is XmlElement && node.localName == 'div') {
        // What the edition calls the work stands above it.
        final name = node.getAttribute('n')?.trim() ?? '';
        if (name.isNotEmpty) node.children.insert(0, _head(name));
      }
    }
  }

  String _place(({String number, String whose, String head}) c) =>
      _several && c.whose.isNotEmpty ? '${c.whose}.${c.number}' : c.number;

  String _next() {
    final count = _parts.update(_page, (n) => n + 1, ifAbsent: () => 1);
    return count == 1 ? _page : '$_page.$count';
  }

  static XmlElement _head(String words) => XmlElement.tag('head', children: [XmlText(words)]);

  static XmlElement _start(String place) => XmlElement.tag(
    'milestone',
    attributes: [
      XmlAttribute(XmlName.qualified('unit'), 'part'),
      XmlAttribute(XmlName.qualified('n'), place),
    ],
  );

  static String _words(XmlElement? e) => e?.innerText.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
}

/// Puts words together that are divided at the end of a line or a page. The edition says of both
/// parts what they are together, `lemma="quomodo" corresp="#w1 #w2"`. That is no dictionary form,
/// and in a few places the second part is a wrong one: these stay as they are printed.
void _joinDivided(XmlElement text) {
  final words = <String, XmlElement>{}, parents = <XmlNode>{}, wrong = <XmlElement>{};
  for (final e in text.descendantElements.where((e) => e.localName == 'w')) {
    if (e.getAttribute('xml:id') case final id?) words['#$id'] = e;
    parents.add(e.parent!);
  }
  String letters(String s) => s.replaceAll(_noLetter, '').toLowerCase();
  for (final MapEntry(key: id, value: second) in words.entries) {
    final parts = second.getAttribute('corresp')?.split(' ');
    if (parts == null || parts.length != 2 || parts[1] != id) continue;
    final first = words[parts[0]], whole = letters(second.getAttribute('lemma') ?? '');
    if (first == null) continue;
    if (whole != letters(first.innerText + second.innerText)) {
      wrong.addAll([first, second]);
      continue;
    }
    final end = first.descendants.whereType<XmlText>().lastOrNull;
    if (end == null || !end.value.endsWith('-')) continue;
    end.value = end.value.substring(0, end.value.length - 1);
    final rest = second.children.toList();
    second.children.clear();
    first.children.addAll(rest);
    // A full stop or bracket after the word goes with it.
    XmlNode at = second;
    while (at.nextSibling == null && at.parent != null && at.parent != text) {
      at = at.parent!;
    }
    if (at.nextSibling case final XmlText next) {
      final after = RegExp(r'^\S+').firstMatch(next.value)?[0];
      if (after != null) {
        next.value = next.value.substring(after.length);
        first.children.add(XmlText(after));
      }
    }
  }
  for (final parent in parents) {
    final nodes = parent.children.toList();
    parent.children.clear();
    for (final node in nodes) {
      if (wrong.contains(node)) {
        node.attributes.clear();
        parent.children.add(node);
      } else if (node is XmlElement && node.localName == 'w') {
        final inner = node.children.toList();
        node.children.clear();
        parent.children.addAll(inner);
      } else {
        parent.children.add(node);
      }
    }
  }
}

final _noLetter = RegExp(r'[^\p{L}\p{M}\p{N}]', unicode: true);

/// Whether a page begins in [e] before any word.
bool _beginsPage(XmlElement e) {
  for (final node in e.descendants) {
    if (node is XmlElement && node.localName == 'pb') return true;
    if (node is XmlText && node.value.trim().isNotEmpty) return false;
  }
  return false;
}
