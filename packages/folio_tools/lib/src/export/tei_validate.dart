part of '../export.dart';

/// A single TEI P5 structural or referential validation failure (ARI-07).
class TeiValidationIssue {
  const TeiValidationIssue({required this.code, required this.message, this.element});

  final String code;
  final String message;
  final String? element;

  @override
  String toString() => element == null ? '[$code] $message' : '[$code] <$element>: $message';
}

/// Result of validating a CrispFolio TEI XML export against TEI P5 rules.
class TeiValidationResult {
  const TeiValidationResult(this.issues);

  final List<TeiValidationIssue> issues;

  bool get isValid => issues.isEmpty;
}

const _teiNamespace = 'http://www.tei-c.org/ns/1.0';
final _xmlNcName = RegExp(r'^[A-Za-z_][A-Za-z0-9._-]*$');
const _validFragmentParts = {'I', 'M', 'F', 'Y', 'N'};
const _validStandOffChildren = {
  'linkGrp',
  'listApp',
  'listAnnotation',
  'listBibl',
  'listEvent',
  'listNym',
  'listOrg',
  'listPerson',
  'listPlace',
  'listRelation',
  'listWit',
  'note',
  'seg',
};

/// Validates a comparative, single-edition, or manuscript TEI export against
/// TEI P5 structural, content-model, and referential-integrity constraints.
TeiValidationResult validateTeiExport(String xml) {
  final issues = <TeiValidationIssue>[];
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(xml);
  } on XmlParserException catch (e) {
    return TeiValidationResult([
      TeiValidationIssue(code: 'xml_parse_error', message: 'Malformed XML: ${e.message}'),
    ]);
  }

  final root = doc.rootElement;
  if (root.name.local != 'TEI') {
    issues.add(
      TeiValidationIssue(
        code: 'invalid_root',
        element: root.name.local,
        message: 'Expected root <TEI>, found <${root.name.local}>.',
      ),
    );
    return TeiValidationResult(issues);
  }
  if (root.getAttribute('xmlns') != _teiNamespace) {
    issues.add(
      TeiValidationIssue(
        code: 'invalid_namespace',
        element: 'TEI',
        message: 'Expected TEI P5 namespace "$_teiNamespace".',
      ),
    );
  }

  // 1. Validate direct child order of <TEI>: teiHeader, (facsimile|standOff)*, text.
  final topElements = root.childElements.toList();
  if (topElements.isEmpty || topElements.first.name.local != 'teiHeader') {
    issues.add(
      const TeiValidationIssue(
        code: 'missing_tei_header',
        element: 'TEI',
        message: '<TEI> must begin with <teiHeader>.',
      ),
    );
  }
  var seenText = false;
  var headerCount = 0;
  var textCount = 0;
  for (final child in topElements) {
    switch (child.name.local) {
      case 'teiHeader':
        headerCount++;
        if (headerCount > 1) {
          issues.add(
            const TeiValidationIssue(
              code: 'duplicate_tei_header',
              element: 'teiHeader',
              message: 'Multiple <teiHeader> elements are not allowed in TEI P5.',
            ),
          );
        }
      case 'facsimile' || 'standOff':
        if (seenText) {
          issues.add(
            TeiValidationIssue(
              code: 'misplaced_element',
              element: child.name.local,
              message: '<${child.name.local}> must appear before <text>.',
            ),
          );
        }
        if (child.name.local == 'standOff') {
          final kids = child.childElements.toList();
          if (kids.isEmpty) {
            issues.add(
              const TeiValidationIssue(
                code: 'empty_standoff',
                element: 'standOff',
                message: '<standOff> must contain at least one child element in TEI P5.',
              ),
            );
          }
          for (final k in kids) {
            if (!_validStandOffChildren.contains(k.name.local)) {
              issues.add(
                TeiValidationIssue(
                  code: 'invalid_standoff_child',
                  element: k.name.local,
                  message: 'Unexpected child <${k.name.local}> inside <standOff>.',
                ),
              );
            }
          }
        }
      case 'text':
        seenText = true;
        textCount++;
      default:
        issues.add(
          TeiValidationIssue(
            code: 'unexpected_tei_child',
            element: child.name.local,
            message: 'Unexpected direct child <${child.name.local}> inside <TEI>.',
          ),
        );
    }
  }
  if (textCount != 1) {
    issues.add(
      TeiValidationIssue(
        code: 'invalid_text_count',
        element: 'TEI',
        message: 'Expected exactly one top-level <text>, found $textCount.',
      ),
    );
  }

  // 2. Validate <teiHeader> required descendants & <sourceDesc> content model.
  final header = root.getElement('teiHeader');
  final declaredLanguages = <String>{};
  if (header != null) {
    final fileDesc = header.getElement('fileDesc');
    if (fileDesc == null) {
      issues.add(
        const TeiValidationIssue(
          code: 'missing_file_desc',
          element: 'teiHeader',
          message: '<teiHeader> must contain <fileDesc>.',
        ),
      );
    } else {
      final title = fileDesc.getElement('titleStmt')?.getElement('title');
      if (title == null || title.innerText.trim().isEmpty) {
        issues.add(
          const TeiValidationIssue(
            code: 'missing_title',
            element: 'titleStmt',
            message: '<titleStmt> must contain a non-empty <title>.',
          ),
        );
      }
      final pubStmt = fileDesc.getElement('publicationStmt');
      if (pubStmt == null || pubStmt.childElements.isEmpty) {
        issues.add(
          const TeiValidationIssue(
            code: 'missing_publication_stmt',
            element: 'fileDesc',
            message: '<fileDesc> must contain a non-empty <publicationStmt>.',
          ),
        );
      }
      final sourceDesc = fileDesc.getElement('sourceDesc');
      if (sourceDesc == null || sourceDesc.childElements.isEmpty) {
        issues.add(
          const TeiValidationIssue(
            code: 'missing_source_desc',
            element: 'fileDesc',
            message: '<fileDesc> must contain a non-empty <sourceDesc>.',
          ),
        );
      } else {
        final hasP = sourceDesc.childElements.any((e) => e.name.local == 'p');
        final hasBiblOrList = sourceDesc.childElements.any(
          (e) => e.name.local == 'bibl' || e.name.local.startsWith('list'),
        );
        if (hasP && hasBiblOrList) {
          issues.add(
            const TeiValidationIssue(
              code: 'mixed_source_desc',
              element: 'sourceDesc',
              message: '<sourceDesc> cannot mix <p> with <bibl>/<list*> siblings in TEI P5.',
            ),
          );
        }
      }
    }
    final langUsage = header.getElement('profileDesc')?.getElement('langUsage');
    if (langUsage != null) {
      for (final lang in langUsage.findElements('language')) {
        final ident = (lang.getAttribute('ident') ?? '').trim();
        if (ident.isEmpty) {
          issues.add(
            const TeiValidationIssue(
              code: 'empty_language_ident',
              element: 'language',
              message: '<language> must specify a non-empty ident attribute.',
            ),
          );
        } else {
          declaredLanguages.add(ident);
        }
      }
    }
  }

  // 3. Collect and validate all xml:id attributes across the document.
  final ids = <String>{};
  for (final el in doc.descendants.whereType<XmlElement>()) {
    final id = el.getAttribute('xml:id');
    if (id != null) {
      if (!_xmlNcName.hasMatch(id)) {
        issues.add(
          TeiValidationIssue(
            code: 'invalid_xml_id',
            element: el.name.local,
            message: 'xml:id="$id" is not a valid XML NCName.',
          ),
        );
      } else if (!ids.add(id)) {
        issues.add(
          TeiValidationIssue(
            code: 'duplicate_xml_id',
            element: el.name.local,
            message: 'Duplicate xml:id="$id".',
          ),
        );
      }
    }

    // Check <body> is never empty.
    if (el.name.local == 'body' && el.childElements.isEmpty) {
      issues.add(
        const TeiValidationIssue(
          code: 'empty_body',
          element: 'body',
          message: '<body> must contain at least one child element in TEI P5.',
        ),
      );
    }

    // Check <text xml:lang=...> is declared in <langUsage> when langUsage exists.
    if (el.name.local == 'text' && declaredLanguages.isNotEmpty) {
      final lang = (el.getAttribute('xml:lang') ?? '').trim();
      if (lang.isNotEmpty && !declaredLanguages.contains(lang)) {
        issues.add(
          TeiValidationIssue(
            code: 'undeclared_language',
            element: 'text',
            message: 'xml:lang="$lang" is not declared in <langUsage>.',
          ),
        );
      }
    }

    // Check @part values on <ab>.
    if (el.name.local == 'ab') {
      final part = el.getAttribute('part');
      if (part != null && !_validFragmentParts.contains(part)) {
        issues.add(
          TeiValidationIssue(
            code: 'invalid_part_attribute',
            element: 'ab',
            message: 'Invalid part="$part" on <ab>; expected I, M, F, Y, or N.',
          ),
        );
      }
    }

    // Check <choice> editorial correction/expansion pairs.
    if (el.name.local == 'choice') {
      final names = el.childElements.map((c) => c.name.local).toSet();
      final validPair =
          (names.contains('sic') && names.contains('corr')) ||
          (names.contains('orig') && names.contains('reg')) ||
          (names.contains('abbr') && names.contains('expan'));
      if (!validPair) {
        issues.add(
          TeiValidationIssue(
            code: 'invalid_choice_pair',
            element: 'choice',
            message: '<choice> must pair sic/corr, orig/reg, or abbr/expan; found $names.',
          ),
        );
      }
    }
  }

  // 4. Validate internal #id pointers across corresp, target, from, to, wit, facs.
  void checkPointers(XmlElement el, String attr, {bool requirePair = false}) {
    final raw = el.getAttribute(attr);
    if (raw == null) return;
    final tokens = raw.trim().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (requirePair && tokens.length < 2) {
      issues.add(
        TeiValidationIssue(
          code: 'link_too_few_targets',
          element: el.name.local,
          message: '<${el.name.local} $attr="$raw"> must reference at least two targets.',
        ),
      );
    }
    final seenInAttr = <String>{};
    for (final token in tokens) {
      if (requirePair && !seenInAttr.add(token)) {
        issues.add(
          TeiValidationIssue(
            code: 'duplicate_link_target',
            element: el.name.local,
            message: 'Duplicate target "$token" in <${el.name.local} $attr="$raw">.',
          ),
        );
      }
      if (token.startsWith('#')) {
        final refId = token.substring(1);
        if (!ids.contains(refId)) {
          issues.add(
            TeiValidationIssue(
              code: 'dangling_pointer',
              element: el.name.local,
              message: '$attr references missing xml:id "$refId".',
            ),
          );
        }
      }
    }
  }

  for (final el in doc.descendants.whereType<XmlElement>()) {
    checkPointers(el, 'corresp');
    checkPointers(el, 'target', requirePair: el.name.local == 'link');
    checkPointers(el, 'from');
    checkPointers(el, 'to');
    checkPointers(el, 'wit');
    checkPointers(el, 'facs');
    if (el.name.local == 'linkGrp' && el.findElements('link').isEmpty) {
      issues.add(
        const TeiValidationIssue(
          code: 'empty_link_grp',
          element: 'linkGrp',
          message: '<linkGrp> must contain at least one <link>.',
        ),
      );
    }
  }

  return TeiValidationResult(issues);
}
