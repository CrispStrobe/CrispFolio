import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Pack _pack(String id, String title, String lang, Map<String, String> passages, {String? edition}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: lang,
      edition: edition,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test://$id',
      references: 'plain',
    ),
  );
  for (final e in passages.entries) {
    b.passage(e.key);
    for (final w in e.value.split(RegExp(r'\s+'))) {
      if (w.isNotEmpty) b.token(w);
    }
  }
  return Pack.open(b.build());
}

void main() {
  group('folio edition-concordance CLI & MCP command', () {
    test('imports TSV & JSON, resolves, crosswalks, searches, exports, and removes', () async {
      final lib = MemoryLibrary(const []);
      final cmd = commands.firstWhere((c) => c.name == 'edition-concordance');
      expect(cmd.tool, equals('edition_concordance'));

      // Built-in Eckhart view works out of the box without importing.
      final eckhartCw = await cmd(lib, {
        'action': 'crosswalk',
        'concordance': 'eckhart',
        'from': 'dw',
        'to': 'pfeiffer',
        'ref': 'DW 52',
      });
      expect(eckhartCw['found'], isTrue);
      expect(eckhartCw['target_ref'], equals('87'));
      expect(cmd.show(eckhartCw), contains('pfeiffer 87'));

      // Import an arbitrary author concordance from flat TSV (Plato Stephanus <-> Burnet).
      const platoTsv =
          'id\tkind\tcanonical_title\tincipit\tloci\tauthenticity\tref:stephanus\tref:burnet\n'
          'plato.rep.6.sun\tpassage\tSimile of the Sun\tτὸ ἀγαθὸν ἐπέκεινα τῆς οὐσίας\tResp. VI\tAuthentic\t509b\tVI.509b\n'
          'plato.rep.7.cave\tpassage\tAllegory of the Cave\tἰδὲ γὰρ ἀνθρώπους\tResp. VII\tAuthentic\t514a\t\n';
      final imported = await cmd(lib, {
        'action': 'import',
        'concordance': platoTsv,
        'id': 'plato-republic',
        'title': 'Plato Republic Concordance',
        'author': 'Plato',
      });
      expect(imported['id'], equals('plato-republic'));
      expect(imported['entry_count'], equals(2));

      // List returns stored concordance.
      final listed = await cmd(lib, {'action': 'list'});
      expect(listed['count'], equals(1));

      // Crosswalk attested & missing targets.
      final cwHit = await cmd(lib, {
        'concordance': 'plato-republic',
        'from': 'stephanus',
        'to': 'burnet',
        'ref': '509b',
      });
      expect(cwHit['target_present'], isTrue);
      expect(cwHit['target_ref'], equals('VI.509b'));

      final cwMiss = await cmd(lib, {
        'concordance': 'plato-republic',
        'from': 'stephanus',
        'to': 'burnet',
        'ref': '514a',
      });
      expect(cwMiss['found'], isTrue);
      expect(cwMiss['target_present'], isFalse);

      // Search & export Markdown.
      final searched = await cmd(lib, {
        'concordance': 'plato-republic',
        'query': 'Simile of the Sun',
      });
      expect(searched['match_count'], equals(1));

      final exported = await cmd(lib, {
        'action': 'export',
        'concordance': 'plato-republic',
        'format': 'markdown',
      });
      expect(exported['output'] as String, contains('plato.rep.6.sun'));

      // Remove cleans up store.
      final removed = await cmd(lib, {'action': 'remove', 'concordance': 'plato-republic'});
      expect(removed['removed'], isTrue);
      final after = await cmd(lib, {'action': 'list'});
      expect(after['count'], equals(0));
    });

    test('FolderEditionConcordanceStore persists and reloads atomic gzip files', () async {
      final tmp = await Directory.systemTemp.createTemp('folio_conc_test_');
      addTearDown(() => tmp.delete(recursive: true));

      final store = FolderEditionConcordanceStore(tmp);
      final doc = EditionConcordanceDocument(
        id: 'proclus-elements',
        title: 'Proclus Elements of Theology',
        author: 'Proclus',
        schemes: const [
          EditionScheme(key: 'dodds', label: 'Dodds (1963)', prefixes: ['Prop.', 'P.']),
          EditionScheme(key: 'cousin', label: 'Cousin (1864)'),
        ],
        entries: const [
          EditionConcordanceEntry(
            id: 'proclus.et.1',
            kind: 'proposition',
            canonicalTitle: 'Every manifold in some way participates unity',
            refs: {'dodds': '1', 'cousin': 'I'},
          ),
        ],
      );

      await store.writeConcordance(doc);
      final loaded = await store.readConcordance('proclus-elements');
      expect(loaded, isNotNull);
      expect(loaded!.crosswalk('dodds', 'cousin', 'Prop. 1').targetRef, equals('I'));
      expect((await store.listConcordances(authorId: 'Proclus')).length, equals(1));
      expect(await store.deleteConcordance('proclus-elements'), isTrue);
      expect(await store.readConcordance('proclus-elements'), isNull);
    });
  });

  group('folio intertext-network guardrail, chain, turtle, and tei integration', () {
    test('runs shared Layer-4 guardrails and exports RDF/Turtle and TEI <linkGrp>', () async {
      final earlier = _pack('proclus-450', 'Proclus Elements (450)', 'grc', {
        '1': 'omnis multitudo participat aliqualiter uno principio superiori',
      }, edition: '450 CE');
      final later = _pack('aquinas-1272', 'Aquinas De Causis (1272)', 'la', {
        '1': 'omnis multitudo participat aliqualiter uno principio superiori',
      }, edition: '1272 CE');
      final lib = MemoryLibrary([earlier, later]);
      final cmd = commands.firstWhere((c) => c.name == 'intertext-network');

      final audited = await cmd(lib, {
        'text': 'proclus-450,aquinas-1272',
        'mode': 'verbatim',
        'guardrails': 'yes',
        'chains': 'yes',
      });
      final findings = (audited['guardrail_findings'] as List).cast<Map<Object?, Object?>>();
      expect(findings, isNotEmpty);
      expect(findings.any((f) => f['kind'] == 'oralityVsWritten'), isTrue);
      expect(cmd.show(audited), contains('Guardrail findings'));

      final ttl = await cmd(lib, {
        'text': 'proclus-450,aquinas-1272',
        'mode': 'verbatim',
        'format': 'turtle',
      });
      expect(ttl['output'] as String, contains('@prefix cf:'));

      final tei = await cmd(lib, {
        'text': 'proclus-450,aquinas-1272',
        'mode': 'verbatim',
        'format': 'tei',
      });
      expect(tei['output'] as String, contains('<linkGrp'));
    });
  });
}
