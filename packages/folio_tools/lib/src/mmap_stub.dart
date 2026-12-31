import 'dart:typed_data';

/// Whether zero-copy OS memory mapping is available on this platform.
bool get mmapSupported => false;

/// Attempts to memory-map [path] read-only; returns null on Web/non-FFI builds.
Uint8List? mmapReadOnlyFile(String path) => null;
