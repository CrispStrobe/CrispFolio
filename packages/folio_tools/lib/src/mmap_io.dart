import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

typedef _OpenNative = Int32 Function(Pointer<Uint8> path, Int32 flags);
typedef _OpenDart = int Function(Pointer<Uint8> path, int flags);

typedef _CloseNative = Int32 Function(Int32 fd);
typedef _CloseDart = int Function(int fd);

typedef _MmapNative =
    Pointer<Uint8> Function(
      Pointer<Void> addr,
      IntPtr length,
      Int32 prot,
      Int32 flags,
      Int32 fd,
      Int64 offset,
    );
typedef _MmapDart =
    Pointer<Uint8> Function(
      Pointer<Void> addr,
      int length,
      int prot,
      int flags,
      int fd,
      int offset,
    );

typedef _MunmapNative = Int32 Function(Pointer<Void> addr, IntPtr length);
typedef _MunmapDart = int Function(Pointer<Void> addr, int length);

typedef _MallocNative = Pointer<Uint8> Function(IntPtr size);
typedef _MallocDart = Pointer<Uint8> Function(int size);

typedef _FreeNative = Void Function(Pointer<Uint8> ptr);
typedef _FreeDart = void Function(Pointer<Uint8> ptr);

const _oRdonly = 0;
const _protRead = 1;
const _mapShared = 1;

final class _PosixMmap {
  _PosixMmap._(this.open, this.close, this.mmap, this.munmap, this.malloc, this.free);

  static _PosixMmap? _instance;
  static bool _tried = false;

  static _PosixMmap? get instance {
    if (_tried) return _instance;
    _tried = true;
    if (!(Platform.isLinux || Platform.isMacOS || Platform.isAndroid || Platform.isIOS)) {
      return null;
    }
    try {
      final lib = DynamicLibrary.process();
      _instance = _PosixMmap._(
        lib.lookupFunction<_OpenNative, _OpenDart>('open'),
        lib.lookupFunction<_CloseNative, _CloseDart>('close'),
        lib.lookupFunction<_MmapNative, _MmapDart>('mmap'),
        lib.lookupFunction<_MunmapNative, _MunmapDart>('munmap'),
        lib.lookupFunction<_MallocNative, _MallocDart>('malloc'),
        lib.lookupFunction<_FreeNative, _FreeDart>('free'),
      );
    } on ArgumentError {
      _instance = null;
    }
    return _instance;
  }

  final _OpenDart open;
  final _CloseDart close;
  final _MmapDart mmap;
  final _MunmapDart munmap;
  final _MallocDart malloc;
  final _FreeDart free;
}

final Finalizer<(int address, int length)> _munmapFinalizer = Finalizer((region) {
  final posix = _PosixMmap.instance;
  if (posix == null) return;
  posix.munmap(Pointer<Void>.fromAddress(region.$1), region.$2);
});

/// Whether zero-copy OS memory mapping is available on this platform.
bool get mmapSupported => _PosixMmap.instance != null;

/// Maps [path] read-only into virtual memory (`PROT_READ | MAP_SHARED`) and
/// returns a zero-copy `Uint8List` view backed directly by OS page cache.
///
/// The underlying mapping is automatically unmapped via a [Finalizer] attached
/// directly to the returned external `Uint8List` (not the transient `.buffer`
/// wrapper, which Dart VM allocates per access), so `munmap` only runs once
/// neither `Pack` nor any typed-list view into `view` remains reachable.
///
/// Returns null if the platform does not support POSIX `mmap`, the file is
/// empty, or the OS call fails — callers fall back to `File.readAsBytes()`.
Uint8List? mmapReadOnlyFile(String path) {
  final posix = _PosixMmap.instance;
  if (posix == null) return null;
  final file = File(path);
  final length = file.lengthSync();
  if (length <= 0) return null;

  final encoded = utf8.encode(path);
  final cPath = posix.malloc(encoded.length + 1);
  if (cPath == nullptr) return null;
  int fd = -1;
  try {
    final cBytes = cPath.asTypedList(encoded.length + 1);
    cBytes.setAll(0, encoded);
    cBytes[encoded.length] = 0;
    fd = posix.open(cPath, _oRdonly);
  } finally {
    posix.free(cPath);
  }
  if (fd < 0) return null;

  Pointer<Uint8> mapped;
  try {
    mapped = posix.mmap(nullptr, length, _protRead, _mapShared, fd, 0);
  } finally {
    // Per POSIX, closing fd does not unmap the region.
    posix.close(fd);
  }
  // MAP_FAILED is (void*)-1.
  if (mapped == nullptr || mapped.address == -1) return null;

  final view = mapped.asTypedList(length);
  _munmapFinalizer.attach(view, (mapped.address, length));
  return view;
}
