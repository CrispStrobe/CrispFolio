import 'dart:async';
import 'dart:io';

import 'package:folio_tools/io.dart';

Future<void> main(List<String> arguments) async {
  // Whoever reads the output may have seen enough, as `folio … | head` does.
  unawaited(stdout.done.then((_) {}, onError: (_) => exit(0)));
  exitCode = await runCli(arguments);
}
