part of '../commands.dart';

/// Prefer a stem and voice only when a local construction supplies evidence
/// beyond the governing particle. No new forms are generated.
({String lemma, String voice})? _verbConstruction(Pack pack, int token, Json verb) {
  final root = camelRoot(verb['root']);
  if (!const {'طلع', 'عرف', 'رزق', 'فهم'}.contains(root)) return null;
  final passage = pack.passageOf(token);
  final start = pack.start(passage), end = pack.end(passage);
  final text = pack.layer('text')!, after = pack.layer('after')!;
  // Offsets are relative to the verb. Do not join edition fragments, skip
  // punctuation or borrow context from a neighboring passage.
  String word(int offset, {bool reported = false}) {
    final at = token + offset;
    if (at < start || at >= end) return '';
    for (var i = math.min(token, at); i < math.max(token, at); i++) {
      final gap = after.value(i);
      if (gap.isEmpty) return '';
      if (gap.trim().isEmpty) continue;
      // A reported statement may be set off by one Arabic comma before لم.
      if (reported && i == token - 2 && gap.trim() == '،') continue;
      return '';
    }
    return text.value(at);
  }

  final next = word(1);
  switch (root) {
    case 'طلع':
      // اطّلع على, including an intervening definite subject. A celestial
      // subject rising over a place gives literal طلع instead.
      const celestial = {'الشمس', 'القمر', 'الفجر', 'النجم', 'البدر', 'الهلال'};
      if (celestial.contains(next)) return null;
      bool topic(int at) {
        final prep = word(at);
        if (const {'عليه', 'عليها', 'عليهم', 'عليهما', 'عليك'}.contains(prep)) return true;
        if (prep != 'على') return false;
        final complement = word(at + 1);
        // على الجبل can denote physical ascent. Require an informational
        // complement when the preposition has no pronominal suffix.
        return const {'ما', 'الأمر', 'السر', 'الكتاب', 'الحقيقة', 'الخبر'}.contains(complement) ||
            const [
              'حقيقة',
              'حقيقت',
              'باطني',
              'عزم',
              'أسرار',
              'أحوال',
              'مذهب',
              'مضمون',
              'مقالة',
              'كتاب',
            ].any(complement.startsWith);
      }
      final subject =
          next.startsWith('ال') &&
          (topic(2) || (word(2).startsWith('و') && word(3).startsWith('ال') && topic(4)));
      if (topic(1) || subject) return (lemma: 'ٱِطَّلَع', voice: 'a');
    case 'عرف':
      // لم يُعرف قطّ بـ (never known for), versus knowing a proposition
      // or distinguishing knowledge of a thing from experience of it.
      if (word(-1) == 'لم' && next == 'قط' && word(2).startsWith('بال')) {
        return (lemma: 'عَرَف', voice: 'p');
      }
      if (next == 'أن' ||
          (const {'بين', 'وبين'}.contains(word(-2)) &&
              const {'حد', 'حقيقة', 'ماهية'}.contains(next))) {
        return (lemma: 'عَرَف', voice: 'a');
      }
    case 'رزق':
      // The relative pronoun denotes a recipient of an abstract gift.
      // With a personal object, an active provider is equally plausible.
      if (const {'من', 'فمن', 'ومن'}.contains(word(-2)) &&
          word(-1) == 'لم' &&
          (const {
                'الذوق',
                'العلم',
                'الفهم',
                'الحكمة',
                'الإيمان',
                'التوفيق',
                'صحبتهم',
              }.contains(next) ||
              (next == 'منه' && word(2) == 'شيئا'))) {
        return (lemma: 'رَزَق', voice: 'p');
      }
    case 'فهم':
      // A proposition or a previously reported statement is the content
      // understood. Do not assume Form I for an isolated pronominal object.
      if (next == 'أن' || (next == 'بعد' && word(2).startsWith('حجت'))) {
        return (lemma: 'فَهِم', voice: 'a');
      }
      if (word(-1) == 'لم' && text.value(token).endsWith('ها')) {
        for (var distance = 4; distance <= 6; distance++) {
          final report = word(-distance, reported: true);
          if (report.isEmpty) break;
          if (const {'حكي', 'وحكي', 'روي', 'وروي', 'قيل', 'وقيل'}.contains(report) &&
              const {'له', 'لها', 'لي', 'لهم'}.contains(word(1 - distance, reported: true)) &&
              const {
                'ذلك',
                'هذا',
                'الخبر',
                'الحديث',
              }.contains(word(2 - distance, reported: true))) {
            return (lemma: 'فَهِم', voice: 'a');
          }
        }
      }
  }
  return null;
}

/// Identically vocalized forms such as تَعْرِفَ can be second masculine
/// or third feminine. A chosen spelling does not select a grammatical person.
String? arabicPreviewGender(Json reading, Iterable<Json> forms) {
  final gender = reading['gen'];
  if (gender != 'm' && gender != 'f') return null;
  if (reading['pos'] == 'verb' &&
      forms.any(
        (c) =>
            c['gen'] != gender &&
            const [
              'diac',
              'pos',
              'lex',
              'vox',
              'mod',
              'num',
            ].every((key) => c[key] == reading[key]),
      )) {
    return null;
  }
  return gender as String;
}
