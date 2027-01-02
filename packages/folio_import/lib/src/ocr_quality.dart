import 'package:folio_core/folio_core.dart';

/// Markers of raw or clearly degraded OCR text.
///
/// These labels come from the source clearance registry. They deliberately do
/// not treat every unproofread transcription as poor: BKV, for example, is a
/// readable transcription and keeps its place in the default catalogue.
final _poorOcrText = RegExp(
  r'\b(?:'
  r'poor\s+ocr|raw[-\s]?ocr|'
  r'uncorrected\s+(?:[a-z-]+\s+){0,3}ocr|'
  r'frequent\s+errors|ocr\s+errors?\s+(?:may\s+)?remain|possible(?:\s+shared)?\s+ocr\s+errors?|'
  r'search\s+aid\s+only|provider-generated\s+raw\s+ocr|'
  r'raw\s+internet\s+archive\s+ocr|'
  r'internet\s+archive[^.]{0,80}(?:djvu|ocr|scan|not\s+proofread)|'
  r'unproofread\s+(?:internet\s+archive|djvu|ocr)|fraktur\s+ocr|'
  r'quality:\s*ocr|source-supplied\s+ocr|dicta\s+ocr|'
  r'ad\s+fontes(?:\s+library)?[^.]{0,40}\bocr|'
  r'ocr\s+not\s+proofread|no\s+person\s+has\s+proofread\s+it|ocr\s+transcription|'
  r'uncollated\s+ocr|(?:corrected|reviewed|provisional(?:\s+historical)?)\s+ocr|'
  r'read\s+by\s+(?:a\s+)?(?:machine|program)|machine[-\s]read|'
  r'text\s+was\s+recogni[sz]ed\s+by\s+(?:a\s+)?program|'
  r'recogni[sz]ed(?:\s+and\s+analy[sz]ed)?\s+by\s+(?:a\s+)?program'
  r')\b',
  caseSensitive: false,
);

final _poorOcrPlace = RegExp(
  r'(?:^|/)(?:internet-archive|[^/]*-ocr|[^/]*raw-ocr)(?:/|\.txt\b|\.xml\b)|'
  r'(?:^|/)[^/]*-ocr\.txt(?:\||$)|'
  r'(?:^|/)medieval-ocr\.|'
  r'(?:^|/)patrologiae[-_]cursus[-_]completus|'
  r'^PG\d+/works/',
  caseSensitive: false,
);

final _poorOcrId = RegExp(
  r'^(?:medieval-ocr|otzar-dicta|historical-arabic-judaica|migne-graeca|migne-latina|bkv-scan)\.',
  caseSensitive: false,
);

/// Collections whose catalogue description records machine reading that was not
/// proofread (or was corrected only in part).
const _poorOcrCollections = <String>{
  'csel',
  'early-writings',
  'first1k',
  'german-fathers-scans',
  'historical-arabic-judaica',
  'medieval-ocr',
  'otzar-dicta',
  'patrologia-graeca',
  'patrologia-graeca-migne',
  'patrologia-graeca-works',
  'patrologia-latina',
  'patrologia-latina-migne',
};

/// Human-readable note added to poor-OCR editions and shown in metadata.
const poorOcrNote =
    'Text quality: poor OCR — raw machine transcription, not proofread; '
    'garbled words, running headers and OCR errors remain.';

bool isPoorOcrText(String? text) => text != null && _poorOcrText.hasMatch(text);

bool isPoorOcrPath(String? place, String? id) =>
    (place != null && _poorOcrPlace.hasMatch(place)) || (id != null && _poorOcrId.hasMatch(id));

bool isPoorOcrNote(String note) => note == poorOcrNote || isPoorOcrText(note);

/// Whether a work in [collection] is a low-quality OCR edition. The mixed
/// collections list only their unproofread OCR witnesses; proofread BKV/PG and
/// source-proofread editions stay readable.
bool isPoorOcrCollection(String? collection, {required String id, String? credit}) {
  if (collection == null) return false;
  if (collection == 'bonaventure') return id != 'bonaventure.sentences-scta';
  if (collection == 'public-domain') return id.startsWith('public-domain.cusanus-');
  if (collection == 'plato') return id.endsWith('.schleiermacher-deu');
  if (collection == 'editions') return credit == null || credit.isEmpty;
  if (collection == 'persian-translations') {
    return const {
      'persian-en.saadi-bustan-clarke',
      'persian-de.saadi-bostan-rueckert',
    }.contains(id);
  }
  return _poorOcrCollections.contains(collection);
}

bool isPoorOcrWork({
  String? collection,
  required String id,
  String? place,
  String? description,
  String? edition,
  String? credit,
}) =>
    isPoorOcrText(description) ||
    isPoorOcrText(edition) ||
    isPoorOcrPath(place, id) ||
    isPoorOcrCollection(collection, id: id, credit: credit);

bool isPoorOcrInfo(PackInfo info) =>
    info.notes.any(isPoorOcrNote) ||
    isPoorOcrText(info.notes.join(' ')) ||
    isPoorOcrText(info.edition);
