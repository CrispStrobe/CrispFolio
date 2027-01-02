import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, catalogue, entryOf;

import 'analysis.dart';
import 'library.dart';
import 'mcp.dart' show currentCancellationToken;
import 'models.dart';

/// The most words to learn from. More hardly helps, and takes time and memory.
const _enough = 3000000;

/// Models that add marks. Calibration data, where available, comes from
/// CrispEmbed (docs/diacritics.md). Experimental models require explicit use.
const markModels = [
  MarkModel(
    id: 'marks-arabic',
    title: 'Ichkil 0.3.0 (Arabic diacritization, Q8_0)',
    megabytes: 8,
    language: 'ar',
    licence: 'MIT',
    credit: 'Ichkil 0.3.0 by Maaouia BenHamed, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/ichkil-GGUF/resolve/e34a516ccb4105939ac611bb1b665117f8563358/ichkil-q8_0.gguf',
    sha256: '58512cdcb82777174786fee001cf03a6c81e527369ae2a4328e32a01070f19fd',
    // On WikiNews.
    measured: [
      (0.405, 0.27),
      (0.491, 0.36),
      (0.586, 0.48),
      (0.734, 0.67),
      (0.845, 0.87),
      (0.885, 0.93),
      (0.899, 0.95),
      (0.904, 0.97),
      (0.906, 0.99),
    ],
  ),
  MarkModel(
    id: 'marks-tashkeel',
    title: 'CrispTashkeel (experimental Arabic diacritization, Q8_0)',
    megabytes: 3, // 3,081,536 bytes.
    language: 'ar',
    experimental: true,
    licence: 'CC-BY-4.0',
    credit:
        'CrispTashkeel by CrispStrobe, CC BY 4.0, using al-Mawardi (ClArTTS) and '
        'al-Kulayni (Thaqalayn), experimental, uncalibrated',
    address:
        'https://huggingface.co/cstr/CrispTashkeel-GGUF/resolve/78e7ed684af9add2dd2b4f2e60e8e5fd0ca88d77/arabic-q8_0.gguf',
    sha256: '9f4d5564611149d8f062fb1580c5e6bda22ef7e105ae34f1e5c9408c1c4b73ae',
  ),
  MarkModel(
    id: 'marks-hebrew',
    title: 'Nakdimon 2.0.0 (Modern Hebrew niqqud, F16)',
    megabytes: 16,
    language: 'he',
    licence: 'MIT',
    credit: 'Nakdimon 2.0.0 by Elazar Gershuni and Yuval Pinter, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/nakdimon-GGUF/resolve/0d2ec27da3e5bf3d6d089677f47b925c7dcab85e/nakdimon-f16.gguf',
    sha256: '1a0e012a1fa14826426d8df488f4b3e418024cbfe5eebc9e7952e3ffbad6f5ef',
    // On the test texts of Nakdimon.
    measured: [
      (0.39, 0.25),
      (0.517, 0.38),
      (0.615, 0.5),
      (0.792, 0.75),
      (0.923, 0.93),
      (0.975, 0.98),
      (0.993, 0.99),
    ],
  ),
  MarkModel(
    id: _rulesId,
    title: 'Crisp Diacritics (rules for older Hebrew)',
    megabytes: 3,
    language: 'hbo',
    licence: 'OFL-1.1',
    credit:
        'the rules of Crisp Diacritics by CrispStrobe, SIL Open Font License 1.1, learnt from the '
        'Open Scriptures Hebrew Bible (CC BY 4.0), Project Ben-Yehuda and rabbinic texts',
    address:
        'https://raw.githubusercontent.com/CrispStrobe/crisp-diacritics/'
        'a11400f05418f38a6ef84d5de612cc1216bb9184/dart/lib/assets/hebrew.cdr',
    sha256: '8d6baf456d74c905528ce7dae17632d885ddd7ee7f37f3d9f8e27ea59d48bc52',
    rules: true,
  ),
  MarkModel(
    id: _rabbinicId,
    title: 'rabbinic-hebrew-points (niqqud for the Bible, Mishnah and Talmud, Q8_0)',
    megabytes: 12,
    language: 'he',
    licence: 'CC-BY-4.0',
    credit:
        'Rabbinic Hebrew points by CrispStrobe, CC BY 4.0, trained on the Leningrad Codex, the '
        'Mishnah after the Kaufmann manuscript, Rashi, the Jerusalem Talmud edited by Heinrich W. '
        'Guggenheimer (CC BY), editions of Metsudah Publications (CC BY) and works from Project '
        'Ben-Yehuda',
    address:
        'https://huggingface.co/cstr/rabbinic-hebrew-points-GGUF/resolve/'
        '97ed83be54c3f01ae33c7033c04687f899fcc6aa/rabbinic-hebrew-points-q8_0.gguf',
    sha256: '924752967bc2a6f9c59b31f0be97e69aa650cd10e89ee8aeea67a2005e7f9ec5',
    surer: true,
    overRules: 0.8,
  ),
  MarkModel(
    id: 'marks-older-hebrew',
    title: 'older-hebrew-points (Biblical/Mishnaic niqqud, Q8_0)',
    megabytes: 12,
    language: 'hbo',
    licence: 'MIT',
    credit:
        'Older Hebrew points by CrispStrobe, MIT, trained on the Leningrad Codex and the '
        'Mishnah after the Kaufmann manuscript',
    address:
        'https://huggingface.co/cstr/older-hebrew-points-GGUF/resolve/'
        'f44e8a5d7c8bd292678ea368f148bf9b946cb379/older-hebrew-points-q8_0.gguf',
    sha256: 'd97b42cc2bece08d7e9294be6bea2d31bff37f13c5dc7ccfc7fd3df68ce4212b',
    surer: true,
    outdated: true,
  ),
  MarkModel(
    id: 'marks-greek',
    title: 'ancient-greek-accents (polytonic diacritics, Q8_0)',
    megabytes: 12,
    language: 'grc',
    licence: 'CC-BY-SA-4.0',
    credit:
        'Ancient Greek accents by CrispStrobe, CC BY-SA 4.0, trained on the Greek works of the '
        'Perseus Digital Library',
    address:
        'https://huggingface.co/cstr/ancient-greek-accents-GGUF/resolve/'
        '9a29d948430c5230a50f5dfeb956c0ff7f11bdea/ancient-greek-accents-q8_0.gguf',
    sha256: '35bdd39f328874639b13eab1ed8fab58f7e0f84fa2789946c035f1b7092ee5ad',
    surer: true,
  ),
];

