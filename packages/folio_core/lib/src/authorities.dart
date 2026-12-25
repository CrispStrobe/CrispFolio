import 'dart:convert';

import 'rights.dart';

/// External authority and repertory identifier schemes (`docs/MEDIEVAL_SOURCES.md`
/// §§3, 7, 8 — `MED-04`).
enum AuthorityScheme {
  gnd,
  wikidata,
  biblissima,
  digitalScriptorium,
  viaf,
  pinakes,
  fama,
  scta,
  drcs,
  clavis,
}

/// Confidence level for author-to-work attribution.
enum AttributionConfidence { certain, probable, uncertain, disputed, anonymous, pseudo }

/// Editorial availability state of a work or recension (`docs/MEDIEVAL_SOURCES.md`
/// §7 — never equate absence of free online text with "unedited").
enum EditorialStatus {
  unknown,
  noModernEditionFound,
  verifiedUnedited,
  partialEdition,
  historicalPrintOnly,
  modernEditionExists,
  lost,
}

/// Provenance and rights header for an imported authority snapshot (Digital
/// Scriptorium CC BY 4.0, Biblissima Etalab 2.0, GND CC0, Wikidata CC0).
class AuthoritySnapshotHeader {
  const AuthoritySnapshotHeader({
    required this.snapshotId,
    required this.scheme,
    required this.rights,
  });

  final String snapshotId;
  final AuthorityScheme scheme;
  final RightsRecord rights;

  Map<String, Object?> toJson() => {
    'snapshotId': snapshotId,
    'scheme': scheme.name,
    'rights': rights.toJson(),
  };

  static AuthoritySnapshotHeader fromJson(Map<String, Object?> j) {
    final schemeName = j['scheme'] as String? ?? '';
    final scheme = AuthorityScheme.values.firstWhere(
      (s) => s.name == schemeName,
      orElse: () => throw FormatException('Unknown authority scheme "$schemeName"'),
    );
    final rawRights = j['rights'];
    if (rawRights is! Map<String, Object?>) {
      throw const FormatException('AuthoritySnapshotHeader requires a "rights" object');
    }
    return AuthoritySnapshotHeader(
      snapshotId: j['snapshotId'] as String? ?? '',
      scheme: scheme,
      rights: RightsRecord.fromJson(rawRights),
    );
  }
}

/// Authority record for a medieval/ancient person (`MED-04`).
///
/// Keeps competing identities and homonyms separate (`competingIdentityIds`),
/// preserves multilingual/script variants, and never auto-merges by name alone.
class PersonAuthority {
  PersonAuthority({
    required this.personId,
    required this.preferredName,
    this.aliases = const [],
    this.scriptForms = const {},
    this.floruit = '',
    Map<AuthorityScheme, String> externalIds = const {},
    this.competingIdentityIds = const [],
    this.attributions = const [],
  }) : externalIds = Map.unmodifiable({
         for (final MapEntry(:key, :value) in externalIds.entries)
           if (value.trim().isNotEmpty) key: value.trim(),
       }) {
    if (personId.trim().isEmpty || preferredName.trim().isEmpty) {
      throw const FormatException('PersonAuthority requires personId and preferredName');
    }
  }

  final String personId;
  final String preferredName;
  final List<String> aliases;
  final Map<String, List<String>> scriptForms;
  final String floruit;
  final Map<AuthorityScheme, String> externalIds;

  /// Explicit IDs of distinct persons who share similar names/homonyms and must
  /// never be merged with this identity.
  final List<String> competingIdentityIds;
  final List<String> attributions;

  Map<String, Object?> toJson() => {
    'personId': personId,
    'preferredName': preferredName,
    if (aliases.isNotEmpty) 'aliases': aliases,
    if (scriptForms.isNotEmpty) 'scriptForms': scriptForms,
    if (floruit.isNotEmpty) 'floruit': floruit,
    if (externalIds.isNotEmpty)
      'externalIds': {for (final e in externalIds.entries) e.key.name: e.value},
    if (competingIdentityIds.isNotEmpty) 'competingIdentityIds': competingIdentityIds,
    if (attributions.isNotEmpty) 'attributions': attributions,
  };

