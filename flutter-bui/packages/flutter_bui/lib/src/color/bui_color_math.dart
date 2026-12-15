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

import '../math_eval/bui_expr_evaluator.dart';

/// Pure-Dart color conversion & parsing helpers matching `math_color.c` and
/// `kit_color.c` in BUI.
abstract final class BuiColorMath {
  static const int _maxParseLength = 256;

  /// Clamps float RGBA components into a Flutter [Color].
  static Color fromRgbaFloats(double r, double g, double b, [double a = 1.0]) {
    return Color.from(
      alpha: a.isFinite ? a.clamp(0.0, 1.0) : 1.0,
      red: r.isFinite ? r.clamp(0.0, 1.0) : 0.0,
      green: g.isFinite ? g.clamp(0.0, 1.0) : 0.0,
      blue: b.isFinite ? b.clamp(0.0, 1.0) : 0.0,
    );
  }

  /// Converts a `[r, g, b]` or `[r, g, b, a]` float list into a [Color].
  static Color fromRgbaList(List<double> rgba) {
    final r = rgba.isNotEmpty ? rgba[0] : 0.0;
    final g = rgba.length > 1 ? rgba[1] : 0.0;
    final b = rgba.length > 2 ? rgba[2] : 0.0;
    final a = rgba.length > 3 ? rgba[3] : 1.0;
    return fromRgbaFloats(r, g, b, a);
  }

  /// Extracts `[r, g, b, a]` floats in `[0.0, 1.0]`.
  static List<double> toRgbaList(Color c) => <double>[c.r, c.g, c.b, c.a];

  /// Converts `(h, s, v)` in `[0, 1]` to `(r, g, b)` in `[0, 1]`.
  static (double r, double g, double b) hsvToRgb(double h, double s, double v) {
    final ch = (h.isFinite ? h : 0.0) % 1.0;
    final cs = s.isFinite ? s.clamp(0.0, 1.0) : 0.0;
    final cv = v.isFinite ? v.clamp(0.0, 1.0) : 0.0;
    if (cs <= 1e-7) return (cv, cv, cv);

    final h6 = (ch == 1.0 ? 0.0 : ch) * 6.0;
    final sector = h6.floor();
    final f = h6 - sector;
    final p = cv * (1.0 - cs);
    final q = cv * (1.0 - cs * f);
    final t = cv * (1.0 - cs * (1.0 - f));

    return switch (sector % 6) {
      0 => (cv, t, p),
      1 => (q, cv, p),
      2 => (p, cv, t),
      3 => (p, q, cv),
      4 => (t, p, cv),
      _ => (cv, p, q),
    };
  }

  /// Blender `rgb_to_hsv_compat_v` (`math_color.c`): preserves [prevH] when
  /// saturation is zero and preserves both [prevH] and [prevS] when value is zero.
  static (double h, double s, double v) rgbToHsvCompat(
    double r,
    double g,
    double b, {
    double prevH = 0.0,
    double prevS = 0.0,
  }) {
    final maxC = math.max(r, math.max(g, b));
    final minC = math.min(r, math.min(g, b));
    final delta = maxC - minC;

    if (maxC <= 1e-7) {
      return (prevH, prevS, 0.0);
    }
    final s = delta / maxC;
    if (delta <= 1e-7) {
      return (prevH, 0.0, maxC.clamp(0.0, 1.0));
    }

    double h;
    if (maxC == r) {
      h = (g - b) / delta;
    } else if (maxC == g) {
      h = 2.0 + (b - r) / delta;
    } else {
      h = 4.0 + (r - g) / delta;
    }
    h = (h / 6.0) % 1.0;
    return (h, s.clamp(0.0, 1.0), maxC.clamp(0.0, 1.0));
  }

  /// Converts `(h, s, l)` in `[0, 1]` to `(r, g, b)` in `[0, 1]`.
  static (double r, double g, double b) hslToRgb(double h, double s, double l) {
    final ch = (h.isFinite ? h : 0.0) % 1.0;
    final cs = s.isFinite ? s.clamp(0.0, 1.0) : 0.0;
    final cl = l.isFinite ? l.clamp(0.0, 1.0) : 0.0;
    if (cs <= 1e-7) return (cl, cl, cl);

    final q = cl < 0.5 ? cl * (1.0 + cs) : (cl + cs - cl * cs);
    final p = 2.0 * cl - q;

    double hueToChannel(double tIn) {
      final t = tIn % 1.0;
      if (t < 1.0 / 6.0) return p + (q - p) * 6.0 * t;
      if (t < 0.5) return q;
      if (t < 2.0 / 3.0) return p + (q - p) * (2.0 / 3.0 - t) * 6.0;
      return p;
    }

    return (
      hueToChannel(ch + 1.0 / 3.0).clamp(0.0, 1.0),
      hueToChannel(ch).clamp(0.0, 1.0),
      hueToChannel(ch - 1.0 / 3.0).clamp(0.0, 1.0),
    );
  }

