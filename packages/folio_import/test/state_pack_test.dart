import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final edition = Pack.open(
    importTei(
      '''
<TEI><teiHeader><listWit><witness xml:id="A.1"><abbr type="siglum">𝔄</abbr> Codex A</witness></listWit>
</teiHeader><text><body>
<p n="1"><app><lem wit="#B"><w lemma="et">Et</w></lem><rdg wit="#A.1"/></app> <w lemma="arma">arma</w>
<app><lem wit="#B"><w lemma="vir">virum</w></lem><rdg wit="#A.1">viros fortes</rdg></app>
<w lemma="cano">cano</w> <app><lem wit="#B">Troiae</lem><rdg wit="#C">Romae</rdg></app>
<app><lem wit="#B">qui</lem><rdg wit="#A.1"/></app></p>
<p n="2"><w lemma="primus">primus</w> ab <app><lem wit="#B">oris</lem><rdg wit="#A.1" type="lac"/></app></p>
</body></text></TEI>''',
      PackInfo(
        id: 'aen',
        title: 'Aeneis',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'x',
        source: 'x',
        references: 'numbers',
      ),
    ).pack.build(),
  );

  test('the ids of states can be read back', () {
    for (final state in ['01C2', 'ϛ', 'A.1', 'corrector_2', '𝔓66*']) {
      final id = stateId('sblgnt.x-1', state);
      expect(id, matches(r'^[A-Za-z0-9][A-Za-z0-9._-]*$'));
      expect(stateOfId(id), ('sblgnt.x-1', state));
    }
    expect(stateOfId('sblgnt'), isNull);
  });

  test('the text of a witness is a text like others', () {
    final p = packOfState(edition, 'A.1')!;
    expect(p.info.id, 'aen.state-A_2e_1');
    expect(p.info.edition, '𝔄 · Codex A');
    expect(p.info.licence.id, 'CC0-1.0');
    expect(
      [p.passageText(0).trim(), p.passageText(1).trim()],
      ['arma viros fortes cano Troiae', 'primus ab'],
    );
    // The words that it shares with the edition keep what is known of them.
    final lemma = p.layer('lemma')!;
    expect(
      [for (var t = 0; t < p.tokenCount; t++) lemma.value(t)],
      ['arma', '', '', 'cano', '', 'primus', ''],
    );
    List<String> marks(int passage) => [
      for (final a in p.annotationsOf(passage))
        '${a.data['basis']} ${a.start}-${a.end} ${a.data['edition']}',
    ];
    expect(marks(0), [
      'attested 0-0 Et',
      'attested 1-3 virum',
      'unrecorded 4-5 null',
      'attested 5-5 qui',
    ]);
    expect(marks(1), ['lacking 7-7 oris']);
  });

  test('a name that begins with the sign has it only once', () {
    String label(String id, String? name) => TextState(id, name: name).label;
    expect(label('M', 'M: Mediceus'), 'M: Mediceus');
    expect(label('C', 'Codex Cavensis'), 'C · Codex Cavensis');
    expect(label('P', null), 'P');
  });

  test('a text knows no states but its own', () => expect(packOfState(edition, 'Z'), isNull));
}