  static PersonAuthority fromJson(Map<String, Object?> j) {
    final rawIds = j['externalIds'] as Map<String, Object?>? ?? const {};
    final ext = <AuthorityScheme, String>{};
    for (final MapEntry(:key, :value) in rawIds.entries) {
      if (value is! String) continue;
      final scheme = AuthorityScheme.values.firstWhere(
        (s) => s.name == key,
        orElse: () => throw FormatException('Unknown authority scheme "$key"'),
      );
      ext[scheme] = value;
    }
    final rawScripts = j['scriptForms'] as Map<String, Object?>? ?? const {};
    final scripts = <String, List<String>>{
      for (final MapEntry(:key, :value) in rawScripts.entries)
        if (value is List) key: value.cast<String>(),
    };
    return PersonAuthority(
      personId: j['personId'] as String? ?? '',
      preferredName: j['preferredName'] as String? ?? '',
      aliases: [...?(j['aliases'] as List<Object?>?)?.cast<String>()],
      scriptForms: scripts,
      floruit: j['floruit'] as String? ?? '',
      externalIds: ext,
      competingIdentityIds: [...?(j['competingIdentityIds'] as List<Object?>?)?.cast<String>()],
      attributions: [...?(j['attributions'] as List<Object?>?)?.cast<String>()],
    );
  }
}

/// Authority record for an abstract work, recension, or extract (`MED-04`).
///
/// Tracks title variants, incipit/explicit, attribution uncertainty,
/// overlapping genres, recension/extract structure, and editorial status.
class WorkAuthority {
  WorkAuthority({
    required this.workId,
    required this.preferredTitle,
    required this.language,
    this.titleVariants = const [],
    this.authorPersonId,
    this.attributionConfidence = AttributionConfidence.uncertain,
    this.alternativeAuthorIds = const [],
    this.genres = const [],
    this.recension = '',
    this.incipit = '',
    this.explicit = '',
    this.isExtract = false,
    this.parentWorkId,
    this.editorialStatus = EditorialStatus.unknown,
    Map<AuthorityScheme, String> externalIds = const {},
    this.attributions = const [],
  }) : externalIds = Map.unmodifiable({
         for (final MapEntry(:key, :value) in externalIds.entries)
           if (value.trim().isNotEmpty) key: value.trim(),
       }) {
    if (workId.trim().isEmpty || preferredTitle.trim().isEmpty) {
      throw const FormatException('WorkAuthority requires workId and preferredTitle');
    }
  }

  final String workId;
  final String preferredTitle;
  final List<String> titleVariants;
  final String language;
  final String? authorPersonId;
  final AttributionConfidence attributionConfidence;
  final List<String> alternativeAuthorIds;
  final List<String> genres;
  final String recension;
  final String incipit;
  final String explicit;
  final bool isExtract;
  final String? parentWorkId;
  final EditorialStatus editorialStatus;
  final Map<AuthorityScheme, String> externalIds;
  final List<String> attributions;

  Map<String, Object?> toJson() => {
    'workId': workId,
    'preferredTitle': preferredTitle,
    'language': language,
    if (titleVariants.isNotEmpty) 'titleVariants': titleVariants,
    'authorPersonId': ?authorPersonId,
    'attributionConfidence': attributionConfidence.name,
    if (alternativeAuthorIds.isNotEmpty) 'alternativeAuthorIds': alternativeAuthorIds,
    if (genres.isNotEmpty) 'genres': genres,
    if (recension.isNotEmpty) 'recension': recension,
    if (incipit.isNotEmpty) 'incipit': incipit,
    if (explicit.isNotEmpty) 'explicit': explicit,
    if (isExtract) 'isExtract': true,
    'parentWorkId': ?parentWorkId,
    'editorialStatus': editorialStatus.name,
    if (externalIds.isNotEmpty)
      'externalIds': {for (final e in externalIds.entries) e.key.name: e.value},
    if (attributions.isNotEmpty) 'attributions': attributions,
  };

