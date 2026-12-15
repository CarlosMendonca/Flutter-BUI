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

import 'package:meta/meta.dart';

/// Exact Blender DPI & widget unit metrics ported from `kit_draw.c`.
///
/// At `scale = 1.0`:
/// - `dpi = 72`
/// - `pixelsize = 1`
/// - `unit = 20` (`U.widget_unit`)
/// - `fontSize = 11.0`
/// - `lineHeight = 16.0`
@immutable
class BuiMetrics {
  factory BuiMetrics({double scale = 1.0, double textScale = 1.0}) {
    final clampedScale = scale.isFinite ? scale.clamp(0.5, 4.0) : 1.0;
    final clampedTextScale = textScale.isFinite
        ? textScale.clamp(0.5, 4.0)
        : 1.0;
    final dpi = (72.0 * clampedScale + 1e-4).toInt();
    final px = math.max(1, dpi ~/ 64);
    final unit = (18.0 * dpi / 72.0).round() + 2 * px;
    return BuiMetrics._(
      scale: clampedScale,
      textScale: clampedTextScale,
      dpi: dpi,
      pixelsize: px,
      unit: unit,
    );
  }

  const BuiMetrics._({
    required this.scale,
    required this.textScale,
    required this.dpi,
    required this.pixelsize,
    required this.unit,
  });

  /// UI resolution scale clamped to `[0.5, 4.0]` (`BK_scale`).
  final double scale;

  /// Optional per-subtree text scale multiplier (`bk_text_scale`).
  final double textScale;

  /// Effective Blender DPI (`72` at `1.0x`, `144` at `2.0x`).
  final int dpi;

  /// Border & emboss stroke thickness in logical pixels (`U.pixelsize`).
  final int pixelsize;

  /// Standard Blender widget height in logical pixels (`U.widget_unit`, `20px` at `1.0x`).
  final int unit;

  double get px => pixelsize.toDouble();
  double get unitDouble => unit.toDouble();

  /// Default UI font size (`11.0 * scale * textScale`).
  double get fontSize => 11.0 * scale * textScale;

  /// Default line height (`16px` at `1.0x`).
  double get lineHeight => (16.0 * scale * textScale).roundToDouble();

  /// Standard icon draw size (`16px` at `1.0x`).
  double get iconSize => (16.0 * scale).roundToDouble();

  /// Horizontal gap in unaligned `BuiRow` (`0.2 * unit` -> `4px` at `1.0x`).
  double get spaceX => (0.2 * unit).roundToDouble();

  /// Vertical gap in unaligned `BuiColumn` (`max(1, round(2 * scale))` -> `2px` at `1.0x`).
  double get spaceY => math.max(1, (2.0 * scale).round()).toDouble();

  /// Gap between left/right sides of `BuiSplit` (`0.4 * unit` -> `8px` at `1.0x`).
  double get columnSpace => (0.4 * unit).roundToDouble();

  /// Standard text horizontal padding (`UI_TEXT_MARGIN_X * unit` -> `8px` at `1.0x`).
  double get padX => (0.4 * unit).roundToDouble();

  /// Number button horizontal padding (`0.425 * unit` -> `8.5px` at `1.0x`).
  double get numPadX => 0.425 * unit;

  /// `BuiBox` default inner padding (`0.3 * unit` -> `6px` at `1.0x`).
  double get boxPadding => (0.3 * unit).roundToDouble();

  /// `BuiPanel` body horizontal/vertical inset (`0.4 * unit` -> `8px` at `1.0x`).
  double get panelBodyInset => (0.4 * unit).roundToDouble();

  /// Indentation for nested sub-panel headers (`0.7 * unit` -> `14px` at `1.0x`).
  double get subPanelIndent => (0.7 * unit).roundToDouble();

  /// `BuiPanel` & `BuiTabs` header height (`1.25 * unit` -> `25px` at `1.0x`).
  double get panelHeaderHeight => (1.25 * unit).roundToDouble();

  /// `BuiAreaHeader` bar height (`26px` at `1.0x`).
  double get areaHeaderHeight => (26.0 * scale).roundToDouble();

  /// Minimum popup menu width (`9 * unit` -> `180px` at `1.0x`).
  double get menuMinWidth => 9.0 * unit;

  /// Popup menu outer padding (`4px * scale`).
  double get menuPadding => (4.0 * scale).roundToDouble();

  /// Minimum `BuiPopover` width (`10 * unit` -> `200px` at `1.0x`).
  double get popoverMinWidth => 10.0 * unit;

  /// `BuiPopover` inner padding (`8px * scale`).
  double get popoverPadding => (8.0 * scale).roundToDouble();

  /// Number/slider drag activation threshold (`max(3, 0.15 * unit)`).
  double get dragThreshold => math.max(3.0, 0.15 * unit);

  /// `PieMenu` slice center radius (`100px * scale`).
  double get pieRadius => 100.0 * scale;

  /// `PieMenu` central dead-zone radius (`12px * scale`).
  double get pieDeadZone => 12.0 * scale;

  BuiMetrics withTextScale(double nextTextScale) =>
      BuiMetrics(scale: scale, textScale: nextTextScale);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiMetrics &&
          other.scale == scale &&
          other.textScale == textScale);

  @override
  int get hashCode => Object.hash(scale, textScale);
}
