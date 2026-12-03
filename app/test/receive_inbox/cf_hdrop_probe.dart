import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:localsend_app/util/native/windows_file_drag.dart';
import 'package:win32/win32.dart';

final class _FormatEtc extends Struct {
  @Uint16()
  external int clipFormat;
  external Pointer<Void> targetDevice;
  @Uint32()
  external int aspect;
  @Int32()
  external int index;
  @Uint32()
  external int storageType;
}

final class _Storage extends Struct {
  @Uint32()
  external int type;
  external Pointer<Void> handle;
  external Pointer<Void> owner;
}

final _releaseStorage =
    DynamicLibrary.open('ole32.dll').lookupFunction<Void Function(Pointer<_Storage>), void Function(Pointer<_Storage>)>('ReleaseStgMedium');

void main(List<String> paths) {
  final absolute = paths.map((path) => File(path).resolveSymbolicLinksSync()).toList();
  for (final batch in [
    absolute.take(1).toList(),
    absolute,
    List.generate(350, (i) => absolute[i % absolute.length]),
  ]) {
    for (var run = 0; run < 3; run++) {
      runWindowsFileDrag(batch, inspectPayload: (dataObject) {
        // Fetch and release both media while the source still owns its COM reference.
        _checkPayload(dataObject, batch);
        _checkPayload(dataObject, batch);
      });
    }
    stdout.writeln('CF_HDROP: ${batch.length} paths, fWide=1, exact UTF-16, double NUL, 6 successful reads');
  }
}

void _checkPayload(Pointer<Void> object, List<String> expected) {
  final vtable = object.cast<Pointer<Pointer<Void>>>().value;
  final getData = vtable[3]
      .cast<NativeFunction<Int32 Function(Pointer<Void>, Pointer<_FormatEtc>, Pointer<_Storage>)>>()
      .asFunction<int Function(Pointer<Void>, Pointer<_FormatEtc>, Pointer<_Storage>)>();
  using((arena) {
    final format = arena<_FormatEtc>();
    format.ref
      ..clipFormat = 15 // CF_HDROP
      ..aspect = 1 // DVASPECT_CONTENT
      ..index = -1
      ..storageType = 1; // TYMED_HGLOBAL
    final storage = arena<_Storage>();
    final hr = getData(object, format, storage);
    if (hr < 0) throw WindowsException(hr);
    try {
      final handle = storage.ref.handle;
      _expect(storage.ref.type == 1 && handle != nullptr, 'Expected HGLOBAL');
      final bytes = GlobalSize(handle);
      final data = GlobalLock(handle);
      _expect(data != nullptr, 'Could not lock HGLOBAL');
      try {
        _expect(bytes >= 20 && data.cast<Uint32>()[4] == 1, 'Expected DROPFILES.fWide == 1');
        final offset = data.cast<Uint32>()[0];
        _expect(offset >= 20 && offset.isEven && offset < bytes, 'Invalid DROPFILES.pFiles');
        final list = data.cast<Uint8>().elementAt(offset).cast<Uint16>().asTypedList((bytes - offset) ~/ 2);
        var index = 0;
        for (final path in expected) {
          for (final unit in path.codeUnits) {
            _expect(index < list.length && list[index++] == unit, 'UTF-16 path mismatch');
          }
          _expect(index < list.length && list[index++] == 0, 'Missing path terminator');
        }
        _expect(index < list.length && list[index] == 0, 'Missing second NUL at end of list');
      } finally {
        GlobalUnlock(handle);
      }
    } finally {
      _releaseStorage(storage);
    }
  });
}

void _expect(bool condition, String message) {
  if (!condition) throw StateError(message);
}
