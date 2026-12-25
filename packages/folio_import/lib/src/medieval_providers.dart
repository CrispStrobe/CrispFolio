import 'package:folio_core/folio_core.dart';

import 'iiif.dart';
import 'tokenise.dart';

/// Priority medieval and early-print digitisation providers supported by
/// CrispFolio's `MED-02` IIIF/metadata adapters (`docs/MEDIEVAL_SOURCES.md` §4).
enum MedievalProvider {
  /// Bayerische Staatsbibliothek / Munich Digitisation Center (MDZ).
  bsb,

  /// Staatsbibliothek zu Berlin – Preußischer Kulturbesitz (SBB).
  sbb,

  /// Universitätsbibliothek Johann Christian Senckenberg Frankfurt am Main.
  ubFrankfurt,
}

/// Resolved provider identity and canonical URLs for one digitised witness.
class MedievalProviderRef {
  const MedievalProviderRef({
    required this.provider,
    required this.objectId,
    required this.scopedId,
    required this.manifestUrl,
    required this.recordUrl,
  });

  final MedievalProvider provider;
  final String objectId;

  /// Scoped deduplication key, e.g. `bsb:bsb00038569`, `sbb:PPN123456789`,
  /// `ubf:123456`.
  final String scopedId;
  final Uri manifestUrl;
  final Uri recordUrl;
}

final _bsbId = RegExp(r'^bsb\d+$', caseSensitive: false);
final _sbbPpn = RegExp(r'^(?:PPN)?(\d{6,12}[0-9Xx]?)$', caseSensitive: false);
final _ubfId = RegExp(r'^[A-Za-z0-9._-]+$');

String _normaliseBsbId(String objectId) {
  final clean = objectId.trim().toLowerCase();
  if (!_bsbId.hasMatch(clean)) {
    throw FormatException('Invalid BSB/MDZ identifier "$objectId" (expected e.g. bsb00038569)');
  }
  return clean;
}

String _normaliseSbbPpn(String ppn) {
  final m = _sbbPpn.firstMatch(ppn.trim());
  if (m == null) {
    throw FormatException('Invalid SBB Berlin PPN "$ppn" (expected e.g. PPN749031527)');
  }
  return 'PPN${m[1]!.toUpperCase()}';
}

String _normaliseUbfId(String objectId) {
  final clean = objectId.trim();
  if (clean.isEmpty || !_ubfId.hasMatch(clean) || clean.contains('..')) {
    throw FormatException('Invalid UB Frankfurt object identifier "$objectId"');
  }
  return clean;
}

/// Builds the IIIF Presentation v2 manifest URI for a BSB/MDZ object such as
/// `bsb00038569` (Peter Lombard) or `bsb00106067` (Marsilius of Inghen).
Uri bsbManifest(String objectId) {
  final id = _normaliseBsbId(objectId);
  return Uri.https('api.digitale-sammlungen.de', '/iiif/presentation/v2/$id/manifest');
}

/// Builds the human-readable BSB/MDZ item record URL for [objectId].
Uri bsbRecordUrl(String objectId) {
  final id = _normaliseBsbId(objectId);
  return Uri.https('www.digitale-sammlungen.de', '/de/details/$id');
}

/// Builds the IIIF Presentation manifest URI for a Staatsbibliothek zu Berlin
/// object identified by its PPN (with or without leading `PPN`).
Uri sbbManifest(String ppn) {
  final id = _normaliseSbbPpn(ppn);
  return Uri.https('content.staatsbibliothek-berlin.de', '/dc/$id/manifest');
}

/// Builds the human-readable SBB Berlin item record URL for [ppn].
Uri sbbRecordUrl(String ppn) {
  final id = _normaliseSbbPpn(ppn);
  return Uri.https('digital.staatsbibliothek-berlin.de', '/werkansicht/', {'PPN': id});
}

/// Builds the IIIF Presentation manifest URI for a UB Frankfurt digital object.
Uri ubFrankfurtManifest(String objectId) {
  final id = _normaliseUbfId(objectId);
  return Uri.https('sammlungen.ub.uni-frankfurt.de', '/i3f/v20/$id/manifest');
}

