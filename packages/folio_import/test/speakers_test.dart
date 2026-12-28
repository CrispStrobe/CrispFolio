import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Pack _read(String body, String language, {bool cited = true}) => Pack.open(
  importTei(
    '<TEI><text><body><div type="edition">$body</div></body></text></TEI>',
    PackInfo(
      id: 'test',
      title: 'Test',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'Test',
    ),
    cited: cited,
  ).pack.build(),
);

Map<String, String> _speakers(Pack pack) => {
  for (var p = 0; p < pack.passageCount; p++) pack.refs[p]: speakersOf(pack, p).join(' + '),
};

List<String> _found(Pack pack, String query) => [
  for (final hit in Query.parse(query).run(pack))
    '${pack.refs[hit.passage]}: ${hit.spans.map((s) => pack.text(s.start, s.end).replaceAll(RegExp('[.,;]'), '')).join(' ')}',
];

void main() {
  test('each verse of a play knows who says it', () {
    final pack = _read(
      '<l n="1">Ante omnia.</l>'
          '<sp><speaker>PSEVDOLVS</speaker><l n="2">Si ex te tacente</l>'
          '<stage>He turns away.</stage><l n="3">fieri possem certior</l></sp>'
          '<sp><speaker>Calidorvs.</speaker><l n="4">Pseudole, tace.</l></sp>'
          '<sp who="#pseudolus"><speaker>Psevdolvs</speaker><l n="5">Non taceo.</l></sp>'
          '<l n="6">Plaudite.</l>',
      'la',
    );
    expect(_speakers(pack), {
      '1': '',
      'speaker1': '',
      '2': 'Pseudolus',
      'stage1': '',
      '3': 'Pseudolus',
      'speaker2': '',
      '4': 'Calidorus',
      'speaker3': '',
      '5': 'Pseudolus',
      '6': '',
    });
    expect(speakersIn(pack), {'Pseudolus': 3, 'Calidorus': 1});
    expect(_found(pack, 'speaker:Pseudolus tac*'), ['2: tacente', '5: taceo']);
    // One mark for each turn.
    expect(_found(pack, 'speaker:Calidorus'), ['4: Pseudole']);
  });

  test('in a dialogue, only the words of the speaker are found', () {
    final pack = _read(
      '<div type="textpart" subtype="section" n="17">'
          '<p><said who="#Σωκράτης"><label>Σω.</label> τί ἐστιν ἀρετή;</said></p>'
          '<p><said who="#Μένων"><label>Μεν.</label> ἀρετὴ δύναμίς ἐστιν.</said></p></div>'
          '<div type="textpart" subtype="section" n="18">'
          '<p><said who="#Μένων"><label>Μεν.</label> ναί.</said></p></div>',
      'grc',
    );
    expect(_speakers(pack), {'17': 'Σωκράτης + Μένων', '18': 'Μένων'});
    expect(_found(pack, 'speaker:Σωκράτης αρετη'), ['17: ἀρετή']);
    expect(_found(pack, 'speaker:Σωκράτης δυναμις'), isEmpty);
    expect(_found(pack, '-speaker:Σωκράτης δυναμις'), ['17: δύναμίς']);
    expect(_found(pack, '-speaker:Μένων δυναμις'), isEmpty);
    expect(_found(pack, 'αρετη').single, '17: ἀρετή ἀρετὴ');
  });

  test('abbreviated names', () {
    final pack = _read(
      '<sp><speaker>Clytemestra Nvtrix</speaker><l n="1">Quid, segnis anime?</l></sp>'
          '<sp><speaker>Nvtr.</speaker><l n="2">Regina.</l></sp>'
          '<sp><speaker>Clyt.</speaker><l n="3">Flammae.</l></sp>'
          '<sp><speaker>(Cr.)</speaker><l n="4">Tace.</l></sp>'
          '<sp><speaker>(Primus) Senex<note>om. A</note></speaker><l n="5">Vale.</l></sp>',
      'la',
    );
    expect(_speakers(pack)..removeWhere((ref, _) => ref.startsWith('speaker')), {
      '1': '', // whoever begins the scene
      '2': 'Nutrix',
      '3': 'Clytemestra',
      '4': 'Cr',
      '5': '(Primus) Senex',
    });
  });

  test('capitals and the only speaker', () {
    final chorus = _read(
      '<sp><speaker>ΧΟΡΟΣ</speaker><l n="1">ἰώ.</l></sp>'
          '<sp><speaker>ΠΡΟΜΗΘΕΥΣ</speaker><l n="2">φεῦ.</l></sp>',
      'grc',
    );
    expect(speakersIn(chorus).keys, unorderedEquals(['Χορος', 'Προμηθευς']));
    // Whoever tells the whole Republic says everything in it.
    final told = _read('<p n="1"><said who="#Σωκράτης">κατέβην χθές.</said></p>', 'grc');
    expect(told.layerNames, isNot(contains(speakerLayer)));
  });

  test('a name above the paragraph belongs to it', () {
    // As in the English Plato of Perseus.
    final pack = _read(
      '<div type="textpart" subtype="section" n="17">'
          '<said who="#Socrates"><label>Soc.</label> <p>What is virtue?</p></said> '
          '<said who="#Meno"><label>Men.</label> <p>Power.</p><p>And wealth.</p></said></div>',
      'en',
      cited: false,
    );
    expect(
      {for (var p = 0; p < pack.passageCount; p++) pack.refs[p]: pack.passageText(p).trim()},
      {'17.p1': 'Soc. What is virtue?', '17.p2': 'Men. Power.', '17.p3': 'And wealth.'},
    );
    expect(_speakers(pack), {'17.p1': 'Socrates', '17.p2': 'Meno', '17.p3': 'Meno'});
  });
}
