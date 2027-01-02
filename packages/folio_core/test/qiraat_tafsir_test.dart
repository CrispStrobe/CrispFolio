import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('canonical qiraat taxonomy, apparatus parsing, agreement matrix and TEI export', () {
    expect(canonicalQiraatReaders.where((r) => r.rank == QiraatRank.seven), hasLength(7));
    expect(canonicalQiraatReaders.where((r) => r.rank == QiraatRank.ten), hasLength(3));
    expect(canonicalQiraatReaders.where((r) => r.rank == QiraatRank.fourteen), hasLength(4));

    const tsv = '''
ref\tbase\tvariant\twitnesses\tcategory\tnote
1:4\tمَالِكِ\tمَلِكِ\tnafi,ibn-kathir,abu-amr,ibn-amir,hamza\tfarsh\tShort vs long alif
2:85\tتَعْمَلُونَ\tيَعْمَلُونَ\tibn-kathir,abu-amr\tfarsh\t2nd vs 3rd person dotting
''';
    final app = QiraatApparatus.parseTsv(tsv, source: 'test-qiraat');
    expect(app.variants, hasLength(2));
    expect(app.forVerse('1:4').single.hasRasmDifference, isTrue);
    expect(app.forVerse('1:4').single.readings.single.diffKind, ReadingDiffKind.rasm);
    expect(app.forVerse('2:85').single.hasRasmDifference, isFalse);
    expect(app.forVerse('2:85').single.readings.single.diffKind, ReadingDiffKind.dotting);

    final matrix = app.agreementMatrix();
    expect(matrix['ibn-kathir']!['abu-amr']!.agreed, 2);
    expect(matrix['ibn-kathir']!['abu-amr']!.rate, 1.0);
    expect(matrix['hafs']!['ibn-kathir']!.agreed, 0);

    final tei = app.toTeiApparatus();
    expect(tei, contains('<listApp type="qiraat">'));
    expect(tei, contains('<lem wit="#hafs">مَالِكِ</lem>'));
    expect(tei, contains('type="rasm"'));
    expect(app.toMarkdown(), contains('| 1.4 |'));

    expect(
      QiraatApparatus.mentionedWitnesses('قرأ نافع وابن كثير وورش عن نافع'),
      containsAll(['nafi', 'ibn-kathir', 'warsh']),
    );
  });

  test('tafsir facets, authority/isnad extraction, and comparative loci registry', () {
    final facet = parseTafsirFacet(
      PackInfo(
        id: 'tafsir.al-zamakhshari.kashshaf.openiti-tafsir.ar',
        title: 'al-Kaššāf',
        author: 'al-Zamaḫšarī',
        edition: '12th c. · Muʿtazilī rhetoric · OpenITI · Tier B',
        language: 'ar',
        licence: Licence.parse('CC-BY-NC-SA-4.0'),
        attribution: 'OpenITI',
        source: 'https://openiti.org',
      ),
    );
    expect(facet.century, 12);
    expect(facet.tradition, 'Muʿtazilī rhetoric');
    expect(facet.sourceCorpus, 'openiti');
    expect(facet.tier, CorpusTier.b);

    const passage =
        'حدثنا محمد عن مجاهد عن ابن عباس في قوله تعالى ﴿مَالِكِ يَوْمِ الدِّينِ﴾ ¬حاشية¥ قال الشاعر بيتا';
    final analysis = analyzeTafsirPassage(passage);
    expect(analysis.quranQuotes, ['مَالِكِ يَوْمِ الدِّينِ']);
    expect(analysis.authorities, containsAll(['Ibn ʿAbbās', 'Muǧāhid b. Ǧabr']));
    expect(analysis.reportVerbs, ['حدثنا']);
    expect(analysis.hasPoetryWitness, isTrue);
    expect(analysis.editorialNotes, ['حاشية']);

    // Expanded comparative loci registry
    expect(comparativeLoci.length, greaterThanOrEqualTo(25));
    expect(
      comparativeLociFor('5:32', tradition: 'rabbinic').single.targetRef,
      contains('Sanhedrin'),
    );
    expect(comparativeLociFor('18:10', tradition: 'syriac-late-antique'), isNotEmpty);
    expect(bibleParallels('19.18'), 'LUK.1.26-38');
    expect(bibleParallels('21.105'), 'PSA.37.29');
  });
}
