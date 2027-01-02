import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Selected scholarly glossary of traditional Arabic grammar (*iʿrāb*)
/// dependency labels used in EQTB (Enhanced Quranic Treebank) and QAC.
const Map<String, ({String arabic, String english})> eqtbIrabGlossary = {
  'SUBJ': (arabic: 'مبتدأ / فاعل', english: 'Subject (nominal mubtadaʾ or verbal fāʿil)'),
  'PRED': (arabic: 'خبر', english: 'Predicate (ḫabar)'),
  'OBJ': (arabic: 'مفعول به', english: 'Direct object (mafʿūl bihi)'),
  'MUD': (arabic: 'مضاف إليه', english: 'Genitive construct complement (muḍāf ilayhi)'),
  'ADJ': (arabic: 'نعت / صفة', english: 'Adjectival modifier (naʿt / ṣifa)'),
  'HAL': (arabic: 'حال', english: 'Circumstantial accusative (ḥāl)'),
  'TMYZ': (arabic: 'تمييز', english: 'Specification accusative (tamyīz)'),
  'BDL': (arabic: 'بدل', english: 'Appositive / permutation (badal)'),
  'TWD': (arabic: 'توكيد', english: 'Corroboration / emphasis (tawkīd)'),
  'CONJ': (arabic: 'معطوف', english: 'Coordinated conjunct (maʿṭūf)'),
  'PP': (arabic: 'جار ومجرور', english: 'Prepositional phrase (ǧārr wa-maǧrūr)'),
  'SIL': (arabic: 'صلة الموصول', english: 'Relative clause complement (ṣilat al-mawṣūl)'),
  'COND': (arabic: 'شرط', english: 'Conditional protasis (šarṭ)'),
  'RSLT': (arabic: 'جواب الشرط', english: 'Conditional apodosis (ǧawāb al-šarṭ)'),
  'EXC': (arabic: 'مستثنى', english: 'Exceptive complement (mustaṯnā)'),
  'VOC': (arabic: 'منادى', english: 'Vocative (munādā)'),
  'NEG': (arabic: 'نفي', english: 'Negation particle (nafy)'),
  'TAQDIR': (arabic: 'تقدير / محذوف', english: 'Implicit / elided virtual element (taqdīr)'),
  'ROOT': (arabic: 'جملة رئيسة', english: 'Sentence / clause root'),
};

/// Sniffs an EQTB (Enhanced Quranic Treebank) CoNLL-X file:
/// Plain numeric sentence IDs also occur in ordinary CoNLL-U. Require an
/// explicit Quranic ID (such as `# sent_id = Q1:1`) or EQTB
/// traditional *iʿrāb* / `TAQDIR` / `IMLAI=` markers.
bool isEqtbConllx(String source) {
  final head = source.substring(0, source.length.clamp(0, 4096));
  final hasEqtbHeader =
      RegExp(
        r'#\s*(?:sent_id\s*=\s*Q|(?:ayah|verse)\s*=\s*Q?)[1-9]\d{0,2}[:.][1-9]\d{0,2}',
        caseSensitive: false,
      ).hasMatch(head) ||
      head.contains('EQTB') ||
      head.contains('TAQDIR') ||
      head.contains('IMLAI=');
  if (!hasEqtbHeader) return false;
  return RegExp(
    r'^\d+(?:\.\d+)?\t[^\t]+\t[^\t]+\t[^\t]+\t[^\t]+\t[^\t]+\t\d+(?:\.\d+)?\t[^\t]+',
    multiLine: true,
  ).hasMatch(head);
}

