// Copyright 2026 Carlos Mendonça
//
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import 'bui_chart_color_math.dart';
import 'bui_chart_palettes.dart';

/// Resolved Blender kit UI frame colors for charts (`addons/bui-charts/src/ui.rs`).
@immutable
class BuiChartFrameColors {
  const BuiChartFrameColors({
    required this.background,
    required this.foreground,
    required this.mutedForeground,
    required this.muted,
    required this.border,
    required this.accent,
    required this.popover,
    required this.popoverForeground,
    required this.popoverMuted,
    required this.primary,
    required this.secondary,
    required this.chartGrid,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.muteBar,
    required this.isDark,
  });

  /// Derives exact frame colors from any [BuiThemeData] (`Blender Dark` or
  /// `Blender Light`), matching `ui::read()` & `widgets::Ui::of()` in upstream.
  factory BuiChartFrameColors.fromBuiTheme(BuiThemeData buiTheme) {
    final dark = buiTheme.isDark;
    final background = buiTheme.regionBg;
    final foreground = buiTheme.text;
    final popover = buiTheme.tooltip.inner.withValues(alpha: 1.0);
    final popoverForeground = buiTheme.tooltip.text;
    final secondary = buiTheme.regular.inner;
    return BuiChartFrameColors(
      background: background,
      foreground: foreground,
      mutedForeground: BuiChartColorMath.mix(foreground, background, 0.38),
      muted: BuiChartColorMath.mix(background, foreground, 0.12),
      border: foreground.withValues(alpha: 0.16),
      accent: BuiChartColorMath.mix(background, foreground, 0.14),
      popover: popover,
      popoverForeground: popoverForeground,
      popoverMuted: BuiChartColorMath.mix(popoverForeground, popover, 0.40),
      primary: buiTheme.regular.innerSelected,
      secondary: secondary,
      chartGrid: foreground.withValues(alpha: 0.10),
      success: const Color(0xFF40A02B),
      warning: const Color(0xFFDF8E1D),
      danger: const Color(0xFFD20F39),
      info: const Color(0xFF1E66F5),
      muteBar: dark
          ? BuiChartColorMath.lighter(secondary, 0.10)
          : BuiChartColorMath.darker(secondary, 0.10),
      isDark: dark,
    );
  }

  final Color background;
  final Color foreground;
  final Color mutedForeground;
  final Color muted;
  final Color border;
  final Color accent;
  final Color popover;
  final Color popoverForeground;
  final Color popoverMuted;
  final Color primary;
  final Color secondary;
  final Color chartGrid;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color muteBar;
  final bool isDark;
}

/// Complete chart theme pairing [BuiChartColors] (`light` + `dark` data series
/// palettes) with active [BuiThemeData] frame colors (`ChartTheme` in `theme.rs`).
@immutable
class BuiChartThemeData {
  const BuiChartThemeData({
    required this.lightColors,
    required this.darkColors,
  });

  /// Default bundled Catppuccin Latte + Mocha chart data theme.
  factory BuiChartThemeData.bundled() => BuiChartThemeData(
    lightColors: BuiChartColors.light(),
    darkColors: BuiChartColors.dark(),
  );

  /// Parses an upstream BUI Charts JSON theme set (`ChartTheme::parse` in
  /// `addons/bui-charts/src/theme.rs`). Throws [FormatException] if invalid.
  factory BuiChartThemeData.parseJson(String jsonSource) {
    final dynamic decoded = jsonDecode(jsonSource);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Chart theme JSON root must be an object.');
    }
    final dynamic rawThemes = decoded['themes'];
    if (rawThemes is! List<dynamic> || rawThemes.isEmpty) {
      throw const FormatException(
        'Chart theme set needs at least one theme entry.',
      );
    }

    Map<String, dynamic>? findByMode(String mode) {
      for (final entry in rawThemes) {
        if (entry is Map<String, dynamic> && entry['mode'] == mode) {
          return entry;
        }
      }
      final first = rawThemes.first;
      return first is Map<String, dynamic> ? first : null;
    }

    final lightMap = findByMode('light');
    final darkMap = findByMode('dark');
    if (lightMap == null || darkMap == null) {
      throw const FormatException('Invalid theme entry in themes array.');
    }

