part of '../catalogue.dart';

const _duxPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '30ae2b3beb2eb3860aa028b79563978b75840578/packs';

const _duxMunichLayoutId = 'maimonides-dux-1520-munich-layout-repaired';
const _duxMunichLayoutPacks =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '2284056edc39f9729aaf358c3049138fdca9e711/packs';

final _duxWitnesses = [
  for (final witness in _duxWitnessReleases)
    if (Licence.parse(witness.licence).availableInCorpus(forStore: storeBuild))
      CatalogueEntry.made(
        witness.bytes / 1000000,
        () => PackInfo(
          id: witness.id,
          title: 'Dux neutrorum',
          author: 'Moses Maimonides',
          language: 'la',
          edition: witness.edition,
          licence: Licence.parse(witness.licence),
          attribution: witness.credit,
          source: witness.source,
          references: witness.references,
          revision: witness.revision,
          notes: [
            if (witness.draft) 'Machine transcription draft.',
            if (!witness.draft) 'CC BY 4.0 covers CrispFolio’s original annotation and markup.',
            if (!witness.draft) 'Di Segni’s comparison article is separately CC BY-NC 4.0.',
            witness.coverage,
          ],
        ),
        madeAt: witness.id == _duxMunichLayoutId ? _duxMunichLayoutPacks : _duxPacks,
        madeSha256: witness.sha256,
      ),
];

