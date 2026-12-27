import 'package:folio_core/folio_core.dart';

/// Explicit work links for historical editions. A place is the start in
/// this particular pack, never a claim of paragraph equivalence.
const churchContents = <String, List<WorkWithin>>{
  'church.trent': [
    WorkWithin(
      author: 'Council of Trent',
      title: 'De invocatione, veneratione et reliquiis sanctorum et de sacris imaginibus',
      language: 'la',
      place: 'XXV.3',
      translator: 'James Waterworth',
    ),
  ],
  'church.trent-la': [
    WorkWithin(
      author: 'Council of Trent',
      title: 'De invocatione, veneratione et reliquiis sanctorum et de sacris imaginibus',
      language: 'la',
      place: 'LA.XXV.2',
    ),
  ],
  'church.trent-chanut-fr': [
    WorkWithin(
      author: 'Council of Trent',
      title: 'De invocatione, veneratione et reliquiis sanctorum et de sacris imaginibus',
      language: 'la',
      place: 'FR.XXV.1',
      translator: 'Martial Chanut',
    ),
  ],
  'church.eusebius-grc': [
    WorkWithin(work: 'tlg2018.tlg002.1st1k-grc1', language: 'grc', place: '1.1'),
  ],
  'church.eusebius-de': [
    WorkWithin(work: 'tlg2018.tlg002.1st1k-grc1', language: 'grc', place: '1.1'),
  ],
  'church.constantine-grc': [
    WorkWithin(work: 'tlg2018.tlg020.1st1k-grc1', language: 'grc', place: '1.1'),
  ],
  'church.augustine-de': [
    WorkWithin(work: 'stoa0040.stoa001.opp-lat1', language: 'la', place: '1.1'),
  ],
  'church.augustine-fr': [
    WorkWithin(
      author: 'Possidius',
      title: 'Vita Augustini',
      language: 'la',
      place: 'Vita.1',
      translator: 'L. Moreau',
    ),
    WorkWithin(
      work: 'stoa0040.stoa001.opp-lat1',
      language: 'la',
      place: '1.1',
      translator: 'L. Moreau',
    ),
  ],
  'church.npnf2-01': [
    WorkWithin(
      work: 'tlg2018.tlg002.1st1k-grc1',
      language: 'grc',
      place: 'iii.vi.i-p1',
      translator: 'Arthur Cushman McGiffert',
    ),
    WorkWithin(
      work: 'tlg2018.tlg020.1st1k-grc1',
      language: 'grc',
      place: 'iv.vi.i.i-p1',
      translator: 'Ernest Cushing Richardson (revision)',
    ),
  ],
  'church.npnf2-02': [
    WorkWithin(work: 'tlg2057.tlg002.1st1k-grc1', language: 'grc', place: 'ii.iv.i-p1'),
    WorkWithin(work: 'tlg2048.tlg001.1st1k-grc1', language: 'grc', place: 'iii.vi.i-p1'),
  ],
  'church.npnf2-03': [
    WorkWithin(
      work: 'tlg4089.tlg003.1st1k-grc1',
      language: 'grc',
      place: 'iv.viii.i.i-p1',
      translator: 'Blomfield Jackson',
    ),
  ],
  'church.vatican-i': [
    WorkWithin(
      author: 'Pius IV',
      title: 'Professio fidei Tridentina',
      language: 'la',
      place: 'Professio.1',
    ),
    WorkWithin(
      author: 'Pius IX',
      title: 'Ineffabilis Deus (definition)',
      language: 'la',
      place: 'Ineffabilis.1',
    ),
    WorkWithin(author: 'Pius IX', title: 'Syllabus errorum', language: 'la', place: 'Syllabus.1'),
    WorkWithin(
      author: 'First Vatican Council',
      title: 'Dei Filius',
      language: 'la',
      place: 'DeiFilius.1',
      translator: 'Henry Edward Manning',
    ),
    WorkWithin(
      author: 'First Vatican Council',
      title: 'Pastor aeternus',
      language: 'la',
      place: 'PastorAeternus.1',
      translator: 'Henry Edward Manning',
    ),
  ],
  'church.leo-xiii': [
    WorkWithin(
      author: 'Leo XIII',
      title: "Inscrutabili Dei Consilio",
      place: 'InscrutabiliDeiConsilio.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Quod Apostolici Muneris",
      place: 'QuodApostoliciMuneris.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Aeterni Patris",
      place: 'AeterniPatris.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Arcanum Divinae Sapientiae",
      place: 'ArcanumDivinaeSapientiae.1',
      language: 'la',
    ),
    WorkWithin(author: 'Leo XIII', title: "Humanum Genus", place: 'HumanumGenus.1', language: 'la'),
    WorkWithin(author: 'Leo XIII', title: "Immortale Dei", place: 'ImmortaleDei.1', language: 'la'),
    WorkWithin(
      author: 'Leo XIII',
      title: "Libertas Praestantissimum",
      place: 'LibertasPraestantissimum.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Exeunte Iam Anno",
      place: 'ExeunteIamAnno.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Sapientiae Christianae",
      place: 'SapientiaeChristianae.1',
      language: 'la',
    ),
    WorkWithin(author: 'Leo XIII', title: "Rerum Novarum", place: 'RerumNovarum.1', language: 'la'),
    WorkWithin(
      author: 'Leo XIII',
      title: "Au Milieu des Sollicitudes",
      place: 'AuMilieudesSollicitudes.1',
      language: 'fr',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Quarto Abeunte Saeculo",
      place: 'QuartoAbeunteSaeculo.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Providentissimus Deus",
      place: 'ProvidentissimusDeus.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Praeclara Gratulationis Publicae",
      place: 'PraeclaraGratulationisPublicae.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Longinqua Oceani",
      place: 'LonginquaOceani.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Amantissima Voluntatis",
      place: 'AmantissimaVoluntatis.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Satis Cognitum",
      place: 'SatisCognitum.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Apostolicae Curae",
      place: 'ApostolicaeCurae.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Officiorum ac Munerum",
      place: 'OfficiorumacMunerum.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Divinum Illud Munus",
      place: 'DivinumIlludMunus.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Testem Benevolentiae",
      place: 'TestemBenevolentiae.1',
      language: 'la',
    ),
    WorkWithin(author: 'Leo XIII', title: "Annum Sacrum", place: 'AnnumSacrum.1', language: 'la'),
    WorkWithin(
      author: 'Leo XIII',
      title: "Tametsi Futura Prospicientibus",
      place: 'TametsiFuturaProspicientibus.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Graves de Communi Re",
      place: 'GravesdeCommuniRe.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Letter to the Archbishop of Paris",
      place: 'Paris1900.1',
      language: 'fr',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Letter to Cardinal Gibbons and the American Bishops",
      place: 'Gibbons1902.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Mirae Caritatis",
      place: 'MiraeCaritatis.1',
      language: 'la',
    ),
    WorkWithin(author: 'Leo XIII', title: "Vigilante", place: 'Vigilante.1', language: 'la'),
    WorkWithin(
      author: 'Leo XIII',
      title: "Quae Mari Sinico",
      place: 'QuaeMariSinico.1',
      language: 'la',
    ),
    WorkWithin(
      author: 'Leo XIII',
      title: "Pervenuti all'Anno Vigesimoquinto",
      place: 'PervenutiallAnnoVigesimoquinto.1',
      language: 'it',
    ),
  ],
};
