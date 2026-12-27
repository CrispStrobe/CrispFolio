import 'pack.dart';

/// A transient, edition-specific token position. Never retain a global token
/// offset across a reload: earlier passages may change or move. The exact
/// reference and tokenization of this passage must still agree.
class PassageTokenAnchor {
  PassageTokenAnchor._(
    this.id,
    this.reference,
    this.offset,
    this._edition,
    this._lead,
    this._tokens,
  );

  final String id, reference;

  /// Zero-based token offset inside [reference].
  final int offset;
  final (String language, String references, String? numbering, String? revision) _edition;
  final String _lead;
  final List<(String, String)> _tokens;

  static PassageTokenAnchor? capture(Pack pack, int token) {
    if (token < 0 || token >= pack.tokenCount) return null;
    final passage = pack.passageOf(token);
    final ref = pack.refs[passage];
    if (pack.find(ref).length != 1) return null;
    final from = pack.start(passage), to = pack.end(passage);
    final text = pack.layer('text')!, after = pack.layer('after')!;
    return PassageTokenAnchor._(
      pack.info.id,
      ref,
      token - from,
      _identity(pack),
      pack.lead(passage),
      [for (var i = from; i < to; i++) (text.value(i), after.value(i))],
    );
  }

  static (String, String, String?, String?) _identity(Pack p) =>
      (p.info.language, p.info.references, p.info.numbering, p.info.revision);

  /// Returns a current absolute token only if the exact passage survives.
  /// Adding annotations or inserting other passages does not invalidate it.
  int? resolve(Pack pack) {
    if (pack.info.id != id || _identity(pack) != _edition) return null;
    final found = pack.find(reference);
    if (found.length != 1 || pack.refs[found.single] != reference) return null;
    final passage = found.single;
    final from = pack.start(passage), to = pack.end(passage);
    if (to - from != _tokens.length ||
        offset < 0 ||
        offset >= _tokens.length ||
        pack.lead(passage) != _lead) {
      return null;
    }
    final text = pack.layer('text')!, after = pack.layer('after')!;
    for (final (i, pair) in _tokens.indexed) {
      if ((text.value(from + i), after.value(from + i)) != pair) return null;
    }
    return from + offset;
  }
}
