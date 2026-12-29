part of 'learning.dart';

/// Reviewed edition assignments only. A matching name is insufficient.
/// QIDs identify a common author, never an interchangeable text or translation.
const _studyAuthors = {
  'gltp-plato-euthyphro-burnet': ('Plato', 'Q859'),
  'gltp-plato-apology-burnet': ('Plato', 'Q859'),
  'gltp-plato-crito-burnet': ('Plato', 'Q859'),
  'gltp-plato-phaedo-burnet': ('Plato', 'Q859'),
  'gltp-plato-symposium-burnet': ('Plato', 'Q859'),
  'gltp-plato-meno-burnet': ('Plato', 'Q859'),
  'gltp-plato-ion-burnet': ('Plato', 'Q859'),
  'gltp-plato-republic-burnet': ('Plato', 'Q859'),
  'gltp-epictetus-handbook-schenkl': ('Epictetus', 'Q183144'),
  'gltp-epictetus-handbook-long': ('Epictetus', 'Q183144'),
  'gltp-epictetus-handbook-higginson': ('Epictetus', 'Q183144'),
  'gltp-rouse-greek-boy-1909': ('William Henry Denham Rouse', 'Q7945630'),
  'rouse-greek-boy-at-home-exocortex': ('William Henry Denham Rouse', 'Q7945630'),
  'rouse-greek-reader-exocortex': ('William Henry Denham Rouse', 'Q7945630'),
};

String? studyAuthorId(PackInfo info) {
  final entry = _studyAuthors[info.id];
  return entry != null && entry.$1 == info.author?.trim() ? entry.$2 : null;
}

/// Adapted from WordUniverse SriService.getBoxFor/getBoxCounts at
/// 1a22b8effbd65f4093481159ee28d970c6f4527c. The fifth box requires
/// CrispFolio's five distinct days. The display never edits the schedule.
extension LearningBoxes on LearningReview {
  int get box => mastered ? 5 : math.min(4, streak + 1);
}

extension LearningProgress on LearningProfile {
  List<int> boxCounts(LearningSkill skill) => skillProgress(skill).boxes;

  ({List<int> boxes, int delayedCorrect, int delayedAttempts}) skillProgress(LearningSkill skill) {
    var correct = 0, attempts = 0;
    final counts = List.filled(5, 0);
    for (final entry in _reviews.entries) {
      final identity = jsonDecode(entry.key) as List;
      if (identity[1] != skill.name) continue;
      counts[entry.value.box - 1]++;
      correct += entry.value.delayedCorrect;
      attempts += entry.value.delayedAttempts;
    }
    return (boxes: counts, delayedCorrect: correct, delayedAttempts: attempts);
  }
}

/// Explicit learning sequences, filtered against the current edition,
/// selected passages, saved-word preference, due times and new-card budget.
const practiceRoutes = [
  [
    LearningSkill.recognition,
    LearningSkill.production,
    LearningSkill.spelling,
    LearningSkill.diacritics,
  ],
  [
    LearningSkill.morphology,
    LearningSkill.inflection,
    LearningSkill.principalParts,
    LearningSkill.syntax,
  ],
];

extension LearningPath on LearningVocabulary {
  List<LearningSkill> playableSteps(
    List<LearningSkill> route,
    LearningProfile profile,
    DateTime now, {
    bool savedOnly = false,
  }) {
    final budget = profile.preferences.newLimit;
    return [
      for (final skill in route)
        if (skill == LearningSkill.recognition || skill == LearningSkill.production
            ? session(
                profile,
                now,
                skill: skill,
                savedOnly: savedOnly,
                newLimit: budget,
                limit: 1,
              ).isNotEmpty
            : contextualSession(
                profile,
                now,
                skill: skill,
                savedOnly: savedOnly,
                newLimit: budget,
                limit: 1,
              ).isNotEmpty)
          skill,
    ];
  }
}
