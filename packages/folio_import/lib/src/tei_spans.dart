import 'package:xml/xml.dart';

import 'report.dart';

/// The kind of a `<seg>` that [closeSpans] puts around words which an editor strikes out without taking them
/// out of the text.
const struckOut = 'struck-out';

/// Puts elements around the stretches that begin with `<delSpan>` or `<addSpan>` and end at another
/// element, since these can begin in one line and end in another. Each line gets its own.
///
/// What a writer deleted becomes `<del>`, whose words the text does not have any more. But editions
/// mark in the same way what they hold to be spurious, often whole scenes with the numbers of their
/// verses. A reader must still find these. So there the words stay, unless [transcript] or the mark
/// itself says that somebody deleted them in the source.
void closeSpans(XmlNode root, ImportResult result, {bool transcript = false}) {
  final spans = [
    for (final e in root.descendantElements)
      if (e.localName == 'delSpan' || e.localName == 'addSpan') e,
  ];
  if (spans.isEmpty) return;
  final byId = {
    for (final e in root.descendantElements)
      for (final a in e.attributes)
        if (a.localName == 'id') a.value.trim(): e,
  };
  for (final span in spans) {
    final id = span.getAttribute('spanTo')?.trim() ?? '';
    final target = byId[id.substring(id.lastIndexOf('#') + 1)];
    final covered = target == null ? null : _between(span, target);
    if (covered == null) {
      result.warn('<${span.localName}> without its end not taken into account');
      continue;
    }
    final about = [
      for (final a in span.attributes)
        if (a.localName != 'spanTo' && a.localName != 'id') a,
    ];
    final deleted =
        transcript ||
        about.any(
          (a) => const {'hand', 'change', 'rend', 'rendition', 'seq'}.contains(a.localName),
        );
    for (final run in covered) {
      final parent = run.first.parent!, at = parent.children.indexOf(run.first);
      for (final n in run) {
        parent.children.remove(n);
      }
      parent.children.insert(
        at,
        XmlElement(
          XmlName.parts(
            span.localName == 'addSpan'
                ? 'add'
                : deleted
                ? 'del'
                : 'seg',
          ),
          [
            for (final a in about) XmlAttribute(a.name, a.value),
            if (span.localName == 'delSpan' && !deleted)
              XmlAttribute(XmlName.parts('type'), struckOut),
          ],
          run,
        ),
      );
    }
  }
}

/// The words between [from] and [to] in stretches that lie beside each other in one line or paragraph.
/// Null if [to] does not come after [from].
List<List<XmlNode>>? _between(XmlElement from, XmlElement to) {
  final above = {to, ...to.ancestors};
  final out = <List<XmlNode>>[];
  void take(XmlNode node) {
    if (node is XmlElement) {
      if (_outside.contains(node.localName)) return;
      if (_isBlock(node) || node.descendantElements.any(_isBlock)) {
        node.children.forEach(take);
        return;
      }
    } else if (node is! XmlText && node is! XmlCDATA) {
      return;
    }
    final last = out.lastOrNull?.last;
    last != null && identical(last.nextSibling, node) ? out.last.add(node) : out.add([node]);
  }

  /// Goes down to [to].
  void reach(XmlNode node) {
    if (node == to) return;
    for (final c in node.children) {
      if (above.contains(c)) return reach(c);
      take(c);
    }
  }

  for (XmlNode? node = from; node != null && node.hasParent; node = node.parent) {
    for (var n = node.nextSibling; n != null; n = n.nextSibling) {
      if (above.contains(n)) {
        reach(n);
        return [
          for (final run in out)
            if (run.any((n) => n is XmlElement || n.value!.trim().isNotEmpty)) run,
        ];
      }
      take(n);
    }
  }
  return null;
}

bool _isBlock(XmlElement e) => const {
  'div',
  'p',
  'l',
  'lg',
  'ab',
  'sp',
  'line',
  'zone',
  'surface',
  'list',
  'item',
  'table',
  'row',
  'cell', //
  'body', 'text', 'group', 'front', 'back',
}.contains(e.localName);

/// What is no part of the words, though it stands among them.
const _outside = {'speaker', 'head', 'note', 'anchor', 'pb', 'fw'};
