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

import 'package:flutter/widgets.dart';

import '_bui_number_core.dart';

/// Blender numeric input field (`theme.num`) supporting continuous-grab mouse
/// scrubbing, `<` / `>` hover step arrows, vertical multi-field drag, inline
/// Python-like math expression evaluation, and hover shortcuts (`Ctrl+C`/`V`,
/// `Backspace`, `-`, `Ctrl+Wheel`).
class BuiNumberField extends StatelessWidget {
  const BuiNumberField({
    super.key,
    this.label = '',
    required this.value,
    this.onChanged,
    this.min = -double.infinity,
    this.max = double.infinity,
    this.softMin,
    this.softMax,
    this.step = 1.0,
    this.precision = 3,
    this.isInt = false,
    this.suffix = '',
    this.defaultValue,
    this.enabled = true,
    this.tooltip,
    this.onAltLinkedDelta,
  });

  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final double? softMin;
  final double? softMax;
  final double step;
  final int precision;
  final bool isInt;
  final String suffix;
  final double? defaultValue;
  final bool enabled;
  final String? tooltip;

  /// Optional hook invoked with incremental delta when `Alt` is held while
  /// scrubbing or committing an inline edit.
  final ValueChanged<double>? onAltLinkedDelta;

  @override
  Widget build(BuildContext context) {
    return BuiNumberControlCore(
      isSlider: false,
      label: label,
      value: value,
      onChanged: onChanged,
      min: min,
      max: max,
      softMin: softMin,
      softMax: softMax,
      step: step,
      precision: precision,
      isInt: isInt,
      suffix: suffix,
      defaultValue: defaultValue,
      enabled: enabled,
      tooltip: tooltip,
      onAltLinkedDelta: onAltLinkedDelta,
    );
  }
}