/// An explicit reading of the installed Niqqud Noto rules. Both profiles
/// refer to the same download. Ordinary Hebrew never selects ss06 by default.
final mishnahRules = _kaufmann(markModels.singleWhere((m) => m.id == 'marks-older-hebrew-rules'));

MarkModel _kaufmann(MarkModel base) => MarkModel(
  id: base.id,
  title: 'Kaufmann Mishnah readings',
  language: base.language,
  megabytes: base.megabytes,
  licence: base.licence,
  address: base.address,
  sha256: base.sha256,
  credit: "${base.credit}, with Dan Be’eri’s Kaufmann Mishnah readings (ss06)",
  rules: true,
  mishnah: true,
);

/// A library that can ask a [MarkModel].
abstract interface class MarkingLibrary implements Library {
  Set<String> get installedModels;

  /// For each text the reading of each of its words, with the share that the
  /// model itself gives. [readMarks] gives shares that mean the same for all.
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts);
}

/// For each text what [model] reads for each of its words, and how likely each
/// reading is right. A [helper] reads the words that it is sure of, see [helperOf].
Future<List<List<Reading>>> readMarks(
  MarkingLibrary library,
  MarkModel model,
  List<String> texts, {
  MarkModel? helper,
}) async {
  // Both at once, but in a browser each would take all of its workers.
  const inBrowser = bool.fromEnvironment('dart.library.js_interop');
  final first = library.mark(model, texts);
  if (inBrowser && helper != null) await first;
  final [own, ...others] = await Future.wait([
    first,
    if (helper != null) library.mark(helper, texts),
  ]);
  final read = [
    for (final words in own) [for (final r in words) model.judged(r)],
  ];
  if (helper != null) takeSure(read, others.single, helper.overRules!);
  return read;
}