  static WorkAuthority fromJson(Map<String, Object?> j) {
    final confName = j['attributionConfidence'] as String? ?? 'uncertain';
    final conf = AttributionConfidence.values.firstWhere(
      (c) => c.name == confName,
      orElse: () => throw FormatException('Unknown attribution confidence "$confName"'),
    );
    final statusName = j['editorialStatus'] as String? ?? 'unknown';
    final status = EditorialStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => throw FormatException('Unknown editorial status "$statusName"'),
    );
    final rawIds = j['externalIds'] as Map<String, Object?>? ?? const {};
    final ext = <AuthorityScheme, String>{};
    for (final MapEntry(:key, :value) in rawIds.entries) {
      if (value is! String) continue;
      final scheme = AuthorityScheme.values.firstWhere(
        (s) => s.name == key,
        orElse: () => throw FormatException('Unknown authority scheme "$key"'),
      );
      ext[scheme] = value;
    }
    return WorkAuthority(
      workId: j['workId'] as String? ?? '',
      preferredTitle: j['preferredTitle'] as String? ?? '',
      language: j['language'] as String? ?? 'la',
      titleVariants: [...?(j['titleVariants'] as List<Object?>?)?.cast<String>()],
      authorPersonId: j['authorPersonId'] as String?,
      attributionConfidence: conf,
      alternativeAuthorIds: [...?(j['alternativeAuthorIds'] as List<Object?>?)?.cast<String>()],
      genres: [...?(j['genres'] as List<Object?>?)?.cast<String>()],
      recension: j['recension'] as String? ?? '',
      incipit: j['incipit'] as String? ?? '',
      explicit: j['explicit'] as String? ?? '',
      isExtract: j['isExtract'] as bool? ?? false,
      parentWorkId: j['parentWorkId'] as String?,
      editorialStatus: status,
      externalIds: ext,
      attributions: [...?(j['attributions'] as List<Object?>?)?.cast<String>()],
    );
  }
}

/// Work and authority crosswalk registry (`MED-04`).
///
/// Enforces two fail-closed guarantees:
/// 1. Snapshot imports require verified permissive metadata rights (CC0, PDM,
///    CC BY 3.0/4.0, or Etalab 2.0) — NC/SA/ND/unverified snapshots are refused.
/// 2. Ambiguous auto-merges are rejected: homonyms, conflicting external IDs,
///    competing identities, differing recensions, or generic title matches never
///    silently collapse into one record.
class AuthorityRegistry {
  AuthorityRegistry();

  final Map<String, PersonAuthority> _persons = {};
  final Map<String, WorkAuthority> _works = {};
  final List<AuthoritySnapshotHeader> _snapshots = [];

  Iterable<PersonAuthority> get persons => _persons.values;
  Iterable<WorkAuthority> get works => _works.values;
  List<AuthoritySnapshotHeader> get snapshots => List.unmodifiable(_snapshots);

  PersonAuthority? person(String personId) => _persons[personId];
  WorkAuthority? work(String workId) => _works[workId];

  PersonAuthority? findPersonByExternalId(AuthorityScheme scheme, String id) {
    final clean = id.trim();
    for (final p in _persons.values) {
      if (p.externalIds[scheme] == clean) return p;
    }
    return null;
  }

  WorkAuthority? findWorkByExternalId(AuthorityScheme scheme, String id) {
    final clean = id.trim();
    for (final w in _works.values) {
      if (w.externalIds[scheme] == clean) return w;
    }
    return null;
  }

