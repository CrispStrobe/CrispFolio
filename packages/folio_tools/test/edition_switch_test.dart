import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/edition_switch.dart' show canSwitchEdition, editionPassages;
import 'package:test/test.dart';

const _ma = 'tlg0016.tlg001.macaulay-eng1';
const _en = 'tlg0016.tlg001.perseus-eng2';
const _gr = 'tlg0016.tlg001.perseus-grc2';
const _pa = 'mtp-sanskrit-b.patanjali.yogasutra-with-bhasya';
const _bh = 'mtp-sanskrit-b.bhoja.rajamartanda';

Pack _pack(String id, List<String> refs, {String? revision}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'en',
      revision: revision,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'fixture',
      source: 'fixture',
    ),
  );
  for (final ref in refs) {
    b.passage(ref);
    b.token('word');
  }
  return Pack.open(b.build());
}

void main() {
  final ma = _pack(_ma, ['head1', '1.p1', '1.1', '1.10', '2.121', '7.36']);
  final en = _pack(_en, ['1.1.pr', '1.1.1', '1.1.2', '1.10.1', '2.121A.1', '2.121B.1', '7.35.1']);
  final gr = _pack(_gr, ['1.1.0', '1.1.1', '2.121B.1']);
  test('chapter projections respect numeric boundaries, letters and reading order', () {
    final hit = editionPassages(ma, 2, en)!;
    expect(hit.reference, '1.1');
    expect(hit.passages, [1, 2]);
    expect(hit.exact, isFalse);
    expect(editionPassages(en, 2, ma)!.passages, [2]);
    expect(editionPassages(en, 2, ma)!.exact, isFalse);
    expect(editionPassages(ma, 4, en)!.passages, [4, 5]);
    expect(editionPassages(en, 5, ma)!.reference, '2.121');
    expect(editionPassages(ma, 3, en)!.passages, [3]);
  });
  test('same-granularity switches require identical sections', () {
    expect(editionPassages(en, 1, gr)!.exact, isTrue);
    expect(editionPassages(gr, 2, en)!.passages, [5]);
    expect(editionPassages(en, 2, gr), isNull);
    expect(editionPassages(en, 4, gr), isNull);
  });
  test('never substitute nearby chapters or introductory matter', () {
    for (final p in [-1, 0, 1, 5, 6]) {
      expect(editionPassages(ma, p, en), isNull);
    }
    expect(editionPassages(gr, 0, ma), isNull);
    expect(editionPassages(en, 0, ma), isNull);
    expect(editionPassages(en, 6, ma), isNull);
    expect(editionPassages(en, 1, _pack(_ma, ['1.1', '1.1'])), isNull);
    expect(editionPassages(ma, 2, _pack(_gr, ['1.1.1', '1.1.1'])), isNull);
  });
  test('only explicit shared Yoga references survive a switch', () {
    final pa = _pack(_pa, ['ys.1.1', 'ys.1.2', '1.1', 'p1', 'ys.1.3']);
    final bh = _pack(_bh, ['p1', 'ys.1.2', '1.1', 'ys.1.1', 'ys.1.3.note']);
    expect(editionPassages(pa, 0, bh)!.passages, [3]);
    expect(editionPassages(bh, 1, pa)!.exact, isTrue);
    for (final i in [2, 3, 4]) {
      expect(editionPassages(pa, i, bh), isNull);
    }
    expect(canSwitchEdition(pa.info, ma.info), isFalse);
    expect(canSwitchEdition(ma.info, ma.info), isFalse);
    expect(editionPassages(ma, 2, _pack('tlg0016.tlg001.other-eng1', ['1.1'])), isNull);
  });
  test('Wroot addresses require the same pinned revision', () {
    final a = _pack('wroot-bonaventure.bon-a-la', ['bon-a-1'], revision: 'one');
    Pack b(String rev) => _pack('wroot-bonaventure.bon-a-en', ['bon-a-1'], revision: rev);
    expect(editionPassages(a, 0, b('one'))!.exact, isTrue);
    expect(editionPassages(a, 0, b('two')), isNull);
  });

  test('Perseus editions share unique numbered addresses within one CTS work', () {
    final gr = _pack('tlg0059.tlg001.perseus-grc1', ['2a', 'p1', '1.head1', '2b']);
    final en = _pack('tlg0059.tlg001.perseus-eng2', ['p1', '2a', '1.head1', '2b', '2b']);
    expect(editionPassages(gr, 0, en)!.passages, [1]);
    for (final p in [1, 2, 3]) {
      expect(editionPassages(gr, p, en), isNull);
    }
    expect(editionPassages(gr, 0, _pack('tlg0059.tlg002.perseus-eng2', ['2a'])), isNull);
  });

  test('chapter groups require consistent depths and unique children', () {
    const work = 'tlg0086.tlg009.perseus-';
    final a = _pack('${work}grc2', ['1.1', '1.2', '1.3']);
    final b = _pack('${work}eng2', ['1.1.1', '1.1.2', '1.3.1']);
    expect(editionPassages(a, 0, b)!.passages, [0, 1]);
    expect(editionPassages(b, 1, a)!.passages, [0]);
    expect(editionPassages(b, 1, a)!.exact, isFalse);
    expect(editionPassages(a, 1, b), isNull);
    final mixed = _pack('${work}eng2', ['1.1.1', '1.1.2', '1.2']);
    expect(editionPassages(a, 0, mixed), isNull);
    final duplicate = _pack('${work}eng2', ['1.1.1', '1.1.1', '1.1.2']);
    expect(editionPassages(duplicate, 2, a), isNull);
    expect(editionPassages(a, 0, duplicate), isNull);
  });

  // Optional local audit. Supply one pack reference per line, in reading order.
  final dir = Platform.environment['FOLIO_HERODOTUS_REFS'];
  if (dir != null) {
    test('complete Herodotus reference lists round-trip across all three editions', () {
      Pack load(String id, String filename) =>
          _pack(id, File('$dir/$filename.refs').readAsLinesSync());
      final m = load(_ma, 'en-tei'), e = load(_en, 'eng2'), g = load(_gr, 'grc2');
      for (final (source, target, count) in [
        (m, e, 1533),
        (m, g, 1532),
        (e, m, 4334),
        (g, m, 4331),
        (e, g, 4326),
        (g, e, 4326),
      ]) {
        var matched = 0;
        for (var i = 0; i < source.passageCount; i++) {
          final match = editionPassages(source, i, target);
          if (match == null) continue;
          matched++;
          for (final j in match.passages) {
            expect(editionPassages(target, j, source)!.passages, contains(i));
          }
        }
        expect(matched, count);
      }
    });
  }
}
