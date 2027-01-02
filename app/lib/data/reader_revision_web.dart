import 'package:web/web.dart' show document;

/// Report the running Dart build independently of the HTML and service worker.
void reportReaderRevision() {
  const commit = String.fromEnvironment('GIT_HASH_FULL');
  const dataset = String.fromEnvironment('DATASET_REVISION');
  const built = String.fromEnvironment('BUILD_UTC');
  if (commit.isNotEmpty) {
    document.documentElement?.setAttribute('data-reader-app', '$commit|$dataset|$built');
  }
}
