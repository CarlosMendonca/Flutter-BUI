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

import 'package:flutter/painting.dart';

import '../core/bui_metrics.dart';

/// Single source of truth for Blender's Inter Variable typography, `1px` & `3×3`
/// text drop shadows, middle/end ellipsis, and password bullet masking
/// (`kit_draw.c` / BLF).
abstract final class BuiTypography {
  static const String fontFamily = 'InterVariable';
  static const String fontPackage = 'flutter_bui';

  static const String passwordBullet = '•';

  /// Builds the exact Blender BLF `InterVariable` [TextStyle] (`opsz: 14`,
  /// `wght: 400` or `700`, `kern` disabled).
  static TextStyle style({
    required BuiMetrics metrics,
    required Color color,
    bool bold = false,
    double? fontSizeOverride,
    String? familyOverride,
  }) {
    final size = fontSizeOverride ?? metrics.fontSize;
    final useCustomFamily = familyOverride != null && familyOverride.isNotEmpty;
    return TextStyle(
      fontFamily: useCustomFamily ? familyOverride : fontFamily,
      package: useCustomFamily ? null : fontPackage,
      fontSize: size,
      height: 1.25,
      color: color,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontVariations: <FontVariation>[
        const FontVariation('opsz', 14.0),
        FontVariation('wght', bold ? 700.0 : 400.0),
      ],
      fontFeatures: const <FontFeature>[FontFeature.disable('kern')],
    );
  }

  /// Masks [text] into UTF-8 bullet characters when `password == true`.
  static String maskPassword(String text, [String mask = passwordBullet]) {
    if (text.isEmpty) return '';
    return List<String>.filled(text.runes.length, mask).join();
  }

  /// Measures single-line text width using `InterVariable`.
  static double measureWidth(
    String text, {
    required BuiMetrics metrics,
    bool bold = false,
    double? fontSizeOverride,
  }) {
    if (text.isEmpty) return 0.0;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: style(
          metrics: metrics,
          color: const Color(0xFFFFFFFF),
          bold: bold,
          fontSizeOverride: fontSizeOverride,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();
    final w = tp.width;
    tp.dispose();
    return w;
  }

  /// Paints single-line Blender UI text inside [bounds] with optional `1px`
  /// downward drop shadow (`shadow: true`) or `3×3` soft shadow (`softPanelShadow: true`
  /// used on top-level `BuiPanel` titles), aligned horizontally and vertically centered.
  static void paintText(
    Canvas canvas,
    String text,
    Rect bounds, {
    required BuiMetrics metrics,
    required Color color,
    TextAlign align = TextAlign.left,
    bool bold = false,
    bool shadow = false,
    bool softPanelShadow = false,
    bool ellipsis = true,
    double? fontSizeOverride,
  }) {
    if (text.isEmpty || bounds.width <= 0 || bounds.height <= 0) return;

    final baseStyle = style(
      metrics: metrics,
      color: color,
      bold: bold,
      fontSizeOverride: fontSizeOverride,
    );

    final tp = TextPainter(
      text: TextSpan(text: text, style: baseStyle),
      maxLines: 1,
      ellipsis: ellipsis ? '…' : null,
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: bounds.width);

    double dx;
    switch (align) {
      case TextAlign.center:
        dx = bounds.left + (bounds.width - tp.width) * 0.5;
      case TextAlign.right:
      case TextAlign.end:
        dx = bounds.right - tp.width;
      case TextAlign.left:
      case TextAlign.start:
      case TextAlign.justify:
        dx = bounds.left;
    }
    final dy = bounds.top + (bounds.height - tp.height) * 0.5;
    final pos = Offset(dx.roundToDouble(), dy.roundToDouble());

    if (softPanelShadow && color.a > 0) {
      // Exact port of `kit_draw.c` BLF 3x3 Gaussian blur kernel
      // `(1 2 1 / 2 4 2 / 1 2 1) / 16 * 0.5` centered 1px down (`py + px`).
      const kernel = <double>[1.0, 2.0, 1.0];
      final px = metrics.px;
      for (var oy = -1; oy <= 1; oy++) {
        for (var ox = -1; ox <= 1; ox++) {
          final weight = kernel[ox + 1] * kernel[oy + 1] / 16.0;
          final alpha = (0.5 * color.a * weight).clamp(0.0, 1.0);
          final shadowPainter = TextPainter(
            text: TextSpan(
              text: text,
              style: baseStyle.copyWith(
                color: Color.from(alpha: alpha, red: 0, green: 0, blue: 0),
              ),
            ),
            maxLines: 1,
            ellipsis: ellipsis ? '…' : null,
            textAlign: align,
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: bounds.width);
          shadowPainter.paint(canvas, pos.translate(ox * px, (1 + oy) * px));
          shadowPainter.dispose();
        }
      }
    } else if (shadow && color.a > 0) {
      final shadowPainter = TextPainter(
        text: TextSpan(
          text: text,
          style: baseStyle.copyWith(
            color: Color.from(
              alpha: (color.a * 0.5).clamp(0.0, 1.0),
              red: 0,
              green: 0,
              blue: 0,
            ),
          ),
        ),
        maxLines: 1,
        ellipsis: ellipsis ? '…' : null,
        textAlign: align,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: bounds.width);
      shadowPainter.paint(canvas, pos.translate(0, metrics.px));
      shadowPainter.dispose();
    }

    tp.paint(canvas, pos);
    tp.dispose();
  }
}
