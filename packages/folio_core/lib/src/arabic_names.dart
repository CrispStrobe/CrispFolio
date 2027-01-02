/// Structured Arabic personal-name parsing, matching, and contradiction
/// evidence (`CAT-08`).
///
/// Models classical Arabic onomastic components (`kunya`, `ism`, `nasab`,
/// `laqab`, `nisba`, and `shuhra`/known-name aliases), supports loose and
/// strict matching across Arabic script, transliteration/hamza variants, and
/// bounded OCR confusions, applies date filters **only** where reviewed
/// `HistoricalDateKind.death` metadata exists, and reports matched and
/// incompatible components strictly as evidence — never as identity verdicts.
///
/// Pure Dart, no `dart:io`.
library;

import 'catalogue_chronology.dart';
import 'catalogue_chronology_pilot.dart';
import 'fold.dart';
import 'licence.dart';
import 'names.dart';
import 'pack.dart';

/// Classical Arabic onomastic component kinds (`CAT-08`).
enum ArabicNameComponentKind {
  /// Teknonymic (`Abū …`, `Umm …`, `أبو …`, `أم …`).
  kunya,

  /// Personal given name (`Muḥammad`, `al-Ḥusayn`, `Mūsā`, …).
  ism,

  /// Patronymic chain (`ibn Aḥmad`, `ibn Rushd`, `ابن سينا`, …).
  nasab,

  /// Honorific title or epithet (`al-Shaykh al-Raʾīs`, `al-Ḥafīd`, `al-Jadd`, …).
  laqab,

  /// Relational / geographic / school adjective (`al-Qurṭubī`, `al-Ṭūsī`, …).
  nisba,

  /// Widely known short name or cross-script alias (`Avicenna`, `Averroes`, …).
  shuhra,
}

/// Matching strictness for [ArabicNameQuery].
enum ArabicNameMatchMode {
  /// Tolerates transliteration/hamza/article variants and bounded OCR dot/letter
  /// confusions (always labelled explicitly as `ocrTolerance`), while still
  /// surfacing any contradictory components as explicit evidence.
  loose,

  /// Requires exact normalized component equality (no OCR tolerance) and
  /// rejects candidates that carry any incompatible/contradictory component.
  strict,
}

/// Structured onomastic profile for a historical Arabic/Judaeo-Arabic person.
class ArabicNameProfile {
  const ArabicNameProfile({
    required this.id,
    required this.displayName,
    this.kunyas = const [],
    this.isms = const [],
    this.nasabs = const [],
    this.laqabs = const [],
    this.nisbas = const [],
    this.aliases = const [],
    this.reviewedDeathClaim,
  });

  final String id;
  final String displayName;
  final List<String> kunyas;
  final List<String> isms;
  final List<String> nasabs;
  final List<String> laqabs;
  final List<String> nisbas;
  final List<String> aliases;

  /// Explicitly sourced `HistoricalDateKind.death` claim if verified; never
  /// inferred from floruit or edition publication years.
  final AuthorDateClaim? reviewedDeathClaim;

  List<String> valuesFor(ArabicNameComponentKind kind) => switch (kind) {
    ArabicNameComponentKind.kunya => kunyas,
    ArabicNameComponentKind.ism => isms,
    ArabicNameComponentKind.nasab => nasabs,
    ArabicNameComponentKind.laqab => laqabs,
    ArabicNameComponentKind.nisba => nisbas,
    ArabicNameComponentKind.shuhra => aliases,
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'displayName': displayName,
    if (kunyas.isNotEmpty) 'kunyas': kunyas,
    if (isms.isNotEmpty) 'isms': isms,
    if (nasabs.isNotEmpty) 'nasabs': nasabs,
    if (laqabs.isNotEmpty) 'laqabs': laqabs,
    if (nisbas.isNotEmpty) 'nisbas': nisbas,
    if (aliases.isNotEmpty) 'aliases': aliases,
    if (reviewedDeathClaim != null) 'reviewedDeath': reviewedDeathClaim!.toJson(),
  };
}

/// One component-level piece of supporting or contradictory evidence.
class ArabicNameComponentEvidence {
  const ArabicNameComponentEvidence({
    required this.component,
    required this.queryValue,
    required this.profileValue,
    required this.matched,
    required this.matchBasis,
    required this.explanation,
  });

  final ArabicNameComponentKind component;
  final String queryValue;
  final String profileValue;
  final bool matched;

  /// One of `exact`, `normalized`, `transliteration`, `ocrTolerance`, or
  /// `contradiction`.
  final String matchBasis;
  final String explanation;

  Map<String, Object?> toJson() => {
    'component': component.name,
    'queryValue': queryValue,
    'profileValue': profileValue,
    'matched': matched,
    'matchBasis': matchBasis,
    'explanation': explanation,
  };
}

/// Structured query over Arabic personal-name components and optional reviewed
/// death-date bounds (`CAT-08`).
class ArabicNameQuery {
  const ArabicNameQuery({
    this.kunya,
    this.ism,
    this.nasab,
    this.laqab,
    this.nisba,
    this.alias,
    this.freeText,
    this.mode = ArabicNameMatchMode.loose,
    this.deathBounds,
    this.requireReviewedDeathDate = true,
  });

  final String? kunya;
  final String? ism;
  final String? nasab;
  final String? laqab;
  final String? nisba;
  final String? alias;
  final String? freeText;
  final ArabicNameMatchMode mode;

  /// Inclusive chronological bounds applied **only** to reviewed
  /// `HistoricalDateKind.death` claims.
  final HistoricalDateBounds? deathBounds;

  /// When [deathBounds] is set and this is `true`, profiles lacking reviewed
  /// death metadata are excluded rather than assumed to fit the range.
  final bool requireReviewedDeathDate;

