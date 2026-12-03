import 'dart:async';
import 'dart:ffi' hide Size;

import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:localsend_app/windows_palette.dart';
import 'package:win32/win32.dart' as win32;
import 'package:window_manager/window_manager.dart';

bool windowsCustomTitleBar = false;

Future<void> configureWindowsTitleBar({required bool useNative}) async {
  if (useNative) return;
  try {
    await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
    windowsCustomTitleBar = true;
  } on Exception {
    await windowManager.setTitleBarStyle(TitleBarStyle.normal);
  }
}

void _tintNativeTitleBar(WindowsPalette palette) {
  using((arena) {
    final windowClass = 'FLUTTER_RUNNER_WIN32_WINDOW'.toNativeUtf16(allocator: arena);
    final owner = arena<Uint32>();
    final value = arena<Uint32>();
    var hwnd = 0;
    do {
      hwnd = win32.FindWindowEx(0, hwnd, windowClass, nullptr);
      if (hwnd == 0) return;
      win32.GetWindowThreadProcessId(hwnd, owner);
    } while (owner.value != win32.GetCurrentProcessId());

    value.value = palette.dark ? 1 : 0;
    if (win32.DwmSetWindowAttribute(hwnd, 20, value, sizeOf<Uint32>()) < 0) {
      win32.DwmSetWindowAttribute(hwnd, 19, value, sizeOf<Uint32>());
    }
    final color = palette.canvas;
    value.value = color.red | (color.green << 8) | (color.blue << 16);
    win32.DwmSetWindowAttribute(hwnd, 35, value, sizeOf<Uint32>());
  });
}

class WindowsFrame extends StatelessWidget {
  const WindowsFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (windowsCustomTitleBar) return VirtualWindowFrame(child: child);
    _tintNativeTitleBar(WindowsPalette.of(context));
    return child;
  }
}

class WindowsTitleControls extends StatefulWidget {
  const WindowsTitleControls({super.key});

  @override
  State<WindowsTitleControls> createState() => _WindowsTitleControlsState();
}

class _WindowsTitleControlsState extends State<WindowsTitleControls> with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    unawaited(_readMaximized());
  }

  Future<void> _readMaximized() async {
    final isMaximized = await windowManager.isMaximized();
    if (mounted) setState(() => _maximized = isMaximized);
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 5),
          WindowsToolbarButton(icon: Icons.remove, label: '最小化', onPressed: () => unawaited(windowManager.minimize())),
          WindowsToolbarButton(
            icon: _maximized ? Icons.filter_none_outlined : Icons.crop_square_outlined,
            label: _maximized ? '还原窗口' : '最大化',
            onPressed: () => unawaited(_maximized ? windowManager.unmaximize() : windowManager.maximize()),
          ),
          WindowsToolbarButton(icon: Icons.close, label: '关闭', onPressed: () => unawaited(windowManager.close())),
        ],
      );
}

class WindowsToolbarButton extends StatelessWidget {
  const WindowsToolbarButton({required this.icon, required this.label, required this.onPressed, super.key});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = WindowsPalette.of(context);
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon, size: 17),
      style: IconButton.styleFrom(
        foregroundColor: palette.text,
        disabledForegroundColor: palette.muted.withOpacity(.6),
        minimumSize: const Size(30, 30),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      ).copyWith(overlayColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.pressed)) return palette.muted.withOpacity(.24);
        return states.contains(MaterialState.hovered) || states.contains(MaterialState.focused) ? palette.line : null;
      })),
    );
  }
}