/// Puts into [read] those readings of [others] whose least certain letter has at
/// least the share [sure].
void takeSure(List<List<Reading>> read, List<List<Reading>> others, double sure) {
  for (final (i, words) in others.indexed) {
    for (final (k, r) in words.indexed) {
      if ((r.weakest ?? r.share) < sure) continue;
      read[i][k] = Reading(
        r.text,
        r.share,
        weakest: r.weakest,
        letterScores: r.letterScores,
        others: r.others,
        agreed: compose(r.text) == compose(read[i][k].text),
      );
    }
  }
}

/// The installed model that knows some words of [language] better than [model],
/// if that has rules. Both together are right more often than either. Kaufmann
/// readings are asked for as they are. The rules contain the Bible, and need no help with it.
MarkModel? helperOf(Library library, MarkModel? model, String language) =>
    model == null ||
        !model.rules ||
        model.mishnah ||
        language.split('-').first == 'hbo' ||
        library is! MarkingLibrary
    ? null
    : markModelsFor(
        language,
      ).where((m) => m.overRules != null && library.installedModels.contains(m.id)).firstOrNull;

/// The models for [language], the likeliest first, see docs/DESIGN.md. For Hebrew
/// the rules come first, and the model for rabbinic Hebrew helps them ([helperOf]).
/// For the Aramaic of the Talmuds it is better without them. It is also better for the
/// Bible than the older model, which is used where that alone is here. That for modern Hebrew
/// is not used for the Bible, where it makes more mistakes than the texts alone. The
/// texts in `he` that folio offers are rabbinic or of the Haskalah, and it is the worst for
/// both, so it comes last for them.
Iterable<MarkModel> markModelsFor(String language) {
  final wanted = switch (language.split('-').first) {
    'ara' => 'ar',
    'heb' => 'he',
    final other => other,
  };
  final rules = markModels.where((m) => m.language == 'hbo' && m.rules);
  final rabbinic = markModels.where((m) => m.overRules != null);
  return [
    if (wanted == 'he' || wanted == 'hbo') ...[...rules, ...rabbinic],
    if (wanted == 'arc') ...[...rabbinic, ...rules],
    if (const {'he', 'arc', 'hbo'}.contains(wanted))
      for (final m in markModels)
        if (m.language == 'hbo' && !m.rules) m,
    for (final m in markModels)
      if (m.language == wanted && wanted != 'hbo' && m.overRules == null) m,
  ];
}

/// The preferred installed, non-experimental model for [language], if any.
MarkModel? markModelFor(Library library, String language) => library is! MarkingLibrary
    ? null
    : markModelsFor(
        language,
      ).where((m) => !m.experimental && library.installedModels.contains(m.id)).firstOrNull;

/// What a model reads in each passage of a text, word by word.
typedef ModelReadings = ({
  String readBy,
  bool surer,
  bool rules,
  bool overrules,
  List<List<Reading>> passages,
});

/// Asks [model] about every passage of [pack], in parts so that [onProgress]
/// can tell how far it is. Stops between two parts if the work is cancelled.
Future<ModelReadings> readByModel(
  MarkingLibrary library,
  MarkModel model,
  Pack pack, {
  MarkModel? helper,
  void Function(double done)? onProgress,
}) async {
  final passages = <List<Reading>>[];
  final part = <String>[];
  // Rules take longer to open than to read this much, a model does not.
  final most = model.rules && helper == null ? 60000 : 10000;
  var letters = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    part.add(pack.text(pack.start(p), pack.end(p)));
    letters += part.last.length;
    if (letters < most && p + 1 < pack.passageCount) continue;
    passages.addAll(await readMarks(library, model, part, helper: helper));
    currentCancellationToken()?.throwIfCancelled();
    onProgress?.call(passages.length / pack.passageCount);
    part.clear();
    letters = 0;
  }
  return (
    readBy: _readBy(model, helper),
    surer: model.surer,
    rules: model.rules,
    overrules: model.overrules,
    passages: passages,
  );
}

final _markers = Expando<Map<String, (Marker, List<PackInfo>, int)>>();

/// Biblical and later Hebrew and the Aramaic of the Talmuds help each other.
String _group(String language) => switch (language.split('-').first) {
  'hbo' || 'he' || 'heb' || 'arc' => 'hbo',
  'ar' || 'ara' => 'ar',
  final other => other,
};