  bool get isEmpty =>
      _blank(kunya) &&
      _blank(ism) &&
      _blank(nasab) &&
      _blank(laqab) &&
      _blank(nisba) &&
      _blank(alias) &&
      _blank(freeText) &&
      deathBounds == null;

  /// Resolves explicit fields merged with parsed components from [freeText].
  Map<ArabicNameComponentKind, List<String>> effectiveComponents() {
    final map = <ArabicNameComponentKind, List<String>>{};
    void add(ArabicNameComponentKind k, String? raw) {
      final v = raw?.trim() ?? '';
      if (v.isEmpty) return;
      final list = map.putIfAbsent(k, () => []);
      if (!list.contains(v)) list.add(v);
    }

    if (!_blank(freeText)) {
      final parsed = parseArabicPersonalName(freeText!);
      for (final v in parsed.kunyas) {
        add(ArabicNameComponentKind.kunya, v);
      }
      for (final v in parsed.isms) {
        add(ArabicNameComponentKind.ism, v);
      }
      for (final v in parsed.nasabs) {
        add(ArabicNameComponentKind.nasab, v);
      }
      for (final v in parsed.laqabs) {
        add(ArabicNameComponentKind.laqab, v);
      }
      for (final v in parsed.nisbas) {
        add(ArabicNameComponentKind.nisba, v);
      }
      for (final v in parsed.aliases) {
        add(ArabicNameComponentKind.shuhra, v);
      }
    }

    add(ArabicNameComponentKind.kunya, kunya);
    add(ArabicNameComponentKind.ism, ism);
    add(ArabicNameComponentKind.nasab, nasab);
    add(ArabicNameComponentKind.laqab, laqab);
    add(ArabicNameComponentKind.nisba, nisba);
    add(ArabicNameComponentKind.shuhra, alias);
    return map;
  }
}

/// Candidate result with explicit matched vs. incompatible component evidence.
class ArabicNameMatch {
  const ArabicNameMatch({
    required this.profile,
    required this.score,
    required this.matchedEvidence,
    required this.incompatibleEvidence,
    required this.deathDateStatus,
    this.reviewedDeathLabel,
  });

  static const String nonVerdictNotice =
      'Component matches and contradictions are reported as evidence only, not identity verdicts.';

  final ArabicNameProfile profile;
  final double score;
  final List<ArabicNameComponentEvidence> matchedEvidence;
  final List<ArabicNameComponentEvidence> incompatibleEvidence;

  /// One of `not_filtered`, `within_reviewed_bounds`, `outside_reviewed_bounds`,
  /// or `no_reviewed_death_date`.
  final String deathDateStatus;
  final String? reviewedDeathLabel;

  bool get hasContradictions => incompatibleEvidence.isNotEmpty;

  Map<String, Object?> toJson() => {
    'profile': profile.toJson(),
    'score': double.parse(score.toStringAsFixed(3)),
    'matchedEvidence': [for (final e in matchedEvidence) e.toJson()],
    'incompatibleEvidence': [for (final e in incompatibleEvidence) e.toJson()],
    'hasContradictions': hasContradictions,
    'deathDateStatus': deathDateStatus,
    if (reviewedDeathLabel != null) 'reviewedDeathLabel': reviewedDeathLabel,
    'evidenceNotice': nonVerdictNotice,
  };
}

/// Parses an Arabic or transliterated personal-name string into structured
/// onomastic components (`kunya`, `ism`, `nasab`, `laqab`, `nisba`, `shuhra`).
ArabicNameProfile parseArabicPersonalName(String raw, {String id = 'parsed'}) {
  final cleaned = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) {
    return ArabicNameProfile(id: id, displayName: '');
  }

  final kunyas = <String>[];
  final isms = <String>[];
  final nasabs = <String>[];
  final laqabs = <String>[];
  final nisbas = <String>[];
  final aliases = <String>[];

  var working = cleaned;

  // 1. Extract multi-word recognized classical laqabs first so they are not split into nisbas/isms.
  for (final pattern in _knownLaqabs) {
    final normWork = _normLatinOrArabic(working);
    final normPat = _normLatinOrArabic(pattern);
    if (normPat.isNotEmpty && _containsWordBoundary(normWork, normPat)) {
      laqabs.add(pattern);
      working = _removePhrase(working, pattern);
    }
  }

  final tokens = [
    for (final t in working.split(RegExp(r'[\s,;]+')))
      if (t.trim().isNotEmpty) t.trim(),
  ];

  var i = 0;
  while (i < tokens.length) {
    final tok = tokens[i];
    final norm = _normLatinOrArabic(tok);

    // 2. Kunya: Abū / Abī / Umm / أبو / أبي / أم (+ optional al-/ال + ʿAbd Allāh)
    if (_isKunyaHead(norm) && i + 1 < tokens.length) {
      final parts = <String>[tok];
      i++;
      parts.add(tokens[i]);
      final nextNorm = _normLatinOrArabic(tokens[i]);
      // Handle "Abū al- Walīd" or "Abū ʿAbd Allāh" / "أبو عبد الله".
      if ((nextNorm == 'al' || nextNorm == 'el' || nextNorm == 'abd' || nextNorm == 'عبد') &&
          i + 1 < tokens.length) {
        i++;
        parts.add(tokens[i]);
      }
      kunyas.add(parts.join(' '));
      i++;
      continue;
    }

    // 3. Nasab: ibn / bin / b. / bint / ابن / بن / بنت
    if (_isNasabHead(norm) && i + 1 < tokens.length) {
      final parts = <String>[tok];
      i++;
      parts.add(tokens[i]);
      final nextNorm = _normLatinOrArabic(tokens[i]);
      if ((nextNorm == 'al' ||
              nextNorm == 'el' ||
              nextNorm == 'abd' ||
              nextNorm == 'abi' ||
              nextNorm == 'abu' ||
              nextNorm == 'عبد' ||
              nextNorm == 'ابي' ||
              nextNorm == 'ابو') &&
          i + 1 < tokens.length) {
        i++;
        parts.add(tokens[i]);
      }
      final nasab = parts.join(' ');
      nasabs.add(nasab);
      // Short famous "Ibn X" forms also function as shuhra aliases.
      if (tokens.length <= 3) aliases.add(nasab);
      i++;
      continue;
    }

    // 4. Nisba: al-...ī / al-...i / ال...ي / ال...ية (not a single-word laqab)
    if (_isSingleLaqab(norm)) {
      laqabs.add(tok);
      i++;
      continue;
    }
    if (_isNisbaToken(tok, norm)) {
      nisbas.add(tok);
      i++;
      continue;
    }

    // 5. Known Latinized / single-word shuhra aliases (e.g. Avicenna, Averroes, Maimonides).
    if (_knownShuhraSingles.contains(norm)) {
      aliases.add(tok);
      i++;
      continue;
    }

    // 6. Compound "ʿAbd Allāh" / "عبد الله" as ism.
    if ((norm == 'abd' || norm == 'عبد') && i + 1 < tokens.length) {
      isms.add('$tok ${tokens[i + 1]}');
      i += 2;
      continue;
    }

    isms.add(tok);
    i++;
  }

  return ArabicNameProfile(
    id: id,
    displayName: cleaned,
    kunyas: List.unmodifiable(kunyas),
    isms: List.unmodifiable(isms),
    nasabs: List.unmodifiable(nasabs),
    laqabs: List.unmodifiable(laqabs),
    nisbas: List.unmodifiable(nisbas),
    aliases: List.unmodifiable(aliases),
  );
}

