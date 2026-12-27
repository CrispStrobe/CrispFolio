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

## Translations and parallel reading

```sh
./folio get church.trent church.vatican-i church.leo-xiii
./folio read church.trent VI.1
./folio read church.vatican-i PastorAeternus.1
./folio kwic church.leo-xiii wages --section=RerumNovarum
./folio get church.augsburg-de church.augsburg-en church.heidelberg-de church.heidelberg-en
./folio read church.augsburg-de CA.IV --with=church.augsburg-en
./folio read church.heidelberg-en HC.74 --with=church.heidelberg-de
```

| Catalogue ID | Scope | Passages |
| --- | --- | ---: |
| `church.trent` | James Waterworth, English, 1848. Bull of Indiction, sessions I–XXV and Bull of Confirmation | 766 |
| `church.trent-history` | Waterworth’s historical essays, separate from the decrees | 905 |
| `church.vatican-i` | English selections, Devin-Adair, 1912. Tridentine profession, definition of the Immaculate Conception, Syllabus, Dei Filius and Pastor aeternus | 180 |
| `church.leo-xiii` | The Great Encyclical Letters, Benziger, 1903. Thirty documents including apostolic letters | 1,111 |
| `church.augsburg-de`, `church.augsburg-en` | Augsburg Confession, articles I–XXVIII only | 28 each |
| `church.apology-de`, `church.apology-en` | Apology of the Augsburg Confession. Justus Jonas in German, Bente and Dau in English | 633 and 37 |
| `church.heidelberg-de`, `church.heidelberg-en` | Heidelberg Catechism, questions, answers and supporting texts | 129 each |

All ten are optional Tier A downloads. The first four use Andrew McAlorum’s
CC BY 4.0 digital editions of [Trent](https://doi.org/10.5281/zenodo.24762097),
[Waterworth’s history](https://doi.org/10.5281/zenodo.24762103),
[the 1912 selections](https://doi.org/10.5281/zenodo.24762101) and
[Leo XIII](https://doi.org/10.5281/zenodo.24762099). They were corrected
by comparing scans. Check quotations against the printed pages. CrispFolio
keeps headings as annotations and numbers the remaining paragraphs locally.
For the two bulls use `Indiction.1` and `Confirmation.1`. Waterworth’s essays
start at `History1.1`. The 1912 texts begin at `Professio.1`, `Ineffabilis.1`,
`Syllabus.1`, `DeiFilius.1` and `PastorAeternus.1`. The volume credits Henry
Edward Manning for the two Vatican I constitutions. Only the dogmatic
definition from *Ineffabilis Deus* is present.

The German witnesses are the public-domain modules from GermanSwordModules.
The [English texts](https://github.com/GitSon88/patristica-texts/tree/30204ca687406188be23e25ed7dca3bc9bf3318c/reformation)
use Concordia Triglotta (1921) and E. R. Good & Bro. (1879). For Heidelberg,
the latter prints 73 twice. The second occurrence, on infant baptism, stays
printed as 73 at `HC.74`. Augsburg and Heidelberg correspond by article and
question only. The Apology uses independent German and English divisions
(`ApDE.1.1`, `ApEN.1`). The English reader starts at Part 1.

The work index links the Greek and Latin editions of Eusebius, Socrates,
Sozomen, Theodoret and Augustine to available translations. Look up
*Historia Ecclesiastica* under the author or *Confessiones* under Augustine.
Translator credits belong to the relevant work within each volume.

### Additional translations for consultation

These links are for reading outside the app. No redistribution rights were
assumed for these editions.

- [1917 Code, Latin and French](https://droitcanonique.fr/droit_canon/static/pdf/droit_canon_1917_fr_lat.pdf) · see canons 864–865 beside the Fontes excerpt.
- [Trent in French, Martial Chanut, 1674](https://fr.wikisource.org/wiki/Livre%3ALe_Saint-Concile_de_Trente_%28trad._Chanut%2C_1674%29.djvu) and [the Roman Catechism in French, 1905](https://fr.wikisource.org/wiki/Cat%C3%A9chisme_du_concile_de_Trente).
- [Vatican I, Latin and Italian](https://www.vatican.va/archive/hist_councils/i-vatican-council/index.htm).
- *Rerum novarum* in [German](https://www.clerus.org/clerus/dati/2000-05/06-10/RerNov.html) and [French](https://www.vatican.va/content/leo-xiii/fr/encyclicals/documents/hf_l-xiii_enc_15051891_rerum-novarum.html).

### Leo XIII by document

| First passage | Heading in the English collection |
| --- | --- |
| `InscrutabiliDeiConsilio.1` | On the Evils Affecting Modern Society |
| `QuodApostoliciMuneris.1` | Socialism, Communism, Nihilism |
| `AeterniPatris.1` | The Study of Scholastic Philosophy |
| `ArcanumDivinaeSapientiae.1` | Christian Marriage |
| `HumanumGenus.1` | Freemasonry |
| `ImmortaleDei.1` | The Christian Constitution of States |
| `LibertasPraestantissimum.1` | Human Liberty |
| `ExeunteIamAnno.1` | The Right Ordering of Christian Life |
| `SapientiaeChristianae.1` | On the Chief Duties of Christians as Citizens |
| `RerumNovarum.1` | The Condition of the Working Classes |
| `AuMilieudesSollicitudes.1` | Allegiance to the Republic |
| `QuartoAbeunteSaeculo.1` | The Pope and the Columbus Tercentenary |
| `ProvidentissimusDeus.1` | The Study of Holy Scripture |
| `PraeclaraGratulationisPublicae.1` | The Reunion of Christendom |
| `LonginquaOceani.1` | Catholicity in the United States |
| `AmantissimaVoluntatis.1` | To the English People |
| `SatisCognitum.1` | The Unity of the Church |
| `ApostolicaeCurae.1` | Anglican Orders |
| `OfficiorumacMunerum.1` | The Prohibition and Censorship of Books |
| `DivinumIlludMunus.1` | The Holy Spirit |
| `TestemBenevolentiae.1` | True and False Americanism in Religion |
| `AnnumSacrum.1` | On the Consecration of Mankind to the Sacred Heart of Jesus |
| `TametsiFuturaProspicientibus.1` | Christ Our Redeemer |
| `GravesdeCommuniRe.1` | Christian Democracy |
| `Paris1900.1` | The Religious Congregations in France |
| `Gibbons1902.1` | Congratulations to the American Hierarchy |
| `MiraeCaritatis.1` | The Most Holy Eucharist |
| `Vigilante.1` | The Holy Scriptures; The Biblical Commission |
| `QuaeMariSinico.1` | The Church in the Philippines |
| `PervenutiallAnnoVigesimoquinto.1` | Review of His Pontificate |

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