/// Imports an EQTB (Enhanced Quranic Treebank) CoNLL-X treebank into a
/// CrispFolio [Pack] with native [CorpusGraph] dependency edges, parallel
/// Uthmani + Imlāʾī forms, and explicit ellipsis (*taqdīr*) token markers.
ImportResult importEqtbConllx(String source, PackInfo info) {
  final packInfo = PackInfo.fromJson({
    ...info.toJson(),
    'language': info.language.isEmpty ? 'ar' : info.language,
    'references': 'plain',
  });
  final result = ImportResult(PackBuilder(packInfo));
  final builder = result.pack;

  // Collect sentences: list of (ref, tokens).
  final sentences = <({String ref, List<Map<String, String>> rows})>[];
  String? currentRef;
  var currentRows = <Map<String, String>>[];
  var fallbackIndex = 0;

  void flush() {
    if (currentRows.isEmpty) return;
    final ref = currentRef ?? '1.${++fallbackIndex}';
    sentences.add((ref: ref, rows: currentRows));
    currentRows = <Map<String, String>>[];
    currentRef = null;
  }

  for (final raw in const LineSplitter().convert(source)) {
    final line = raw.trimRight();
    if (line.trim().isEmpty) {
      flush();
      continue;
    }
    if (line.startsWith('#')) {
      final m = RegExp(
        r'#\s*(?:sent_id|ayah|verse|ref)\s*=\s*Q?([1-9]\d{0,2})[:.]([1-9]\d{0,2})',
        caseSensitive: false,
      ).firstMatch(line);
      if (m != null) currentRef = '${int.parse(m[1]!)}.${int.parse(m[2]!)}';
      continue;
    }
    final cols = line.split('\t');
    if (cols.length < 8) {
      result.warn('skipped malformed EQTB CoNLL-X row');
      continue;
    }
    final id = cols[0].trim();
    if (id.contains('-')) continue; // skip MWT range lines
    currentRows.add({
      'id': id,
      'form': cols[1].trim(),
      'lemma': cols[2].trim(),
      'cpos': cols[3].trim(),
      'pos': cols[4].trim(),
      'feats': cols[5].trim(),
      'head': cols[6].trim(),
      'deprel': cols[7].trim(),
      'misc': cols.length > 9 ? cols[9].trim() : '_',
    });
  }
  flush();

  if (sentences.isEmpty) {
    throw const FormatException('No sentences found in EQTB CoNLL-X input');
  }

  // Emit passages and tokens, tracking CoNLL ID -> global slot for graph edges.
  final sentenceSlots =
      <
        ({
          String ref,
          int start,
          int end,
          Map<String, int> idToSlot,
          List<Map<String, String>> rows,
        })
      >[];
  for (final sent in sentences) {
    final start = builder.tokenCount;
    builder.passage(sent.ref);
    final idToSlot = <String, int>{};
    for (final row in sent.rows) {
      final id = row['id']!;
      final form = row['form']!;
      final feats = row['feats']!;
      final misc = row['misc']!;
      final isTaqdir =
          id.contains('.') ||
          form == '*' ||
          form.toUpperCase() == 'ELIDED' ||
          feats.contains('TAQDIR') ||
          misc.contains('TAQDIR');

      String? imlai;
      String? root;
      for (final part in [...feats.split('|'), ...misc.split('|')]) {
        if (part.startsWith('IMLAI=')) imlai = part.substring(6).trim();
        if (part.startsWith('ROOT=')) root = part.substring(5).trim();
        if (part.startsWith('ROOT:')) root = part.substring(5).trim();
      }

      final layers = <String, String>{
        'pos': row['cpos'] == '_' ? row['pos']! : row['cpos']!,
        if (row['pos'] != '_' && row['pos'] != row['cpos']) 'tag': row['pos']!,
        if (row['lemma'] != '_' && row['lemma']!.isNotEmpty) 'lemma': row['lemma']!,
        if (root != null && root.isNotEmpty) 'root': root,
        if (feats != '_' && feats.isNotEmpty) 'morph': feats,
        if (row['deprel'] != '_' && row['deprel']!.isNotEmpty) 'relation': row['deprel']!,
        if (imlai != null && imlai.isNotEmpty) 'imlai': imlai,
        if (isTaqdir) 'taqdir': 'yes',
      };
      final slot = builder.tokenCount;
      idToSlot[id] = slot;
      builder.token(isTaqdir && form == '*' ? '[تقدير]' : form, layers: layers);
    }
    sentenceSlots.add((
      ref: sent.ref,
      start: start,
      end: builder.tokenCount,
      idToSlot: idToSlot,
      rows: sent.rows,
    ));
  }

  // Attach native CorpusGraph with ayah nodes, taqdir nodes, and dep edges.
  final g = CorpusGraphBuilder(
    slotCount: builder.tokenCount,
    config: const {'source': 'eqtb-conllx', 'treebank': 'traditional-irab'},
  );
  for (final s in sentenceSlots) {
    if (s.end > s.start) {
      final ayahNode = g.addContiguousNode('ayah', s.start, s.end);
      g.setNodeFeature('ref', ayahNode, s.ref);
    }
    for (final row in s.rows) {
      final slot = s.idToSlot[row['id']!]!;
      final deprel = row['deprel']!;
      final headId = row['head']!;
      if (row['id']!.contains('.') ||
          row['feats']!.contains('TAQDIR') ||
          row['misc']!.contains('TAQDIR')) {
        final tNode = g.addContiguousNode('taqdir', slot, slot + 1);
        g.setNodeFeature('deprel', tNode, deprel);
      }
      if (headId != '0' && headId != '_') {
        final headSlot = s.idToSlot[headId];
        if (headSlot != null) {
          g.addEdge(
            'dep',
            slot,
            headSlot,
            value: deprel == '_' ? null : deprel,
            description: 'EQTB traditional Arabic iʿrāb dependency (dependent -> governor)',
          );
        }
      }
    }
  }
  g.writeTo(builder);
  return result;
}
