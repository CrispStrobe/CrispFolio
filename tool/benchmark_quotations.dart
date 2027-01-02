/// Deterministic held-out commentary quotation precision/recall benchmark
/// harness (`SCH-05`).
///
/// Usage:
///   dart run tool/benchmark_quotations.dart [--min-tokens 4] [--json]
///   dart run tool/benchmark_quotations.dart --citing a.folio --source b.folio --gold gold.json
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

Pack _buildPack({
  required String id,
  required String title,
  required String language,
  required Map<String, String> passages,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Held-out benchmark fixture ($id)',
      source: 'local-benchmark',
      references: 'numbers',
    ),
  );
  for (final MapEntry(:key, :value) in passages.entries) {
    b.passage(key);
    final words = value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

/// Built-in held-out 4-tradition commentary panels (Latin, Greek, Hebrew,
/// Arabic) including short boilerplate distractors that must NOT be flagged
/// at `minSharedTokens >= 4`.
List<QuotationBenchmarkPanel> builtInHeldOutPanels() {
  // 1. Latin scholastic commentary citing Vulgate & Aristotle.
  final laSource = _buildPack(
    id: 'la-src',
    title: 'Latin Source Passages',
    language: 'la',
    passages: const {
      '1': 'In principio creavit Deus caelum et terram.',
      '2': 'Omnes homines natura scire desiderant signum autem est sensuum dilectio.',
      '3': 'Hoc autem dicendum est quod veritas est adaequatio rei et intellectus.',
    },
  );
  final laComm = _buildPack(
    id: 'la-comm',
    title: 'Latin Scholastic Commentary',
    language: 'la',
    passages: const {
      'q1': 'Ut dicit Scriptura in principio creavit Deus caelum et terram circa initium.',
      'q2': 'Sicut ait Philosophus omnes homines natura scire desiderant in primo Metaphysicae.',
      'q3': 'Negative control: in principio dixit magister quaestionem aliam sine citatione.',
    },
  );

  // 2. Greek patristic commentary citing Gospel / LXX (with accent/case shifts).
  final grcSource = _buildPack(
    id: 'grc-src',
    title: 'Greek Source Passages',
    language: 'grc',
    passages: const {
      '1': 'Ἐν ἀρχῇ ἦν ὁ λόγος καὶ ὁ λόγος ἦν πρὸς τὸν θεόν.',
      '2': 'Μακάριοι οἱ πτωχοὶ τῷ πνεύματι ὅτι αὐτῶν ἐστιν ἡ βασιλεία.',
    },
  );
  final grcComm = _buildPack(
    id: 'grc-comm',
    title: 'Greek Patristic Homily',
    language: 'grc',
    passages: const {
      'h1': 'Ὁ εὐαγγελιστὴς φησὶν εν αρχη ην ο λογος και ο λογος ην προς τον θεον σαφῶς.',
      'h2': 'Παράδειγμα ἄσχετον ἐν ἀρχῇ μὲν λέγει ὁ διδάσκαλος περὶ ἄλλων.',
    },
  );

  // 3. Medieval Hebrew commentary (unpointed) citing pointed Tanakh.
  final heSource = _buildPack(
    id: 'he-src',
    title: 'Pointed Tanakh Excerpt',
    language: 'hbo',
    passages: const {
      '1': 'בְּרֵאשִׁית בָּרָא אֱלֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ',
      '2': 'שְׁמַע יִשְׂרָאֵל יְהוָה אֱלֹהֵינוּ יְהוָה אֶחָד',
    },
  );
  final heComm = _buildPack(
    id: 'he-comm',
    title: 'Unpointed Medieval Commentary',
    language: 'he',
    passages: const {
      'c1': 'כמו שכתוב בתורה בראשית ברא אלהים את השמים ואת הארץ ודרשו רבותינו.',
      'c2': 'וכן נאמר בפסוק שמע ישראל יהוה אלהינו יהוה אחד להורות על היחוד.',
      'c3': 'הערה כללית בראשית דברי המחבר על עניין אחר לגמרי.',
    },
  );

  // 4. Classical Arabic commentary (unvocalized) citing vocalized Quran.
  final arSource = _buildPack(
    id: 'ar-src',
    title: 'Vocalized Arabic Source',
    language: 'ar',
    passages: const {
      '1': 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
      '2': 'قُلْ هُوَ اللَّهُ أَحَدٌ اللَّهُ الصَّمَدُ لَمْ يَلِدْ وَلَمْ يُولَدْ',
    },
  );
  final arComm = _buildPack(
    id: 'ar-comm',
    title: 'Unvocalized Arabic Tafsir',
    language: 'ar',
    passages: const {
      't1': 'قال المفسر في قوله تعالى الحمد لله رب العالمين إشارة إلى كمال النعمة.',
      't2': 'واستدل بقوله قل هو الله أحد الله الصمد لم يلد ولم يولد على التوحيد.',
      't3': 'وهذه مقدمة بسم الله ثم كلام آخر لا يقتبس الآية.',
    },
  );

  return [
    QuotationBenchmarkPanel(
      name: 'latin-scholastic',
      language: 'la',
      citing: laComm,
      source: laSource,
      gold: const [
        QuotationGold(
          citingEditionId: 'la-comm',
          citingRef: 'q1',
          sourceEditionId: 'la-src',
          sourceRef: '1',
          citingStart: 3,
          citingEnd: 10,
          sourceStart: 0,
          sourceEnd: 7,
        ),
        QuotationGold(
          citingEditionId: 'la-comm',
          citingRef: 'q2',
          sourceEditionId: 'la-src',
          sourceRef: '2',
          citingStart: 3,
          citingEnd: 8,
          sourceStart: 0,
          sourceEnd: 5,
        ),
      ],
    ),
    QuotationBenchmarkPanel(
      name: 'greek-patristic',
      language: 'grc',
      citing: grcComm,
      source: grcSource,
      gold: const [
        QuotationGold(
          citingEditionId: 'grc-comm',
          citingRef: 'h1',
          sourceEditionId: 'grc-src',
          sourceRef: '1',
          citingStart: 3,
          citingEnd: 15,
          sourceStart: 0,
          sourceEnd: 12,
        ),
      ],
    ),
    QuotationBenchmarkPanel(
      name: 'hebrew-commentary',
      language: 'hbo',
      citing: heComm,
      source: heSource,
      gold: const [
        QuotationGold(
          citingEditionId: 'he-comm',
          citingRef: 'c1',
          sourceEditionId: 'he-src',
          sourceRef: '1',
          citingStart: 3,
          citingEnd: 10,
          sourceStart: 0,
          sourceEnd: 7,
        ),
        QuotationGold(
          citingEditionId: 'he-comm',
          citingRef: 'c2',
          sourceEditionId: 'he-src',
          sourceRef: '2',
          citingStart: 3,
          citingEnd: 9,
          sourceStart: 0,
          sourceEnd: 6,
        ),
      ],
    ),
    QuotationBenchmarkPanel(
      name: 'arabic-tafsir',
      language: 'ar',
      citing: arComm,
      source: arSource,
      gold: const [
        QuotationGold(
          citingEditionId: 'ar-comm',
          citingRef: 't1',
          sourceEditionId: 'ar-src',
          sourceRef: '1',
          citingStart: 5,
          citingEnd: 9,
          sourceStart: 4,
          sourceEnd: 8,
        ),
        QuotationGold(
          citingEditionId: 'ar-comm',
          citingRef: 't2',
          sourceEditionId: 'ar-src',
          sourceRef: '2',
          citingStart: 2,
          citingEnd: 12,
          sourceStart: 0,
          sourceEnd: 10,
        ),
      ],
    ),
  ];
}

List<QuotationGold> _loadGoldJson(String path, String citingId, String sourceId) {
  final raw = jsonDecode(File(path).readAsStringSync());
  if (raw is! List) {
    throw const FormatException('Gold file must be a JSON array of quotation pair objects');
  }
  return [
    for (final item in raw)
      if (item is Map<String, Object?>)
        QuotationGold(
          citingEditionId: (item['citingEditionId'] as String? ?? citingId).trim(),
          citingRef: (item['citingRef'] as String? ?? '').trim(),
          sourceEditionId: (item['sourceEditionId'] as String? ?? sourceId).trim(),
          sourceRef: (item['sourceRef'] as String? ?? '').trim(),
          citingStart: (item['citingStart'] as num?)?.toInt(),
          citingEnd: (item['citingEnd'] as num?)?.toInt(),
          sourceStart: (item['sourceStart'] as num?)?.toInt(),
          sourceEnd: (item['sourceEnd'] as num?)?.toInt(),
        ),
  ];
}

void main(List<String> args) {
  var minTokens = 4;
  var asJson = false;
  String? citingPath;
  String? sourcePath;
  String? goldPath;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--json') {
      asJson = true;
    } else if (arg == '--min-tokens' && i + 1 < args.length) {
      minTokens = int.parse(args[++i]);
    } else if (arg == '--citing' && i + 1 < args.length) {
      citingPath = args[++i];
    } else if (arg == '--source' && i + 1 < args.length) {
      sourcePath = args[++i];
    } else if (arg == '--gold' && i + 1 < args.length) {
      goldPath = args[++i];
    } else if (arg == '--help' || arg == '-h') {
      stdout.writeln(
        'Usage: dart run tool/benchmark_quotations.dart '
        '[--min-tokens N] [--json] [--citing A.folio --source B.folio --gold gold.json]',
      );
      return;
    }
  }

  final List<QuotationBenchmarkPanel> panels;
  if (citingPath != null && sourcePath != null && goldPath != null) {
    final citing = Pack.open(File(citingPath).readAsBytesSync());
    final source = Pack.open(File(sourcePath).readAsBytesSync());
    panels = [
      QuotationBenchmarkPanel(
        name: '${citing.info.id}->${source.info.id}',
        language: source.info.language,
        citing: citing,
        source: source,
        gold: _loadGoldJson(goldPath, citing.info.id, source.info.id),
      ),
    ];
  } else {
    panels = builtInHeldOutPanels();
  }

  final report = runQuotationBenchmark(panels, minSharedTokens: minTokens);
  if (asJson) {
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(report.toJson()));
    return;
  }

  stdout.writeln('SCH-05 Quotation Benchmark (minSharedTokens=$minTokens)');
  for (final panel in report.panels) {
    final e = panel.evaluation;
    stdout.writeln(
      '  ${panel.name} (${panel.language}): '
      'P=${(e.precision * 100).toStringAsFixed(1)}% '
      'R=${(e.recall * 100).toStringAsFixed(1)}% '
      'F1=${(e.f1 * 100).toStringAsFixed(1)}% '
      'span=${(e.spanAccuracy * 100).toStringAsFixed(1)}% '
      '(TP=${e.truePositives} FP=${e.falsePositives} FN=${e.falseNegatives} '
      'unreviewed=${e.unreviewedCount})',
    );
  }
  final agg = report.aggregate;
  stdout.writeln(
    'Aggregate: '
    'P=${(agg.precision * 100).toStringAsFixed(1)}% '
    'R=${(agg.recall * 100).toStringAsFixed(1)}% '
    'F1=${(agg.f1 * 100).toStringAsFixed(1)}% '
    'span=${(agg.spanAccuracy * 100).toStringAsFixed(1)}% '
    '(TP=${agg.truePositives} FP=${agg.falsePositives} FN=${agg.falseNegatives} '
    'unreviewed=${agg.unreviewedCount})',
  );
}
