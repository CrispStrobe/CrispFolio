export 'read_aloud_stub.dart'
    if (dart.library.io) 'read_aloud_io.dart'
    if (dart.library.js_interop) 'read_aloud_web.dart';

/// End before the next chapter or after 50 passages in unstructured books.
int readingLimit(int count, String Function(int) refAt, int start) {
  final ref = refAt(start);
  final prefix = ref.substring(0, ref.lastIndexOf('.') + 1);
  var end = start + 1;
  while (end < count && end - start < 50 && refAt(end).startsWith(prefix)) {
    end++;
  }
  return end;
}
