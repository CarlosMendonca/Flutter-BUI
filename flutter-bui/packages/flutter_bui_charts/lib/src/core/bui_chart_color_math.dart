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

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter/painting.dart' show HSLColor;

/// Color math helpers ported from upstream `addons/bui-charts/src/color.rs`.
abstract final class BuiChartColorMath {
  /// Linearly interpolates RGBA channels (`t` clamped to `[0, 1]`).
  static Color mix(Color a, Color b, double t) {
    final clamped = t.isFinite ? t.clamp(0.0, 1.0) : 0.0;
    return Color.from(
      alpha: a.a + (b.a - a.a) * clamped,
      red: a.r + (b.r - a.r) * clamped,
      green: a.g + (b.g - a.g) * clamped,
      blue: a.b + (b.b - a.b) * clamped,
    );
  }

  /// WCAG 2.x relative luminance (`0.0` black .. `1.0` white).
  static double luminance(Color color) {
    double linearize(double c) {
      if (c <= 0.03928) return c / 12.92;
      return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * linearize(color.r) +
        0.7152 * linearize(color.g) +
        0.0722 * linearize(color.b);
  }

  /// Scales HSL lightness up by `1 + factor` (`factor` in `[0, 1]`).
  static Color lighter(Color color, double factor) {
    final hsl = HSLColor.fromColor(color);
    final f = factor.isFinite ? factor.clamp(0.0, 1.0) : 0.0;
    return hsl
        .withLightness((hsl.lightness * (1.0 + f)).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: color.a);
  }

  /// Scales HSL lightness down by `1 - factor` (`factor` in `[0, 1]`).
  static Color darker(Color color, double factor) {
    final hsl = HSLColor.fromColor(color);
    final f = factor.isFinite ? factor.clamp(0.0, 1.0) : 0.0;
    return hsl
        .withLightness((hsl.lightness * (1.0 - f)).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: color.a);
  }

  /// Shifts hue by [degrees] around the HSL wheel while preserving alpha.
  static Color spinHue(Color color, double degrees) {
    final hsl = HSLColor.fromColor(color);
    var nextHue = (hsl.hue + degrees) % 360.0;
    if (nextHue < 0) nextHue += 360.0;
    return hsl.withHue(nextHue).toColor().withValues(alpha: color.a);
  }

  /// Picks high-contrast foreground text (`#000000` or `#FFFFFF`) over [bg].
  static Color contrastingText(Color bg) {
    return luminance(bg) > 0.42
        ? const Color(0xFF111111)
        : const Color(0xFFFFFFFF);
  }

  /// Parses `#rgb`, `#rrggbb`, or `#rrggbbaa` CSS hex strings (with optional
  /// `/opacity` suffix like `#ef4444/50`). Returns `null` if invalid.
  static Color? tryParseColor(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    var token = trimmed;
    double? opacityOverride;
    final slash = trimmed.indexOf('/');
    if (slash > 0) {
      token = trimmed.substring(0, slash).trim();
      final pct = double.tryParse(trimmed.substring(slash + 1).trim());
      if (pct == null) return null;
      opacityOverride = (pct / 100.0).clamp(0.0, 1.0);
    }

    if (!token.startsWith('#')) {
      final named = _kBasicNamedColors[token.toLowerCase()];
      if (named == null) return null;
      return opacityOverride != null
          ? named.withValues(alpha: opacityOverride)
          : named;
    }

    final hex = token.substring(1);
    if (hex.length == 3) {
      final r = int.tryParse('${hex[0]}${hex[0]}', radix: 16);
      final g = int.tryParse('${hex[1]}${hex[1]}', radix: 16);
      final b = int.tryParse('${hex[2]}${hex[2]}', radix: 16);
      if (r == null || g == null || b == null) return null;
      final c = Color.fromARGB(255, r, g, b);
      return opacityOverride != null ? c.withValues(alpha: opacityOverride) : c;
    }
    if (hex.length == 6) {
      final rgb = int.tryParse(hex, radix: 16);
      if (rgb == null) return null;
      final c = Color(0xFF000000 | rgb);
      return opacityOverride != null ? c.withValues(alpha: opacityOverride) : c;
    }
    if (hex.length == 8) {
      final rgba = int.tryParse(hex, radix: 16);
      if (rgba == null) return null;
      final r = (rgba >> 24) & 0xFF;
      final g = (rgba >> 16) & 0xFF;
      final b = (rgba >> 8) & 0xFF;
      final a = rgba & 0xFF;
      final c = Color.fromARGB(a, r, g, b);
      return opacityOverride != null ? c.withValues(alpha: opacityOverride) : c;
    }
    return null;
  }

  static const Map<String, Color> _kBasicNamedColors = <String, Color>{
    'black': Color(0xFF000000),
    'white': Color(0xFFFFFFFF),
    'red': Color(0xFFD20F39),
    'green': Color(0xFF40A02B),
    'blue': Color(0xFF1E66F5),
    'yellow': Color(0xFFDF8E1D),
    'orange': Color(0xFFFE640B),
    'purple': Color(0xFF8839EF),
    'teal': Color(0xFF179299),
    'cyan': Color(0xFF04A5E5),
    'pink': Color(0xFFEA76CB),
    'grey': Color(0xFF9CA0B0),
    'gray': Color(0xFF9CA0B0),
    'blue-500': Color(0xFF3B82F6),
    'red-600': Color(0xFFDC2626),
    'green-500': Color(0xFF22C55E),
    'amber-500': Color(0xFFF59E0B),
  };
}
