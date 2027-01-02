import 'package:folio_core/folio_core.dart';

/// Major institutions providing IIIF manifests and scholarly metadata for
/// early Quranic and Islamicate manuscripts (`QUR-07`).
enum QuranManuscriptProvider {
  /// Bibliothèque nationale de France (Gallica) — Public Domain / Etalab 2.0 (Tier A).
  bnfGallica,

  /// Qatar Digital Library / British Library — Public Domain / UK OGL 3.0 (Tier A).
  qdlBl,

  /// Corpus Coranicum (BBAW) — CC BY 3.0 scholarly data / holding-library IIIF (Tier A metadata).
  corpusCoranicum,

  /// Cambridge Digital Library (CUDL) — typically CC BY-NC 4.0 / 3.0 (Tier B).
  cudl,

  /// Leiden University Libraries Digital Collections — per-item CC BY 4.0 (Tier A where cleared).
  leiden,

  /// Universitätsbibliothek Tübingen — Public Domain / CC BY (Tier A where cleared).
  tuebingen,
}

/// Resolved provider identity, canonical IIIF manifest URI, and licence tier
/// for one digitized Quranic manuscript witness.
class QuranManuscriptRef {
  const QuranManuscriptRef({
    required this.provider,
    required this.objectId,
    required this.scopedId,
    required this.manifestUrl,
    required this.recordUrl,
    required this.licenceId,
  });

  final QuranManuscriptProvider provider;
  final String objectId;
  final String scopedId;
  final Uri? manifestUrl;
  final Uri recordUrl;
  final String licenceId;

  Licence get licence => Licence.parse(licenceId);
  CorpusTier get tier => licence.corpusTier;
  bool get storeSafe => licence.storeSafe;

  Map<String, Object?> toJson() => {
    'provider': provider.name,
    'objectId': objectId,
    'scopedId': scopedId,
    if (manifestUrl != null) 'manifestUrl': manifestUrl.toString(),
    'recordUrl': recordUrl.toString(),
    'licence': licenceId,
    'tier': tier.name,
    'storeSafe': storeSafe,
  };
}

final _gallicaArk = RegExp(r'^(btv1b[a-z0-9]+)$', caseSensitive: false);
final _qdlId = RegExp(r'^(vdc_[0-9]+\.0x[0-9a-f]+)$', caseSensitive: false);
final _cudlId = RegExp(r'^(MS-[A-Z0-9-]+)$', caseSensitive: false);
final _ccId = RegExp(r'^([0-9]+)$');

/// Builds the BnF Gallica IIIF Presentation v2 manifest URI for an ARK ID
/// such as `btv1b8415207g` (Arabe 328a, *Codex Parisino-petropolitanus*).
Uri gallicaManifest(String arkId) {
  final clean = arkId.trim().toLowerCase();
  if (!_gallicaArk.hasMatch(clean)) {
    throw FormatException('Invalid BnF Gallica ARK "$arkId" (expected e.g. btv1b8415207g)');
  }
  return Uri.https('gallica.bnf.fr', '/iiif/ark:/12148/$clean/manifest.json');
}

Uri gallicaRecordUrl(String arkId) {
  final clean = arkId.trim().toLowerCase();
  if (!_gallicaArk.hasMatch(clean)) {
    throw FormatException('Invalid BnF Gallica ARK "$arkId"');
  }
  return Uri.https('gallica.bnf.fr', '/ark:/12148/$clean');
}

/// Builds the Qatar Digital Library / British Library IIIF manifest URI.
Uri qdlManifest(String vdcId) {
  final clean = vdcId.trim();
  if (!_qdlId.hasMatch(clean)) {
    throw FormatException('Invalid QDL/BL object ID "$vdcId"');
  }
  return Uri.https('www.qdl.qa', '/iiif/81055/$clean/manifest');
}

Uri qdlRecordUrl(String vdcId) {
  final clean = vdcId.trim();
  if (!_qdlId.hasMatch(clean)) {
    throw FormatException('Invalid QDL/BL object ID "$vdcId"');
  }
  return Uri.https('www.qdl.qa', '/en/archive/81055/$clean');
}

