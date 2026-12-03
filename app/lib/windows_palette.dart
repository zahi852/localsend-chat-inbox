import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

class WindowsPalette extends ThemeExtension<WindowsPalette> {
  const WindowsPalette._({
    required this.id,
    required this.label,
    required this.sidebar,
    required this.sidebarSelected,
    required this.canvas,
    required this.card,
    required this.cardBorder,
    required this.outgoing,
    required this.outgoingInk,
    required this.blue,
    required this.blueInk,
    required this.line,
    required this.text,
    required this.muted,
    this.dark = false,
  });

  static const sky = WindowsPalette._(
    id: 'sky',
    label: '晴空蓝白灰',
    sidebar: Color(0xFFF7F8FA),
    sidebarSelected: Color(0xFFE6E8EC),
    canvas: Color(0xFFF2F3F5),
    card: Colors.white,
    cardBorder: Color(0x0F000000),
    outgoing: Color(0xFFCFEAFF),
    outgoingInk: Color(0xFF1D2129),
    blue: Color(0xFF0099FF),
    blueInk: Color(0xFF1D2129),
    line: Color(0xFFE5E7EB),
    text: Color(0xFF1D2129),
    muted: Color(0xFF86909C),
  );

  static const porcelain = WindowsPalette._(
    id: 'porcelain',
    label: '瓷白雾蓝',
    sidebar: Color(0xFFF2F1EC),
    sidebarSelected: Color(0xFFE6E4DC),
    canvas: Color(0xFFF7F6F2),
    card: Colors.white,
    cardBorder: Color(0x0D000000),
    outgoing: Color(0xFFDCE6F2),
    outgoingInk: Color(0xFF1F2937),
    blue: Color(0xFF3B6694),
    blueInk: Colors.white,
    line: Color(0xFFE6E4DD),
    text: Color(0xFF1F242B),
    muted: Color(0xFF7D848E),
  );

  static const midnight = WindowsPalette._(
    id: 'midnight',
    label: '午夜石墨蓝',
    sidebar: Color(0xFF15171A),
    sidebarSelected: Color(0xFF252930),
    canvas: Color(0xFF1C1F24),
    card: Color(0xFF262A31),
    cardBorder: Color(0x14FFFFFF),
    outgoing: Color(0xFF1F3650),
    outgoingInk: Color(0xFFEAF2FA),
    blue: Color(0xFF3B82F6),
    blueInk: Color(0xFF101D32),
    line: Color(0x14FFFFFF),
    text: Color(0xFFF1F5F9),
    muted: Color(0xFF8B95A5),
    dark: true,
  );

  static const presets = [sky, porcelain, midnight];

  final String id;
  final String label;
  final Color sidebar;
  final Color sidebarSelected;
  final Color canvas;
  final Color card;
  final Color cardBorder;
  final Color outgoing;
  final Color outgoingInk;
  final Color blue;
  final Color blueInk;
  final Color line;
  final Color text;
  final Color muted;
  final bool dark;

  static WindowsPalette fromId(String? id) => switch (id) {
        'porcelain' => porcelain,
        'midnight' => midnight,
        _ => sky,
      };

  static WindowsPalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<WindowsPalette>() ?? (theme.brightness == Brightness.dark ? midnight : sky);
  }

  @override
  WindowsPalette copyWith() => this;

  @override
  WindowsPalette lerp(covariant WindowsPalette? other, double t) => t < .5 ? this : other ?? this;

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
