import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

final _shell = DynamicLibrary.open('shell32.dll');

final _parsePath = _shell.lookupFunction<Int32 Function(Pointer<Utf16>, Pointer<Void>, Pointer<Pointer<Void>>, Uint32, Pointer<Uint32>),
    int Function(Pointer<Utf16>, Pointer<Void>, Pointer<Pointer<Void>>, int, Pointer<Uint32>)>('SHParseDisplayName');

final _createArray = _shell.lookupFunction<Int32 Function(Uint32, Pointer<Pointer<Void>>, Pointer<Pointer<Void>>),
    int Function(int, Pointer<Pointer<Void>>, Pointer<Pointer<Void>>)>('SHCreateShellItemArrayFromIDLists');

final _drag = _shell.lookupFunction<Int32 Function(IntPtr, Pointer<Void>, Pointer<Void>, Uint32, Pointer<Uint32>),
    int Function(int, Pointer<Void>, Pointer<Void>, int, Pointer<Uint32>)>('SHDoDragDrop');

enum WindowsFileDrop { copied, cancelled, missing }

bool _exporting = false;
bool get isDraggingWindowsFiles => _exporting;

Future<WindowsFileDrop> dragWindowsFiles(List<String> paths) async {
  if (_exporting) return WindowsFileDrop.cancelled;
  _exporting = true;
  try {
    return await _dragInWorker(paths);
  } finally {
    _exporting = false;
  }
}

Future<WindowsFileDrop> _dragInWorker(List<String> paths) => Isolate.run(() {
      final available = paths.where((path) => File(path).existsSync()).toSet().toList();
      return available.isEmpty ? WindowsFileDrop.missing : runWindowsFileDrag(available);
    });

WindowsFileDrop runWindowsFileDrag(List<String> paths, {void Function(Pointer<Void>)? inspectPayload}) {
  if (paths.isEmpty) throw ArgumentError('No files to drag');
  final source = inspectPayload == null ? GetForegroundWindow() : 0;
  _check(OleInitialize(nullptr), 'OleInitialize');
  try {
    return using((arena) {
      final ids = arena<Pointer<Void>>(paths.length);
      final itemArray = arena<Pointer<Void>>();
      final dataObject = arena<Pointer<Void>>();
      try {
        for (var i = 0; i < paths.length; i++) {
          _check(_parsePath(paths[i].toNativeUtf16(allocator: arena), nullptr, ids.elementAt(i), 0, nullptr), 'SHParseDisplayName');
        }
        _check(_createArray(paths.length, ids, itemArray), 'SHCreateShellItemArrayFromIDLists');
        final items = IShellItemArray(itemArray.cast());
        items.detach();
        final handler = GUIDFromString('{b8c0bd9f-ed24-455c-83e6-d5390c4fe8c4}', allocator: arena);
        final dataId = GUIDFromString('{0000010e-0000-0000-c000-000000000046}', allocator: arena);
        _check(items.bindToHandler(nullptr, handler, dataId, dataObject.cast()), 'IShellItemArray.BindToHandler');
        if (inspectPayload != null) {
          inspectPayload(dataObject.value);
          return WindowsFileDrop.cancelled;
        }

        final owner = arena<Uint32>();
        final sourceThread = GetWindowThreadProcessId(source, owner);
        if (sourceThread == 0 || owner.value != GetCurrentProcessId() || GetForegroundWindow() != source || GetAsyncKeyState(VK_LBUTTON) >= 0) {
          return WindowsFileDrop.cancelled;
        }
        final threadState = arena<GUITHREADINFO>();
        threadState.ref.cbSize = sizeOf<GUITHREADINFO>();
        final capture = GetGUIThreadInfo(sourceThread, threadState) != 0 ? threadState.ref.hwndCapture : 0;
        final cursor = arena<POINT>();
        final view = capture != 0 ? capture : (GetCursorPos(cursor) != 0 ? WindowFromPoint(cursor.ref) : 0);
        final workerThread = GetCurrentThreadId();
        final queuedMessage = arena<MSG>();
        PeekMessage(queuedMessage, 0, 0, 0, PM_NOREMOVE);
        final attached = workerThread != sourceThread && AttachThreadInput(workerThread, sourceThread, TRUE) != 0;
        if (workerThread != sourceThread && !attached) {
          throw WindowsException(HRESULT_FROM_WIN32(GetLastError()));
        }
        final effect = arena<Uint32>();
        try {
          if (capture != 0 && GetWindowThreadProcessId(capture, owner) == sourceThread) {
            SendMessageTimeout(capture, WM_CANCELMODE, 0, 0, SMTO_ABORTIFHUNG, 75, nullptr);
          }
          if (GetForegroundWindow() != source || GetAsyncKeyState(VK_LBUTTON) >= 0) {
            return WindowsFileDrop.cancelled;
          }
          _check(_drag(0, dataObject.value, nullptr, 1, effect), 'SHDoDragDrop');
          return effect.value == 1 ? WindowsFileDrop.copied : WindowsFileDrop.cancelled;
        } finally {
          if (attached) AttachThreadInput(workerThread, sourceThread, FALSE);
          if (view != 0 && GetWindowThreadProcessId(view, owner) == sourceThread && GetAsyncKeyState(VK_LBUTTON) >= 0) {
            PostMessage(view, WM_LBUTTONUP, 0, 0);
          }
        }
      } finally {
        // Shell owns the storage returned by its IDataObject. The worker
        // holds these COM references until SHDoDragDrop has returned.
        _release(dataObject);
        _release(itemArray);
        for (var i = 0; i < paths.length; i++) {
          if (ids[i] != nullptr) CoTaskMemFree(ids[i]);
        }
      }
    });
  } finally {
    OleUninitialize();
  }
}

void _release(Pointer<Pointer<Void>> object) {
  if (object.value == nullptr) return;
  final unknown = IUnknown(object.cast());
  unknown.detach();
  unknown.release();
}

void _check(int result, String operation) {
  if (result < 0) {
    throw StateError('$operation failed with 0x${result.toUnsigned(32).toRadixString(16)}');
  }
}
