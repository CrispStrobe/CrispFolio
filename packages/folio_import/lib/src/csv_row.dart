/// Parses a single-line comma-separated record, including quoted fields.
List<String> csvRow(String line) {
  final fields = <String>[];
  final cur = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == '"') {
      if (quoted && i + 1 < line.length && line[i + 1] == '"') {
        cur.write('"');
        i++;
      } else {
        quoted = !quoted;
      }
    } else if (ch == ',' && !quoted) {
      fields.add(cur.toString());
      cur.clear();
    } else {
      cur.write(ch);
    }
  }
  fields.add(cur.toString());
  return fields;
}
