# LAT-07 offline case ranking audit

The offline ranker gained 556 strict first-reading matches and lost 15 on
the six Universal Dependencies Latin r2.14 test files used by the
[Latin pipeline diagnostic](LATIN_PIPELINE.md#measurements). The figures
reproduce the existing development benchmark. The audit used no external
syntax predictions or new training. The ranking behavior stays as measured
while a separate author or work can be reserved to validate any change.

## Reproduction and counts

From the repository root, point `UD` to the five r2.14 test files and
`CIRCSE` to the local CIRCSE test file. The diagnostic emits SHA-256 hashes
to compare with the [recorded inputs](benchmarks/latin-pipeline-r214.json).

```sh
dart run tool/latin_diagnostic.dart "$UD"/la_*-ud-test.conllu "$CIRCSE"
```

Use `strict/all`. The match checks the folded lemma and every supplied
feature among case, gender, number, person, mood, voice and tense. The
first column uses the previous phrase rules (`contextModel: false`).
The second adds general government and address (`learned: false`).
The third adds learned case associations. To attribute the changes,
compare the three first readings for each integer-ID token with a lemma,
a scored feature and a non-punctuation tag. Record a gain or loss for each
stage transition separately. Count `Case` as part of the full bundle so
that a change in gender or number cannot conceal a broken strict match.

| Corpus | Tagged | Previous | General rules | Learned case | General rule gains / losses | Learned gains / losses |
|---|---:|---:|---:|---:|---:|---:|
| ITTB | 16,537 | 9,139 | 9,301 | 9,304 | 170 / 8 | 3 / 0 |
| LLCT | 15,689 | 3,568 | 3,678 | 3,681 | 111 / 1 | 3 / 0 |
| Perseus | 6,889 | 3,007 | 3,058 | 3,065 | 52 / 1 | 7 / 0 |
| PROIEL | 9,834 | 4,407 | 4,473 | 4,486 | 66 / 0 | 14 / 1 |
| UDante | 7,308 | 3,422 | 3,493 | 3,495 | 74 / 3 | 2 / 0 |
| CIRCSE | 15,004 | 7,228 | 7,280 | 7,281 | 52 / 0 | 2 / 1 |
| Total | 71,261 | 30,771 | 31,283 | 31,312 | 525 / 13 | 31 / 2 |

## Review of the 15 losses

Each row lists the CoNLL-U sentence ID and token ID. All 15 losses preserved
the gold-matching reading among the alternatives.

| Corpus | Sentence | Token ID and form | Trigger | Reference → ranked case |
|---|---|---|---|---|
| ITTB | `test-s45` | 15 `natura` | Subordinator `cum` | Nom → Abl |
| ITTB | `test-s87` | 18 `hoc` | Subordinator `cum` | Nom → Abl |
| ITTB | `test-s98` | 11 `omne` | Subordinator `cum` | Nom → Abl |
| ITTB | `test-s203` | 2 `omne` | Subordinator `cum` | Nom → Abl |
| ITTB | `test-s276` | 4 `hoc` | Subordinator `cum` | Nom → Abl |
| ITTB | `test-s647` | 11 `materia` | Subordinator `cum` | Nom → Abl |
| ITTB | `test-s716` | 4 `essentia` | Subordinator `cum` | Nom → Abl |
| ITTB | `test-s1172` | 2 `omne` | Subordinator `cum` | Nom → Abl |
| LLCT | `test-s543` | 54 `dotis` | `per` governs the later `paginam` | Gen → Acc |
| Perseus | `phi0959.phi006.perseus-lat1.tb.xml@35` | 12 `sera` | Subordinator `cum` | Nom → Abl |
| PROIEL | `33608` | 8 `animal` | Learned cue `secundum`, annotated as an ordinal | Nom → Acc |
| UDante | `DVE-232` | 3 `sententia` | Subordinator `cum` | Nom → Abl |
| UDante | `DVE-239` | 3 `hoc` | Subordinator `cum` | Nom → Abl |
| UDante | `DVE-402` | 17 `hoc` | `ex` is attached to `hoc` as a case marker | Nom → Abl |
| CIRCSE | `Latin_SenecaYounger_Ag_poetry-32` | 13 `turris` | Learned cue `caput`, an accusative dependent of the participle | Nom → Gen |

The largest group involves clause-introducing `cum` read as a
preposition. Removing that spelling cue wholesale would exchange 20
strict gains for 11 recovered matches, taking the full ranker from 31,312
to 31,303 matches. Of the 20 gains, 16 follow a token annotated as an
adposition and four follow a token annotated as a subordinator. A
subordinator can precede a word that is independently ablative. The gold
part-of-speech tags provide retrospective evidence about the cue, and
the offline reader has only its spelling. The 11 losses distinguish a
reason to test reliable clause evidence from a reason to drop government.

The LLCT example shows that even an unambiguous preposition can govern a
later word. In PROIEL the learned observation for `secundum` pools
prepositional uses and ordinal agreement. In CIRCSE the adjacency model
takes `turris`, the subject of `uapulat`, for a genitive after `caput`.
Turning learned case off would recover both matches and give up 31.
UDante labels `hoc` nominative in `ex hoc` despite attaching `ex` as
its case marker. That row remains a strict loss. The first promoted
ablative also has masculine gender, so an annotation review would need
to check the full preferred bundle.

The synthetic ranking tests cover promotion within the first noun lemma,
preservation of competing readings and order, punctuation and passage
boundaries, and the difference between learned and grammatical cues on an
adjective. The next comparison needs separately labeled material with
both uses of `cum`, intervening nominal modifiers and clause boundaries.
Freeze any proposed ranking change before opening that evaluation.