  /// Registers or crosswalk-merges [incoming] ONLY when identity is unambiguous.
  ///
  /// Name or alias similarity alone NEVER merges two persons; only an exact
  /// `personId` or non-conflicting external authority ID match merges.
  PersonAuthority registerPerson(PersonAuthority incoming) {
    final matched = <String, PersonAuthority>{};
    if (_persons.containsKey(incoming.personId)) {
      matched[incoming.personId] = _persons[incoming.personId]!;
    }
    for (final MapEntry(:key, :value) in incoming.externalIds.entries) {
      final hit = findPersonByExternalId(key, value);
      if (hit != null) matched[hit.personId] = hit;
    }

    if (matched.length > 1) {
      throw FormatException(
        'Ambiguous person merge for "${incoming.preferredName}": '
        'external IDs match multiple identities (${matched.keys.join(', ')})',
      );
    }
    if (matched.isEmpty) {
      _persons[incoming.personId] = incoming;
      return incoming;
    }

    final existing = matched.values.single;
    if (existing.competingIdentityIds.contains(incoming.personId) ||
        incoming.competingIdentityIds.contains(existing.personId)) {
      throw FormatException(
        'Refusing to merge competing person identities '
        '"${existing.personId}" and "${incoming.personId}"',
      );
    }
    for (final MapEntry(:key, :value) in incoming.externalIds.entries) {
      final cur = existing.externalIds[key];
      if (cur != null && cur != value) {
        throw FormatException(
          'Ambiguous person merge for "${existing.personId}": '
          'conflicting ${key.name} IDs ("$cur" vs "$value")',
        );
      }
    }

    final mergedAliases = <String>{
      ...existing.aliases,
      ...incoming.aliases,
      if (incoming.preferredName != existing.preferredName) incoming.preferredName,
    }..remove(existing.preferredName);

    final mergedScripts = <String, List<String>>{
      for (final e in existing.scriptForms.entries) e.key: List.of(e.value),
    };
    for (final MapEntry(:key, :value) in incoming.scriptForms.entries) {
      final cur = mergedScripts.putIfAbsent(key, () => <String>[]);
      for (final v in value) {
        if (!cur.contains(v)) cur.add(v);
      }
    }

    final merged = PersonAuthority(
      personId: existing.personId,
      preferredName: existing.preferredName,
      aliases: mergedAliases.toList(),
      scriptForms: mergedScripts,
      floruit: existing.floruit.isNotEmpty ? existing.floruit : incoming.floruit,
      externalIds: {...existing.externalIds, ...incoming.externalIds},
      competingIdentityIds: {
        ...existing.competingIdentityIds,
        ...incoming.competingIdentityIds,
      }.toList(),
      attributions: {...existing.attributions, ...incoming.attributions}.toList(),
    );
    _persons[existing.personId] = merged;
    return merged;
  }

