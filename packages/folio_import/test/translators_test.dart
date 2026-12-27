@TestOn('vm')
library;

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

String? by(String id, String language, {String? title, String? edition, String? credit}) =>
    translatorOf(id: id, language: language, title: title, edition: edition, credit: credit);

void main() {
  test('the catalogues name translators in many ways', () {
    expect(
      by(
        'tlg0007.tlg074.perseus-eng4',
        'en',
        edition:
            'Plutarch\'s Morals, Vol. II. Goodwin, William W., editor; Baxter, William, translator. Boston: Little, Brown…',
      ),
      'William Baxter',
    );
    for (final (id, edition) in [
      (
        'tlg0059.tlg013.perseus-eng2',
        'Plato in Twelve Volumes, Vol. 12. Lamb. W.R.M., translator. Cambridge, MA',
      ),
      (
        'tlg0540.tlg001.perseus-eng2',
        'Lamb, W.R.M., translator. Cambridge, MA: Harvard University Press',
      ),
    ]) {
      expect(by(id, 'en', edition: edition), 'Walter Rangeley Maitland Lamb');
    }
    expect(
      by(
        'philosophy-translations.pg3794',
        'en',
        edition: 'On Benefits; tr. Aubrey Stewart (1844–1918)',
      ),
      'Aubrey Stewart',
    );
    expect(
      by(
        'tlg0061.tlg003.perseus-eng1',
        'en',
        edition: 'The Works of Lucian of Samosata, Vol. 4. Fowler, H. W…',
      ),
      'Henry Watson Fowler, Francis George Fowler',
    );
    expect(
      by('ben-yehuda-pointed.pby-1', 'he', edition: 'Hebrew by Simon Bacher · Wien'),
      'Simon Bacher',
    );
  });

  test('a doubtful translator is not a certain one, and nobody is not nothing', () {
    expect(
      by(
        'alcorpus-x.la',
        'la',
        credit: 'translated by: anonymous, probably Michael Scot; edited by: X',
      ),
      'Michael Scot$attributedTranslator',
    );
    expect(by('alcorpus-x.la', 'la', credit: 'edited by: X'), unknownTranslator);
    expect(by('alcorpus-x.ar', 'ar', credit: 'edited by: X'), isNull);
  });

  test('an original has no translator', () {
    expect(by('dfhg.acusilaus', 'grc', edition: 'Karl Müller, Fragmenta 1'), isNull);
    expect(by('dfhg.acusilaus.la', 'la', edition: 'Karl Müller, Fragmenta 1'), 'Karl Müller');
    expect(
      by(
        'tlg0007.tlg074.perseus-grc2',
        'grc',
        edition: 'Plutarch. Moralia. Babbitt, Frank Cole, editor. London',
      ),
      isNull,
    );
  });

  test('the Latin of Migne stands under the works that it translates', () async {
    final texts = await corpusTexts(collections);
    final corpus = corpusOf(texts);
    WorkGroup<CorpusText> work(String author, String title) => corpus.authors
        .singleWhere((a) => a.author == author)
        .works
        .singleWhere((w) => w.title == title);

    final letters = work('Theophylactus', 'Epistolae');
    final latin = letters.languages.singleWhere((l) => l.language == 'la');
    expect(latin.original, isFalse);
    expect(latin.translators.first.translator, 'Bonifacio Finetti and others');
    expect(letters.placeIn('migne-graeca.126'), 'PG 126, 307');
    // Migne has it in the third part of a volume.
    final heresies = work('Hippolytus', 'Refutatio Omnium Haeresium');
    expect(heresies.placeIn('migne-graeca.16.3.grc'), 'PG 16, 3009');
    expect([
      for (final l in heresies.languages) (l.language, l.original),
    ], containsAll([('grc', true), ('la', false)]));
    // It is a translation, too, where the volume does not say by whom.
    final eucharist = work('Bessarion', 'De sacramento Eucharistiae').languages;
    expect([for (final l in eucharist) (l.language, l.original)], [('grc', true), ('la', false)]);
    expect(eucharist.last.translators.single.translator, isNull);
  });

  test('what is told of the volumes of the Patrologia Graeca fits the catalogue', () async {
    final texts = await corpusTexts(collections);
    final listed = [
      for (final t in texts)
        if (t.collection?.id == 'patrologia-graeca-works') (id: t.id, edition: t.work?.edition),
    ];
    final within = worksInGraeca(listed), ids = {for (final t in texts) t.id};
    final own = within.entries.where((e) => !RegExp(r'\.(?:la|grc)$').hasMatch(e.key));
    expect(own, hasLength(61));
    expect([
      for (final e in own)
        if (!ids.contains(e.key)) e.key,
    ], isEmpty);
    for (final MapEntry(key: volume, value: works) in within.entries) {
      final columns = [for (final w in works) int.parse(w.place!.split(', ').last)];
      expect(columns, [...columns]..sort(), reason: volume);
    }
    // The single works have their Latin in the volumes that they are taken from.
    final macrina = within['migne-graeca.46.la']!.singleWhere(
      (w) => w.work == 'pg46.vita-macrinae',
    );
    expect((macrina.place, macrina.translator), ('PG 46, 959', 'Pietro Francesco Zini'));
    final isaiah = within['migne-graeca.87.2.la']!.singleWhere((w) => w.work == 'pg87-2.in-isaiam');
    expect((isaiah.place, isaiah.translator), ('PG 87, 1817', 'Jean Courtier'));
    final named = {
      for (final works in within.values)
        for (final w in works)
          if (w.work != null) ?w.translator,
    };
    expect(named, containsAll(['Laurentius Sifanus', 'Rufinus of Aquileia', 'Cornelius Byeus']));
    expect(unusedTranslators([for (final t in listed) t.id]), isEmpty);
  });
}