/// The Jerusalem Talmud is pointed, the Babylonian Talmud is not. Shabbat is its longest tractate.
const _aramaic = 'sefaria.yerushalmi.shabbat';

/// As in the collection, whose list only loads with a wait.
const _aramaicTicket =
    'sefaria\tsefaria.yerushalmi.shabbat\t'
    'arc\t'
    '500\t'
    '\t'
    'Jerusalem Talmud, Shabbat\t'
    'edition by Heinrich W. Guggenheimer. Berlin, De Gruyter, 1999-2015\t'
    'Talmud/Yerushalmi/Seder%20Moed/Jerusalem%20Talmud%20Shabbat/Hebrew/The%20Jerusalem%20Talmud%2C%20edition%20by%20Heinrich%20W.%20Guggenheimer.%20Berlin%2C%20De%20Gruyter%2C%201999-2015.json\t'
    'CC-BY-4.0\t'
    'Heinrich W. Guggenheimer, De Gruyter, by way of Sefaria, CC BY 4.0';

/// Rabbinic prose with marks, the best of six for Rashi, see docs/DESIGN.md.
/// Nobody says who pointed it.
const _proseTicket =
    'sefaria-vocalized\t'
    'sefaria-vocalized.sefer-hachinukh\t'
    'he\t'
    '3868\t'
    'Anonymous (Sefer HaChinukh)\t'
    'Sefer HaChinukh\t'
    'ספר החינוך · Sefaria Vocalized Edition\t'
    'authors/sefer-hachinukh/works/sefer-hachinukh/sefaria-vocalized/he-json.json|41a02454e53ebdc0c9c3363b2da75a7bca436069746629eda8952c1741297475|Halakhah/Sifrei%20Mitzvot/Sefer%20HaChinukh/Hebrew/Sefaria%20Vocalized%20Edition.json\t'
    'CC0-1.0\t'
    'Anonymous (Sefer HaChinukh), Sefer HaChinukh, Sefaria Vocalized Edition, via Sefaria, CC0, https://www.sefaria.org';

/// What helps most after that: the pointed commentary with the most different words.
/// Nobody says who pointed this either.
const _commentaryTicket =
    'bible-commentaries\t'
    'bible-commentaries.or-hachaim\t'
    'he\t'
    '7425\t'
    'Hayyim ibn Attar\t'
    'Or HaChaim on the Torah\t'
    'Sefaria: Sefaria Vocalized Edition\t'
    'GEN=Tanakh/Acharonim%20on%20Tanakh/Or%20HaChaim/Torah/Or%20HaChaim%20on%20Genesis/Hebrew/Sefaria%20Vocalized%20Edition.json|'
    'EXO=Tanakh/Acharonim%20on%20Tanakh/Or%20HaChaim/Torah/Or%20HaChaim%20on%20Exodus/Hebrew/Sefaria%20Vocalized%20Edition.json|'
    'LEV=Tanakh/Acharonim%20on%20Tanakh/Or%20HaChaim/Torah/Or%20HaChaim%20on%20Leviticus/Hebrew/Sefaria%20Vocalized%20Edition.json|'
    'NUM=Tanakh/Acharonim%20on%20Tanakh/Or%20HaChaim/Torah/Or%20HaChaim%20on%20Numbers/Hebrew/Sefaria%20Vocalized%20Edition.json|'
    'DEU=Tanakh/Acharonim%20on%20Tanakh/Or%20HaChaim/Torah/Or%20HaChaim%20on%20Deuteronomy/Hebrew/Sefaria%20Vocalized%20Edition.json\t'
    'CC0-1.0\t'
    'Sefaria, https://www.sefaria.org\t'
    'commentary';

/// What to download for each language if nothing with marks is installed. The
/// Mishnah spells and marks more like later Hebrew than the Bible does.
const _advice = {'hbo': 'wlc', 'he': 'mishnah', 'arc': _aramaic, 'ar': 'vandyck', 'grc': 'sblgnt'};

String? _advised(String language) =>
    _advice[language.split('-').first] ?? _advice[_group(language)];

