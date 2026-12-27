import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info(String language, {String references = 'plain'}) => PackInfo(
  id: 't',
  title: 'T',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'x',
  source: 'x',
  references: references,
);

Pack import(String body, {String header = '', String language = 'la', String after = ''}) =>
    Pack.open(
      importTei(
        '<TEI><teiHeader>$header</teiHeader><text><body>$body</body>$after</text></TEI>',
        info(language),
      ).pack.build(),
    );

void main() {
  // What each state has in one passage, and how we know it.
  String of(Pack p, String state, [int passage = 0]) =>
      stateText(TextStates.of(p).textOf(p, passage, state));
  List<String> bases(Pack p, String state, [int passage = 0]) => [
    for (final r in TextStates.of(p).textOf(p, passage, state))
      if (r.basis != StateBasis.common) r.basis.name,
  ];

  const witnesses = '''
<listWit><witness xml:id="M"><abbr type="siglum">M</abbr> Codex <title>Mediceus</title>, s. X
  <listWit><witness xml:id="Mac">before correction</witness><witness xml:id="Mc">after</witness></listWit>
</witness><witness xml:id="stigma"><abbr type="siglum">ϛ</abbr> later books</witness>
<witness xml:id="U">Codex U</witness></listWit>
<listPerson><person xml:id="Klotz"><persName>Alfred Klotz</persName></person></listPerson>''';

  test('each witness has its own text, and its hands go back to it', () {
    final p = import(
      '''
<p n="1">Caesar <app><lem wit="#M #U">uenit</lem><rdgGrp type="orthographic"><rdg wit="#stigma"
cause="itacism">uenyt</rdg></rdgGrp></app>, <app><lem wit="#U">uidit</lem><rdg wit="#Mac"/>
<rdg wit="#Mc" xml:id="r1">uincit</rdg><rdg source="#Klotz">uicit</rdg>
<note target="#r1">in the margin</note><note>often discussed</note></app>.</p>''',
      header: witnesses,
    );
    final s = TextStates.of(p);
    expect(p.passageText(0), 'Caesar uenit, uidit.');
    expect(of(p, 'U'), 'Caesar uenit, uidit.');
    expect(of(p, 'Mac'), 'Caesar uenit, .');
    expect(of(p, 'Mc'), 'Caesar uenit, uincit.');
    // The edition names only its hands, so M is what was written first.
    expect(of(p, 'M'), 'Caesar uenit, .');
    expect(bases(p, 'M'), ['attested', 'inherited']);
    expect(of(p, 'stigma'), 'Caesar uenyt, uidit.');
    expect(bases(p, 'stigma'), ['attested', 'unrecorded']);
    expect(of(p, 'Klotz'), 'Caesar uenit, uicit.');
    expect(
      [
        for (final id in ['M', 'Mc', 'stigma', 'Klotz']) s.states[id]!.toJson(),
      ],
      [
        {'id': 'M', 'name': 'Codex Mediceus, s. X'},
        {'id': 'Mc', 'kind': 'hand', 'name': 'after', 'base': 'M'},
        {'id': 'stigma', 'name': 'later books', 'siglum': 'ϛ'},
        {'id': 'Klotz', 'kind': 'editor', 'name': 'Alfred Klotz'},
      ],
    );
    final readings = [for (final v in s.places) ...v.readings];
    expect(readings[1].data['kind'], 'orthographic');
    expect(readings[1].data['cause'], 'itacism');
    expect(readings.singleWhere((r) => r.text == 'uincit').data['note'], 'in the margin');
    expect(p.annotations.where((a) => a.type == 'note').single.data['text'], 'often discussed');
  });

  test('witnesses that begin, end or have a gap lack the text there', () {
    final p = import(
      '<p n="1">a <app><lem>b</lem><rdg wit="#X"><witStart/></rdg></app> c</p>'
      '<p n="2">d <app><lem>e</lem><rdg wit="#A">E</rdg><rdg wit="#X"><witEnd/></rdg></app> f</p>'
      '<p n="3">g <app><lem>h</lem><rdg wit="#G"><lacunaStart/></rdg></app> i '
      '<app><lem>k</lem><rdg wit="#A">K</rdg></app> '
      '<app><lem>l</lem><rdg wit="#G"><lacunaEnd/>L</rdg></app> m</p>',
    );
    final s = TextStates.of(p);
    String text(String id) => [
      for (var i = 0; i < 3; i++)
        s
            .textOf(p, i, id)
            .map((r) => r.basis == StateBasis.lacking ? '#' : r.text)
            .join(' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim(),
    ].join('|');
    expect(text('X').replaceAll(RegExp('#( #)+'), '#'), '# b c|d e #|#');
    expect(text('G').replaceAll(RegExp('#( #)+'), '#'), 'a b c|d e f|g # L m');
    expect(text('A'), 'a b c|d E f|g h i K l m');
  });

  test('stretches that are deleted or added over several lines', () {
    const verses =
        '<l n="1">a <delSpan spanTo="#z"/>b</l><l n="2">c d</l>'
        '<sp><speaker>X</speaker><l n="3">e<anchor xml:id="z"/> f</l></sp>';
    // The editor of a print holds the verses to be spurious; they remain.
    final p = import(verses);
    expect(
      [
        for (final i in [0, 1, 3]) p.text(p.start(i), p.end(i)).trim(),
      ],
      ['a b', 'c d', 'e f'],
    );
    final struck = p.annotations.where(isStruckOut).toList();
    expect([for (final a in struck) p.text(a.start, a.end).trim()], ['b', 'c d', 'e']);
    expect(TextStates.mayBeIn(p), isFalse);
    // Here somebody did it in the manuscript.
    final q = import(verses.replaceFirst('spanTo', 'hand="#h" spanTo'));
    expect(q.text(q.start(0), q.end(0)).trim(), 'a');
    expect(of(q, TextStates.first), startsWith('a b'));
    expect(of(q, TextStates.last).trim(), 'a');
    final r = import(
      '<p n="1">a <addSpan hand="#h" spanTo="#z"/>b <hi>c</hi><anchor xml:id="z"/> d</p>',
    );
    expect(of(r, TextStates.first).replaceAll(RegExp(r'\s+'), ' '), 'a d');
    expect(of(r, 'h').replaceAll(RegExp(r'\s+'), ' '), 'a b c d');
  });

  test('a stretch without its end is reported', () {
    for (final body in [
      '<p n="1">a <anchor xml:id="z"/>b <delSpan spanTo="#z"/>c</p>',
      '<p n="1">a b <delSpan spanTo="#nowhere"/>c</p>',
    ]) {
      final result = importTei('<TEI><text><body>$body</body></text></TEI>', info('la'));
      expect(result.warnings.keys.single, contains('without its end'));
      expect(Pack.open(result.pack.build()).tokenCount, 3);
    }
  });

  test('words that were moved', () {
    final p = import(
      '<p n="1">x <seg xml:id="a">one two</seg> and <seg xml:id="b">three</seg> y</p>'
      '<listTranspose><transpose hand="#h"><ptr target="#b"/><ptr target="#a"/></transpose></listTranspose>',
    );
    expect(p.text(p.start(0), p.end(0)).trim(), 'x one two and three y');
    expect(of(p, 'h').replaceAll(RegExp(r'\s+'), ' '), 'x three and one two y');
  });

  test('lost pages and doubtful witnesses are not omissions', () {
    final p = import(
      '''
<p n="1">a <app><lem wit="A">b</lem><rdg wit="B" n="2">c</rdg><rdg wit="C" type="lac"/>
<rdg wit="D"><gap reason="lost"/></rdg><witDetail wit="E" type="ambiguous" target="1 2"/></app> d</p>''',
    );
    expect(of(p, 'B'), 'a c d');
    for (final w in ['C', 'D', 'E']) {
      expect([of(p, w), ...bases(p, w)], ['a d', 'lacking'], reason: w);
    }
  });

  test('the words of a separate apparatus do not get into the text', () {
    final p = import(
      '<div n="1"><p n="1">alpha <anchor xml:id="x"/>beta gamma<anchor xml:id="y"/> delta.</p>'
      '<p n="2">alpha <seg xml:id="z">beta</seg> beta</p></div>',
      after:
          '<back><listApp><app from="#x" to="#y"><rdg wit="#B">omega</rdg></app>'
          '<app from="#z"><lem>beta</lem><rdg wit="#B"/></app>'
          '<app loc="1.2"><lem>alpha</lem><rdg wit="#C">psi</rdg></app></listApp></back>',
    );
    expect(p.passageCount, 2);
    expect(of(p, 'B'), 'alpha omega delta.');
    expect(of(p, 'B', 1), 'alpha beta');
    expect(of(p, 'C', 1), 'psi beta beta');
  });

  test('a draft has a text for each of its stages', () {
    const header =
        '<listChange ordered="true"><change xml:id="s1">ink</change>'
        '<change xml:id="s2">pencil</change><change xml:id="s3">fair copy</change></listChange>';
    final p = import(
      '''
<p n="1">I <subst><del change="#s2">wish</del><add change="#s2">desire</add></subst> the<subst><del
change="#s3">ir</del><add change="#s3">refore</add></subst> tea<add change="#s3">, <del
change="#s3">not</del> coffee</add>.</p>''',
      header: header,
      language: 'en',
    );
    expect(p.passageText(0), 'I desire therefore tea, coffee.');
    expect(of(p, TextStates.first), 'I wish their tea.');
    expect(of(p, 's1'), 'I wish their tea.');
    expect(of(p, 's2'), 'I desire their tea.');
    expect(of(p, 's3'), 'I desire therefore tea, coffee.');
    expect(of(p, TextStates.last), p.passageText(0));
  });

  test('who corrects is known where the file says so', () {
    final p = import(
      '<p n="1">a <del>b</del> <del hand="#pbs">c <del>d</del></del> <add hand="#pbs">e</add></p>',
    );
    expect(of(p, TextStates.first), 'a b c d');
    expect(of(p, 'pbs'), 'a e');
  });

  test('a page of a manuscript in a file of its own keeps lines that were struck out', () {
    final p = Pack.open(
      importTei(
        '<surface xmlns="http://www.tei-c.org/ns/1.0"><zone><line>of volume<del>s</del> to</line>'
        '<line><del>all of it</del></line><line>the end</line></zone></surface>',
        info('en'),
      ).pack.build(),
    );
    expect([for (var i = 0; i < 3; i++) p.passageText(i)], ['of volume to', '', 'the end']);
    expect(
      [for (var i = 0; i < 3; i++) of(p, TextStates.first, i)],
      ['of volumes to', 'all of it', 'the end'],
    );
    // Between two lines with words, the empty one still has its own remarks.
    expect(
      [
        for (var i = 0; i < 3; i++)
          [
            for (final a in p.annotationsOf(i))
              if (a.type == 'deleted') a.data['text'],
          ],
      ],
      [
        ['s'],
        ['all of it'],
        isEmpty,
      ],
    );
  });

  test('who has the words that an editor strikes out', () {
    final p = import(
      '''
<p n="1">a <surplus>b</surplus> <app><lem wit="#M"><surplus>c</surplus></lem><rdg wit="#U">x</rdg></app>
<app><lem source="#Klotz"><surplus>d</surplus></lem><rdg wit="#M #U">d</rdg></app> e</p>''',
      header: witnesses,
    );
    expect(p.passageText(0), 'a e');
    expect(of(p, 'M'), 'a b c d e');
    expect(of(p, 'U'), 'a b x d e');
    expect(of(p, 'Klotz'), 'a e');
  });

  test('words that are marked one by one stay apart, and one over two pages stays whole', () {
    final p = import(
      '<ab n="1"><w>εις</w><app><rdg hand="h1"><w>την</w></rdg><rdg hand="h2"><w>τον</w></rdg></app>'
      '<w>ε</w> <pb/><w part="F">ξω</w></ab>',
      language: 'grc',
    );
    expect(p.passageText(0), 'εις την εξω');
    expect(of(p, 'h2'), 'εις τον εξω');
    final joined = import(
      '<ab n="1"><w>arma</w><w>que</w> <w>cano</w> <w>Troiae</w> <w>qui</w></ab>',
    );
    expect(joined.passageText(0), 'armaque cano Troiae qui');
  });

  test('the archive of the scholastics has its other witnesses, too', () {
    final p = Pack.open(
      importScta(
        '''
<TEI><teiHeader><witness xml:id="U">Urb. lat. 120</witness></teiHeader><text><body>
<p xml:id="p1">Utrum sit de <app><lem>Deo</lem><rdg wit="#U">eo</rdg></app> ut <app><lem n="ut"/>
<rdg wit="#U" type="variation-present">hic</rdg></app> subiecto?</p></body></text></TEI>''',
        info('la'),
      ).pack.build(),
    );
    expect(p.passageText(0), 'Utrum sit de Deo ut subiecto?');
    expect(of(p, 'U'), 'Utrum sit de eo ut hic subiecto?');
  });

  test('a verse that only a corrector has', () {
    final p = Pack.open(
      importManuscriptTranscript('''
<TEI><text><body><ab n="Mark.1.32"><w>ο</w> <w>ηλιος</w></ab>
<ab n="Mark.1.33"><app><rdg type="orig" hand="firsthand"/><rdg type="corr" hand="corrector2"><w>και</w>
<w>ην</w></rdg></app></ab></body></text></TEI>''', info('grc')).pack.build(),
    );
    expect([p.refs[0], p.refs[1]], ['MRK.1.32', 'MRK.1.33']);
    expect([of(p, 'firsthand', 1), of(p, 'corrector2', 1)], ['', 'και ην']);
  });

  test('editions in the SBL apparatus, with words left out by a sign and over two verses', () {
    final result = ImportResult(PackBuilder(info('grc', references: 'bible')));
    addPassage(result.pack, 'MAT.1.7', 'τὸν Βόες ἐκ τῆς Βόες δὲ Ἀσάφ.');
    addPassage(result.pack, 'MAT.1.8', 'Ἀσὰφ δὲ ἔτι καὶ ἔτι');
    addSblApparatus(result, [
      'Matthew 1:7\n• Βόες … Βόες WH ] Βοὸζ … Βοὸζ RP\nἈσάφ Ἀσὰφ WH ] Ἀσά Ἀσὰ RP\n'
          'Matthew 1:8\nδὲ ἔτι WH ] γε RP\nἔτι WH ] – RP',
    ]);
    final p = Pack.open(result.pack.build());
    expect(of(p, 'RP'), 'τὸν Βοὸζ ἐκ τῆς Βοὸζ δὲ Ἀσά.');
    // The second ἔτι, since they come in the order of the text.
    expect(of(p, 'RP', 1), 'Ἀσὰ γε καὶ');
    expect(of(p, 'WH'), p.passageText(0));
  });
}