  /// Converts `(r, g, b)` to `(h, s, l)`, preserving [prevH] on gray.
  static (double h, double s, double l) rgbToHslCompat(
    double r,
    double g,
    double b, {
    double prevH = 0.0,
  }) {
    final maxC = math.max(r, math.max(g, b));
    final minC = math.min(r, math.min(g, b));
    final l = (maxC + minC) * 0.5;
    final delta = maxC - minC;
    if (delta <= 1e-7) {
      return (prevH, 0.0, l.clamp(0.0, 1.0));
    }
    final s = l > 0.5 ? delta / (2.0 - maxC - minC) : delta / (maxC + minC);
    double h;
    if (maxC == r) {
      h = (g - b) / delta;
    } else if (maxC == g) {
      h = 2.0 + (b - r) / delta;
    } else {
      h = 4.0 + (r - g) / delta;
    }
    h = (h / 6.0) % 1.0;
    return (h, s.clamp(0.0, 1.0), l.clamp(0.0, 1.0));
  }

  /// Formats [color] as uppercase `#RRGGBB` or `#RRGGBBAA`.
  static String formatHex(Color color, {required bool includeAlpha}) {
    String hex2(double v) => (v.clamp(0.0, 1.0) * 255.0)
        .round()
        .toRadixString(16)
        .padLeft(2, '0')
        .toUpperCase();
    final rgb = '#${hex2(color.r)}${hex2(color.g)}${hex2(color.b)}';
    return includeAlpha ? '$rgb${hex2(color.a)}' : rgb;
  }

  /// Formats [color] as `[r, g, b, a]` for `Ctrl+Alt+C` vector copy.
  static String formatRgbaTuple(Color color, {required bool includeAlpha}) {
    String f(double v) => v.toStringAsFixed(4);
    return includeAlpha
        ? '[${f(color.r)}, ${f(color.g)}, ${f(color.b)}, ${f(color.a)}]'
        : '[${f(color.r)}, ${f(color.g)}, ${f(color.b)}]';
  }

  /// Safely parses `#RGB`, `#RGBA`, `#RRGGBB`, `#RRGGBBAA` (with or without
  /// leading `#`), or `[r, g, b, a]` / `(r, g, b)` float tuples.
  static Color? parseColor(
    String raw, {
    required bool includeAlpha,
    double fallbackAlpha = 1.0,
  }) {
    if (raw.isEmpty || raw.length > _maxParseLength) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Bracketed / parenthesized float tuple `[r, g, b]` or `[r, g, b, a]`
    if ((trimmed.startsWith('[') && trimmed.endsWith(']')) ||
        (trimmed.startsWith('(') && trimmed.endsWith(')'))) {
      final inner = trimmed.substring(1, trimmed.length - 1);
      final parts = inner.split(',');
      if (parts.length < 3 || parts.length > 4) return null;
      final nums = <double>[];
      for (final p in parts) {
        final v = BuiExprEvaluator.tryEvaluate(p.trim());
        if (v == null) return null;
        nums.add(v);
      }
      final a = (includeAlpha && nums.length == 4) ? nums[3] : fallbackAlpha;
      return fromRgbaFloats(nums[0], nums[1], nums[2], a);
    }

    final hex = trimmed.startsWith('#') ? trimmed.substring(1) : trimmed;
    final isHex = RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex);
    if (!isHex) return null;

    if (hex.length == 3 || hex.length == 4) {
      final r = int.parse('${hex[0]}${hex[0]}', radix: 16) / 255.0;
      final g = int.parse('${hex[1]}${hex[1]}', radix: 16) / 255.0;
      final b = int.parse('${hex[2]}${hex[2]}', radix: 16) / 255.0;
      final a = (includeAlpha && hex.length == 4)
          ? int.parse('${hex[3]}${hex[3]}', radix: 16) / 255.0
          : fallbackAlpha;
      return fromRgbaFloats(r, g, b, a);
    }

    if (hex.length == 6 || hex.length == 8) {
      final r = int.parse(hex.substring(0, 2), radix: 16) / 255.0;
      final g = int.parse(hex.substring(2, 4), radix: 16) / 255.0;
      final b = int.parse(hex.substring(4, 6), radix: 16) / 255.0;
      final a = (includeAlpha && hex.length == 8)
          ? int.parse(hex.substring(6, 8), radix: 16) / 255.0
          : fallbackAlpha;
      return fromRgbaFloats(r, g, b, a);
    }

    return null;
  }
}