/// The installed texts that can have the marks for a text in [language]: those
/// named in [from], or all of the language except [but].
List<String> markSources(Library library, String language, {List<String>? from, String? but}) => [
  ...?from,
  if (from == null)
    for (final p in library.packs)
      if (p.id != but &&
          // What a reader chose counts anywhere.
          (const {'bible', 'plain', 'commentary'}.contains(p.references) || hasAddedMarks(p)) &&
          _group(p.language) == _group(language))
        p.id,
]..sort();

/// To be called after a reader chose a reading in a text of [library].
void forgetMarkers(Library library) => _markers[library] = null;

/// Learns from the texts [wanted]. Returns also what was learnt from, and how
/// many texts were left out because there were enough. There may be nothing to
/// learn from if a model does the work, which [optional] tells.
Future<(Marker, List<PackInfo>, int)> markerFor(
  Library library,
  String language,
  List<String> wanted, {
  bool optional = false,
}) async {
  final known = _markers[library] ??= {};
  final key = '$language ${wanted.join(' ')}';
  if (known[key] case final found?) return found;
  final packs = <Pack>[];
  for (final id in wanted) {
    packs.add(await library.open(id));
  }
  final learnt = _learn(language, packs, optional: optional);
  if (learnt.$2.isEmpty) return learnt;
  known.clear(); // One is enough to keep: they are large.
  return known[key] = learnt;
}

(Marker, List<PackInfo>, int) _learn(String language, List<Pack> sources, {bool optional = false}) {
  final marker = Marker(language), used = <PackInfo>[];
  var left = 0;
  for (final pack in sources) {
    final taught = teachChosen(marker, pack);
    if (taught > 0) used.add(pack.info);
    if (marker.words >= _enough) {
      if (taught == 0) left++;
      continue;
    }
    final before = marker.words;
    for (var p = 0; p < pack.passageCount; p++) {
      marker.learn(pack.text(pack.start(p), pack.end(p)));
    }
    if (marker.words > before && taught == 0) used.add(pack.info);
  }
  if (used.isEmpty && !optional) {
    // Of words that were typed, only the script is known.
    final advice = language == 'he'
        ? 'wlc mishnah sefaria-vocalized.sefer-hachinukh'
        : _advised(language);
    throw UserError(
      'There is no text with marks to learn from'
      '${sources.isEmpty ? '' : ' among ${sources.map((s) => s.info.id).join(', ')}'}.'
      '${advice == null ? '' : ' Try: folio get $advice'}',
    );
  }
  return (marker, used, left);
}

/// The language of [text] by its script, for text without marks.
String languageToMark(String text) {
  int count(String script) => RegExp('\\p{Script=$script}', unicode: true).allMatches(text).length;
  final found = {
    'he': count('Hebrew'),
    'ar': count('Arabic'),
    'grc': count('Greek'),
  }.entries.reduce((a, b) => b.value > a.value ? b : a);
  if (found.value == 0) {
    throw UserError('Marks can be added to Hebrew, Arabic and Ancient Greek only');
  }
  return found.key;
}

const _marksBy = 'A program added the vowel points or accents: ';

/// Whether a program added marks to [text], which are in layers of their own.
bool hasAddedMarks(PackInfo text) => marksNotes(text).isNotEmpty;

/// What a text says of the marks that a program added to it.
Iterable<String> marksNotes(PackInfo text) => text.notes.where((n) => n.startsWith(_marksBy));

/// Whether a program added the marks of [text] without the help of [model], or
/// before it was measured how often what this says is right.
bool isMarkedWithout(PackInfo text, MarkModel model, {MarkModel? helper}) =>
    hasAddedMarks(text) && !marksNotes(text).any((n) => n.contains(_readBy(model, helper)));

String _readBy(MarkModel model, MarkModel? helper) =>
    'read by ${model.credit}${helper == null ? '' : ', and ${helper.credit}'}${model.measured.isEmpty ? '' : ', with measured certainty'}.';

/// The score of a model suggestion without calibration is stored as zero
/// for compatibility with the marks layer. Suppress the percentage in readers.
bool isUncalibratedMark(PackInfo text, AddedMarks mark) =>
    mark.byModel &&
    mark.share == 0 &&
    markModelsFor(
      text.language,
    ).any((m) => m.uncalibrated && !isMarkedWithout(text, m) && hasAddedMarks(text));