/// Reviewed classical Arabic & Judaeo-Arabic personal-name directory (`CAT-08`),
/// linked to reviewed `HistoricalDateKind.death` claims from
/// [CatalogueAuthorChronology].
class ArabicNameDirectory {
  ArabicNameDirectory({List<ArabicNameProfile>? profiles, bool forStore = false})
    : profiles = List.unmodifiable(profiles ?? buildPilotArabicNameProfiles(forStore: forStore));

  final List<ArabicNameProfile> profiles;

  /// Searches [profiles] using structured components, optional loose/strict
  /// matching, and optional death-date bounds (only where reviewed death
  /// metadata exists).
  List<ArabicNameMatch> search(ArabicNameQuery query) {
    if (query.isEmpty) return const [];
    final requested = query.effectiveComponents();
    final results = <ArabicNameMatch>[];

    for (final profile in profiles) {
      // 1. Check reviewed death-date bounds first (only using verified death claims).
      var deathStatus = 'not_filtered';
      final deathClaim = profile.reviewedDeathClaim;
      if (query.deathBounds != null) {
        if (deathClaim == null || deathClaim.kind != HistoricalDateKind.death) {
          deathStatus = 'no_reviewed_death_date';
          if (query.requireReviewedDeathDate) continue;
        } else if (deathClaim.bounds.overlaps(query.deathBounds!)) {
          deathStatus = 'within_reviewed_bounds';
        } else {
          deathStatus = 'outside_reviewed_bounds';
          continue;
        }
      }

      if (requested.isEmpty) {
        // Pure date-bounded browse across authorities with reviewed death dates.
        results.add(
          ArabicNameMatch(
            profile: profile,
            score: deathStatus == 'within_reviewed_bounds' ? 1.0 : 0.25,
            matchedEvidence: const [],
            incompatibleEvidence: const [],
            deathDateStatus: deathStatus,
            reviewedDeathLabel: deathClaim?.originalLabel,
          ),
        );
        continue;
      }

      final matched = <ArabicNameComponentEvidence>[];
      final incompatible = <ArabicNameComponentEvidence>[];
      var score = 0.0;

      for (final entry in requested.entries) {
        final kind = entry.key;
        final profileValues = profile.valuesFor(kind);
        for (final qVal in entry.value) {
          final eval = _matchComponent(kind, qVal, profile, profileValues, query.mode);
          if (eval != null) {
            if (eval.matched) {
              matched.add(eval);
              score += _basisWeight(eval.matchBasis, kind);
            } else {
              incompatible.add(eval);
              score -= 0.45;
            }
          }
        }
      }

      if (matched.isEmpty) continue;
      if (query.mode == ArabicNameMatchMode.strict && incompatible.isNotEmpty) {
        continue;
      }
      // Require every requested component kind to match in strict mode.
      if (query.mode == ArabicNameMatchMode.strict &&
          matched.length < requested.values.fold<int>(0, (s, l) => s + l.length)) {
        continue;
      }

      results.add(
        ArabicNameMatch(
          profile: profile,
          score: score,
          matchedEvidence: List.unmodifiable(matched),
          incompatibleEvidence: List.unmodifiable(incompatible),
          deathDateStatus: deathStatus,
          reviewedDeathLabel: deathClaim?.originalLabel,
        ),
      );
    }

    results.sort((a, b) {
      // Rank contradiction-free higher-evidence matches first.
      final contraCmp = a.incompatibleEvidence.length.compareTo(b.incompatibleEvidence.length);
      if (contraCmp != 0) return contraCmp;
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;
      return a.profile.displayName.compareTo(b.profile.displayName);
    });
    return results;
  }