/// Builds the Cambridge Digital Library (CUDL) IIIF manifest URI (Tier B CC BY-NC).
Uri cudlManifest(String msId) {
  final clean = msId.trim().toUpperCase();
  if (!_cudlId.hasMatch(clean)) {
    throw FormatException('Invalid CUDL identifier "$msId" (expected e.g. MS-ADD-01125)');
  }
  return Uri.https('cudl.lib.cam.ac.uk', '/iiif/$clean');
}

Uri cudlRecordUrl(String msId) {
  final clean = msId.trim().toUpperCase();
  if (!_cudlId.hasMatch(clean)) {
    throw FormatException('Invalid CUDL identifier "$msId"');
  }
  return Uri.https('cudl.lib.cam.ac.uk', '/view/$clean');
}

/// Builds the Corpus Coranicum scholarly manuscript record URL (CC BY 3.0 metadata).
Uri corpusCoranicumRecordUrl(String msId) {
  final clean = msId.trim();
  if (!_ccId.hasMatch(clean)) {
    throw FormatException('Invalid Corpus Coranicum manuscript ID "$msId"');
  }
  return Uri.https('corpuscoranicum.de', '/en/manuscripts/$clean');
}

/// Parses a BnF Gallica, QDL/BL, CUDL, or Corpus Coranicum record or IIIF URL
/// into a canonical [QuranManuscriptRef], or returns null for other URLs.
QuranManuscriptRef? parseQuranManuscriptUri(String rawUrl) {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null || !uri.hasAuthority) return null;
  final host = uri.host.toLowerCase();

  if (host == 'gallica.bnf.fr') {
    for (final seg in uri.pathSegments) {
      if (_gallicaArk.hasMatch(seg)) {
        final id = seg.toLowerCase();
        return QuranManuscriptRef(
          provider: QuranManuscriptProvider.bnfGallica,
          objectId: id,
          scopedId: 'gallica:$id',
          manifestUrl: gallicaManifest(id),
          recordUrl: gallicaRecordUrl(id),
          licenceId: 'LicenseRef-Etalab-2.0',
        );
      }
    }
    return null;
  }

  if (host == 'www.qdl.qa' || host == 'qdl.qa') {
    for (final seg in uri.pathSegments) {
      if (_qdlId.hasMatch(seg)) {
        return QuranManuscriptRef(
          provider: QuranManuscriptProvider.qdlBl,
          objectId: seg,
          scopedId: 'qdl:$seg',
          manifestUrl: qdlManifest(seg),
          recordUrl: qdlRecordUrl(seg),
          licenceId: 'LicenseRef-OGL-UK-3.0',
        );
      }
    }
    return null;
  }

  if (host == 'cudl.lib.cam.ac.uk') {
    for (final seg in uri.pathSegments) {
      if (_cudlId.hasMatch(seg)) {
        final id = seg.toUpperCase();
        return QuranManuscriptRef(
          provider: QuranManuscriptProvider.cudl,
          objectId: id,
          scopedId: 'cudl:$id',
          manifestUrl: cudlManifest(id),
          recordUrl: cudlRecordUrl(id),
          licenceId: 'CC-BY-NC-4.0',
        );
      }
    }
    return null;
  }

  if (host == 'corpuscoranicum.de' || host == 'www.corpuscoranicum.de') {
    final segs = uri.pathSegments;
    for (var i = 0; i + 1 < segs.length; i++) {
      if ((segs[i] == 'manuscripts' || segs[i] == 'handschriften') &&
          _ccId.hasMatch(segs[i + 1])) {
        final id = segs[i + 1];
        return QuranManuscriptRef(
          provider: QuranManuscriptProvider.corpusCoranicum,
          objectId: id,
          scopedId: 'cc:$id',
          manifestUrl: null,
          recordUrl: corpusCoranicumRecordUrl(id),
          licenceId: 'CC-BY-3.0',
        );
      }
    }
    return null;
  }

  return null;
}

/// Curated landmark early Quranic codex linking EIW shelfmarks, script/dating,
/// and canonical IIIF/record providers with explicit two-tier licence gating.
class LandmarkQuranCodex {
  const LandmarkQuranCodex({
    required this.id,
    required this.title,
    required this.shelfmark,
    required this.script,
    required this.dating,
    required this.ref,
    this.eiwId = '',
    this.notes = '',
  });