final Map<String, CatalogueEntry> _marksCatalogueById = () {
  final wanted = _advice.values.toSet();
  final out = <String, CatalogueEntry>{};
  for (final e in catalogue) {
    final id = e.info().id;
    if (wanted.contains(id)) out.putIfAbsent(id, () => e);
  }
  return out;
}();

/// What can be downloaded to learn the marks for [text] from.
CatalogueEntry? marksFor(PackInfo text) {
  var id = hasOptionalMarks(text.language) ? _advised(text.language) : null;
  if (id == _aramaic) {
    final entry = entryOf(_aramaicTicket);
    // Browsers may not download it. The Bible has some Aramaic, too.
    if (!const bool.fromEnvironment('dart.library.js_interop') || !entry.closedToBrowsers) {
      return entry;
    }
    id = _advice['hbo'];
  }
  return id == null ? null : _marksCatalogueById[id];
}

/// Further texts for [text], from which more words are learnt than from that of
/// [marksFor] alone, the most helpful first. Browsers may not download each.
List<CatalogueEntry> moreMarksFor(PackInfo text) => [
  if (text.language.split('-').first == 'he' && hasOptionalMarks(text.language))
    for (final ticket in const [_proseTicket, _commentaryTicket])
      if (entryOf(ticket) case final entry
          when entry.info().id != text.id &&
              (!const bool.fromEnvironment('dart.library.js_interop') || !entry.closedToBrowsers))
        entry,
];

/// How many of 100 words came out right in a test, by what was there besides the
/// texts of [marksFor]: nothing, or models and further texts by their ids, in the
/// order of [marksGain]. See docs/DESIGN.md for the texts.
const _measured = {
  'he': {
    '': 69,
    _rulesId: 80,
    _rabbinicId: 81,
    '$_rulesId $_rabbinicId': 83,
    _proseId: 76,
    '$_rulesId $_proseId': 81,
    '$_rabbinicId $_proseId': 82,
    '$_rulesId $_rabbinicId $_proseId': 83,
    _commentaryId: 78,
    '$_rulesId $_commentaryId': 81,
    '$_rabbinicId $_commentaryId': 83,
    '$_rulesId $_rabbinicId $_commentaryId': 83,
    '$_proseId $_commentaryId': 79,
    '$_rulesId $_proseId $_commentaryId': 82,
    '$_rabbinicId $_proseId $_commentaryId': 83,
    '$_rulesId $_rabbinicId $_proseId $_commentaryId': 84,
  },
  'arc': {'': 75, _rulesId: 76, _rabbinicId: 82, '$_rulesId $_rabbinicId': 82},
  'hbo': {'': 73, _rabbinicId: 78, 'marks-older-hebrew': 77, '$_rabbinicId marks-older-hebrew': 78},
  'ar': {'': 84, 'marks-arabic': 91},
  'grc': {'': 88, 'marks-greek': 98},
};
const _rulesId = 'marks-older-hebrew-rules', _rabbinicId = 'marks-rabbinic-hebrew';
const _proseId = 'sefaria-vocalized.sefer-hachinukh';
const _commentaryId = 'bible-commentaries.or-hachaim';

/// How many of 100 words came out right in a test without the model or text [id],
/// and how many with it, beside what else is here by [has]. Null where this was
/// not measured, or where [id] made no difference.
({int without, int withIt})? marksGain(PackInfo text, String id, bool Function(String id) has) {
  final language = switch (text.language.split('-').first) {
    'heb' => 'he',
    'ara' => 'ar',
    final other => other,
  };
  final measured = _measured[language];
  if (measured == null) return null;
  String key(bool Function(String id) there) => const [
    _rulesId,
    _rabbinicId,
    _proseId,
    _commentaryId,
    'marks-older-hebrew',
    'marks-arabic',
    'marks-greek',
  ].where((i) => measured.containsKey(i) && there(i)).join(' ');
  final without = measured[key((i) => i != id && has(i))];
  final withIt = measured[key((i) => i == id || has(i))];
  return without == null || withIt == null || withIt <= without
      ? null
      : (without: without, withIt: withIt);
}

