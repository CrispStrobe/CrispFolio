import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  RightsRecord clearedMeta({
    required String sourceId,
    required String licenceUri,
    required String attribution,
    String evidenceUrl = 'https://example.org/licence',
    String retrievedAt = '2026-12-25',
    RightsReviewStatus reviewStatus = RightsReviewStatus.verified,
  }) => RightsRecord.fromLicenceUri(
    layer: RightsLayer.metadata,
    licenceUri: licenceUri,
    evidenceUrl: evidenceUrl,
    retrievedAt: retrievedAt,
    sourceId: sourceId,
    rightsHolder: attribution,
    attribution: attribution,
    reviewStatus: reviewStatus,
  );

  group('MED-04 Work and authority registry', () {
    test(
      'imports CC0 GND/Wikidata, Etalab 2.0 Biblissima, and CC BY 4.0 DS snapshots and crosswalks IDs',
      () {
        final reg = AuthorityRegistry();

        // 1. GND CC0 snapshot
        final gndSnap = parseAuthoritySnapshotJson(
          jsonEncode({
            'persons': [
              {
                'id': '100935753',
                'personId': 'person:aldobrandinus-de-tuscanella',
                'label': 'Aldobrandinus de Tuscanella',
                'aliases': ['Aldrovandinus de Tuscanella'],
                'floruit': 'fl. 1280–1293',
                'wikidata': 'Q18922668',
              },
            ],
            'works': [
              {
                'id': '4000001-1',
                'workId': 'work:aldobrandinus-scala-fidei',
                'title': 'Scala fidei',
                'titleVariants': ['De symbolo fidei'],
                'language': 'la',
                'authorPersonId': 'person:aldobrandinus-de-tuscanella',
                'attributionConfidence': 'certain',
                'genres': ['tractatus', 'sermon_collection'],
                'editorialStatus': 'noModernEditionFound',
                'biblissima': 'Q38915',
              },
            ],
          }),
          scheme: AuthorityScheme.gnd,
        );
        reg.importSnapshot(
          header: AuthoritySnapshotHeader(
            snapshotId: 'gnd-2026-12',
            scheme: AuthorityScheme.gnd,
            rights: clearedMeta(
              sourceId: 'gnd:2026-12',
              licenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
              attribution: 'Deutsche Nationalbibliothek (GND)',
              evidenceUrl:
                  'https://www.dnb.de/EN/Professionell/Metadatendienste/Datenbezug/LinkedData/linkeddata_node.html',
            ),
          ),
          persons: gndSnap.persons,
          works: gndSnap.works,
        );

        // 2. Biblissima Etalab 2.0 snapshot enriches same person via shared Wikidata ID.
        final biblissimaSnap = parseAuthoritySnapshotJson(
          jsonEncode({
            'persons': [
              {
                'id': 'Q12345',
                'label': 'Aldobrandinus Lombardus',
                'aliases': ['Hildebrand de Toscanella'],
                'wikidata': 'Q18922668',
              },
            ],
            'works': [
              {
                'id': 'Q38915',
                'title': 'Expositio symboli',
                'language': 'la',
                'incipit': 'Credo in unum Deum patrem omnipotentem',
              },
            ],
          }),
          scheme: AuthorityScheme.biblissima,
        );
        reg.importSnapshot(
          header: AuthoritySnapshotHeader(
            snapshotId: 'biblissima-2026-12',
            scheme: AuthorityScheme.biblissima,
            rights: clearedMeta(
              sourceId: 'biblissima:2026-12',
              licenceUri: 'https://www.etalab.gouv.fr/licence-ouverte-open-licence',
              attribution: 'Biblissima+',
              evidenceUrl: 'https://dmp.biblissima.fr/4_dmp-p1-infrastructure/4_juridique/',
            ),
          ),
          persons: biblissimaSnap.persons,
          works: biblissimaSnap.works,
        );

        // 3. Digital Scriptorium CC BY 4.0 snapshot adds a separate extract work.
        final dsSnap = parseAuthoritySnapshotJson(
          jsonEncode({
            'works': [
              {
                'id': 'DS-WORK-99',
                'workId': 'work:aldobrandinus-scala-fidei-extract',
                'title': 'Scala fidei (extracts)',
                'language': 'la',
                'authorPersonId': 'person:aldobrandinus-de-tuscanella',
                'attributionConfidence': 'probable',
                'isExtract': true,
                'parentWorkId': 'work:aldobrandinus-scala-fidei',
              },
            ],
          }),
          scheme: AuthorityScheme.digitalScriptorium,
        );
        reg.importSnapshot(
          header: AuthoritySnapshotHeader(
            snapshotId: 'ds-2026-08',
            scheme: AuthorityScheme.digitalScriptorium,
            rights: clearedMeta(
              sourceId: 'ds:2026-08',
              licenceUri: 'https://creativecommons.org/licenses/by/4.0/',
              attribution: 'Digital Scriptorium',
              evidenceUrl: 'https://github.com/DigitalScriptorium/ds-data',
            ),
          ),
          works: dsSnap.works,
        );

        // Verify clean crosswalk merge on person & work without losing aliases or provenance.
        expect(reg.persons, hasLength(1));
        final p = reg.findPersonByExternalId(AuthorityScheme.biblissima, 'Q12345')!;
        expect(p.personId, 'person:aldobrandinus-de-tuscanella');
        expect(p.externalIds[AuthorityScheme.gnd], '100935753');
        expect(p.externalIds[AuthorityScheme.wikidata], 'Q18922668');
        expect(
          p.aliases,
          containsAll([
            'Aldrovandinus de Tuscanella',
            'Aldobrandinus Lombardus',
            'Hildebrand de Toscanella',
          ]),
        );
        expect(reg.findPersons('Hildebrand'), hasLength(1));

        expect(reg.works, hasLength(2));
        final w = reg.work('work:aldobrandinus-scala-fidei')!;
        expect(w.titleVariants, containsAll(['De symbolo fidei', 'Expositio symboli']));
        expect(w.incipit, startsWith('Credo in unum Deum'));
        expect(w.editorialStatus, EditorialStatus.noModernEditionFound);

        final attr = reg.exportAttributions();
        expect(attr, contains('Deutsche Nationalbibliothek (GND)'));
        expect(attr, contains('Biblissima+'));
        expect(attr, contains('Digital Scriptorium'));

        // JSON round-trip preserves snapshots, persons, and works.
        final reloaded = AuthorityRegistry.fromJson(
          jsonDecode(jsonEncode(reg.toJson())) as Map<String, Object?>,
        );
        expect(reloaded.persons, hasLength(1));
        expect(reloaded.works, hasLength(2));
        expect(reloaded.snapshots, hasLength(3));
      },
    );

    test('keeps homonyms separate and rejects ambiguous auto-merges', () {
      final reg = AuthorityRegistry();

      // Two homonymous Iordanus authors with different GND IDs must NOT auto-merge.
      reg.registerPerson(
        PersonAuthority(
          personId: 'person:iordanus-quedlinburg',
          preferredName: 'Iordanus',
          aliases: ['Iordanus de Quedlinburg'],
          externalIds: {AuthorityScheme.gnd: '118712993'},
          competingIdentityIds: ['person:iordanus-saxonia'],
        ),
      );
      reg.registerPerson(
        PersonAuthority(
          personId: 'person:iordanus-saxonia',
          preferredName: 'Iordanus',
          aliases: ['Iordanus de Saxonia'],
          externalIds: {AuthorityScheme.gnd: '119174642'},
          competingIdentityIds: ['person:iordanus-quedlinburg'],
        ),
      );
      expect(reg.persons, hasLength(2));
      expect(reg.findPersons('Iordanus'), hasLength(2));

      // Reject merging a record whose external IDs bridge two distinct persons.
      expect(
        () => reg.registerPerson(
          PersonAuthority(
            personId: 'person:confused',
            preferredName: 'Iordanus',
            externalIds: {AuthorityScheme.gnd: '118712993', AuthorityScheme.wikidata: 'Q999'},
          ),
        ),
        returnsNormally,
      );
      expect(
        () => reg.registerPerson(
          PersonAuthority(
            personId: 'person:bridge',
            preferredName: 'Iordanus',
            externalIds: {
              AuthorityScheme.gnd: '119174642', // matches saxonia
              AuthorityScheme.wikidata: 'Q999', // matches quedlinburg
            },
          ),
        ),
        throwsFormatException,
      );

      // Reject conflicting GND ID for the same personId.
      expect(
        () => reg.registerPerson(
          PersonAuthority(
            personId: 'person:iordanus-quedlinburg',
            preferredName: 'Iordanus',
            externalIds: {AuthorityScheme.gnd: '999999999'},
          ),
        ),
        throwsFormatException,
      );

      // Generic title matches ("Quaestiones super libros Sententiarum") never auto-merge.
      reg.registerWork(
        WorkAuthority(
          workId: 'work:sent-anon-1',
          preferredTitle: 'Quaestiones super libros Sententiarum',
          language: 'la',
          recension: 'Paris redaction',
          externalIds: {AuthorityScheme.drcs: 'DRCS-1'},
        ),
      );
      reg.registerWork(
        WorkAuthority(
          workId: 'work:sent-anon-2',
          preferredTitle: 'Quaestiones super libros Sententiarum',
          language: 'la',
          recension: 'Erfurt redaction',
          externalIds: {AuthorityScheme.drcs: 'DRCS-2'},
        ),
      );
      expect(reg.works, hasLength(2));

      // Reject merging conflicting recensions or abstract work vs extract on the same work ID.
      expect(
        () => reg.registerWork(
          WorkAuthority(
            workId: 'work:sent-anon-1',
            preferredTitle: 'Quaestiones super libros Sententiarum',
            language: 'la',
            recension: 'Oxford redaction',
          ),
        ),
        throwsFormatException,
      );
      expect(
        () => reg.registerWork(
          WorkAuthority(
            workId: 'work:sent-anon-1',
            preferredTitle: 'Quaestiones super libros Sententiarum',
            language: 'la',
            isExtract: true,
          ),
        ),
        throwsFormatException,
      );
    });

    test('fails closed on NC, SA, or unverified authority snapshots', () {
      final reg = AuthorityRegistry();
      for (final uri in [
        'https://creativecommons.org/licenses/by-nc/4.0/',
        'https://creativecommons.org/licenses/by-sa/4.0/',
        'https://creativecommons.org/licenses/by-nc-sa/4.0/',
        '',
      ]) {
        expect(
          () => reg.importSnapshot(
            header: AuthoritySnapshotHeader(
              snapshotId: 'blocked',
              scheme: AuthorityScheme.scta,
              rights: clearedMeta(sourceId: 'scta:blocked', licenceUri: uri, attribution: 'SCTA'),
            ),
            persons: [PersonAuthority(personId: 'p1', preferredName: 'Test')],
          ),
          throwsFormatException,
          reason: uri,
        );
      }
      expect(reg.persons, isEmpty);
      expect(reg.snapshots, isEmpty);
    });
  });
}
