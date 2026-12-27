# Church history, dogma and canon law

These optional texts use the regular catalogue, reader and concordance. Each
download is tied to a Git commit and checked against a SHA-256 digest before
conversion. The [catalogue](../packages/folio_import/lib/src/catalogue/church.dart)
records the source path, revision, attribution, licence, scope and digest.
The historical legal texts are for studying their transmission. They do not
describe the law in force today.

## Reading the sources

```sh
./folio get church.friedberg-ii church.gratian-viaticum church.cic1917-864-865
./folio read church.friedberg-ii X.3.5.12
./folio read church.cic1917-864-865 864.1
./folio kwic church.gratian-viaticum,church.cic1917-864-865 viaticum
./folio get church.eusebius-grc church.eusebius-de church.npnf2-01
./folio kwic church.eusebius-grc ἐκκλησία --section=1
./folio kwic church.eusebius-de Kirche --section=1
```

Search each language independently. The same paragraph number across two
editions does not establish a translation alignment. Use the source and
edition credits in the result when citing the passage.

| Catalogue ID | Language and contents | Passages |
| --- | --- | ---: |
| `church.friedberg-ii` | Latin, five collections of decretals and three promulgation bulls | 2,620 |
| `church.gratian-viaticum` | Latin, Gratian C.26 q.6 c.9 | 1 |
| `church.cic1917-864-865` | Latin, 1917 Code, canons 864–865 only | 4 |
| `church.eusebius-grc` | Greek, Eusebius, Church History | 500 |
| `church.constantine-grc` | Greek, Life of Constantine and Oration | 867 |
| `church.eusebius-de` | German, Eusebius, Kirchengeschichte | 761 |
| `church.augustine-de` | German, Augustinus, Bekenntnisse | 451 |
| `church.augustine-fr` | French, Possidius, Vie de saint Augustin and Augustin, Confessions | 1,907 |
| `church.npnf2-01` | English, Eusebius and Constantine | 4,994 |
| `church.npnf2-02` | English, Socrates and Sozomen | 2,373 |
| `church.npnf2-03` | English, Theodoret, Jerome, Gennadius and Rufinus | 5,512 |
| `church.npnf2-04` | English, Athanasius, including the Arian controversy and Nicene definition | 3,544 |
| `church.npnf2-14` | English, seven ecumenical councils, other synods, canons and editorial discussion | 7,650 |
| `church.lila-2013` | Latin, Lumen fidei, Tier B | 815 |
| `church.lila-2015` | Latin, Laudato si’, Tier B | 1,609 |
| `church.lila-2020` | Latin, Fratres omnes, Tier B | 1,976 |

## Editorial boundaries

- [Friedberg II](https://doi.org/10.5281/zenodo.24223455) is Michael Schonhardt’s
  CC BY 4.0 edition of the 1881 volume. The corrected OCR still has uncertain
  readings. Use `X.pr`, `VI.pr` and `Clem.pr` for the bulls. The collections use
  `X`, `VI`, `Clem`, `Extrav.Io` and `Extrav.comm`. Summaries, inscriptions,
  rubric, column breaks and editorial corrections remain source annotations.
  The print apparatus is absent. Only the main text contributes to counts.
- [Fontes](https://github.com/btafssp/Fontes) supplies Brian T. Austin’s CC BY
  4.0 encoding for two historical witnesses to the reception of Nicaea I,
  canon 13. The data licence covers the encoding. The 1917 excerpt comes
  from the transcribed file identified in its TEI header. A period separates
  the canon and paragraph ordinal. No complete 1917 or 1983 Code is included.
- [GermanSwordModules](https://github.com/GermanSwordModules/GermanSwordModules)
  marks the four modules public domain in their configuration files.
  Greek texts derive from the Bibliothek der Kirchenväter. German texts
  credit Lesekammer. The importer takes OSIS paragraphs in source sections,
  skips the opening Greek contents list and omits unverified automatic
  Strong numbers. The [French edition](https://www.gutenberg.org/ebooks/67320)
  uses L. Moreau’s translation, transcribed by Laurent Vogel from Gallica.
  Use `Vita` for Possidius and `1` through `13` for Augustine.
- The [Schaff and Wace volumes](https://github.com/kyle-mirich/church-fathers-schaff-set)
  identify the historical text as public domain in DC.Rights. Selected ThML
  divisions preserve paragraph IDs. Footnotes are stored separately. These
  are paragraph extracts, including commentary by the editors. Check the
  source before treating a sentence as a conciliar decree.
- [LiLa](https://github.com/CIRCSE/PapalEncyclicals) provides the three Latin
  linguistic datasets under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
  The adapted packs remain under the same terms and are excluded from store
  builds. References are corpus paragraph and sentence labels. Spacing is
  normalized. Component analyses and lemma links are separate token layers.
  Multiple literal values at one source address appear as […] with a
  `lila-ambiguity` annotation. Do not rely on the corpus as a diplomatic text.
  No further reuse rights are inferred for Vatican web pages or translations.

## Offline verification

Cache each original download under its catalogue ID with the suffix
`.source`. Then run the following from the repository root.

```sh
dart run packages/folio_tools/tool/church_replay.dart /path/to/cache
```

The check reopens every generated pack, checks its passage and token totals,
resolves sample citations in Friedberg and runs an exact concordance search
for a token from each edition. No network access is needed after dependency
resolution and acquisition.