/// Builds the human-readable UB Frankfurt item record URL for [objectId].
Uri ubFrankfurtRecordUrl(String objectId) {
  final id = _normaliseUbfId(objectId);
  return Uri.https('sammlungen.ub.uni-frankfurt.de', '/content/titleinfo/$id');
}

/// Parses a BSB/MDZ, SBB Berlin, or UB Frankfurt manifest or record URL into a
/// canonical [MedievalProviderRef], or returns null for other URLs.
MedievalProviderRef? parseMedievalProviderUri(String rawUrl) {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null || !uri.hasAuthority) return null;
  final host = uri.host.toLowerCase();

  if (host == 'api.digitale-sammlungen.de' || host == 'www.digitale-sammlungen.de') {
    for (final seg in uri.pathSegments) {
      if (_bsbId.hasMatch(seg)) {
        final id = seg.toLowerCase();
        return MedievalProviderRef(
          provider: MedievalProvider.bsb,
          objectId: id,
          scopedId: 'bsb:$id',
          manifestUrl: bsbManifest(id),
          recordUrl: bsbRecordUrl(id),
        );
      }
    }
    return null;
  }

  if (host == 'content.staatsbibliothek-berlin.de' ||
      host == 'digital.staatsbibliothek-berlin.de') {
    final queryPpn = uri.queryParameters['PPN'] ?? uri.queryParameters['ppn'];
    final candidate =
        queryPpn ?? uri.pathSegments.where((s) => s.toUpperCase().startsWith('PPN')).firstOrNull;
    if (candidate != null && _sbbPpn.hasMatch(candidate)) {
      final id = _normaliseSbbPpn(candidate);
      return MedievalProviderRef(
        provider: MedievalProvider.sbb,
        objectId: id,
        scopedId: 'sbb:$id',
        manifestUrl: sbbManifest(id),
        recordUrl: sbbRecordUrl(id),
      );
    }
    return null;
  }

  if (host == 'sammlungen.ub.uni-frankfurt.de') {
    final segs = uri.pathSegments;
    String? id;
    for (var i = 0; i + 1 < segs.length; i++) {
      if ((segs[i] == 'v20' || segs[i] == 'titleinfo' || segs[i] == 'pageview') &&
          segs[i + 1].isNotEmpty) {
        id = segs[i + 1];
        break;
      }
    }
    if (id != null && _ubfId.hasMatch(id) && !id.contains('..')) {
      return MedievalProviderRef(
        provider: MedievalProvider.ubFrankfurt,
        objectId: id,
        scopedId: 'ubf:$id',
        manifestUrl: ubFrankfurtManifest(id),
        recordUrl: ubFrankfurtRecordUrl(id),
      );
    }
    return null;
  }

  return null;
}

/// Normalized medieval/early-print witness extracted from an IIIF manifest with
/// explicit per-layer rights records (fail-closed; no unapproved bytes bundled).
class MedievalWitness {
  const MedievalWitness({
    required this.sourceId,
    required this.manifestUrl,
    required this.recordUrl,
    required this.manifest,
    required this.rights,
    required this.retrievedAt,
    this.provider,
    this.manifestChecksum = '',
  });

  final MedievalProvider? provider;
  final String sourceId;
  final String manifestUrl;
  final String recordUrl;
  final IiifManifest manifest;
  final List<RightsRecord> rights;
  final String retrievedAt;
  final String manifestChecksum;

  /// Validates this witness's per-layer rights fail-closed.
  RightsReport validatePermissive({
    Set<RightsLayer> requiredLayers = const {RightsLayer.images, RightsLayer.metadata},
    bool forStore = false,
  }) => validatePermissiveRights(rights, requiredLayers: requiredLayers, forStore: forStore);

