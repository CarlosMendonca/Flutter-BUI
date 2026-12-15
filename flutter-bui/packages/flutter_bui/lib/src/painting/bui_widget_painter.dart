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
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/bui_metrics.dart';
import '../theme/bui_theme_data.dart';
import '../theme/bui_widget_colors.dart';
import 'bui_corners.dart';

/// Bitmask flags matching `ST_*` in `kit_draw.c`.
abstract final class BuiWidgetState {
  static const int none = 0;
  static const int hovered = 1 << 0; // ST_ACTIVE
  static const int selected = 1 << 1; // ST_SELECT / depressed / checked
  static const int disabled = 1 << 2; // ST_DISABLED
  static const int indeterminate = 1 << 3; // ST_INDETERMINATE
  static const int activeDefault = 1 << 4; // ST_DEFAULT
  static const int suppressBottomEmboss = 1 << 5; // ST_ALIGN_DOWN
}

/// Resolved per-frame widget colors after applying `bk_widget_state`.
class BuiResolvedWidgetColors {
  const BuiResolvedWidgetColors({
    required this.outline,
    required this.inner,
    required this.item,
    required this.text,
    required this.shaded,
    required this.shadeTop,
    required this.shadeDown,
  });

  final Color outline;
  final Color inner;
  final Color item;
  final Color text;
  final bool shaded;
  final int shadeTop;
  final int shadeDown;
}

/// Single source of truth for all Blender widget painting (`kit_draw.c` /
/// `interface_widgets.cc`).
abstract final class BuiWidgetPainter {
  static int _srgbGrayscaleByte(Color c) {
    final r = (c.r * 255.0).round();
    final g = (c.g * 255.0).round();
    final b = (c.b * 255.0).round();
    return (54 * r + 182 * g + 19 * b) ~/ 255;
  }