  final String id;
  final String title;
  final String shelfmark;
  final String script;
  final String dating;
  final QuranManuscriptRef ref;
  final String eiwId;
  final String notes;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'shelfmark': shelfmark,
    'script': script,
    'dating': dating,
    if (eiwId.isNotEmpty) 'eiwId': eiwId,
    if (notes.isNotEmpty) 'notes': notes,
    ...ref.toJson(),
  };
}

/// Curated landmark early Quranic codices across Gallica, QDL/BL, Corpus
/// Coranicum, and CUDL (respecting Tier A / Tier B boundaries).
final List<LandmarkQuranCodex> landmarkQuranCodices = [
  LandmarkQuranCodex(
    id: 'bnf-arabe-328a',
    title: 'Codex Parisino-petropolitanus (BnF Arabe 328a)',
    shelfmark: 'Paris, BnF, Arabe 328a',
    script: 'Hijazi',
    dating: 'late 7th c. CE (1st c. AH)',
    ref: QuranManuscriptRef(
      provider: QuranManuscriptProvider.bnfGallica,
      objectId: 'btv1b8415207g',
      scopedId: 'gallica:btv1b8415207g',
      manifestUrl: gallicaManifest('btv1b8415207g'),
      recordUrl: gallicaRecordUrl('btv1b8415207g'),
      licenceId: 'LicenseRef-Etalab-2.0',
    ),
    notes: 'Major early Hijazi witness covering ~45% of the Quranic text; Tier A Gallica IIIF.',
  ),
  LandmarkQuranCodex(
    id: 'bl-or-2165',
    title: 'British Library Or. 2165 (Early Hijazi Codex)',
    shelfmark: 'London, British Library, Or. 2165',
    script: 'Hijazi',
    dating: 'late 7th–early 8th c. CE (1st–2nd c. AH)',
    ref: QuranManuscriptRef(
      provider: QuranManuscriptProvider.qdlBl,
      objectId: 'vdc_100023514755.0x000001',
      scopedId: 'qdl:vdc_100023514755.0x000001',
      manifestUrl: qdlManifest('vdc_100023514755.0x000001'),
      recordUrl: qdlRecordUrl('vdc_100023514755.0x000001'),
      licenceId: 'LicenseRef-OGL-UK-3.0',
    ),
    notes: '121 folios covering Q 7:42–43:71; Tier A OGL-UK-3.0 via QDL/BL IIIF.',
  ),
  LandmarkQuranCodex(
    id: 'cudl-ms-add-01125',
    title: 'Cambridge University Library MS Add. 1125 (Early Kufic Fragment)',
    shelfmark: 'Cambridge, UL, MS Add. 1125',
    script: 'Kufic',
    dating: '8th–9th c. CE (2nd–3rd c. AH)',
    ref: QuranManuscriptRef(
      provider: QuranManuscriptProvider.cudl,
      objectId: 'MS-ADD-01125',
      scopedId: 'cudl:MS-ADD-01125',
      manifestUrl: cudlManifest('MS-ADD-01125'),
      recordUrl: cudlRecordUrl('MS-ADD-01125'),
      licenceId: 'CC-BY-NC-4.0',
    ),
    notes: 'Tier B (CC BY-NC 4.0) Cambridge Digital Library IIIF; excluded from store builds.',
  ),
  LandmarkQuranCodex(
    id: 'cc-sanaa-palimpsest',
    title: 'Sanaa Palimpsest (DAM 01-27.1 · Corpus Coranicum metadata)',
    shelfmark: 'Sanaa, Dār al-Maḫṭūṭāt, 01-27.1',
    script: 'Hijazi (palimpsest lower/upper)',
    dating: '7th c. CE (1st c. AH)',
    ref: QuranManuscriptRef(
      provider: QuranManuscriptProvider.corpusCoranicum,
      objectId: '150',
      scopedId: 'cc:150',
      manifestUrl: null,
      recordUrl: corpusCoranicumRecordUrl('150'),
      licenceId: 'CC-BY-3.0',
    ),
    notes: 'Scholarly metadata and variant readings link (CC BY 3.0); images follow holding-library terms.',
  ),
];

/// Returns landmark codices filtered by build tier (`forStore: true` returns
/// Tier A store-safe providers only, excluding Tier B CC BY-NC CUDL entries).
List<LandmarkQuranCodex> landmarkQuranCodicesFor({required bool forStore}) => [
  for (final c in landmarkQuranCodices)
    if (c.ref.licence.availableInCorpus(forStore: forStore)) c,
];