  /// Converts a rights-cleared witness into a `.folio` [PackBuilder] preserving
  /// canvas order, foliation labels, structural ranges, source links, and
  /// multi-layer attribution without bundling any unapproved image bytes.
  ///
  /// Throws [FormatException] if [validatePermissive] reports any issue.
  PackBuilder toOfflinePackBuilder({
    required String packId,
    required String language,
    String? author,
    String? edition,
    bool forStore = false,
    Map<String, String> folioTexts = const {},
  }) {
    final report = validatePermissive(forStore: forStore);
    if (!report.allowed) {
      final summary = report.issues.map((i) => i.toString()).join('; ');
      throw FormatException('Refusing to pack uncleared witness "$sourceId": $summary');
    }

    final imageRecord = rights.where((r) => r.layer == RightsLayer.images).firstOrNull;
    final metaRecord = rights.where((r) => r.layer == RightsLayer.metadata).firstOrNull;
    final packLicence = imageRecord?.licence ?? metaRecord?.licence;
    if (packLicence == null) {
      throw FormatException('No resolved licence for witness "$sourceId"');
    }

    final notes = <String>[
      'sourceId: $sourceId',
      if (manifestUrl.isNotEmpty) 'manifest: $manifestUrl',
      if (manifestChecksum.isNotEmpty) 'manifestSha256: $manifestChecksum',
      'retrievedAt: $retrievedAt',
      for (final link in manifest.seeAlso)
        'seeAlso: ${link.id}${link.format.isNotEmpty ? ' (${link.format})' : ''}',
      for (final r in rights)
        if (r.evidenceUrl.isNotEmpty) 'evidence(${r.layer.name}): ${r.evidenceUrl}',
    ];

    final info = PackInfo(
      id: packId,
      title: manifest.title.isNotEmpty ? manifest.title : sourceId,
      author: author,
      edition: edition,
      language: language,
      references: 'plain',
      licence: packLicence,
      attribution: report.formatAttribution(includeEvidence: false),
      source: recordUrl.isNotEmpty ? recordUrl : manifestUrl,
      notes: notes,
    );

    final builder = PackBuilder(info);
    final canvasTokenStart = <String, int>{};
    final canvasTokenEnd = <String, int>{};

    for (final canvas in manifest.canvases) {
      final folio = canvas.label.isNotEmpty ? canvas.label : '${canvas.index}';
      final start = builder.tokenCount;
      final text = folioTexts[folio] ?? '';
      if (text.trim().isNotEmpty) {
        addPassage(builder, folio, text);
      } else {
        builder.passage(folio);
      }
      final end = builder.tokenCount;
      builder.annotations.add(
        Annotation('page', start, end, {
          'n': folio,
          'index': '${canvas.index}',
          if (canvas.id.isNotEmpty) 'canvas': canvas.id,
          if (canvas.imageUrl.isNotEmpty) 'image': canvas.imageUrl,
          if (canvas.serviceId.isNotEmpty) 'service': canvas.serviceId,
        }),
      );
      if (canvas.id.isNotEmpty) {
        final key = _stripFragment(canvas.id);
        canvasTokenStart[key] = start;
        canvasTokenEnd[key] = end;
      }
    }

    void addRanges(List<IiifRange> ranges, int depth) {
      for (final r in ranges) {
        final starts = <int>[], ends = <int>[];
        void collectCanvases(IiifRange node) {
          for (final cid in node.canvasIds) {
            final key = _stripFragment(cid);
            if (canvasTokenStart.containsKey(key)) {
              starts.add(canvasTokenStart[key]!);
              ends.add(canvasTokenEnd[key]!);
            }
          }
          for (final child in node.children) {
            collectCanvases(child);
          }
        }

        collectCanvases(r);
        if (starts.isNotEmpty) {
          starts.sort();
          ends.sort();
          builder.annotations.add(
            Annotation('range', starts.first, ends.last, {
              if (r.id.isNotEmpty) 'id': r.id,
              if (r.label.isNotEmpty) 'label': r.label,
              'depth': '$depth',
            }),
          );
        }
        addRanges(r.children, depth + 1);
      }
    }

    addRanges(manifest.ranges, 0);
    return builder;
  }
}