    return BuiChartThemeData(
      lightColors: _resolveThemeEntry(lightMap),
      darkColors: _resolveThemeEntry(darkMap),
    );
  }

  final BuiChartColors lightColors;
  final BuiChartColors darkColors;

  /// Picks `darkColors` or `lightColors` matching [isDark].
  BuiChartColors colorsFor({required bool isDark}) =>
      isDark ? darkColors : lightColors;

  BuiChartThemeData copyWith({
    BuiChartColors? lightColors,
    BuiChartColors? darkColors,
  }) {
    return BuiChartThemeData(
      lightColors: lightColors ?? this.lightColors,
      darkColors: darkColors ?? this.darkColors,
    );
  }

  BuiChartThemeData lerp(BuiChartThemeData? other, double t) {
    if (other == null || identical(this, other)) return this;
    return t < 0.5 ? this : other;
  }

  static BuiChartColors _resolveThemeEntry(Map<String, dynamic> map) {
    final namedColors = <String, Color>{};
    final rawColors = map['colors'];
    if (rawColors is Map<String, dynamic>) {
      for (final entry in rawColors.entries) {
        final rawVal = entry.value;
        if (rawVal is! String) {
          throw FormatException('Color `${entry.key}` must be a string.');
        }
        final parsed = BuiChartColorMath.tryParseColor(rawVal);
        if (parsed == null) {
          throw FormatException('Invalid chart color `$rawVal`.');
        }
        namedColors[entry.key] = parsed;
      }
    }

    Color resolveToken(String token) {
      final fromMap = namedColors[token];
      if (fromMap != null) return fromMap;
      final parsed = BuiChartColorMath.tryParseColor(token);
      if (parsed == null) {
        throw FormatException('Invalid chart color `$token`.');
      }
      return parsed;
    }

    final rawPalette = map['palette'];
    if (rawPalette is! List<dynamic>) {
      throw const FormatException('`palette` must be a list of color strings.');
    }
    final palette = <Color>[
      for (final item in rawPalette)
        if (item is String)
          resolveToken(item)
        else
          throw const FormatException('Palette entry must be a string.'),
    ];

    final schemes = <String, List<Color>>{};
    final rawSchemes = map['schemes'];
    if (rawSchemes is Map<String, dynamic>) {
      for (final entry in rawSchemes.entries) {
        final stops = entry.value;
        if (stops is! List<dynamic>) {
          throw FormatException('Scheme `${entry.key}` must be a list.');
        }
        schemes[entry.key] = <Color>[
          for (final s in stops)
            if (s is String)
              resolveToken(s)
            else
              throw FormatException('Invalid stop in `${entry.key}`.'),
        ];
      }
    }

    final fallbackStr = map['fallback'];
    final hoverStr = map['hover'];
    if (fallbackStr is! String || hoverStr is! String) {
      throw const FormatException('`fallback` and `hover` are required.');
    }
    final goodStr = (map['good'] as String?) ?? '#73bf69';
    final badStr = (map['bad'] as String?) ?? '#f2495c';
    final neutralStr = (map['neutral'] as String?) ?? fallbackStr;

    return BuiChartColors(
      palette: List<Color>.unmodifiable(palette),
      schemes: Map<String, List<Color>>.unmodifiable(schemes),
      namedColors: Map<String, Color>.unmodifiable(namedColors),
      fallback: resolveToken(fallbackStr),
      good: resolveToken(goodStr),
      bad: resolveToken(badStr),
      neutral: resolveToken(neutralStr),
      hover: resolveToken(hoverStr),
    );
  }
}

/// Resolved per-build chart theme combining `BuiScope.themeOf(context)`,
/// `BuiScope.metricsOf(context)`, [BuiChartFrameColors], and [BuiChartColors].
@immutable
class BuiChartTheme {
  const BuiChartTheme({
    required this.buiTheme,
    required this.metrics,
    required this.frame,
    required this.colors,
    required this.data,
  });

  /// Resolves the active [BuiChartTheme] from [context], automatically tracking
  /// Blender Dark / Light theme switches and `BuiScope` scale changes.
  factory BuiChartTheme.of(BuildContext context) {
    final buiTheme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final inherited = context
        .dependOnInheritedWidgetOfExactType<BuiChartThemeScope>();
    final chartThemeData = inherited?.data ?? BuiChartThemeData.bundled();
    final frame = BuiChartFrameColors.fromBuiTheme(buiTheme);
    final colors = chartThemeData.colorsFor(isDark: buiTheme.isDark);
    return BuiChartTheme(
      buiTheme: buiTheme,
      metrics: metrics,
      frame: frame,
      colors: colors,
      data: chartThemeData,
    );
  }

  /// Resolves a [BuiChartTheme] directly without a [BuildContext] (useful in
  /// headless unit tests).
  factory BuiChartTheme.fromBuiTheme(
    BuiThemeData buiTheme, {
    BuiMetrics? metrics,
    BuiChartThemeData? data,
  }) {
    final resolvedData = data ?? BuiChartThemeData.bundled();
    final resolvedMetrics = metrics ?? BuiMetrics();
    return BuiChartTheme(
      buiTheme: buiTheme,
      metrics: resolvedMetrics,
      frame: BuiChartFrameColors.fromBuiTheme(buiTheme),
      colors: resolvedData.colorsFor(isDark: buiTheme.isDark),
      data: resolvedData,
    );
  }

  final BuiThemeData buiTheme;
  final BuiMetrics metrics;
  final BuiChartFrameColors frame;
  final BuiChartColors colors;
  final BuiChartThemeData data;

  bool get isDark => buiTheme.isDark;
}

/// Optional subtree override for [BuiChartThemeData] (analogous to
/// `ChartTheme::load` in upstream `bui-charts`).
class BuiChartThemeScope extends InheritedWidget {
  const BuiChartThemeScope({
    super.key,
    required this.data,
    required super.child,
  });

  final BuiChartThemeData data;

  @override
  bool updateShouldNotify(BuiChartThemeScope oldWidget) =>
      oldWidget.data != data;
}
