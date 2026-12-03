import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

class WindowsPalette {
  const WindowsPalette(Brightness brightness) : dark = brightness == Brightness.dark;

  final bool dark;

  static WindowsPalette of(BuildContext context) => WindowsPalette(Theme.of(context).brightness);

  Color get sidebar => dark ? const Color(0xFF161618) : const Color(0xFFF5F5F7);
  Color get canvas => dark ? const Color(0xFF1E1E20) : Colors.white;
  Color get card => dark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7);
  Color get line => dark ? const Color(0x14FFFFFF) : const Color(0x14000000);
  Color get text => dark ? const Color(0xFFF5F5F7) : const Color(0xFF1D1D1F);
  Color get muted => dark ? const Color(0xFF8E8E93) : const Color(0xFF86868B);
  Color get blue => dark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);
  Color get blueInk => const Color(0xFF071A2E);
  Color get selected => Color.alphaBlend(blue.withOpacity(.13), canvas);

  TextStyle? metadata(BuildContext context) => Theme.of(context).textTheme.labelSmall?.copyWith(
        color: muted,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  ColorScheme scheme() => (dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
        primary: blue,
        onPrimary: blueInk,
        primaryContainer: selected,
        onPrimaryContainer: text,
        secondary: muted,
        onSecondary: canvas,
        secondaryContainer: card,
        onSecondaryContainer: text,
        tertiary: muted,
        onTertiary: canvas,
        tertiaryContainer: card,
        onTertiaryContainer: text,
        background: canvas,
        onBackground: text,
        surface: canvas,
        onSurface: text,
        surfaceVariant: card,
        onSurfaceVariant: muted,
        outline: muted,
        outlineVariant: line,
        surfaceTint: Colors.transparent,
      );
}