String _stripFragment(String uri) {
  final hash = uri.indexOf('#');
  return hash < 0 ? uri : uri.substring(0, hash);
}

String _metadataLicenceFromManifest(IiifManifest manifest) {
  for (final MapEntry(:key, :value) in manifest.metadata.entries) {
    final k = key.toLowerCase();
    if ((k.contains('metadata') || k.contains('metadaten')) &&
        (k.contains('licen') ||
            k.contains('lizen') ||
            k.contains('rights') ||
            k.contains('recht'))) {
      return value.trim();
    }
  }
  return '';
}

/// Adapts a parsed [IiifManifest] (BSB/MDZ, SBB Berlin, UB Frankfurt, or
/// generic IIIF v2/v3) into a [MedievalWitness] with separate `images` and
/// `metadata` [RightsRecord]s.
///
/// Fails closed: never assumes CC0 or public domain when no explicit licence
/// URI is present on a layer.
MedievalWitness adaptMedievalManifest(
  IiifManifest manifest, {
  required String retrievedAt,
  String? manifestUrl,
  String? recordUrl,
  String? imageEvidenceUrl,
  String? metadataLicenceUri,
  String? metadataEvidenceUrl,
  String manifestChecksum = '',
  RightsReviewStatus reviewStatus = RightsReviewStatus.unverified,
}) {
  final effectiveManifestUrl = (manifestUrl?.trim().isNotEmpty ?? false)
      ? manifestUrl!.trim()
      : manifest.id;
  final providerRef =
      parseMedievalProviderUri(effectiveManifestUrl) ??
      parseMedievalProviderUri(recordUrl ?? '') ??
      manifest.homepage
          .map((l) => parseMedievalProviderUri(l.id))
          .whereType<MedievalProviderRef>()
          .firstOrNull;

  final effectiveRecordUrl = (recordUrl?.trim().isNotEmpty ?? false)
      ? recordUrl!.trim()
      : (manifest.homepage.firstOrNull?.id.isNotEmpty ?? false)
      ? manifest.homepage.first.id
      : (providerRef?.recordUrl.toString() ?? effectiveManifestUrl);

  final sourceId = providerRef?.scopedId ?? effectiveManifestUrl;
  final imgEvidence = (imageEvidenceUrl?.trim().isNotEmpty ?? false)
      ? imageEvidenceUrl!.trim()
      : effectiveRecordUrl;
  final metaUri = (metadataLicenceUri?.trim().isNotEmpty ?? false)
      ? metadataLicenceUri!.trim()
      : _metadataLicenceFromManifest(manifest);
  final metaEvidence = (metadataEvidenceUrl?.trim().isNotEmpty ?? false)
      ? metadataEvidenceUrl!.trim()
      : (manifest.seeAlso.firstOrNull?.id.isNotEmpty ?? false)
      ? manifest.seeAlso.first.id
      : effectiveRecordUrl;

  final imageRights = RightsRecord.fromLicenceUri(
    layer: RightsLayer.images,
    licenceUri: manifest.rights,
    evidenceUrl: imgEvidence,
    retrievedAt: retrievedAt,
    sourceId: sourceId,
    rightsHolder: manifest.attribution,
    attribution: manifest.attribution,
    checksum: manifestChecksum,
    reviewStatus: reviewStatus,
  );

  final metadataRights = RightsRecord.fromLicenceUri(
    layer: RightsLayer.metadata,
    licenceUri: metaUri,
    evidenceUrl: metaEvidence,
    retrievedAt: retrievedAt,
    sourceId: sourceId,
    rightsHolder: manifest.attribution,
    attribution: manifest.attribution,
    checksum: manifestChecksum,
    reviewStatus: reviewStatus,
  );

  return MedievalWitness(
    provider: providerRef?.provider,
    sourceId: sourceId,
    manifestUrl: effectiveManifestUrl,
    recordUrl: effectiveRecordUrl,
    manifest: manifest,
    rights: [imageRights, metadataRights],
    retrievedAt: retrievedAt,
    manifestChecksum: manifestChecksum,
  );
}