  /// Extracts person-name profiles from a [Pack]'s `name` layer (`namesIn`)
  /// plus its author metadata so structured Arabic queries also work over
  /// arbitrary installed texts.
  static List<ArabicNameProfile> profilesFromPack(Pack pack) {
    final out = <ArabicNameProfile>[];
    final seen = <String>{};
    if ((pack.info.author ?? '').trim().isNotEmpty) {
      final parsed = parseArabicPersonalName(pack.info.author!, id: 'pack-author:${pack.info.id}');
      if (seen.add(_normLatinOrArabic(parsed.displayName))) out.add(parsed);
    }
    for (final found in namesIn(pack, kind: 'person')) {
      final key = _normLatinOrArabic(found.name);
      if (key.isEmpty || !seen.add(key)) continue;
      out.add(parseArabicPersonalName(found.name, id: 'pack-name:${pack.info.id}:$key'));
    }
    return out;
  }
}

/// Builds the reviewed pilot Arabic/Judaeo-Arabic onomasticon, attaching
/// verified `HistoricalDateKind.death` claims from [CatalogueAuthorChronology]
/// (never using floruit or edition publication years).
List<ArabicNameProfile> buildPilotArabicNameProfiles({bool forStore = false}) {
  final chronology = CatalogueAuthorChronology(forStore: forStore);
  AuthorDateClaim? deathFor(String authorId) {
    for (final c in chronology.claimsFor(authorId)) {
      if (c.kind == HistoricalDateKind.death) return c;
    }
    return null;
  }

  // Independent verified historical death claims for non-SEP disambiguators.
  final ibnRushdGrandfatherDeath = AuthorDateClaim(
    authorId: 'author:ibn-rushd-al-jadd',
    kind: HistoricalDateKind.death,
    precision: HistoricalDatePrecision.exactYear,
    originalLabel: '520 AH / 1126 CE',
    from: HistoricalYear(1126, HistoricalDateEra.ce),
    through: HistoricalYear(1126, HistoricalDateEra.ce),
    source: 'Encyclopaedia of Islam / Andalusi biographical register (Ibn Bashkuwal)',
    licence: Licence.parse('CC0-1.0'),
  );
  final ibnBajjaDeath = AuthorDateClaim(
    authorId: 'author:ibn-bajja',
    kind: HistoricalDateKind.death,
    precision: HistoricalDatePrecision.exactYear,
    originalLabel: '533 AH / 1138 CE',
    from: HistoricalYear(1138, HistoricalDateEra.ce),
    through: HistoricalYear(1138, HistoricalDateEra.ce),
    source: 'Stanford Encyclopedia of Philosophy (Ibn Bajja)',
    licence: Licence.parse('CC0-1.0'),
  );
  final ibnTaymiyyaDeath = AuthorDateClaim(
    authorId: 'author:ibn-taymiyya',
    kind: HistoricalDateKind.death,
    precision: HistoricalDatePrecision.exactYear,
    originalLabel: '728 AH / 1328 CE',
    from: HistoricalYear(1328, HistoricalDateEra.ce),
    through: HistoricalYear(1328, HistoricalDateEra.ce),
    source: 'Encyclopaedia of Islam / classical Damascus biographical chronicles',
    licence: Licence.parse('CC0-1.0'),
  );
  final ibnQayyimDeath = AuthorDateClaim(
    authorId: 'author:ibn-qayyim-al-jawziyya',
    kind: HistoricalDateKind.death,
    precision: HistoricalDatePrecision.exactYear,
    originalLabel: '751 AH / 1350 CE',
    from: HistoricalYear(1350, HistoricalDateEra.ce),
    through: HistoricalYear(1350, HistoricalDateEra.ce),
    source: 'Classical Damascus biographical chronicles (Ibn Rajab)',
    licence: Licence.parse('CC0-1.0'),
  );

  return [
    ArabicNameProfile(
      id: 'author:al-kindi',
      displayName: 'Abū Yūsuf Yaʿqūb ibn Isḥāq al-Kindī',
      kunyas: const ['أبو يوسف', 'Abū Yūsuf'],
      isms: const ['يعقوب', 'Yaʿqūb'],
      nasabs: const ['ابن إسحاق', 'بن إسحاق', 'ibn Isḥāq'],
      laqabs: const ['فيلسوف العرب', 'Faylasūf al-ʿArab'],
      nisbas: const ['الكندي', 'al-Kindī'],
      aliases: const ['الكندي', 'al-Kindī', 'Alkindus'],
      reviewedDeathClaim: deathFor('author:al-kindi'),
    ),
    ArabicNameProfile(
      id: 'author:al-farabi',
      displayName: 'Abū Naṣr Muḥammad ibn Muḥammad al-Fārābī',
      kunyas: const ['أبو نصر', 'Abū Naṣr'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن محمد', 'ابن طرخان', 'ibn Muḥammad', 'ibn Ṭarkhān'],
      laqabs: const ['المعلم الثاني', 'al-Muʿallim al-Thānī'],
      nisbas: const ['الفارابي', 'al-Fārābī'],
      aliases: const ['الفارابي', 'al-Fārābī', 'Alpharabius', 'Alfarabi'],
      reviewedDeathClaim: deathFor('author:al-farabi'),
    ),
    ArabicNameProfile(
      id: 'author:ibn-sina',
      displayName: 'Abū ʿAlī al-Ḥusayn ibn ʿAbd Allāh ibn Sīnā',
      kunyas: const ['أبو علي', 'Abū ʿAlī'],
      isms: const ['الحسين', 'حسين', 'al-Ḥusayn', 'Ḥusayn'],
      nasabs: const ['ابن عبد الله', 'ابن سينا', 'ibn ʿAbd Allāh', 'ibn Sīnā'],
      laqabs: const ['الشيخ الرئيس', 'al-Shaykh al-Raʾīs'],
      nisbas: const ['البخاري', 'البلخي', 'al-Bukhārī', 'al-Balkhī'],
      aliases: const ['ابن سينا', 'Ibn Sīnā', 'Avicenna'],
      reviewedDeathClaim: deathFor('author:ibn-sina'),
    ),
    ArabicNameProfile(
      id: 'author:al-ghazali',
      displayName: 'Abū Ḥāmid Muḥammad ibn Muḥammad al-Ghazālī al-Ṭūsī',
      kunyas: const ['أبو حامد', 'Abū Ḥāmid'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن محمد', 'ibn Muḥammad'],
      laqabs: const ['حجة الإسلام', 'زين الدين', 'Ḥujjat al-Islām', 'Zayn al-Dīn'],
      nisbas: const ['الغزالي', 'الطوسي', 'الشافعي', 'al-Ghazālī', 'al-Ṭūsī'],
      aliases: const ['الغزالي', 'al-Ghazālī', 'Algazel', 'Al-Ghazzali'],
      reviewedDeathClaim: deathFor('author:al-ghazali'),
    ),
    ArabicNameProfile(
      id: 'author:ibn-rushd',
      displayName: 'Abū al-Walīd Muḥammad ibn Aḥmad ibn Rushd al-Ḥafīd (Averroes)',
      kunyas: const ['أبو الوليد', 'Abū al-Walīd'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن أحمد', 'ابن محمد', 'ابن رشد', 'ibn Aḥmad', 'ibn Rushd'],
      laqabs: const ['الحفيد', 'الشارح', 'al-Ḥafīd', 'al-Shāriḥ'],
      nisbas: const ['القرطبي', 'الأندلسي', 'المالكي', 'al-Qurṭubī', 'al-Andalusī'],
      aliases: const ['ابن رشد', 'ابن رشد الحفيد', 'Ibn Rushd', 'Averroes', 'אבן רושד'],
      reviewedDeathClaim: deathFor('author:ibn-rushd'),
    ),
    ArabicNameProfile(
      id: 'author:ibn-rushd-al-jadd',
      displayName: 'Abū al-Walīd Muḥammad ibn Aḥmad ibn Rushd al-Jadd (the Grandfather)',
      kunyas: const ['أبو الوليد', 'Abū al-Walīd'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن أحمد', 'ابن رشد', 'ibn Aḥmad', 'ibn Rushd'],
      laqabs: const ['الجد', 'al-Jadd'],
      nisbas: const ['القرطبي', 'الأندلسي', 'المالكي', 'al-Qurṭubī', 'al-Andalusī'],
      aliases: const ['ابن رشد الجد', 'Ibn Rushd al-Jadd'],
      reviewedDeathClaim: ibnRushdGrandfatherDeath,
    ),
    ArabicNameProfile(
      id: 'author:ibn-tufayl',
      displayName: 'Abū Bakr Muḥammad ibn ʿAbd al-Malik ibn Ṭufayl al-Qaysī',
      kunyas: const ['أبو بكر', 'Abū Bakr'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن عبد الملك', 'ابن طفيل', 'ibn ʿAbd al-Malik', 'ibn Ṭufayl'],
      laqabs: const [],
      nisbas: const ['القيسي', 'الأندلسي', 'الآشي', 'al-Qaysī', 'al-Andalusī'],
      aliases: const ['ابن طفيل', 'Ibn Ṭufayl', 'Abubacer'],
      reviewedDeathClaim: deathFor('author:ibn-tufayl'),
    ),
    ArabicNameProfile(
      id: 'author:ibn-bajja',
      displayName: 'Abū Bakr Muḥammad ibn Yaḥyā ibn Bājja al-Saraqusṭī (Avempace)',
      kunyas: const ['أبو بكر', 'Abū Bakr'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن يحيى', 'ابن الصائغ', 'ابن باجة', 'ibn Yaḥyā', 'ibn Bājja'],
      laqabs: const [],
      nisbas: const ['التجيبي', 'السرقسطي', 'الأندلسي', 'al-Saraqusṭī', 'al-Andalusī'],
      aliases: const ['ابن باجة', 'Ibn Bājja', 'Avempace'],
      reviewedDeathClaim: ibnBajjaDeath,
    ),
    ArabicNameProfile(
      id: 'author:suhrawardi',
      displayName: 'Shihāb al-Dīn Abū al-Futūḥ Yaḥyā ibn Ḥabash al-Suhrawardī',
      kunyas: const ['أبو الفتوح', 'Abū al-Futūḥ'],
      isms: const ['يحيى', 'Yaḥyā'],
      nasabs: const ['ابن حبش', 'ibn Ḥabash'],
      laqabs: const ['شهاب الدين', 'شيخ الإشراق', 'المقتول', 'Shihāb al-Dīn', 'Shaykh al-Ishrāq'],
      nisbas: const ['السهروردي', 'al-Suhrawardī'],
      aliases: const ['السهروردي', 'al-Suhrawardī', 'Suhrawardi'],
      reviewedDeathClaim: deathFor('author:suhrawardi'),
    ),
    ArabicNameProfile(
      id: 'author:ibn-arabi',
      displayName: 'Muḥyī al-Dīn Abū ʿAbd Allāh Muḥammad ibn ʿAlī ibn al-ʿArabī al-Mursī',
      kunyas: const ['أبو عبد الله', 'Abū ʿAbd Allāh'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن علي', 'ابن عربي', 'ابن العربي', 'ibn ʿAlī', 'ibn ʿArabī'],
      laqabs: const ['محيي الدين', 'الشيخ الأكبر', 'Muḥyī al-Dīn', 'al-Shaykh al-Akbar'],
      nisbas: const ['الطائي', 'الحاتمي', 'المرسي', 'الأندلسي', 'al-Mursī', 'al-Andalusī'],
      aliases: const ['ابن عربي', 'Ibn ʿArabī', 'Ibn al-Arabi'],
      reviewedDeathClaim: deathFor('author:ibn-arabi'),
    ),
    ArabicNameProfile(
      id: 'author:ibn-khaldun',
      displayName: 'Walī al-Dīn Abū Zayd ʿAbd al-Raḥmān ibn Muḥammad ibn Khaldūn',
      kunyas: const ['أبو زيد', 'Abū Zayd'],
      isms: const ['عبد الرحمن', 'ʿAbd al-Raḥmān'],
      nasabs: const ['ابن محمد', 'ابن خلدون', 'ibn Muḥammad', 'ibn Khaldūn'],
      laqabs: const ['ولي الدين', 'Walī al-Dīn'],
      nisbas: const ['الحضرمي', 'الإشبيلي', 'التونسي', 'al-Ḥaḍramī', 'al-Ishbīlī'],
      aliases: const ['ابن خلدون', 'Ibn Khaldūn', 'Ibn Khaldun'],
      reviewedDeathClaim: deathFor('author:ibn-khaldun'),
    ),
    ArabicNameProfile(
      id: 'author:mulla-sadra',
      displayName: 'Ṣadr al-Dīn Muḥammad ibn Ibrāhīm al-Shīrāzī (Mullā Ṣadrā)',
      kunyas: const [],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const ['ابن إبراهيم', 'ibn Ibrāhīm'],
      laqabs: const ['صدر الدين', 'صدر المتألهين', 'Ṣadr al-Dīn', 'Ṣadr al-Mutaʾallihīn'],
      nisbas: const ['الشيرازي', 'القوامي', 'al-Shīrāzī'],
      aliases: const ['ملا صدرا', 'Mullā Ṣadrā', 'Mulla Sadra'],
      reviewedDeathClaim: deathFor('author:mulla-sadra'),
    ),
    ArabicNameProfile(
      id: 'author:maimonides',
      displayName: 'Abū ʿImrān Mūsā ibn Maymūn al-Qurṭubī (Maimonides)',
      kunyas: const ['أبو عمران', 'Abū ʿImrān'],
      isms: const ['موسى', 'Mūsā', 'Moses'],
      nasabs: const ['ابن ميمون', 'ابن عبيد الله', 'ibn Maymūn', 'ben Maimon'],
      laqabs: const ['الرئيس', 'al-Raʾīs'],
      nisbas: const ['القرطبي', 'الأندلسي', 'الإسرائيلي', 'al-Qurṭubī'],
      aliases: const ['ابن ميمون', 'Ibn Maymūn', 'Maimonides', 'Rambam', 'רמב״ם'],
      reviewedDeathClaim: deathFor('author:maimonides'),
    ),
    ArabicNameProfile(
      id: 'author:saadia-gaon',
      displayName: 'Saʿīd ibn Yūsuf al-Fayyūmī (Saadia Gaon)',
      kunyas: const [],
      isms: const ['سعيد', 'Saʿīd', 'Saadia'],
      nasabs: const ['ابن يوسف', 'ibn Yūsuf', 'ben Joseph'],
      laqabs: const ['الفيومي', 'Gaon'],
      nisbas: const ['الفيومي', 'al-Fayyūmī'],
      aliases: const ['سعيد الفيومي', 'Saadia Gaon', 'al-Fayyūmī'],
      reviewedDeathClaim: deathFor('author:saadia-gaon'),
    ),
    ArabicNameProfile(
      id: 'author:ibn-taymiyya',
      displayName: 'Taqī al-Dīn Abū al-ʿAbbās Aḥmad ibn ʿAbd al-Ḥalīm ibn Taymiyya',
      kunyas: const ['أبو العباس', 'Abū al-ʿAbbās'],
      isms: const ['أحمد', 'Aḥmad'],
      nasabs: const ['ابن عبد الحليم', 'ابن تيمية', 'ibn ʿAbd al-Ḥalīm', 'ibn Taymiyya'],
      laqabs: const ['تقي الدين', 'شيخ الإسلام', 'Taqī al-Dīn', 'Shaykh al-Islām'],
      nisbas: const ['الحراني', 'الدمشقي', 'الحنبلي', 'al-Ḥarrānī', 'al-Dimashqī'],
      aliases: const ['ابن تيمية', 'Ibn Taymiyya'],
      reviewedDeathClaim: ibnTaymiyyaDeath,
    ),
    ArabicNameProfile(
      id: 'author:ibn-qayyim-al-jawziyya',
      displayName: 'Shams al-Dīn Abū ʿAbd Allāh Muḥammad ibn Abī Bakr ibn Qayyim al-Jawziyya',
      kunyas: const ['أبو عبد الله', 'Abū ʿAbd Allāh'],
      isms: const ['محمد', 'Muḥammad'],
      nasabs: const [
        'ابن أبي بكر',
        'ابن أيوب',
        'ابن قيم الجوزية',
        'ibn Abī Bakr',
        'ibn Qayyim al-Jawziyya',
      ],
      laqabs: const ['شمس الدين', 'Shams al-Dīn'],
      nisbas: const ['الزرعي', 'الدمشقي', 'الحنبلي', 'al-Zurʿī', 'al-Dimashqī'],
      aliases: const ['ابن القيم', 'ابن قيم الجوزية', 'Ibn Qayyim al-Jawziyya'],
      reviewedDeathClaim: ibnQayyimDeath,
    ),
  ];
}

// ---------------------------------------------------------------------------
// Component matching & normalization helpers
// ---------------------------------------------------------------------------

ArabicNameComponentEvidence? _matchComponent(
  ArabicNameComponentKind kind,
  String queryValue,
  ArabicNameProfile profile,
  List<String> profileValues,
  ArabicNameMatchMode mode,
) {
  final pool = kind == ArabicNameComponentKind.shuhra
      ? [...profile.aliases, ...profile.nasabs, ...profile.nisbas, ...profile.laqabs]
      : profileValues;
  if (pool.isEmpty) return null;

  final qNorm = _normLatinOrArabic(queryValue);
  final qLoose = _looseTranslitKey(queryValue);
  if (qNorm.isEmpty) return null;

  // 1. Check exact / normalized / transliteration match across pool.
  for (final cand in pool) {
    final cNorm = _normLatinOrArabic(cand);
    if (cNorm == qNorm) {
      final isExact = cand.trim().toLowerCase() == queryValue.trim().toLowerCase();
      return ArabicNameComponentEvidence(
        component: kind,
        queryValue: queryValue,
        profileValue: cand,
        matched: true,
        matchBasis: isExact ? 'exact' : 'normalized',
        explanation: '${kind.name} matched "$cand" (${isExact ? 'exact' : 'normalized'}).',
      );
    }
    if (mode == ArabicNameMatchMode.loose) {
      final cLoose = _looseTranslitKey(cand);
      if (qLoose.isNotEmpty && cLoose == qLoose) {
        return ArabicNameComponentEvidence(
          component: kind,
          queryValue: queryValue,
          profileValue: cand,
          matched: true,
          matchBasis: 'transliteration',
          explanation: '${kind.name} matched "$cand" via transliteration/hamza normalization.',
        );
      }
      // Bounded OCR tolerance (Arabic dot-skeleton equality or edit distance <= 1 on >= 4 chars).
      if (_isOcrTolerantMatch(qNorm, cNorm)) {
        return ArabicNameComponentEvidence(
          component: kind,
          queryValue: queryValue,
          profileValue: cand,
          matched: true,
          matchBasis: 'ocrTolerance',
          explanation: '${kind.name} matched "$cand" only under OCR tolerance (review advised).',
        );
      }
    }
  }

  // 2. No match in this component — if the profile DOES record an explicit value
  // for this component kind, report it as an incompatible/contradictory component
  // (evidence, never an identity verdict).
  if (profileValues.isNotEmpty) {
    final listed = profileValues.take(2).join(' / ');
    return ArabicNameComponentEvidence(
      component: kind,
      queryValue: queryValue,
      profileValue: listed,
      matched: false,
      matchBasis: 'contradiction',
      explanation: '${kind.name} query "$queryValue" conflicts with attested "$listed".',
    );
  }
  return null;
}

double _basisWeight(String basis, ArabicNameComponentKind kind) {
  final kindMult = switch (kind) {
    ArabicNameComponentKind.nasab => 1.3,
    ArabicNameComponentKind.laqab => 1.25,
    ArabicNameComponentKind.kunya => 1.15,
    ArabicNameComponentKind.shuhra => 1.2,
    ArabicNameComponentKind.nisba => 1.0,
    ArabicNameComponentKind.ism => 0.9,
  };
  final basisScore = switch (basis) {
    'exact' => 1.0,
    'normalized' => 0.95,
    'transliteration' => 0.85,
    'ocrTolerance' => 0.65,
    _ => 0.5,
  };
  return basisScore * kindMult;
}

/// Normalizes Arabic (via `fold(..., 'ar')`, normalizing hamza/alif/tāʾ marbūṭa/
/// yāʾ) and Latin transliteration (stripping macrons, dots, ʿ/ʾ, unifying `ibn`/`bin`/`b.`).
String _normLatinOrArabic(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  if (_hasArabic(s)) {
    s = fold(s, 'ar')
        .replaceAll('\u0640', '') // tatwil
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ء', '');
    // Normalize Arabic patronymic "بن" -> "ابن" for consistent comparison.
    s = s.replaceAllMapped(RegExp(r'(^|\s)بن(\s|$)'), (m) => '${m.group(1)}ابن${m.group(2)}');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
  s = fold(
    s,
    'la',
  ).replaceAll(RegExp(r"[ʾʿ'’`‘\-‐‑.]"), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  // Unify Latin patronymic particles: b / bin -> ibn; el -> al.
  s = s
      .replaceAllMapped(RegExp(r'(^|\s)(bin|b)(\s|$)'), (m) => '${m.group(1)}ibn${m.group(3)}')
      .replaceAllMapped(RegExp(r'(^|\s)el(\s|$)'), (m) => '${m.group(1)}al${m.group(2)}');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Aggressive phonetic/transliteration folding used ONLY in `loose` mode
/// (e.g. `al-Ghazzali` == `al-Ghazali`, `ibn Qurtubi` == `al-Qurtubi`,
/// `kh`/`h`, `dh`/`z`, `sh`/`s`, `ou`/`u`, `ee`/`i`, `y`/`i`, stripping `al `).
String _looseTranslitKey(String raw) {
  var s = _normLatinOrArabic(raw);
  if (s.isEmpty) return '';
  if (_hasArabic(s)) {
    // Strip leading definite article ال on tokens for loose Arabic matching.
    final words = [
      for (final w in s.split(' ')) w.startsWith('ال') && w.length > 3 ? w.substring(2) : w,
    ];
    return words.join(' ');
  }
  // Remove definite article "al " and collapse doubled consonants & common translit alternates.
  s = s
      .replaceAllMapped(RegExp(r'(^|\s)al\s+'), (m) => m.group(1)!)
      .replaceAll('ou', 'u')
      .replaceAll('ee', 'i')
      .replaceAll('kh', 'h')
      .replaceAll('gh', 'g')
      .replaceAll('dh', 'd')
      .replaceAll('th', 't')
      .replaceAll('sh', 's')
      .replaceAll('ph', 'f')
      .replaceAll('q', 'k')
      .replaceAll('y', 'i')
      .replaceAllMapped(RegExp(r'([a-z])\1+'), (m) => m.group(1)!);
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Bounded OCR confusion check:
/// - Arabic rasm (dotless skeleton) match for tokens ≥ 4 chars (e.g. `رشد` vs `رسد` or `سينا` vs `شينا`),
/// - OR Levenshtein edit distance == 1 on same-script strings of length ≥ 5.
bool _isOcrTolerantMatch(String a, String b) {
  if (a.isEmpty || b.isEmpty || a == b) return false;
  final aAr = _hasArabic(a), bAr = _hasArabic(b);
  if (aAr != bAr) return false;
  if (aAr) {
    final ra = _arabicRasm(a), rb = _arabicRasm(b);
    if (ra.length >= 4 && ra == rb) return true;
  }
  if (a.length >= 5 && b.length >= 5 && (a.length - b.length).abs() <= 1) {
    return _editDistanceAtMost1(a, b);
  }
  return false;
}

String _arabicRasm(String s) => s
    .replaceAll(RegExp(r'[بتثني]'), 'ب')
    .replaceAll(RegExp(r'[جحخ]'), 'ح')
    .replaceAll(RegExp(r'[دذ]'), 'د')
    .replaceAll(RegExp(r'[رز]'), 'ر')
    .replaceAll(RegExp(r'[سش]'), 'س')
    .replaceAll(RegExp(r'[صض]'), 'ص')
    .replaceAll(RegExp(r'[طظ]'), 'ط')
    .replaceAll(RegExp(r'[عغ]'), 'ع')
    .replaceAll(RegExp(r'[فق]'), 'ف');

bool _editDistanceAtMost1(String a, String b) {
  if (a == b) return true;
  final la = a.length, lb = b.length;
  if ((la - lb).abs() > 1) return false;
  var i = 0, j = 0, edits = 0;
  while (i < la && j < lb) {
    if (a.codeUnitAt(i) == b.codeUnitAt(j)) {
      i++;
      j++;
    } else {
      edits++;
      if (edits > 1) return false;
      if (la > lb) {
        i++;
      } else if (lb > la) {
        j++;
      } else {
        i++;
        j++;
      }
    }
  }
  if (i < la || j < lb) edits++;
  return edits <= 1;
}

bool _hasArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);
bool _blank(String? s) => s == null || s.trim().isEmpty;

bool _isKunyaHead(String norm) =>
    const {'abu', 'abi', 'aba', 'umm', 'ابو', 'ابي', 'ابا', 'ام'}.contains(norm);

bool _isNasabHead(String norm) => const {'ibn', 'bint', 'ben', 'ابن', 'بنت'}.contains(norm);

bool _isSingleLaqab(String norm) => const {
  'al hafid',
  'hafid',
  'al jadd',
  'jadd',
  'al sharih',
  'al rais',
  'al maqtul',
  'الحفيد',
  'الجد',
  'الشارح',
  'الرئيس',
  'المقتول',
}.contains(norm);

bool _isNisbaToken(String raw, String norm) {
  if (_hasArabic(raw)) {
    return norm.startsWith('ال') && norm.length >= 5 && (norm.endsWith('ي') || norm.endsWith('يه'));
  }
  final lower = raw.toLowerCase();
  return (lower.startsWith('al-') || lower.startsWith('el-')) &&
      lower.length >= 6 &&
      (lower.endsWith('i') || lower.endsWith('ī') || lower.endsWith('iyya'));
}

bool _containsWordBoundary(String haystack, String needle) =>
    RegExp('(^|\\s)${RegExp.escape(needle)}(\$|\\s)').hasMatch(haystack);

String _removePhrase(String text, String phrase) {
  final words = text.split(' ');
  final target = _normLatinOrArabic(phrase).split(' ');
  if (target.isEmpty || words.length < target.length) return text;
  for (var i = 0; i <= words.length - target.length; i++) {
    final slice = _normLatinOrArabic(words.sublist(i, i + target.length).join(' '));
    if (slice == target.join(' ')) {
      return [...words.sublist(0, i), ...words.sublist(i + target.length)].join(' ');
    }
  }
  return text;
}

const _knownLaqabs = [
  'الشيخ الرئيس',
  'al-Shaykh al-Raʾīs',
  'al-Shaykh al-Akbar',
  'الشيخ الأكبر',
  'حجة الإسلام',
  'Ḥujjat al-Islām',
  'المعلم الثاني',
  'al-Muʿallim al-Thānī',
  'فيلسوف العرب',
  'Faylasūf al-ʿArab',
  'شيخ الإشراق',
  'Shaykh al-Ishrāq',
  'شيخ الإسلام',
  'Shaykh al-Islām',
  'محيي الدين',
  'Muḥyī al-Dīn',
  'شهاب الدين',
  'Shihāb al-Dīn',
  'تقي الدين',
  'Taqī al-Dīn',
  'شمس الدين',
  'Shams al-Dīn',
  'صدر الدين',
  'Ṣadr al-Dīn',
  'ولي الدين',
  'Walī al-Dīn',
  'زين الدين',
  'Zayn al-Dīn',
  'صدر المتألهين',
  'Ṣadr al-Mutaʾallihīn',
];

const _knownShuhraSingles = {
  'avicenna',
  'averroes',
  'algazel',
  'alpharabius',
  'alfarabi',
  'alkindus',
  'abubacer',
  'avempace',
  'maimonides',
  'rambam',
};
