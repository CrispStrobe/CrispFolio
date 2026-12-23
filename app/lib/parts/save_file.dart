import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Rect;
import 'package:share_plus/share_plus.dart';

/// Gives a file to the user: a download in browsers, a place of their choice
/// on computers, and the usual sheet on phones, which on an iPad points to
/// [from]. Returns whether it is done.
Future<bool> saveFile(String name, Uint8List bytes, {Rect? from}) async {
  final file = XFile.fromData(bytes, name: name, mimeType: 'application/octet-stream');
  if (kIsWeb) {
    await file.saveTo(name);
    return true;
  }
  if (const {TargetPlatform.android, TargetPlatform.iOS}.contains(defaultTargetPlatform)) {
    final shared = await SharePlus.instance.share(
      ShareParams(files: [file], fileNameOverrides: [name], sharePositionOrigin: from),
    );
    return shared.status != ShareResultStatus.dismissed;
  }
  final place = await getSaveLocation(suggestedName: name);
  if (place == null) return false;
  await file.saveTo(place.path);
  return true;
}
