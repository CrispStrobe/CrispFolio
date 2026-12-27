part of '../catalogue.dart';

CatalogueEntry _ocpEntry(
  String id,
  String title,
  String edition,
  String language,
  String attribution,
  String source,
  String revision,
  String licence,
  String digest,
  num size,
  int version,
  String versionTitle,
  String witness,
  Set<String> alternatives,
  List<String> notes,
) => CatalogueEntry(
  size,
  () => PackInfo(
    id: id,
    title: title,
    edition: edition,
    language: language,
    licence: Licence.parse(licence),
    attribution: attribution,
    source: source,
    revision: revision,
    notes: notes,
  ),
  (info, fetch) async {
    final bytes = await fetch.bytes(Uri.parse(info.source));
    if (sha256.convert(bytes).toString() != digest) {
      throw FormatException('OCP source digest mismatch: $id');
    }
    return importOcpWitness(
      utf8.decode(bytes),
      info,
      versionIndex: version,
      versionTitle: versionTitle,
      witness: witness,
      alternatives: alternatives,
    );
  },
);
