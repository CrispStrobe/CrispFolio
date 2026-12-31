import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _pack(
  String id, {
  required String title,
  String? author,
  String language = 'grc',
  String references = 'plain',
  String licence = 'CC0-1.0',
  String source = 'Perseus',
  String? revision,
}) => PackInfo(
  id: id,
  title: title,
  author: author,
  language: language,
  references: references,
  licence: Licence.parse(licence),
  attribution: 'Fixture',
  source: source,
  revision: revision,
);

void main() {
  group('CAT-07: SearchScope & SearchScopeFacets resolution', () {
    final installed = [
      _pack('plato-rep', title: 'Republic', author: 'Plato', language: 'grc', revision: 'rev-1'),
      _pack(
        'aristotle-da',
        title: 'De anima',
        author: 'Aristotle',
        language: 'grc',
        revision: 'rev-2',
      ),
      _pack(
        'farabi-ar',
        title: 'Kitab al-Siyasa',
        author: 'Al-Farabi',
        language: 'ar',
        licence: 'CC-BY-SA-4.0',
        source: 'Arabic Wikisource',
        revision: 'rev-ar-2',
      ),
      _pack(
        'lsj-dict',
        title: 'Liddell-Scott-Jones',
        author: 'Liddell',
        language: 'grc',
        references: 'dictionary',
      ),
    ];

    test('resolves explicit edition IDs, missing/offered packs, and revision changes', () {
      final scope = SearchScope(
        id: 'greek-and-farabi',
        name: 'Greek & Farabi',
        editionIds: ['plato-rep', 'farabi-ar', 'plotinus-enn', 'lost-ms'],
        pinnedRevisions: {
          'plato-rep': 'rev-1',
          'farabi-ar': 'rev-ar-1', // changed!
        },
      );

      final resolved = scope.resolve(installed, offeredIds: const ['plotinus-enn', 'plato-rep']);
      expect(resolved.matchedIds, ['plato-rep', 'farabi-ar']);
      expect(resolved.missingIds, ['plotinus-enn', 'lost-ms']);
      expect(resolved.availableToInstallIds, ['plotinus-enn']);
      expect(resolved.changedRevisions, hasLength(1));
      expect(resolved.changedRevisions.single.editionId, 'farabi-ar');
      expect(resolved.changedRevisions.single.savedRevision, 'rev-ar-1');
      expect(resolved.changedRevisions.single.currentRevision, 'rev-ar-2');
      expect(resolved.hasWarnings, isTrue);

      final json = resolved.toJson();
      expect(json['matchedCount'], 2);
      expect(json['missingIds'], ['plotinus-enn', 'lost-ms']);
      expect(json['availableToInstallIds'], ['plotinus-enn']);
      expect((json['changedRevisions']! as List), hasLength(1));
    });

    test('resolves facet expressions with exclusions and skips non-readable dictionaries', () {
      final scope = SearchScope(
        id: 'grc-lemmas',
        name: 'Greek with lemmas',
        excludedIds: ['aristotle-da'],
        facets: SearchScopeFacets(languages: ['GRC'], requireLemmas: true),
      );
      final resolved = scope.resolve(
        installed,
        lemmasById: {'plato-rep': true, 'aristotle-da': true, 'farabi-ar': false},
      );
      // lsj-dict is references:'dictionary' -> excluded; aristotle-da explicitly excluded.
      expect(resolved.matchedIds, ['plato-rep']);
      expect(resolved.hasWarnings, isFalse);
      expect(scope.facets!.summary, contains('lang:grc'));
      expect(scope.facets!.summary, contains('lemmas:yes'));
    });

    test('parses inline facet expressions for CLI/MCP one-off scopes', () {
      final scope = SearchScopeStore.parseInlineExpression(
        'lang:grc,ar;author:Farabi;licence:CC-BY-SA-4.0',
        name: 'Farabi Arabic',
      );
      final resolved = scope.resolve(installed);
      expect(resolved.matchedIds, ['farabi-ar']);
    });
  });

  group('CAT-07: SearchScopeStore persistence & privacy controls', () {
    final installed = [
      _pack('plato-rep', title: 'Republic', author: 'Plato', language: 'grc', revision: 'r1'),
      _pack('aquinas-st', title: 'Summa Theologiae', author: 'Thomas Aquinas', language: 'la'),
    ];

    test(
      'records, stars, dismisses, clears recents while keeping starred queries, and pauses logging',
      () {
        final store = SearchScopeStore(maxRecent: 3);
        final scope = store.upsertScope(
          SearchScope(
            id: '',
            name: 'Greek Plato',
            editionIds: ['plato-rep'],
            pinnedRevisions: SearchScope.snapshotRevisions(['plato-rep'], installed),
          ),
        );
        expect(scope.id, 'greek-plato');
        expect(scope.pinnedRevisions, {'plato-rep': 'r1'});

        final q1 = store.recordQuery(
          query: 'lemma:λόγος',
          scopeId: scope.id,
          layers: ['lemma'],
          normalization: {'otherSpellings': false},
          lastMatchCount: 14,
        );
        expect(q1, isNotNull);
        expect(q1!.scopeName, 'Greek Plato');
        expect(store.recentQueries, hasLength(1));

        // Star q1 and update its saved result position.
        final starred = store.toggleStar(q1.id, label: 'Logos in Republic');
        expect(starred?.starred, isTrue);
        expect(store.savedQueries, hasLength(1));
        store.updateResultPosition(
          q1.id,
          const SearchResultPosition(packId: 'plato-rep', ref: '509b', offset: 3),
        );
        expect(store.savedQueries.single.resultPosition?.ref, '509b');

        // Record second query, dismiss it independently.
        final q2 = store.recordQuery(query: 'veritas', lastMatchCount: 4)!;
        expect(store.recentQueries, hasLength(2));
        expect(store.dismissRecent(q2.id), isTrue);
        expect(store.recentQueries.map((e) => e.query), ['lemma:λόγος']);

        // Clear recent history -> starred saved query MUST survive.
        store.clearRecent();
        expect(store.recentQueries, isEmpty);
        expect(store.savedQueries, hasLength(1));
        expect(store.savedQueries.single.label, 'Logos in Republic');

        // Disable history logging -> recordQuery is a no-op, direct starring still works.
        store.setHistoryEnabled(false);
        expect(store.recordQuery(query: 'private-query'), isNull);
        expect(store.recentQueries, isEmpty);

        // JSON roundtrip preserves scopes, historyEnabled, and starred queries.
        final restored = SearchScopeStore();
        restored.restore(store.toJson());
        expect(restored.historyEnabled, isFalse);
        expect(restored.scopes.single.id, 'greek-plato');
        expect(restored.savedQueries.single.resultPosition?.packId, 'plato-rep');
        expect(restored.savedQueries.single.resultPosition?.offset, 3);

        // Deleting a scope gracefully flags scopeDeleted when resolving an old query.
        expect(restored.deleteScope('greek-plato'), isTrue);
        final target = restored.resolveQueryTarget(restored.savedQueries.single, installed);
        expect(target.scopeDeleted, isTrue);
        expect(target.deletedScopeName, 'Greek Plato');
        expect(target.packs, hasLength(2));
      },
    );
  });
}