  /// Registers or crosswalk-merges [incoming] ONLY when work identity is
  /// unambiguous (same `workId` or non-conflicting external IDs, compatible
  /// author, recension, and extract status). Generic title matches never merge.
  WorkAuthority registerWork(WorkAuthority incoming) {
    final matched = <String, WorkAuthority>{};
    if (_works.containsKey(incoming.workId)) {
      matched[incoming.workId] = _works[incoming.workId]!;
    }
    for (final MapEntry(:key, :value) in incoming.externalIds.entries) {
      final hit = findWorkByExternalId(key, value);
      if (hit != null) matched[hit.workId] = hit;
    }

    if (matched.length > 1) {
      throw FormatException(
        'Ambiguous work merge for "${incoming.preferredTitle}": '
        'external IDs match multiple works (${matched.keys.join(', ')})',
      );
    }
    if (matched.isEmpty) {
      _works[incoming.workId] = incoming;
      return incoming;
    }

    final existing = matched.values.single;
    if (existing.isExtract != incoming.isExtract) {
      throw FormatException(
        'Ambiguous work merge for "${existing.workId}": '
        'cannot merge abstract work with extract',
      );
    }
    if (existing.recension.isNotEmpty &&
        incoming.recension.isNotEmpty &&
        existing.recension != incoming.recension) {
      throw FormatException(
        'Ambiguous work merge for "${existing.workId}": '
        'conflicting recensions ("${existing.recension}" vs "${incoming.recension}")',
      );
    }
    if (existing.authorPersonId != null &&
        incoming.authorPersonId != null &&
        existing.authorPersonId != incoming.authorPersonId) {
      throw FormatException(
        'Ambiguous work merge for "${existing.workId}": '
        'conflicting authors ("${existing.authorPersonId}" vs "${incoming.authorPersonId}")',
      );
    }
    for (final MapEntry(:key, :value) in incoming.externalIds.entries) {
      final cur = existing.externalIds[key];
      if (cur != null && cur != value) {
        throw FormatException(
          'Ambiguous work merge for "${existing.workId}": '
          'conflicting ${key.name} IDs ("$cur" vs "$value")',
        );
      }
    }

    final mergedVariants = <String>{
      ...existing.titleVariants,
      ...incoming.titleVariants,
      if (incoming.preferredTitle != existing.preferredTitle) incoming.preferredTitle,
    }..remove(existing.preferredTitle);

    final merged = WorkAuthority(
      workId: existing.workId,
      preferredTitle: existing.preferredTitle,
      language: existing.language,
      titleVariants: mergedVariants.toList(),
      authorPersonId: existing.authorPersonId ?? incoming.authorPersonId,
      attributionConfidence: existing.attributionConfidence == AttributionConfidence.uncertain
          ? incoming.attributionConfidence
          : existing.attributionConfidence,
      alternativeAuthorIds: {
        ...existing.alternativeAuthorIds,
        ...incoming.alternativeAuthorIds,
      }.toList(),
      genres: {...existing.genres, ...incoming.genres}.toList(),
      recension: existing.recension.isNotEmpty ? existing.recension : incoming.recension,
      incipit: existing.incipit.isNotEmpty ? existing.incipit : incoming.incipit,
      explicit: existing.explicit.isNotEmpty ? existing.explicit : incoming.explicit,
      isExtract: existing.isExtract,
      parentWorkId: existing.parentWorkId ?? incoming.parentWorkId,
      editorialStatus: existing.editorialStatus == EditorialStatus.unknown
          ? incoming.editorialStatus
          : existing.editorialStatus,
      externalIds: {...existing.externalIds, ...incoming.externalIds},
      attributions: {...existing.attributions, ...incoming.attributions}.toList(),
    );
    _works[existing.workId] = merged;
    return merged;
  }

  /// Imports an explicitly licensed authority snapshot (Digital Scriptorium CC
  /// BY 4.0, Biblissima Etalab 2.0, GND CC0, or Wikidata CC0).
  ///
  /// Fails closed if [header.rights] is not verified permissive metadata.
  ({int personsImported, int worksImported}) importSnapshot({
    required AuthoritySnapshotHeader header,
    List<PersonAuthority> persons = const [],
    List<WorkAuthority> works = const [],
    bool forStore = true,
  }) {
    final report = validatePermissiveRights(
      [header.rights],
      requiredLayers: {RightsLayer.metadata},
      forStore: forStore,
    );
    if (!report.allowed) {
      final msg = report.issues.map((i) => i.toString()).join('; ');
      throw FormatException('Refusing authority snapshot "${header.snapshotId}": $msg');
    }
    final credit = report.formatAttribution(includeEvidence: false);

    // Stage into a copy check? Validate all merges cleanly:
    for (final p in persons) {
      registerPerson(
        PersonAuthority(
          personId: p.personId,
          preferredName: p.preferredName,
          aliases: p.aliases,
          scriptForms: p.scriptForms,
          floruit: p.floruit,
          externalIds: p.externalIds,
          competingIdentityIds: p.competingIdentityIds,
          attributions: {...p.attributions, credit}.toList(),
        ),
      );
    }
    for (final w in works) {
      registerWork(
        WorkAuthority(
          workId: w.workId,
          preferredTitle: w.preferredTitle,
          language: w.language,
          titleVariants: w.titleVariants,
          authorPersonId: w.authorPersonId,
          attributionConfidence: w.attributionConfidence,
          alternativeAuthorIds: w.alternativeAuthorIds,
          genres: w.genres,
          recension: w.recension,
          incipit: w.incipit,
          explicit: w.explicit,
          isExtract: w.isExtract,
          parentWorkId: w.parentWorkId,
          editorialStatus: w.editorialStatus,
          externalIds: w.externalIds,
          attributions: {...w.attributions, credit}.toList(),
        ),
      );
    }
    _snapshots.add(header);
    return (personsImported: persons.length, worksImported: works.length);
  }

