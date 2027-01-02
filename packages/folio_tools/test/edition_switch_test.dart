import 'dart:io';
import 'dart:typed_data';
import 'package:folio_import/src/collections.dart';
import 'package:folio_import/src/mtp.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/edition_switch.dart'
    show canSwitchEdition, editionPassages, editionRenumbered;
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
  test('Herodotus proems and divergent Godley section numbers are bidirectional', () {
    final m = _pack(_ma, ['1.p1'], revision: '53879f98fbbf37d88e2d05e9874eb2b66d1fc68d');
    expect(editionPassages(en, 0, m)!.reference, '1.p1');
    expect(editionPassages(m, 0, gr)!.reference, '1.1.0');
    expect(editionPassages(gr, 0, en)!.reference, '1.1.pr');
    final g = _pack(_gr, ['6.58.3', '7.37.3']);
    final e = _pack(_en, ['7.37.4', '6.58.6']);
    expect(editionPassages(g, 0, e)!.passages, [1]);
    expect(editionPassages(e, 0, g)!.reference, '7.37.3');
    expect(editionPassages(e, 0, g)!.exact, isFalse);
    expect(editionPassages(g, 0, _pack(_en, ['6.58.3', '6.58.6'])), isNull);
    expect(editionPassages(g, 0, _pack(_en, ['6.58.6', '6.58.6'])), isNull);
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
  test('Johnston and Bhāṣya have a separate 4.16 absent in Bhoja', () {
    final bh = _pack(_bh, ['ys.4.15', 'ys.4.16', 'ys.4.33']);
    for (final id in [_pa, 'spiritual-texts.pg2526']) {
      final full = _pack(id, ['ys.4.15', 'ys.4.16', 'ys.4.17', 'ys.4.34', 'prose.5']);
      expect(editionPassages(full, 0, bh)!.exact, isTrue);
      expect(editionPassages(full, 1, bh), isNull);
      expect(editionPassages(full, 4, bh), isNull);
      for (final i in [1, 2]) {
        final hit = editionPassages(bh, i, full)!;
        expect(hit.exact, isFalse);
        expect(hit.passages, [i + 1]);
        expect(editionPassages(full, hit.passages.single, bh)!.passages, [i]);
      }
    }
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

  const sanskrit = 'mtp-sanskrit-b.asvaghosa.buddhacarita';
  const cowell = '$sanskrit-cowell';
  test('Buddhacarita never assumes equal numbers in the absence of a link', () {
    final sa = _pack(sanskrit, ['11.29', '11.30', '1.8']);
    final en = Pack.open(
      importMtp(
        '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>'
        '<p n="11.29" corresp="urn:crispfolio:sarit:11.30">Coal</p>'
        '<p n="11.30" corresp="urn:crispfolio:sarit:11.29">Dream</p>'
        '<p n="1.8">Unpaired</p></body></text></TEI>',
        _pack(cowell, ['test']).info,
      ).pack.build(),
    );
    expect(editionPassages(en, 0, sa)!.passages, [1]);
    expect(editionPassages(sa, 0, en)!.passages, [1]);
    expect(editionPassages(en, 2, sa), isNull);
    expect(editionPassages(sa, 2, en), isNull);
  });
  test('Cowell stanzas switch with the corresponding English interpretation', () {
    final en = _pack(cowell, ['1.8', '9.42a', '9.42b', '11.29', '11.30', '12.71']);
    final abt = _pack('$cowell-sa', ['1.8', '9.42b', '11.29', '11.30', '12.71']);
    expect(editionPassages(en, 0, abt)!.passages, [0]);
    expect(editionPassages(en, 1, abt), isNull);
    expect(editionPassages(en, 2, abt)!.passages, [1]);
    expect(editionPassages(en, 3, abt)!.passages, [3]);
    expect(editionPassages(abt, 2, en)!.passages, [4]);
    expect(editionPassages(abt, 4, en)!.passages, [5]);
    expect(editionPassages(abt, 0, _pack(sanskrit, ['1.8'])), isNull);
  });
  final bcStage = Platform.environment['FOLIO_BUDDHACARITA_STAGE'];
  if (bcStage != null) {
    test(
      'all pinned Buddhacarita links round-trip and unresolved numbers stay unmatched',
      () async {
        final collection = collections.singleWhere((c) => c.id == 'mtp-sanskrit-b');
        final works = await worksOf(collection);
        Future<Pack> load(String id) async {
          final w = works.singleWhere((w) => w.id == id);
          final [path, rev, _] = w.place.split('|');
          final result = await collection.entry(w).build((uri, {range}) async {
            expect(uri.path, endsWith('/resolve/$rev/$path'));
            return File('$bcStage/$path').readAsBytes();
          });
          return Pack.open(result.pack.build());
        }

        final sa = await load(sanskrit), en = await load(cowell);
        expect(en.passageCount, 1037);
        expect(en.info.translator, 'Edward Byles Cowell');
        expect(en.info.licence.id, 'CC-BY-SA-3.0');
        final abt = await load('$cowell-sa');
        expect(abt.passageCount, 1037);
        expect(abt.info.language, 'sa');
        expect(abt.info.licence.id, 'CC-BY-SA-3.0');
        expect(abt.passageText(abt.findExact('11.30')!), contains('aṁgāra'));
        for (final (left, right, total) in [(en, sa, 1013), (abt, sa, 1013), (en, abt, 1037)]) {
          var hits = 0;
          for (var i = 0; i < left.passageCount; i++) {
            final hit = editionPassages(left, i, right);
            if (hit == null) continue;
            hits++;
            expect(editionPassages(right, hit.passages.single, left)!.passages, [i]);
            if (left == en && right == abt) {
              expect(
                editionPassages(abt, hit.passages.single, sa)?.reference,
                editionPassages(en, i, sa)?.reference,
              );
            }
          }
          expect(hits, total);
        }
        for (final (source, target) in [
          ('1.25', '1.9'),
          ('9.42a', '9.42'),
          ('9.42b', '9.52'),
          ('11.29', '11.30'),
          ('12.55', '12.57'),
          ('4.87', '4.87'),
          ('10.33', '10.33'),
          ('12.89', '12.92'),
          ('14.22', '14.21'),
          ('14.32', '14.31'),
        ]) {
          expect(editionPassages(en, en.findExact(source)!, sa)!.reference, target);
        }
        for (final source in ['1.8', '12.71', '14.21']) {
          expect(editionPassages(en, en.findExact(source)!, sa), isNull);
        }
      },
    );
  }

  final stage = Platform.environment['FOLIO_YOGA_STAGE'];
  if (stage != null) {
    test('all three pinned Yoga editions switch bidirectionally at verified addresses', () async {
      const en = 'spiritual-texts.pg2526';
      final packs = <String, Pack>{};
      for (final c in collections.where(
        (c) => {'spiritual-texts', 'mtp-sanskrit-b'}.contains(c.id),
      )) {
        for (final w in await worksOf(c)) {
          if (!{_pa, _bh, en}.contains(w.id)) continue;
          final [path, revision, _] = w.place.split('|');
          final result = await c.entry(w).build((uri, {range}) async {
            expect(uri.path, endsWith('/resolve/$revision/$path'));
            return Uint8List.fromList(await File('$stage/$path').readAsBytes());
          });
          packs[w.id] = Pack.open(result.pack.build());
        }
      }
      final english = packs[en]!;
      expect(english.passageText(english.findExact('ys.4.16')!), contains('single mind'));
      expect(english.passageText(english.findExact('ys.3.34')!), contains('heart'));
      for (final (a, b, count) in [(en, _pa, 195), (en, _bh, 194), (_pa, _bh, 194)]) {
        final source = packs[a]!, target = packs[b]!;
        var matches = 0;
        for (var i = 0; i < source.passageCount; i++) {
          final hit = editionPassages(source, i, target);
          if (hit == null) continue;
          matches++;
          expect(editionPassages(target, hit.passages.single, source)!.passages, [i]);
        }
        expect(matches, count);
      }
    });
  }

  // Optional local audit. Supply one pack reference per line, in reading order.
  test('Attic orators keep native addresses and reject partial groups', () {
    Pack text(String work, String language, List<String> refs) =>
        _pack('tlg$work.perseus-${language}2', refs);
    final gr = text('0010.tlg021', 'grc', ['268', '269']);
    final en = text('0010.tlg021', 'eng', ['269', '269a']);
    expect(editionPassages(gr, 0, en)!.reference, '269');
    expect(editionPassages(en, 0, gr)!.reference, '268');
    expect(editionPassages(gr, 1, en)!.reference, '269a');
    expect(editionPassages(gr, 1, text('0010.tlg021', 'eng', ['269'])), isNull);
    expect(editionRenumbered(gr.info, '269', en.info), isTrue);
    expect(editionRenumbered(ma.info, '1.1', en.info), isFalse);
    final passage = text('0027.tlg004', 'grc', ['8']);
    expect(
      editionPassages(passage, 0, text('0027.tlg004', 'eng', ['Narrative_Proof.8']))!.reference,
      'Narrative_Proof.8',
    );
    expect(editionPassages(passage, 0, text('0027.tlg004', 'eng', ['Intro.8'])), isNull);
    final decree = text('0034.tlg001', 'eng', ['119']);
    final both = text('0034.tlg001', 'grc', ['119.decree and inscription', '119.p1']);
    expect(editionPassages(decree, 0, both)!.passages, [0, 1]);
    expect(editionPassages(both, 1, decree)!.passages, [0]);
    final partial = text('0034.tlg001', 'grc', ['119.p1']);
    expect(editionPassages(decree, 0, partial), isNull);
    expect(editionPassages(partial, 0, decree), isNull);
    expect(
      editionPassages(
        text('0030.tlg001', 'grc', ['frag_3a.head1']),
        0,
        text('0030.tlg001', 'eng', ['frag_3a']),
      )!.reference,
      'frag_3a',
    );
  });

  test('Plutarch preserves the life name, lettered work and original label', () {
    Pack text(String work, String version, List<String> refs) =>
        _pack('tlg0007.tlg$work.perseus-$version', refs);
    final gr = text('051', 'grc1', ['Agis.head1', 'Agis.1.1', 'Cleomenes.1.1']);
    final en = text('051', 'eng1', ['Cleomenes.1.1', 'Agis.1.1', 'Agis.head1']);
    expect(editionPassages(gr, 0, en), isNull);
    expect(editionPassages(gr, 1, en)!.passages, [1]);
    expect(editionPassages(gr, 2, en)!.passages, [0]);
    final roman = text('084a', 'grc3', ['1']);
    expect(editionPassages(roman, 0, text('084a', 'eng4', ['1']))!.exact, isTrue);
    expect(editionPassages(roman, 0, text('084b', 'eng4', ['1'])), isNull);
    final eighth = text('083', 'eng3', ['V8.head1']);
    final greek = text('083', 'grc4', ['8.head1']);
    expect(editionPassages(greek, 0, eighth)!.reference, 'V8.head1');
    expect(editionPassages(eighth, 0, greek)!.exact, isFalse);
    for (final labels in [
      ['V8.head1', '8'],
      ['V8.head1', 'V8.head1~2'],
    ]) {
      expect(editionPassages(greek, 0, text('083', 'eng3', labels)), isNull);
    }
    final chapter = text('082', 'eng4', ['1.head1']);
    final sayings = text('082', 'grc3', ['1.head1', '1.1', '1.2']);
    expect(editionPassages(chapter, 0, sayings)!.passages, [1, 2]);
    expect(editionPassages(sayings, 0, chapter), isNull);
    expect(editionPassages(sayings, 1, chapter)!.reference, '1.head1');
    expect(editionRenumbered(sayings.info, '1.1', chapter.info), isFalse);
  });

  test('Camillus needs both adjacent sections for a reversible switch', () {
    final en = _pack('tlg0007.tlg011.perseus-eng2', ['6.3', '38.3', '38.4']);
    final gr = _pack('tlg0007.tlg011.perseus-grc2', ['6.3', '6.4', '38.3']);
    expect(editionPassages(en, 0, gr)!.passages, [0, 1]);
    expect(editionPassages(en, 2, gr)!.passages, [2]);
    expect(editionPassages(gr, 2, en)!.passages, [1, 2]);
    for (final refs in [
      ['6.3'],
      ['6.3', '7.1', '6.4'],
      ['6.3', '6.4', '6.4~2'],
    ]) {
      final partial = _pack(gr.info.id, refs);
      expect(editionPassages(en, 0, partial), isNull);
      expect(editionPassages(partial, 0, en), isNull);
    }
  });

  final plutarch = Platform.environment['FOLIO_PLUTARCH_STAGE'];
  if (plutarch != null) {
    // Smaller ranges also allow a single group to run on low-memory machines.
    for (final (lo, hi, expectedDirections, expectedMatches) in const [
      (1, 25, 50, 6328),
      (26, 50, 50, 7600),
      (51, 66, 32, 5662),
      (67, 80, 84, 1704),
      (81, 88, 120, 12672),
      (89, 111, 102, 2180),
      (112, 125, 62, 1366),
      (126, 141, 58, 1252),
    ]) {
      test('Perseus Plutarch $lo–$hi switches on the original XML', () async {
        final collection = collections.singleWhere((c) => c.id == 'perseus-greek');
        final works = (await worksOf(
          collection,
        )).where((w) => w.id.startsWith('tlg0007.')).toList();
        expect(works.length, 349);
        var directions = 0, matches = 0;
        for (final work in works.map((w) => w.id.split('.perseus').first).toSet()) {
          final number = int.parse(work.split('.tlg').last.replaceAll(RegExp(r'[ab]$'), ''));
          if (number < lo || number > hi) continue;
          final editions = <Pack>[];
          for (final w in works.where((w) => w.id.startsWith('$work.'))) {
            final result = await collection.entry(w).build((uri, {range}) async {
              expect(uri.path, endsWith('/${w.id}.xml'));
              return File('$plutarch/${w.id}.xml').readAsBytes();
            });
            editions.add(Pack.open(result.pack.build()));
          }
          for (final a in editions) {
            for (final b in editions) {
              if (a == b) continue;
              directions++;
              var hits = 0;
              for (var i = 0; i < a.passageCount; i++) {
                final match = editionPassages(a, i, b);
                if (match == null) {
                  expect(
                    RegExp(r'^\d+(?:\.\d+)*$').hasMatch(a.refs[i]),
                    isFalse,
                    reason: '${a.info.id} ${a.refs[i]} → ${b.info.id}',
                  );
                  continue;
                }
                hits++;
                for (final j in match.passages) {
                  expect(editionPassages(b, j, a)!.passages, contains(i));
                }
              }
              expect(hits, greaterThan(0), reason: '${a.info.id} → ${b.info.id}');
              matches += hits;
            }
          }
        }
        expect((directions, matches), (expectedDirections, expectedMatches));
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }

  final orators = Platform.environment['FOLIO_ORATORS_STAGE'];
  if (orators != null) {
    test('Attic orator editions switch only at reversible passages', () async {
      final collection = collections.singleWhere((c) => c.id == 'perseus-greek');
      final works = await worksOf(collection);
      const authors = {
        'tlg0540',
        'tlg0010',
        'tlg0014',
        'tlg0017',
        'tlg0026',
        'tlg0027',
        'tlg0028',
        'tlg0029',
        'tlg0030',
        'tlg0034',
      };
      var greekHits = 0, englishHits = 0, pairs = 0;
      for (final greek in works.where(
        (w) => authors.contains(w.id.split('.').first) && w.id.contains('-grc'),
      )) {
        Future<Pack> load(String id) async {
          final work = works.singleWhere((w) => w.id == id);
          final result = await collection.entry(work).build((uri, {range}) async {
            expect(uri.path, endsWith('/${work.id}.xml'));
            return File('$orators/${work.id}.xml').readAsBytes();
          });
          return Pack.open(result.pack.build());
        }

        final gr = await load(greek.id), en = await load(greek.id.replaceFirst('-grc', '-eng'));
        pairs++;
        for (final (source, target) in [(gr, en), (en, gr)]) {
          for (var i = 0; i < source.passageCount; i++) {
            final hit = editionPassages(source, i, target);
            if (hit == null) {
              final ref = source.refs[i];
              final heading = RegExp(r'^(?:[0-9]+\.)?head1$').hasMatch(ref);
              final numeral =
                  source.info.id == 'tlg0014.tlg062.perseus-grc2' && ref.endsWith('.p1');
              final fragment =
                  source.info.id == 'tlg0030.tlg003.perseus-grc2' &&
                  const {'30', 'frag_36'}.contains(ref);
              expect(heading || numeral || fragment, isTrue, reason: '${source.info.id} $ref');
              continue;
            }
            for (final j in hit.passages) {
              expect(editionPassages(target, j, source)!.passages, contains(i));
            }
            if (source == gr) {
              greekHits++;
            } else {
              englishHits++;
            }
          }
        }
      }
      expect((pairs, greekHits, englishHits), (162, 9935, 9934));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  final dir = Platform.environment['FOLIO_HERODOTUS_REFS'];
  if (dir != null) {
    test('complete Herodotus reference lists round-trip across all three editions', () {
      Pack load(String id, String filename) => _pack(
        id,
        File('$dir/$filename.refs').readAsLinesSync(),
        revision: id == _ma ? '53879f98fbbf37d88e2d05e9874eb2b66d1fc68d' : null,
      );
      final m = load(_ma, 'en-tei'), e = load(_en, 'eng2'), g = load(_gr, 'grc2');
      for (final (source, target, count) in [
        (m, e, 1535),
        (m, g, 1534),
        (e, m, 4338),
        (g, m, 4335),
        (e, g, 4335),
        (g, e, 4335),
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