  static Color _scaleHsl(Color c, double hMul, double sMul, double lMul) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withHue((hsl.hue * hMul) % 360.0)
        .withSaturation((hsl.saturation * sMul).clamp(0.0, 1.0))
        .withLightness((hsl.lightness * lMul).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: c.a);
  }

  static Color _shadeOffset(Color base, int offset) {
    if (offset == 0) return base;
    final delta = offset / 255.0;
    return Color.from(
      alpha: base.a,
      red: (base.r + delta).clamp(0.0, 1.0),
      green: (base.g + delta).clamp(0.0, 1.0),
      blue: (base.b + delta).clamp(0.0, 1.0),
    );
  }

  static Color _scaleAlpha(Color c, double factor) =>
      c.withValues(alpha: (c.a * factor).clamp(0.0, 1.0));

  /// Exact port of `bk_widget_state` & `bk_widget_active_color` (`kit_draw.c`).
  static BuiResolvedWidgetColors resolveColors(
    BuiWidgetColors wcol,
    BuiThemeData theme,
    int state, {
    bool emboss = true,
    bool keepShadeOrderOnSelect = false,
    bool invertShadeWhenUnselected = false,
  }) {
    var outline = wcol.outline;
    var outlineSel = wcol.outlineSelected;
    var inner = wcol.inner;
    final innerSel = wcol.innerSelected;
    var item = wcol.item;
    var text = wcol.text;
    final textSel = wcol.textSelected;
    var shadeTop = wcol.shadeTop;
    var shadeDown = wcol.shadeDown;

    final dark = _srgbGrayscaleByte(text) > _srgbGrayscaleByte(inner);

    if ((state & BuiWidgetState.indeterminate) != 0) {
      inner = Color.lerp(inner, innerSel, 0.75)!;
      outline = Color.lerp(outline, outlineSel, 0.5)!;
    } else if ((state & BuiWidgetState.selected) != 0) {
      inner = innerSel;
      outline = outlineSel;
      text = Color.from(
        alpha: text.a,
        red: textSel.r,
        green: textSel.g,
        blue: textSel.b,
      );
      if (!keepShadeOrderOnSelect) {
        final tmp = shadeTop;
        shadeTop = shadeDown;
        shadeDown = tmp;
      }
    } else if (invertShadeWhenUnselected) {
      final tmp = shadeTop;
      shadeTop = shadeDown;
      shadeDown = tmp;
    }

    if ((state & BuiWidgetState.hovered) != 0 &&
        (state & BuiWidgetState.disabled) == 0) {
      if (!emboss && inner.a == 0.0) {
        inner = inner.withValues(alpha: 0.18);
      } else {
        inner = _scaleHsl(inner, 1.0, 1.15, dark ? 1.20 : 1.10);
      }
      outlineSel = _scaleHsl(outlineSel, 1.0, 1.15, 1.15);
      outline = Color.lerp(outline, outlineSel, 0.5)!;
      text = _scaleHsl(text, 1.0, 1.15, dark ? 1.25 : 0.80);
    }

    if ((state & BuiWidgetState.activeDefault) != 0) {
      outline = theme.radio.innerSelected;
    }

    if ((state & BuiWidgetState.disabled) != 0) {
      outline = _scaleAlpha(outline, 0.5);
      inner = _scaleAlpha(inner, 0.5);
      item = _scaleAlpha(item, 0.5);
      text = _scaleAlpha(text, 0.5);
    }

    return BuiResolvedWidgetColors(
      outline: outline,
      inner: inner,
      item: item,
      text: text,
      shaded: wcol.shaded,
      shadeTop: shadeTop,
      shadeDown: shadeDown,
    );
  }

  /// Paints Blender's 3-layer widget box (`bk_widget_base` in `kit_draw.c`):
  /// 1. Bottom emboss rim (`+px` on Y in lower half)
  /// 2. Inner fill (with optional alpha checkerboard + signed bevel gradient)
  /// 3. Crisp analytical ring outline via `Canvas.drawDRRect`
  static BuiResolvedWidgetColors paintWidgetBase(
    Canvas canvas,
    Rect rect, {
    required BuiWidgetColors wcol,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    int state = BuiWidgetState.none,
    int corners = BuiCorners.all,
    bool emboss = true,
    bool hasCheckerboard = false,
    Color? innerOverride,
    double? roundnessOverride,
    bool keepShadeOrderOnSelect = false,
    bool invertShadeWhenUnselected = false,
  }) {
    final resolved = resolveColors(
      wcol,
      theme,
      state,
      emboss: emboss,
      keepShadeOrderOnSelect: keepShadeOrderOnSelect,
      invertShadeWhenUnselected: invertShadeWhenUnselected,
    );

    if (rect.width <= 0 || rect.height <= 0) return resolved;

    if (!emboss &&
        (state & (BuiWidgetState.hovered | BuiWidgetState.selected)) == 0 &&
        innerOverride == null) {
      return resolved;
    }

    final px = metrics.px;
    final rawRad = (roundnessOverride ?? wcol.roundness) * metrics.unit;
    final outerRRect = BuiCorners.toRRect(rect, corners, rawRad);

    // 1. Bottom emboss highlight/shadow rim (lower half shifted +px on Y)
    if (emboss &&
        resolved.outline.a > 0 &&
        (state & BuiWidgetState.suppressBottomEmboss) == 0 &&
        theme.emboss.a > 0) {
      final embossRect = rect.shift(Offset(0, px));
      final embossRRect = BuiCorners.toRRect(
        embossRect,
        corners & BuiCorners.bottom,
        rawRad,
      );
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(rect.left, rect.center.dy, rect.right, rect.bottom + px),
      );
      canvas.drawRRect(embossRRect, Paint()..color = theme.emboss);
      canvas.restore();
    }

    // 2. Inner fill (inset by px when outline is visible)
    final hasOutline = emboss && resolved.outline.a > 0;
    final innerRect = hasOutline ? rect.deflate(px) : rect;
    final innerRad = math.max(0.0, rawRad - (hasOutline ? px : 0.0));
    final innerRRect = BuiCorners.toRRect(innerRect, corners, innerRad);

    if (innerRect.width > 0 && innerRect.height > 0) {
      final fillColor = innerOverride ?? resolved.inner;
      if (hasCheckerboard && fillColor.a < 1.0) {
        canvas.save();
        canvas.clipRRect(innerRRect);
        paintCheckerboard(canvas, innerRect, metrics.scale);
        canvas.restore();
      }
      if (fillColor.a > 0) {
        final fillPaint = Paint();
        if (resolved.shaded &&
            (resolved.shadeTop != 0 || resolved.shadeDown != 0)) {
          final topCol = _shadeOffset(fillColor, resolved.shadeTop);
          final botCol = _shadeOffset(fillColor, resolved.shadeDown);
          fillPaint.shader = ui.Gradient.linear(
            innerRect.topCenter,
            innerRect.bottomCenter,
            <Color>[topCol, botCol],
          );
        } else {
          fillPaint.color = fillColor;
        }
        canvas.drawRRect(innerRRect, fillPaint);
      }
    }

    // 3. Analytical 1px/pixelsize ring outline
    if (hasOutline && innerRect.width > 0 && innerRect.height > 0) {
      canvas.drawDRRect(
        outerRRect,
        innerRRect,
        Paint()..color = resolved.outline,
      );
    }

    return resolved;
  }

  /// Paints `BuiNumberSlider` / `BuiProgressBar` with exact inner-fill clipping
  /// (`bk_widget_numslider` in `kit_draw.c`): clips to `outerRRect` ∩ fill width
  /// and draws a widened item `RRect` so narrow fills `< 2 * rad` cut a crisp
  /// vertical edge instead of rounding prematurely, then draws the ring outline on top.
  static BuiResolvedWidgetColors paintSliderWithFill(
    Canvas canvas,
    Rect rect, {
    required double factor,
    required BuiWidgetColors wcol,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    int state = BuiWidgetState.none,
    int corners = BuiCorners.all,
    Color? fillOverride,
  }) {
    final resolved = resolveColors(
      wcol,
      theme,
      state,
      invertShadeWhenUnselected: true,
    );
    if (rect.width <= 0 || rect.height <= 0) return resolved;

    final px = metrics.px;
    final rawRad = wcol.roundness * metrics.unit;
    final outerRRect = BuiCorners.toRRect(rect, corners, rawRad);

    // Bottom emboss
    if (resolved.outline.a > 0 &&
        (state & BuiWidgetState.suppressBottomEmboss) == 0 &&
        theme.emboss.a > 0) {
      final embossRect = rect.shift(Offset(0, px));
      final embossRRect = BuiCorners.toRRect(
        embossRect,
        corners & BuiCorners.bottom,
        rawRad,
      );
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(rect.left, rect.center.dy, rect.right, rect.bottom + px),
      );
      canvas.drawRRect(embossRRect, Paint()..color = theme.emboss);
      canvas.restore();
    }

    final innerRect = rect.deflate(px);
    final innerRad = math.max(0.0, rawRad - px);
    final innerRRect = BuiCorners.toRRect(innerRect, corners, innerRad);

    // Backdrop fill
    if (innerRect.width > 0 && innerRect.height > 0) {
      final backdropPaint = Paint();
      if (resolved.shaded &&
          (resolved.shadeTop != 0 || resolved.shadeDown != 0)) {
        backdropPaint.shader = ui.Gradient.linear(
          innerRect.topCenter,
          innerRect.bottomCenter,
          <Color>[
            _shadeOffset(resolved.inner, resolved.shadeTop),
            _shadeOffset(resolved.inner, resolved.shadeDown),
          ],
        );
      } else {
        backdropPaint.color = resolved.inner;
      }
      canvas.drawRRect(innerRRect, backdropPaint);

      // Proportional item bar
      final clamped = factor.isFinite ? factor.clamp(0.0, 1.0) : 0.0;
      if (clamped > 0.0) {
        final fillW = innerRect.width * clamped;
        canvas.save();
        canvas.clipRRect(innerRRect);
        canvas.clipRect(
          Rect.fromLTWH(innerRect.left, innerRect.top, fillW, innerRect.height),
        );
        final minPillW = math.max(fillW, innerRad * 2.2);
        final barRect = Rect.fromLTWH(
          innerRect.left,
          innerRect.top,
          minPillW,
          innerRect.height,
        );
        final barCorners = clamped >= 0.999
            ? corners
            : (corners & BuiCorners.left);
        final barRRect = BuiCorners.toRRect(barRect, barCorners, innerRad);
        canvas.drawRRect(
          barRRect,
          Paint()..color = fillOverride ?? resolved.item,
        );
        canvas.restore();
      }

      // Ring outline on top
      if (resolved.outline.a > 0) {
        canvas.drawDRRect(
          outerRRect,
          innerRRect,
          Paint()..color = resolved.outline,
        );
      }
    }

    return resolved;
  }

  /// Paints Blender's `8px * scale` alpha checkerboard (`#A0A0A0` / `#646464`).
  static void paintCheckerboard(Canvas canvas, Rect rect, double scale) {
    final cell = math.max(2.0, (8.0 * scale).roundToDouble());
    const light = Color(0xFFA0A0A0);
    const dark = Color(0xFF646464);
    canvas.drawRect(rect, Paint()..color = light);
    final darkPaint = Paint()..color = dark;

    final cols = (rect.width / cell).ceil();
    final rows = (rect.height / cell).ceil();
    for (var r = 0; r < rows; r++) {
      final y0 = rect.top + r * cell;
      final y1 = math.min(rect.bottom, y0 + cell);
      for (var c = (r.isOdd ? 0 : 1); c < cols; c += 2) {
        final x0 = rect.left + c * cell;
        final x1 = math.min(rect.right, x0 + cell);
        canvas.drawRect(Rect.fromLTRB(x0, y0, x1, y1), darkPaint);
      }
    }
  }

  /// Paints Blender's top-lit cubic-smoothstep drop shadow for menus/popovers
  /// (`bk_shadow` in `kit_draw.c`: `offsetY = 0.25 * shadowWidth`).
  static void paintPopupShadow(
    Canvas canvas,
    Rect rect, {
    required double radius,
    required BuiThemeData theme,
    required BuiMetrics metrics,
  }) {
    final sw = theme.menuShadowWidth * metrics.scale;
    final fac = theme.menuShadowFactor;
    if (sw <= 0 || fac <= 0) return;

    const steps = 6;
    final offsetY = 0.25 * sw;
    for (var i = steps; i >= 1; i--) {
      final t = i / steps; // 1.0 outer -> 1/steps inner
      final expand = sw * t;
      final inv = 1.0 - t;
      final smooth = inv * inv * (3.0 - 2.0 * inv);
      final stepAlpha = (fac * smooth * 0.42).clamp(0.0, 1.0);
      final shadowRect = rect.inflate(expand).shift(Offset(0, offsetY * t));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          shadowRect,
          Radius.circular(radius + expand * 0.8),
        ),
        Paint()
          ..color = Color.from(alpha: stepAlpha, red: 0, green: 0, blue: 0),
      );
    }
  }

  /// Paints `TRIA_CHECK` checkmark inside a checkbox box (`kit_draw.c`).
  static void paintCheckmark(
    Canvas canvas,
    Rect box,
    Color color,
    double scale,
  ) {
    final s = math.min(box.width, box.height);
    final cx = box.center.dx;
    final cy = box.center.dy;
    final path = Path()
      ..moveTo(cx - s * 0.26, cy + s * 0.02)
      ..lineTo(cx - s * 0.06, cy + s * 0.22)
      ..lineTo(cx + s * 0.28, cy - s * 0.20);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, 1.8 * scale)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// Paints `TRIA_DASH` indeterminate bar inside a checkbox box.
  static void paintIndeterminateDash(
    Canvas canvas,
    Rect box,
    Color color,
    double scale,
  ) {
    final w = box.width * 0.52;
    final h = math.max(2.0, 2.0 * scale);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: box.center, width: w, height: h),
        Radius.circular(h * 0.5),
      ),
      Paint()..color = color,
    );
  }

  /// Paints `TRIA_MENU` downward chevron on `Dropdown` / `Popover` buttons.
  static void paintDropdownChevron(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
  ) {
    final halfW = size * 0.24;
    final halfH = size * 0.13;
    final path = Path()
      ..moveTo(center.dx - halfW, center.dy - halfH)
      ..lineTo(center.dx, center.dy + halfH)
      ..lineTo(center.dx + halfW, center.dy - halfH);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, size * 0.095)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// Paints `<` and `>` hover step arrows on `BuiNumberField` (`TRIA_ARROWS`).
  static void paintNumberStepArrows(
    Canvas canvas,
    Rect rect,
    Color color, {
    bool highlightLeft = false,
    bool highlightRight = false,
  }) {
    final h = rect.height;
    final aw = h * 0.16;
    final ah = h * 0.22;
    final cy = rect.center.dy;
    final strokeW = math.max(1.2, h * 0.075);

    void drawChevron(double cx, int dir, bool hi) {
      final paint = Paint()
        ..color = hi ? color : color.withValues(alpha: color.a * 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final path = Path()
        ..moveTo(cx + dir * aw * 0.5, cy - ah)
        ..lineTo(cx - dir * aw * 0.5, cy)
        ..lineTo(cx + dir * aw * 0.5, cy + ah);
      canvas.drawPath(path, paint);
    }

    drawChevron(rect.left + h * 0.34, 1, highlightLeft);
    drawChevron(rect.right - h * 0.34, -1, highlightRight);
  }

  /// Paints animated `Panel` disclosure triangle (`openFactor`: `0.0` closed right -> `1.0` open down).
  static void paintPanelChevron(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
    double openFactor,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(openFactor.clamp(0.0, 1.0) * (math.pi * 0.5));
    final r = size * 0.24;
    final path = Path()
      ..moveTo(-r * 0.45, -r * 0.65)
      ..lineTo(r * 0.55, 0)
      ..lineTo(-r * 0.45, r * 0.65);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.3, size * 0.095)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  /// Paints Blender's `2×4` drag-grip dots on `BuiPanel` headers and `BuiListView` resize handles.
  static void paintGripDots(
    Canvas canvas,
    Offset center,
    double scale,
    Color color, {
    bool horizontal = false,
  }) {
    final paint = Paint()..color = color.withValues(alpha: color.a * 0.55);
    final step = 3.0 * scale;
    final dotR = math.max(0.8, 0.95 * scale);
    final cols = horizontal ? 4 : 2;
    final rows = horizontal ? 2 : 4;
    final startX = center.dx - (cols - 1) * step * 0.5;
    final startY = center.dy - (rows - 1) * step * 0.5;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawCircle(
          Offset(startX + c * step, startY + r * step),
          dotR,
          paint,
        );
      }
    }
  }

  /// Paints crisp keyboard accessibility focus ring when `BuiFocusMode.fullAccessible` is active.
  static void paintFocusRing(
    Canvas canvas,
    Rect rect, {
    required int corners,
    required double radius,
    required BuiThemeData theme,
    required BuiMetrics metrics,
  }) {
    final ringRect = rect.inflate(metrics.px);
    final rrect = BuiCorners.toRRect(ringRect, corners, radius + metrics.px);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = theme.radio.innerSelected
        ..style = PaintingStyle.stroke
        ..strokeWidth = metrics.px * 1.5,
    );
  }
}