  /// Finds all persons matching [query] in `preferredName`, `aliases`, or
  /// `scriptForms`, returning multiple records when homonyms exist.
  List<PersonAuthority> findPersons(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return [
      for (final p in _persons.values)
        if (p.preferredName.toLowerCase().contains(q) ||
            p.aliases.any((a) => a.toLowerCase().contains(q)) ||
            p.scriptForms.values.any((list) => list.any((s) => s.toLowerCase().contains(q))))
          p,
    ];
  }

  /// Finds all works matching [query] in title, variants, or incipit/explicit.
  List<WorkAuthority> findWorks(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return [
      for (final w in _works.values)
        if (w.preferredTitle.toLowerCase().contains(q) ||
            w.titleVariants.any((t) => t.toLowerCase().contains(q)) ||
            w.incipit.toLowerCase().contains(q) ||
            w.explicit.toLowerCase().contains(q))
          w,
    ];
  }

  /// Exports deduplicated source attributions across all imported snapshots.
  String exportAttributions({bool includeEvidence = true}) => RightsReport(
    records: [for (final s in _snapshots) s.rights],
    issues: const [],
  ).formatAttribution(includeEvidence: includeEvidence);

  Map<String, Object?> toJson() => {
    'version': 1,
    'snapshots': [for (final s in _snapshots) s.toJson()],
    'persons': [for (final p in _persons.values) p.toJson()],
    'works': [for (final w in _works.values) w.toJson()],
  };

  static AuthorityRegistry fromJson(Map<String, Object?> j) {
    final reg = AuthorityRegistry();
    final rawSnaps = j['snapshots'] as List<Object?>? ?? const [];
    final rawPersons = j['persons'] as List<Object?>? ?? const [];
    final rawWorks = j['works'] as List<Object?>? ?? const [];
    for (final s in rawSnaps) {
      if (s is Map<String, Object?>) reg._snapshots.add(AuthoritySnapshotHeader.fromJson(s));
    }
    for (final p in rawPersons) {
      if (p is Map<String, Object?>) reg.registerPerson(PersonAuthority.fromJson(p));
    }
    for (final w in rawWorks) {
      if (w is Map<String, Object?>) reg.registerWork(WorkAuthority.fromJson(w));
    }
    return reg;
  }
}