/// Whether the marks of [text] were added before [source] was there to learn from.
bool isMarkedBefore(PackInfo text, PackInfo source) =>
    hasAddedMarks(text) &&
    !marksNotes(text).any((n) => n.contains(source.title) || _notAllNamed.hasMatch(n));
final _notAllNamed = RegExp(r' and \d+ more\.');

/// [text] with the marks that its writing leaves out, in layers of their own,
/// learnt from [sources].
Uint8List withMarks(Uint8List text, List<Uint8List> sources, {ModelReadings? model}) =>
    addMarks(Pack.open(text), sources.map(Pack.open).toList(), model: model);

/// [text] with another reading of some words. [choice] is `[tokens, reading]` as
/// JSON, see [withReading].
Uint8List withChosenReading(Uint8List text, Uint8List choice) {
  final [tokens as List, reading as String] = jsonDecode(utf8.decode(choice)) as List;
  return withReading(Pack.open(text), tokens.cast(), reading);
}

/// What a reader chose in a text, to keep it as JSON.
List<Object?> choicesToJson(List<ChosenReading> chosen) => [
  for (final c in chosen) [c.ref, c.word, c.nth, c.reading],
];

/// [text], to which marks were added anew, with what a reader chose before, as
/// JSON of [choicesToJson].
Uint8List withKeptChoices(Uint8List text, Uint8List choices) {
  final kept = [
    for (final c in jsonDecode(utf8.decode(choices)) as List)
      if (c case [final String ref, final String word, final int nth, final String reading])
        (ref: ref, word: word, nth: nth, reading: reading),
  ];
  return withChosenReadings(Pack.open(text), kept) ?? text;
}

/// [pack] with the marks that its writing leaves out, in layers of their own,
/// learnt from [sources]. What stands there with the same words gives its marks.
/// Words that the sources leave in doubt are read as [model] has them.
Uint8List addMarks(Pack pack, List<Pack> sources, {ModelReadings? model}) {
  final info = pack.info, language = info.language;
  final (marker, used, _) = _learn(language, sources, optional: model != null);
  // What a reader chose here serves the other places, too.
  teachChosen(marker, pack);
  final quoted = <Pack>{};
  final scores = List.filled(pack.tokenCount, '');
  final found = markWords(
    pack,
    marker,
    sources,
    onQuoted: quoted.add,
    onScored: (t, value) => scores[t] = value,
    model: model?.passages,
    surer: model?.surer ?? false,
    rules: model?.rules ?? false,
    overrules: model?.overrules ?? false,
  );
  // What a reader has chosen stays.
  if (pack.layer(marksLayer) case final before?) {
    final shown = pack.layer(markedLayer)!;
    for (var t = 0; t < pack.tokenCount; t++) {
      if (!before.value(t).startsWith('!')) continue;
      scores[t] = '';
      found.marks[t] = before.value(t);
      found.marked[t] = shown.value(t);
    }
  }
  // To learn how words are marked copies nothing. To take whole stretches does.
  var licence = info.licence, attribution = info.attribution;
  for (final q in quoted) {
    licence = stricterLicence(licence, q.info.licence);
    if (!attribution.contains(q.info.attribution)) {
      attribution = '$attribution; marks: ${q.info.attribution}';
    }
  }
  final titles = [for (final u in used) u.edition == null ? u.title : '${u.title}, ${u.edition}'];
  final builder =
      PackBuilder.from(
          pack,
          info: PackInfo.fromJson({
            ...info.toJson(),
            'licence': licence.id,
            'attribution': attribution,
            'notes': [
              for (final n in info.notes)
                if (!n.startsWith(_marksBy)) n,
              [
                if (used.isNotEmpty)
                  '${_marksBy}learnt from ${titles.take(8).join('; ')}'
                      '${titles.length > 8 ? ' and ${titles.length - 8} more' : ''}.',
                if (model != null)
                  '${used.isEmpty ? _marksBy : 'Words in doubt are '}${model.readBy}',
                'Expect errors.',
              ].join(' '),
            ],
          }),
        )
        ..layer(markedLayer, found.marked)
        ..layer(marksLayer, found.marks);
  if (scores.any((s) => s.isNotEmpty) || pack.layer(markScoreLayer) != null) {
    builder.layer(markScoreLayer, scores);
  }
  return builder.build();
}
