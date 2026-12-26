/// Strong’s numbers, which texts write in several ways.
library;

final _number = RegExp(r'^([GHgh]?)0*(\d+)([a-zA-Z]?)$');
final _between = RegExp(r'[\s,;+/|&]+');

/// Whether [query] is a Strong’s number with its letter: `G3056`, `h0559`.
bool isStrongNumber(String query) => switch (_number.firstMatch(query)) {
  final m? => m[1]!.isNotEmpty,
  null => false,
};

/// Tells whether a value of the layer `strong` has [number] in it, or null if
/// [number] is not one.
///
/// `H559` and `H0559` are the same, one of several numbers is enough, as in
/// `G1537+G4053`, and without a letter on either side only the numbers count. But
/// `H3509a` is another word than `H3509b`.
bool Function(String value)? strongMatcher(String number) {
  final wanted = _number.firstMatch(number.trim());
  if (wanted == null) return null;
  final letter = wanted[1]!.toUpperCase(), digits = wanted[2], more = wanted[3]!.toLowerCase();
  bool same(String part) {
    final m = _number.firstMatch(part);
    if (m == null || m[2] != digits || m[3]!.toLowerCase() != more) return false;
    return letter.isEmpty || m[1]!.isEmpty || m[1]!.toUpperCase() == letter;
  }

  // Values repeat all through a text.
  final known = <String, bool>{};
  return (value) => known[value] ??= value.split(_between).any(same);
}