const _duxWitnessReleases = [
  (
    id: "maimonides-dux-1520-bamberg",
    edition: "Paris, Josse Bade, 1520. Staatsbibliothek Bamberg, .5 C 11#2.",
    licence: "LicenseRef-NoC-NC-1.0",
    credit:
        "Staatsbibliothek Bamberg, .5 C 11#2, via MDZ. No Copyright – Non-Commercial Use Only 1.0, https://rightsstatements.org/vocab/NoC-NC/1.0/. Digital facsimile digitized by Google. OCR by CrispFolio.",
    source: "https://www.digitale-sammlungen.de/en/view/bsb11396763",
    references: "plain",
    revision: "sha256:9c1985dd7ad049158c22d4025d0d46fd0872beb65cdef3b403789a2459708688",
    coverage: "Complete scan sequence, including blank and non-text scans.",
    bytes: 2457222,
    sha256: "033658b2602d8f73ef6568479c8c658b4c2566bbd1cb5302164395a0aad3df40",
    draft: true,
  ),
  (
    id: "maimonides-dux-1520-munich",
    edition: "Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180.",
    licence: "LicenseRef-NoC-NC-1.0",
    credit:
        "Bayerische Staatsbibliothek, 2 A.hebr. 180, via MDZ. No Copyright – Non-Commercial Use Only 1.0, https://rightsstatements.org/vocab/NoC-NC/1.0/. Digital facsimile digitized by Google. OCR by CrispFolio.",
    source: "https://www.digitale-sammlungen.de/en/view/bsb10140241",
    references: "plain",
    revision: "sha256:35e70fee4e0a5218d248061aad3e76f6941b6c791fb95fdc92d9853ad04f6124",
    coverage: "Complete scan sequence, including blank and non-text scans.",
    bytes: 2462076,
    sha256: "dc6075fab2ea55b30c3d5b862c163599b341c8be0565030596e79ffa346bb20b",
    draft: true,
  ),
  (
    id: _duxMunichLayoutId,
    edition:
        "Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180. Layout repair review.",
    licence: "LicenseRef-NoC-NC-1.0",
    credit:
        "Bayerische Staatsbibliothek, 2 A.hebr. 180, via MDZ. No Copyright – Non-Commercial Use Only 1.0, https://rightsstatements.org/vocab/NoC-NC/1.0/. Digital facsimile digitized by Google. OCR by CrispFolio.",
    source: "https://www.digitale-sammlungen.de/en/view/bsb10140241",
    references: "plain",
    revision: "sha256:35e70fee4e0a5218d248061aad3e76f6941b6c791fb95fdc92d9853ad04f6124",
    coverage:
        "Complete Munich scan sequence with diplomatic and normalized Latin. Provisional layout repairs restore 42 prose lines and three list rows.",
    bytes: 3077463,
    sha256: "e0c1a22825bfb72b85c21ebae5a490d34de80725aa8cc56c49604287cbc0b24f",
    draft: true,
  ),
  (
    id: "maimonides-dux-1520-regensburg",
    edition: "Paris, Josse Bade, 1520. Staatliche Bibliothek Regensburg, 999/2Theol.syst.277.",
    licence: "LicenseRef-NoC-NC-1.0",
    credit:
        "Staatliche Bibliothek Regensburg, 999/2Theol.syst.277, via MDZ. No Copyright – Non-Commercial Use Only 1.0, https://rightsstatements.org/vocab/NoC-NC/1.0/. Digital facsimile digitized by Google. OCR by CrispFolio.",
    source: "https://www.digitale-sammlungen.de/en/view/bsb11059947",
    references: "plain",
    revision: "sha256:ae3a4424acfd8f3b3c27c49fdaf6bec3d6609b3b1cfb8cb4f77d6bb8f69ff0e6",
    coverage: "Complete scan sequence, including blank and non-text scans.",
    bytes: 2455034,
    sha256: "b1026e0d0620fdc7e0ace106199d7a5d0b9d3ff3073a75ce3f8718e338ff9178",
    draft: true,
  ),
  (
    id: "maimonides-dux-1520-paris",
    edition: "Paris, Josse Bade, 1520. BnF, A-588.",
    licence: "LicenseRef-NoC-NC-1.0",
    credit:
        "Source gallica.bnf.fr / Bibliothèque nationale de France. No Copyright – Non-Commercial Use Only 1.0.",
    source: "https://gallica.bnf.fr/ark:/12148/bpt6k8703449v",
    references: "plain",
    revision: "sha256:461690794e2e4d79d24e7c3060691fcb08ba090526d00a4bfa7f9b09f7c18637",
    coverage: "Provider OCR for the complete 264-scan catalogue sequence.",
    bytes: 3451161,
    sha256: "0ea86981585a0164fe12c595618176838f3334ddb57a21f79b525a6e35275df4",
    draft: true,
  ),
  (
    id: "maimonides-dux-munich-clm-7936b",
    edition: "Munich, Clm 7936 b",
    licence: "LicenseRef-Public-Domain",
    credit: "Bayerische Staatsbibliothek",
    source: "https://resolver.staatsbibliothek-berlin.de/HSP000409C600000000",
    references: "plain",
    revision: "sha256:77c18d6cc799ba561c369ab16391536f87c83144620caa4f272518096700300e",
    coverage: "Dux, ff. 1r–124v, including an unnumbered leaf.",
    bytes: 6724057,
    sha256: "a6e7052807d5808cb3e4e110dbca5823de15e154f32750451f44887542b94783",
    draft: true,
  ),
  (
    id: "maimonides-dux-sorbonne-601",
    edition: "Sorbonne MS 601",
    licence: "LicenseRef-Etalab-2.0",
    credit:
        "Bibliothèque interuniversitaire de la Sorbonne, NuBIS. Licence ouverte Etalab. Cliché Bibliothèque de la Sorbonne.",
    source: "https://nubis.bis-sorbonne.fr/ark:/15733/150n",
    references: "plain",
    revision: "sha256:537add93633c48785b6b520cfb89fca6638d86f62342ee423f4ed36666710bbf",
    coverage: "ff. 21r–103v",
    bytes: 6514040,
    sha256: "0358252ebbad881cc1c174ec539733f84069710aa96b23df11741f2f02527ba1",
    draft: true,
  ),
  (
    id: "maimonides-dux-saint-omer-608",
    edition: "Saint-Omer, Ms. 0608",
    licence: "CC-BY-NC-3.0",
    credit: "Saint-Omer library via IRHT",
    source: "https://bibliotheque-numerique.bibliotheque-agglo-stomer.fr/viewer/21988/",
    references: "plain",
    revision: "sha256:e247ec390379d38c48152f4e03fe59eedf1d09fd64510d18bd125cfd473ef693",
    coverage:
        "Dux, ff. 1r–121v. Starts in the right half of scan 6 and ends in the left half of scan 127.",
    bytes: 6319411,
    sha256: "fbcaba67274e7b4f67399792871993d0ab519bec49a096bc33be45b56dd67c95",
    draft: true,
  ),
  (
    id: "maimonides-dux-graz-ii-482",
    edition: "Graz, MS II 482",
    licence: "LicenseRef-Public-Domain",
    credit:
        "Universitätsbibliothek Graz. Independent CrispFolio transcription of the medieval text.",
    source: "https://unipub.uni-graz.at/urn/urn:nbn:at:at-ubg:2-30598",
    references: "plain",
    revision: "sha256:9f6284e133d7b8e4cb16bc0b86ed27132a0a4f9e863503b1b8bfa2916e6b273a",
    coverage: "Dux, ff. 16va–98rb. Edge canvases may include other text.",
    bytes: 4816780,
    sha256: "cfc7611d931412a1de636c235a1ebfa2406bebc570fdb0cf7709e39c1ee8b8ad",
    draft: true,
  ),
  (
    id: "maimonides-dux-oxford-bodl-437-layout-review",
    edition: "Oxford, MS. Bodl. 437",
    licence: "CC-BY-NC-4.0",
    credit: "Photo: © Bodleian Libraries, University of Oxford. CC BY-NC 4.0.",
    source: "https://digital.bodleian.ox.ac.uk/objects/c8c30142-568a-495e-8f30-a37a365ce639/",
    references: "plain",
    revision: "sha256:777e1687b61edbbbb02da04fbec0b069c95284f5b99c3da23352139ecba80645",
    coverage: "Dux and list of precepts, ff. 1r–118v",
    bytes: 8109267,
    sha256: "9098592d177c81fa3402c9b97cbe79450bad7448fcbedd4792a1821ca586834a",
    draft: true,
  ),
  (
    id: "maimonides-dux-i30-reviewed-apparatus",
    edition: "I.30 §2, image-checked apparatus sample",
    licence: "CC-BY-4.0",
    credit: "CrispFolio editorial collation with reference to Diana Di Segni",
    source: "https://doi.org/10.4000/yod.4061",
    references: "plain",
    revision: "sha256:fb6b4edf6124caaff74e7cfc41c965886c7a2b3a93fa2c9c626421ad330cd23a",
    coverage: "I.30 §2 only",
    bytes: 1336,
    sha256: "5718489fc2c87336a519afdbabfc0bbde8276fffea9fda0a1b5597a8786877d9",
    draft: false,
  ),
  (
    id: "maimonides-dux-trinity-o-8-37",
    edition: "Cambridge, Trinity College, O.8.37",
    licence: "CC-BY-NC-4.0",
    credit: "Trinity College, Cambridge. CC BY-NC 4.0.",
    source: "https://mss-cat.trin.cam.ac.uk/Manuscript/O.8.37",
    references: "plain",
    revision: "sha256:034c1730f18063f645370efc6a7e57b7e26562e094f915c94313bcff93d01676",
    coverage: "Dux, ff. 1r–229v",
    bytes: 8430886,
    sha256: "951897f8eb62bc0e923aa20df95eeb0011a7198e7ed0e66dc14dde5a77af69d3",
    draft: true,
  ),
];