/// Parses a simplified JSON authority snapshot from Wikidata (CC0), GND (CC0),
/// Biblissima (Etalab 2.0), or Digital Scriptorium (CC BY 4.0) into
/// [PersonAuthority] and [WorkAuthority] lists for [AuthorityRegistry.importSnapshot].
({List<PersonAuthority> persons, List<WorkAuthority> works}) parseAuthoritySnapshotJson(
  String jsonSource, {
  required AuthorityScheme scheme,
}) {
  final decoded = jsonDecode(jsonSource);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Authority snapshot JSON must be an object');
  }
  final rawPersons = decoded['persons'] as List<Object?>? ?? const [];
  final rawWorks = decoded['works'] as List<Object?>? ?? const [];

  final persons = <PersonAuthority>[];
  for (final item in rawPersons) {
    if (item is! Map<String, Object?>) continue;
    final id = (item['id'] as String? ?? '').trim();
    final label = (item['label'] as String? ?? '').trim();
    if (id.isEmpty || label.isEmpty) continue;
    final ext = <AuthorityScheme, String>{scheme: id};
    if (item['gnd'] case final String g when g.trim().isNotEmpty) {
      ext[AuthorityScheme.gnd] = g.trim();
    }
    if (item['wikidata'] case final String q when q.trim().isNotEmpty) {
      ext[AuthorityScheme.wikidata] = q.trim();
    }
    if (item['biblissima'] case final String b when b.trim().isNotEmpty) {
      ext[AuthorityScheme.biblissima] = b.trim();
    }
    if (item['viaf'] case final String v when v.trim().isNotEmpty) {
      ext[AuthorityScheme.viaf] = v.trim();
    }
    persons.add(
      PersonAuthority(
        personId: (item['personId'] as String?)?.trim().isNotEmpty == true
            ? (item['personId']! as String).trim()
            : 'person:${scheme.name}:$id',
        preferredName: label,
        aliases: [...?(item['aliases'] as List<Object?>?)?.cast<String>()],
        floruit: (item['floruit'] as String? ?? '').trim(),
        externalIds: ext,
        competingIdentityIds: [
          ...?(item['competingIdentityIds'] as List<Object?>?)?.cast<String>(),
        ],
      ),
    );
  }

  final works = <WorkAuthority>[];
  for (final item in rawWorks) {
    if (item is! Map<String, Object?>) continue;
    final id = (item['id'] as String? ?? '').trim();
    final title = (item['title'] as String? ?? '').trim();
    if (id.isEmpty || title.isEmpty) continue;
    final ext = <AuthorityScheme, String>{scheme: id};
    if (item['gnd'] case final String g when g.trim().isNotEmpty) {
      ext[AuthorityScheme.gnd] = g.trim();
    }
    if (item['wikidata'] case final String q when q.trim().isNotEmpty) {
      ext[AuthorityScheme.wikidata] = q.trim();
    }
    if (item['biblissima'] case final String b when b.trim().isNotEmpty) {
      ext[AuthorityScheme.biblissima] = b.trim();
    }
    final confName = item['attributionConfidence'] as String? ?? 'uncertain';
    final conf = AttributionConfidence.values.firstWhere(
      (c) => c.name == confName,
      orElse: () => AttributionConfidence.uncertain,
    );
    final statusName = item['editorialStatus'] as String? ?? 'unknown';
    final status = EditorialStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => EditorialStatus.unknown,
    );
    works.add(
      WorkAuthority(
        workId: (item['workId'] as String?)?.trim().isNotEmpty == true
            ? (item['workId']! as String).trim()
            : 'work:${scheme.name}:$id',
        preferredTitle: title,
        language: (item['language'] as String? ?? 'la').trim(),
        titleVariants: [...?(item['titleVariants'] as List<Object?>?)?.cast<String>()],
        authorPersonId: item['authorPersonId'] as String?,
        attributionConfidence: conf,
        alternativeAuthorIds: [
          ...?(item['alternativeAuthorIds'] as List<Object?>?)?.cast<String>(),
        ],
        genres: [...?(item['genres'] as List<Object?>?)?.cast<String>()],
        recension: (item['recension'] as String? ?? '').trim(),
        incipit: (item['incipit'] as String? ?? '').trim(),
        explicit: (item['explicit'] as String? ?? '').trim(),
        isExtract: item['isExtract'] as bool? ?? false,
        parentWorkId: item['parentWorkId'] as String?,
        editorialStatus: status,
        externalIds: ext,
      ),
    );
  }

  return (persons: persons, works: works);
}
