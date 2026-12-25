import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'export.dart';

/// Kind of scholarly contribution packaged for upload to a CrispFolio server,
/// GitHub PR, or Hugging Face dataset (`cstr/crispfolio-sources`).
enum ContributionKind {
  ocrCorrection('ocr-correction'),
  translation('translation'),
  edition('edition');

  const ContributionKind(this.slug);

  final String slug;
}

/// Allowed open licences for public scholarly contributions.
const contributionLicences = ['CC0-1.0', 'CC-BY-4.0', 'CC-BY-SA-4.0', 'Public-Domain'];

/// Metadata describing a scholarly translation or proofread OCR contribution.
class ContributionMetadata {
  const ContributionMetadata({
    required this.kind,
    required this.author,
    required this.work,
    required this.language,
    required this.source,
    required this.licence,
    required this.contributor,
    this.edition = '',
    this.notes = '',
  });

  final ContributionKind kind;
  final String author;
  final String work;
  final String language;
  final String source;
  final String licence;
  final String contributor;
  final String edition;
  final String notes;

  /// Canonical catalog path under `cstr/crispfolio-sources`:
  /// `authors/<author>/works/<work>/<source>/<lang>-<kind>.tei.xml`.
  String get targetPath =>
      'authors/${_slug(author)}/works/${_slug(work)}/${_slug(source)}/'
      '${_slug(language)}-${kind.slug}.tei.xml';

  static String _slug(String value) {
    final cleaned = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return cleaned.isEmpty ? 'unknown' : cleaned;
  }
}

/// A packaged, checksummed contribution archive ready for upload or PR review.
class ContributionArchive {
  const ContributionArchive({
    required this.fileName,
    required this.zipBytes,
    required this.manifest,
  });

  final String fileName;
  final Uint8List zipBytes;
  final Map<String, Object?> manifest;
}

/// Builds a review-ready `.zip` contribution bundle containing `manifest.json`,
/// TEI XML (`text.tei.xml`), optional `.folio` pack (`text.folio`), and a
/// human-readable `README.txt`.
///
/// Rejects unclear or proprietary licences so every uploaded translation or OCR
/// edition carries an explicit open licence declaration.
ContributionArchive buildContributionArchive(
  Pack pack, {
  required ContributionMetadata meta,
  Pack? sourcePack,
  Uint8List? packBytes,
  DateTime? timestamp,
}) {
  if (!contributionLicences.contains(meta.licence)) {
    throw FormatException(
      'Unsupported contribution licence "${meta.licence}". '
      'Choose one of: ${contributionLicences.join(', ')}.',
    );
  }
  if (meta.author.trim().isEmpty || meta.work.trim().isEmpty) {
    throw const FormatException('Author and work are required for a contribution.');
  }
  if (meta.contributor.trim().isEmpty) {
    throw const FormatException('Contributor credit is required.');
  }

  final teiBytes = exportText(
    pack,
    'tei',
    beside: [?sourcePack],
    edition: pack.layerNames.contains(editionLayer),
  );
  final summary = summarizeProofread(pack);
  final teiSha = sha256.convert(teiBytes).toString();
  final packSha = packBytes == null ? null : sha256.convert(packBytes).toString();
  final created = (timestamp ?? DateTime.now().toUtc()).toIso8601String();

  final manifest = <String, Object?>{
    'schema': 'crispfolio-contribution/v1',
    'created': created,
    'kind': meta.kind.slug,
    'packId': pack.info.id,
    'author': meta.author.trim(),
    'work': meta.work.trim(),
    'language': meta.language.trim(),
    'source': meta.source.trim(),
    if (meta.edition.trim().isNotEmpty) 'edition': meta.edition.trim(),
    'licence': meta.licence,
    'contributor': meta.contributor.trim(),
    if (meta.notes.trim().isNotEmpty) 'notes': meta.notes.trim(),
    'targetPath': meta.targetPath,
    'passages': pack.passageCount,
    'tokens': pack.tokenCount,
    'proofread': summary.toJson(),
    'files': {
      'text.tei.xml': {'bytes': teiBytes.length, 'sha256': teiSha},
      if (packBytes != null) 'text.folio': {'bytes': packBytes.length, 'sha256': packSha},
    },
  };

  final manifestBytes = Uint8List.fromList(
    utf8.encode('${const JsonEncoder.withIndent('  ').convert(manifest)}\n'),
  );
  final readmeBytes = Uint8List.fromList(
    utf8.encode(
      'CrispFolio Contribution Bundle\n'
      '==============================\n'
      'Kind:        ${meta.kind.slug}\n'
      'Author:      ${meta.author.trim()}\n'
      'Work:        ${meta.work.trim()}\n'
      'Language:    ${meta.language.trim()}\n'
      'Licence:     ${meta.licence}\n'
      'Contributor: ${meta.contributor.trim()}\n'
      'Target path: ${meta.targetPath}\n'
      'Proofread:   ${summary.completed}/${summary.total} passages '
      '(${summary.validated} validated, ${summary.problematic} problematic, '
      '${summary.editedCount} edited)\n'
      'TEI SHA-256: $teiSha\n',
    ),
  );

  final archive = Archive()
    ..addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes))
    ..addFile(ArchiveFile('text.tei.xml', teiBytes.length, teiBytes))
    ..addFile(ArchiveFile('README.txt', readmeBytes.length, readmeBytes));
  if (packBytes != null) {
    archive.addFile(ArchiveFile('text.folio', packBytes.length, packBytes));
  }

  final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
  final safeWork = ContributionMetadata._slug(meta.work);
  final safeLang = ContributionMetadata._slug(meta.language);
  final fileName = '$safeWork-$safeLang-${meta.kind.slug}.crisp-contrib.zip';
  return ContributionArchive(fileName: fileName, zipBytes: zipBytes, manifest: manifest);
}
