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

/// Exact port of `UI_calc_float_precision` (`interface_utils.cc`) and
/// `format_number` (`kit_widgets.c`).
abstract final class BuiFloatPrecision {
  static const int maxFloatPrecision = 6;

  static const List<double> _pow10Neg = <double>[
    1e0,
    1e-1,
    1e-2,
    1e-3,
    1e-4,
    1e-5,
    1e-6,
  ];

  static const double _maxPow =
      10000000.0; // matches interface_utils.cc line 34

  /// Computes display decimal places so small floats like `0.00002` expand to
  /// `"0.00002"` instead of `"0.000"`, while larger floats like `10.0001` keep
  /// their configured `precision` (`"10.000"`).
  static int calcFloatPrecision(int prec, double value) {
    var p = prec.clamp(0, maxFloatPrecision);
    final absVal = value.abs();
    if (!absVal.isFinite) return p;

    if (absVal < _pow10Neg[p] && absVal > (1.0 / _maxPow)) {
      var valueI = (absVal * _maxPow).round();
      if (valueI != 0) {
        const precSpan = 3;
        var precMin = -1;
        var decFlag = 0;
        var i = maxFloatPrecision;
        while (i > 0 && valueI != 0) {
          if (valueI % 10 != 0) {
            decFlag |= 1 << i;
            precMin = i;
          }
          valueI ~/= 10;
          i--;
        }
        if (precMin >= 0) {
          var testPrec = precMin;
          decFlag = (decFlag >> (precMin + 1)) & ((1 << precSpan) - 1);
          while (decFlag != 0) {
            testPrec++;
            decFlag >>= 1;
          }
          p = math.max(testPrec, p);
        }
      }
    }
    return p.clamp(0, maxFloatPrecision);
  }

  /// Formats a numeric value for Blender `NumberField` / `NumberSlider` display,
  /// applying [calcFloatPrecision] and stripping trailing `.0` zeros when a unit
  /// [suffix] (`" m"`, `"°"`, `"%"`, `" px"`) is attached (`kit_widgets.c`).
  static String formatValue(
    double value, {
    int precision = 3,
    bool isInt = false,
    String suffix = '',
  }) {
    if (!value.isFinite) return '0$suffix';
    if (isInt) {
      return '${value.round()}$suffix';
    }
    // Avoid "-0.000" display on tiny negative float residuals.
    final cleanVal = value.abs() < 1e-12 ? 0.0 : value;
    final effPrec = calcFloatPrecision(precision, cleanVal);
    var formatted = cleanVal.toStringAsFixed(effPrec);

    if (suffix.isNotEmpty && formatted.contains('.')) {
      formatted = formatted.replaceFirst(RegExp(r'0+$'), '');
      if (formatted.endsWith('.')) {
        formatted = formatted.substring(0, formatted.length - 1);
      }
      if (formatted == '-0') formatted = '0';
    }

    if (suffix.isEmpty) return formatted;
    // Degree and percent attach directly ("90°", "50%"); alphabetic units add space if not already prefixed.
    final needsSpace =
        !suffix.startsWith(' ') &&
        suffix != '°' &&
        suffix != '%' &&
        suffix != '"' &&
        suffix != "'";
    return needsSpace ? '$formatted $suffix' : '$formatted$suffix';
  }

  /// Formats the raw editable string when entering inline text-edit mode.
  static String formatForEdit(
    double value, {
    int precision = 3,
    bool isInt = false,
  }) {
    if (!value.isFinite) return '0';
    if (isInt) return value.round().toString();
    final cleanVal = value.abs() < 1e-12 ? 0.0 : value;
    final effPrec = math.max(
      precision,
      calcFloatPrecision(precision, cleanVal),
    );
    var s = cleanVal.toStringAsFixed(effPrec.clamp(0, maxFloatPrecision));
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '');
      if (s.endsWith('.')) s = '${s}0';
    }
    return s;
  }
}
