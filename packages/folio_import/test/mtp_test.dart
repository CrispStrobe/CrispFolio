import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/collections.dart';
import 'package:folio_import/src/mtp.dart';
import 'package:folio_import/src/tei.dart';
import 'package:test/test.dart';

Pack _read(String id, String body) {
  final info = PackInfo(
    id: id,
    title: 'Test',
    language: id.startsWith('mtp-') ? 'sa' : 'en',
    licence: Licence.parse('CC0-1.0'),
    source: 'fixture',
    attribution: 'fixture',
  );
  final result = importMtp(
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>$body</body></text></TEI>',
    info,
  );
  return Pack.open(result.pack.build());
}

void main() {
  test('Godley place labels stay available outside the printed text', () {
    final pack = Pack.open(
      importTei(
        '''<TEI><text><body><p>
      <name type="place" key="tgn,1"><reg>Bodrum</reg><placeName>Halicarnassus</placeName></name>
      and <name type="place" key="perseus,Tyrrhenia"><reg>Etruria</reg>Tyrrhenia</name>
      and <name type="place" key="tgn,3"><reg>Memphis</reg></name>
      </p></body></text></TEI>''',
        PackInfo(
          id: 'tlg0016.tlg001.perseus-eng2',
          title: 'Test',
          language: 'en',
          licence: Licence.parse('CC0-1.0'),
          source: 'fixture',
          attribution: 'fixture',
        ),
      ).pack.build(),
    );
    expect(pack.passageText(0), 'Halicarnassus and Tyrrhenia and Memphis');
    expect(pack.annotations.where((a) => a.type == 'place').map((a) => a.data['text']), [
      'Bodrum',
      'Etruria',
    ]);
  });
  test('Macaulay preserves the preface and notes without inventing sections', () {
    final pack = _read('tlg0016.tlg001.macaulay-eng1', '''
      <div type="preface"><p>Preface.</p></div>
      <div n="7"><div n="34"><p>First<note n="8"><p>Gloss</p></note>.</p>
      <p>Second paragraph.</p></div><div n="36"><p>Third.</p></div></div>''');
    expect(pack.passageText(0), contains('Preface'));
    final p = pack.find('7.34').single;
    expect(pack.passageText(p), contains('Second paragraph'));
    expect(pack.passageText(p), isNot(contains('Gloss')));
    expect(pack.annotationsOf(p).singleWhere((a) => a.type == 'note').data['text'], 'Gloss');
    expect(pack.find('7.35'), isEmpty);
  });

  test('Sanskrit keeps commentary apart from explicit unique base references', () {
    final pack = _read('mtp-sanskrit-b.bhoja.rajamartanda', '''
      <div n="1"><div type="sūtra" xml:id="b.sū.1.1."><p>atha</p></div>
      <div type="commentary"><p>vṛttiḥ</p></div>
      <div type="sūtra" xml:id="b.sū.1.4"><p>eka</p></div>
      <div type="sutra" xml:id="b.sū.1.4."><p>dvi</p></div></div>''');
    expect(pack.passageCount, 4);
    expect(pack.passageText(pack.find('ys.1.1').single), contains('atha'));
    expect(pack.find('ys.1.4'), isEmpty);
    expect(
      pack.annotations.singleWhere((a) => a.type == 'source-reference').data['id'],
      'b.sū.1.1.',
    );
    final base = _read('mtp-sanskrit-b.patanjali.yogasutra-with-bhasya', '''
      <quote type="base-text" xml:id="p.sū.1.1"><p>atha</p></quote>
      <quote><p>bhāṣya</p></quote>''');
    expect(base.find('ys.1.1'), [0]);
    expect(base.passageCount, 2);
    expect(_read('mtp-sanskrit-a.test', '<p>शान्तिः</p>').passageText(0), contains('शान्तिः'));
  });

  test('Bhoja inline quotations split only with the matching final label', () {
    const id = 'mtp-sanskrit-b.bhoja.rajamartanda';
    const body =
        '<p>intro <seg type="sutra" xml:id="rājamārtaṇḍa.sū.1.18">base</seg> ||samādhi 18||</p>';
    final split = _read(id, body);
    expect(split.passageText(split.findExact('ys.1.18')!), contains('base'));
    expect(split.passageText(0), contains('intro'));
    expect(split.passageText(0), isNot(contains('base')));
    expect(_read(id, body.replaceFirst('18||', '19||')).find('ys.1.18'), isEmpty);
  });

  test('Ambuda stanzas keep their explicit numbers across line breaks and gaps', () {
    const id = 'mtp-sanskrit-a.shankara.shivanandalahari';
    const stanza = '<lg n="3"><l>शिव</l><l>शान्तिः</l></lg>';
    final pack = _read(id, '<lg n="1"><l>ॐ</l></lg>$stanza');
    expect(pack.find('2'), isEmpty);
    final words = pack.passageText(pack.find('3').single);
    expect(words, contains('शिव'));
    expect(words, contains('शान्तिः'));
    expect(() => _read(id, '$stanza$stanza'), throwsFormatException);
  });

  test('Buddhacarita keeps Cowell numbers distinct and never substitutes a note', () {
    const id = 'mtp-sanskrit-b.asvaghosa.buddhacarita';
    const group = '<lg><l>base <note>gloss</note> ||1.8|</l></lg>';
    final pack = _read(id, '<div n="1"><lg><l>X(C variant |1.8| C)</l></lg>$group</div>');
    expect(pack.passageText(pack.findExact('cowell.1.8')!), contains('variant'));
    expect(pack.passageText(pack.findExact('1.8')!), isNot(contains('gloss')));
    expect(() => _read(id, '<div n="1">$group$group</div>'), throwsFormatException);
    expect(() => _read(id, '<div n="2">$group</div>'), throwsFormatException);
    expect(
      () => _read(id, '<div n="1"><lg><l>missing<note>||1.8|</note></l></lg></div>'),
      throwsFormatException,
    );
  });

  test('Cowell rejects conflicting, malformed and repeated verse references', () {
    const id = 'mtp-sanskrit-b.asvaghosa.buddhacarita-cowell';
    const a = '<p n="1.25" corresp="urn:crispfolio:sarit:1.9">First</p>';
    for (final other in [
      '<p n="1.25">Duplicate local</p>',
      '<p n="1.26" corresp="urn:crispfolio:sarit:1.9">Repeated target</p>',
      '<p n="1.27" corresp="urn:crispfolio:sarit:head1">Non-verse</p>',
    ]) {
      expect(() => _read(id, '$a$other'), throwsFormatException);
    }
  });

  test('catalogue resolves immutable paths and rejects altered downloads', () async {
    final groups = collections.where((c) => c.id.startsWith('mtp-'));
    expect(groups.any((c) => c.id.endsWith('-b')), !storeBuild);
    for (final c in groups) {
      final works = await worksOf(c);
      expect(works, isNotEmpty);
      for (final w in works) {
        final [path, rev, digest] = w.place.split('|');
        expect(rev, matches(r'^[a-f0-9]{40}$'));
        expect(digest, matches(r'^[a-f0-9]{64}$'));
        final entry = c.entry(w);
        expect(entry.info().licence.storeSafe, c.id.endsWith('-a'));
        if (w.id == 'tlg0016.tlg001.macaulay-eng1') {
          expect(entry.info().translator, 'George Campbell Macaulay');
        }
        await expectLater(
          entry.build((uri, {range}) async {
            expect(
              uri.toString(),
              'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$rev/$path',
            );
            return Uint8List.fromList(utf8.encode('different'));
          }),
          throwsFormatException,
        );
      }
    }
  });

  final dir = Platform.environment['FOLIO_MTP_STAGE'];
  if (dir != null) {
    test('build all downloaded packs from exact original bytes', () async {
      final yoga = <Set<String>>[];
      var count = 0;
      var buddhacarita = false;
      final expected = <String, int>{
        'mtp-sanskrit-a.shankara.subrahmanyabhujangam': 33,
        'mtp-sanskrit-a.shankara.annapurnashtakam': 12,
        'mtp-sanskrit-a.shankara.yamunashtakam-1': 8,
        'mtp-sanskrit-a.shankara.shivanandalahari': 100,
        'mtp-sanskrit-a.shankara.shivapadadikeshantavarnanastotram': 41,
        'mtp-sanskrit-a.shankara.aparokshanubhuti': 144,
        'mtp-sanskrit-a.shankara.ekashloki': 1,
        'mtp-sanskrit-a.shankara.pancikaranam': 8,
        'mtp-sanskrit-a.shankara.tattvopadesha': 87,
        'mtp-sanskrit-a.shankara.prashnottararatnamalika': 67,
      };
      for (final c in collections.where((c) => c.id.startsWith('mtp-'))) {
        for (final w in await worksOf(c)) {
          final [path, rev, digest] = w.place.split('|');
          final raw = await File('$dir/$path').readAsBytes();
          expect(sha256.convert(raw).toString(), digest);
          final result = await c.entry(w).build((uri, {range}) async => raw);
          final pack = Pack.open(result.pack.build());
          expect(pack.tokenCount, greaterThan(0));
          expect(pack.info.revision, rev);
          if (w.id == 'mtp-sanskrit-b.asvaghosa.buddhacarita') {
            buddhacarita = true;
            expect(pack.info.licence.id, 'CC-BY-SA-4.0');
            expect(pack.annotations.where((a) => a.type == 'note'), hasLength(13));
            final numbered = RegExp(r'^\d+\.\d+$');
            final refs = [for (var i = 0; i < pack.passageCount; i++) pack.refs[i]];
            expect(refs.where(numbered.hasMatch), hasLength(1011));
            expect(refs.where((ref) => ref.startsWith('cowell.')), hasLength(8));
            for (final ref in ['1.8', '1.24', '1.40', '13.72', '14.31', 'cowell.1.26', 'endnote']) {
              expect(pack.findExact(ref), isNotNull, reason: ref);
            }
            for (final ref in ['1.1', '1.25', '1.26', '1.39', '13.73', '14.32']) {
              expect(pack.findExact(ref), isNull, reason: ref);
            }
          }
          if (c.id == 'mtp-classics-a') {
            expect(pack.annotations.where((a) => a.type == 'note'), hasLength(1454));
            expect(pack.passageText(pack.findExact('7.34')!), endsWith('and broke it up.'));
            expect(pack.passageText(pack.findExact('7.35')!), startsWith('Then when Xerxes heard'));
            expect(pack.passageText(pack.findExact('7.35')!), endsWith('of the Hellespont.'));
            expect(pack.find('9.122'), hasLength(1));
          }
          if (expected.remove(w.id) case final n?) {
            final prefix = w.id.endsWith('.pancikaranam') ? 'p' : '';
            for (var i = 1; i <= n; i++) {
              expect(pack.findExact('$prefix$i'), isNotNull, reason: '${w.id} $i');
            }
          }
          final refs = result.pack.places.keys.where((r) => r.startsWith('ys.')).toSet();
          if (refs.isNotEmpty) yoga.add(refs);
          count++;
        }
      }
      expect(expected, isEmpty);
      expect(buddhacarita, !storeBuild);
      if (!storeBuild) {
        expect(yoga.map((refs) => refs.length), unorderedEquals([195, 194]));
      }
      expect(count, greaterThan(0));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
