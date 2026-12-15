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

import 'package:meta/meta.dart';

import 'bui_chart_palettes.dart';

/// Number & unit formatters ported 1:1 from `addons/bui-charts/src/format.rs`.
abstract final class BuiChartFormat {
  static const List<String> _shortSuffixes = <String>[
    '',
    ' K',
    ' Mil',
    ' Bil',
    ' Tri',
  ];

  static const List<String> _byteSuffixes = <String>[
    ' B',
    ' KiB',
    ' MiB',
    ' GiB',
    ' TiB',
    ' PiB',
  ];

  static const List<(double, String)> _durationScales = <(double, String)>[
    (1.0, ' ns'),
    (1e3, ' µs'),
    (1e6, ' ms'),
    (1e9, ' s'),
    (6e10, ' min'),
    (3.6e12, ' hour'),
    (8.64e13, ' day'),
  ];

  /// Computes decimal places implied by a tick [step] (`step_decimals`).
  static int stepDecimals(double step) {
    if (!step.isFinite || step <= 0.0) return 0;
    for (var decimals = 0; decimals < 10; decimals++) {
      final scaled = step * math.pow(10.0, decimals);
      if ((scaled - scaled.roundToDouble()).abs() < 1e-6) {
        return decimals;
      }
    }
    return 10;
  }

  /// Fixed-decimal string (`fixed(value, decimals)`).
  static String fixed(double value, int decimals) {
    if (!value.isFinite) return '-';
    final clamped = decimals.clamp(0, 12);
    final res = value.toStringAsFixed(clamped);
    return res == '-0' ? '0' : res;
  }

  /// Formats up to 3 decimal places with trailing zeros stripped (`trimmed`).
  static String trimmed(double value) => withSuffix(value, 3, '');

  /// Metric short-scale (`K`, `Mil`, `Bil`, `Tri`, base `1000`).
  static String short(double value) => _scaled(value, 1000.0, _shortSuffixes);

  /// Binary byte scale (`B`, `KiB`, `MiB`, `GiB`, `TiB`, `PiB`, base `1024`).
  static String bytes(double value) => _scaled(value, 1024.0, _byteSuffixes);

  /// Nanosecond duration formatter (`ns`, `µs`, `ms`, `s`, `min`, `hour`, `day`).
  static String nanoseconds(double value) {
    if (!value.isFinite) return '-';
    var chosen = _durationScales.first;
    for (var i = _durationScales.length - 1; i >= 0; i--) {
      if (value.abs() >= _durationScales[i].$1) {
        chosen = _durationScales[i];
        break;
      }
    }
    return withSuffix(value / chosen.$1, 2, chosen.$2);
  }

  /// Microsecond compact trace duration (`850µs`, `1.23ms`, `1.5s`, `1h 5m`).
  static String microseconds(double micros) {
    if (!micros.isFinite) return '-';
    final absVal = micros.abs();
    if (absVal < 1000.0) return '${micros.round()}µs';
    if (absVal < 1e6) return withSuffix(micros / 1000.0, 2, 'ms');
    if (absVal < 6e7) return withSuffix(micros / 1e6, 2, 's');
    return BuiChartTime.span(micros / 1000.0);
  }

  /// Comma-grouped integer formatter (`grouped`).
  static String grouped(double value) {
    if (!value.isFinite) return '-';
    final digits = value.abs().toStringAsFixed(0);
    final buf = StringBuffer();
    if (value < 0 && digits != '0') buf.write('-');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  /// Percentage formatter (`"${trimmed(value)}%"`).
  static String percent(double value) => '${trimmed(value)}%';

  /// Absolute magnitude formatter (`trimmed(value.abs())`).
  static String magnitude(double value) => trimmed(value.abs());

  static String _scaled(double value, double base, List<String> suffixes) {
    if (!value.isFinite) return '-';
    var scaledVal = value;
    var step = 0;
    while (scaledVal.abs() >= base && step + 1 < suffixes.length) {
      scaledVal /= base;
      step++;
    }
    return withSuffix(scaledVal, 2, suffixes[step]);
  }

  static String withSuffix(double value, int decimals, String suffix) {
    if (!value.isFinite) return '-';
    var text = value.toStringAsFixed(decimals.clamp(0, 12));
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '');
      if (text.endsWith('.')) {
        text = text.substring(0, text.length - 1);
      }
    }
    if (text == '-0') text = '0';
    return '$text$suffix';
  }
}

/// Decomposed civil UTC+offset calendar components (`time::Parts` in `time.rs`).
@immutable
class BuiTimeParts {
  const BuiTimeParts({
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.minute,
    required this.second,
    required this.milli,
  });

  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final int second;
  final int milli;
}

/// Time axis step & civil calendar formatting ported 1:1 from `src/time.rs`.
abstract final class BuiChartTime {
  static const double second = 1000.0;
  static const double minute = 60.0 * second;
  static const double hour = 60.0 * minute;
  static const double day = 24.0 * hour;
  static const double month = 30.0 * day;
  static const double year = 365.0 * day;

  /// All 37 canonical time intervals from `1 ms` to `1 year`.
  static const List<double> steps = <double>[
    1.0,
    2.0,
    5.0,
    10.0,
    20.0,
    50.0,
    100.0,
    200.0,
    500.0,
    second,
    2.0 * second,
    5.0 * second,
    10.0 * second,
    15.0 * second,
    30.0 * second,
    minute,
    2.0 * minute,
    5.0 * minute,
    10.0 * minute,
    15.0 * minute,
    30.0 * minute,
    hour,
    2.0 * hour,
    3.0 * hour,
    4.0 * hour,
    6.0 * hour,
    8.0 * hour,
    12.0 * hour,
    day,
    2.0 * day,
    3.0 * day,
    7.0 * day,
    14.0 * day,
    month,
    3.0 * month,
    6.0 * month,
    year,
  ];

  static int _divEuclid(int a, int b) {
    final q = a ~/ b;
    final r = a.remainder(b);
    return r < 0 ? q - 1 : q;
  }

  static int _remEuclid(int a, int b) {
    final r = a.remainder(b);
    return r < 0 ? r + b : r;
  }

  static (int, int, int) _civil(int days) {
    final z = days + 719468;
    final era = _divEuclid(z, 146097);
    final doe = z - era * 146097;
    final yoe = (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365;
    final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
    final mp = (5 * doy + 2) ~/ 153;
    final d = doy - (153 * mp + 2) ~/ 5 + 1;
    final m = mp < 10 ? mp + 3 : mp - 9;
    final y = yoe + era * 400 + (m <= 2 ? 1 : 0);
    return (y, m, d);
  }

  /// Splits epoch [millis] shifted by [offsetMinutes] into civil calendar parts.
  static BuiTimeParts parts(double millis, [int offsetMinutes = 0]) {
    final totalMs = millis.round() + offsetMinutes * 60000;
    final days = _divEuclid(totalMs, 86400000);
    final rest = _remEuclid(totalMs, 86400000);
    final ymd = _civil(days);
    return BuiTimeParts(
      year: ymd.$1,
      month: ymd.$2,
      day: ymd.$3,
      hour: rest ~/ 3600000,
      minute: (rest ~/ 60000) % 60,
      second: (rest ~/ 1000) % 60,
      milli: rest % 1000,
    );
  }

  static String _pad2(int v) => v.toString().padLeft(2, '0');
  static String _pad3(int v) => v.toString().padLeft(3, '0');

  /// Adaptive tick label matching `time::tick` in `addons/bui-charts/src/time.rs`.
  static String tick(
    double millis,
    double stepMs,
    double spanMs, [
    int offsetMinutes = 0,
  ]) {
    final p = parts(millis, offsetMinutes);
    if (stepMs < second) {
      return '${_pad2(p.hour)}:${_pad2(p.minute)}:${_pad2(p.second)}.${_pad3(p.milli)}';
    }
    if (stepMs < minute) {
      return '${_pad2(p.hour)}:${_pad2(p.minute)}:${_pad2(p.second)}';
    }
    if (stepMs < day && spanMs > day && p.hour == 0 && p.minute == 0) {
      return '${_pad2(p.month)}/${_pad2(p.day)}';
    }
    if (stepMs < day && spanMs > day) {
      return '${_pad2(p.month)}/${_pad2(p.day)} ${_pad2(p.hour)}:${_pad2(p.minute)}';
    }
    if (stepMs < day) {
      return '${_pad2(p.hour)}:${_pad2(p.minute)}';
    }
    if (stepMs < month) {
      return '${_pad2(p.month)}/${_pad2(p.day)}';
    }
    if (stepMs < year) {
      return '${p.year}-${_pad2(p.month)}';
    }
    return '${p.year}';
  }

  /// Full timestamp (`YYYY-MM-DD HH:MM:SS`) for tooltips (`time::full`).
  static String full(double millis, [int offsetMinutes = 0]) {
    final p = parts(millis, offsetMinutes);
    return '${p.year}-${_pad2(p.month)}-${_pad2(p.day)} '
        '${_pad2(p.hour)}:${_pad2(p.minute)}:${_pad2(p.second)}';
  }

  /// Picks canonical round step (`time::step`).
  static double step(double spanMs, double count) {
    final wanted = spanMs / math.max(1.0, count);
    for (final candidate in steps) {
      if (candidate >= wanted) return candidate;
    }
    return (wanted / year).ceilToDouble() * year;
  }

  /// Aligns first tick at or above [minMs] in [offsetMinutes] timezone (`time::first`).
  static double first(double minMs, double stepMs, [int offsetMinutes = 0]) {
    final shift = offsetMinutes * minute;
    return ((minMs + shift) / stepMs).ceilToDouble() * stepMs - shift;
  }

  /// Human-readable duration span (`1h 5m`, `1s 500ms`, `time::span`).
  static String span(double millis) {
    final clamped = math.max(0.0, millis);
    const units = <(double, String)>[
      (day, 'd'),
      (hour, 'h'),
      (minute, 'm'),
      (second, 's'),
    ];
    var rest = clamped;
    final out = StringBuffer();
    for (final unit in units) {
      final whole = (rest / unit.$1).floor();
      if (whole > 0) {
        if (out.isNotEmpty) out.write(' ');
        out.write('$whole${unit.$2}');
        rest -= whole * unit.$1;
      }
    }
    if (out.isEmpty) {
      return '${clamped.round()}ms';
    }
    if (rest >= 1.0 && clamped < minute) {
      out.write(' ${rest.round()}ms');
    }
    return out.toString();
  }
}

/// All 12 statistical reducers ported 1:1 from `addons/bui-charts/src/calc.rs`.
enum BuiCalc {
  first('First'),
  last('Last'),
  min('Min'),
  max('Max'),
  mean('Mean'),
  median('Median'),
  sum('Total'),
  count('Count'),
  range('Range'),
  diff('Difference'),
  variance('Variance'),
  stdDev('StdDev');

  const BuiCalc(this.label);

  final String label;

  /// Evaluates this reducer over finite entries in [values], returning `null`
  /// when empty (except `sum` and `count`, which return `0.0` matching upstream).
  double? apply(Iterable<double> values) {
    final finite = <double>[
      for (final v in values)
        if (v.isFinite) v,
    ];
    switch (this) {
      case BuiCalc.first:
        return finite.isEmpty ? null : finite.first;
      case BuiCalc.last:
        return finite.isEmpty ? null : finite.last;
      case BuiCalc.min:
        if (finite.isEmpty) return null;
        return finite.reduce(math.min);
      case BuiCalc.max:
        if (finite.isEmpty) return null;
        return finite.reduce(math.max);
      case BuiCalc.sum:
        var s = 0.0;
        for (final v in finite) {
          s += v;
        }
        return s;
      case BuiCalc.count:
        return finite.length.toDouble();
      case BuiCalc.mean:
        if (finite.isEmpty) return null;
        var s = 0.0;
        for (final v in finite) {
          s += v;
        }
        return s / finite.length;
      case BuiCalc.median:
        if (finite.isEmpty) return null;
        final sorted = List<double>.of(finite)..sort();
        final mid = sorted.length ~/ 2;
        if (sorted.length.isOdd) return sorted[mid];
        return (sorted[mid - 1] + sorted[mid]) * 0.5;
      case BuiCalc.range:
        if (finite.isEmpty) return null;
        return BuiCalc.max.apply(finite)! - BuiCalc.min.apply(finite)!;
      case BuiCalc.diff:
        if (finite.isEmpty) return null;
        return finite.last - finite.first;
      case BuiCalc.variance:
        if (finite.isEmpty) return null;
        final m = BuiCalc.mean.apply(finite)!;
        var sq = 0.0;
        for (final v in finite) {
          final d = v - m;
          sq += d * d;
        }
        return sq / finite.length;
      case BuiCalc.stdDev:
        final varianceVal = BuiCalc.variance.apply(finite);
        return varianceVal == null ? null : math.sqrt(varianceVal);
    }
  }
}

/// Bitfield set of [BuiCalc] reducers iterating in canonical display order.
@immutable
class BuiCalcSet {
  const BuiCalcSet._(this._bits);

  const BuiCalcSet.empty() : _bits = 0;

  factory BuiCalcSet.of(Iterable<BuiCalc> calcs) {
    var bits = 0;
    for (final c in calcs) {
      bits |= 1 << c.index;
    }
    return BuiCalcSet._(bits);
  }

  final int _bits;

  bool get isEmpty => _bits == 0;
  bool get isNotEmpty => _bits != 0;

  bool contains(BuiCalc calc) => (_bits & (1 << calc.index)) != 0;

  List<BuiCalc> toList() => <BuiCalc>[
    for (final calc in BuiCalc.values)
      if (contains(calc)) calc,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is BuiCalcSet && other._bits == _bits);

  @override
  int get hashCode => _bits.hashCode;
}

/// Threshold evaluation mode (`ThresholdsMode` in `thresholds.rs`).
enum BuiThresholdsMode { absolute, percentage }

/// Stepped color thresholds (`Thresholds` in `addons/bui-charts/src/thresholds.rs`).
@immutable
class BuiThresholds {
  const BuiThresholds.absolute(this.steps) : mode = BuiThresholdsMode.absolute;

  const BuiThresholds.percentage(this.steps)
    : mode = BuiThresholdsMode.percentage;

  factory BuiThresholds.fallback(BuiChartColors colors) =>
      BuiThresholds.absolute(<(double, Color)>[
        (double.negativeInfinity, colors.good),
        (80.0, colors.bad),
      ]);

  final BuiThresholdsMode mode;
  final List<(double, Color)> steps;

  double stepValue(double step, (double, double) range) {
    return switch (mode) {
      BuiThresholdsMode.absolute => step,
      BuiThresholdsMode.percentage =>
        range.$1 + (range.$2 - range.$1) * (step / 100.0),
    };
  }

  double stepFraction(double step, (double, double) range) {
    return switch (mode) {
      BuiThresholdsMode.absolute => percentInRange(step, range.$1, range.$2),
      BuiThresholdsMode.percentage => step / 100.0,
    };
  }

  /// Picks the highest threshold step reached by [value] (`Steps::color`).
  Color? colorFor(double value, (double, double) range) {
    if (steps.isEmpty) return null;
    var active = steps.first.$2;
    for (var i = 1; i < steps.length; i++) {
      if (value >= stepValue(steps[i].$1, range)) {
        active = steps[i].$2;
      } else {
        break;
      }
    }
    return active;
  }

  static double percentInRange(double value, double min, double max) {
    final span = max - min;
    if (span == 0.0) return 0.0;
    final ratio = (value - min) / span;
    return ratio.isNaN ? 0.0 : math.min(1.0, ratio);
  }
}

/// Typed discrete/numeric state value (`StateValue` in `mappings.rs`).
@immutable
class BuiStateValue {
  const BuiStateValue._({this.numberValue, this.textValue, this.boolValue});

  const BuiStateValue.nullValue() : this._();

  const BuiStateValue.number(double value) : this._(numberValue: value);

  const BuiStateValue.text(String value) : this._(textValue: value);

  const BuiStateValue.boolean(bool value) : this._(boolValue: value);

  factory BuiStateValue.fromObject(Object? raw) {
    if (raw == null) return const BuiStateValue.nullValue();
    if (raw is BuiStateValue) return raw;
    if (raw is num) return BuiStateValue.number(raw.toDouble());
    if (raw is bool) return BuiStateValue.boolean(raw);
    return BuiStateValue.text(raw.toString());
  }

  final double? numberValue;
  final String? textValue;
  final bool? boolValue;

  bool get isNull =>
      (numberValue == null && textValue == null && boolValue == null) ||
      (numberValue != null && numberValue!.isNaN);

  double? get finiteNumber =>
      (numberValue != null && numberValue!.isFinite) ? numberValue : null;

  String get displayText {
    if (numberValue != null) {
      return numberValue!.isNaN ? '' : BuiChartFormat.trimmed(numberValue!);
    }
    if (textValue != null) return textValue!;
    if (boolValue != null) return boolValue! ? 'true' : 'false';
    return '';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiStateValue &&
          other.numberValue == numberValue &&
          other.textValue == textValue &&
          other.boolValue == boolValue);

  @override
  int get hashCode => Object.hash(numberValue, textValue, boolValue);
}

/// Special value predicates (`Special` in `addons/bui-charts/src/mappings.rs`).
enum BuiSpecialMatch { nullOnly, nan, nullOrNan, trueValue, falseValue, empty }

/// Resolved mapping result (`Mapped` in `mappings.rs`).
@immutable
class BuiMappedState {
  const BuiMappedState({
    required this.index,
    required this.text,
    required this.color,
  });

  final int index;
  final String text;
  final Color color;
}

@immutable
class _MappingRule {
  const _MappingRule({
    this.exactValue,
    this.rangeBounds,
    this.regex,
    this.special,
    required this.text,
    required this.color,
  });

  final String? exactValue;
  final (double, double)? rangeBounds;
  final RegExp? regex;
  final BuiSpecialMatch? special;
  final String text;
  final Color color;
}

/// Ordered first-match value mappings (`ValueMappings` in `src/mappings.rs`).
@immutable
class BuiValueMappings {
  const BuiValueMappings._(this._rules);

  const BuiValueMappings.empty() : _rules = const <_MappingRule>[];

  final List<_MappingRule> _rules;

  int get length => _rules.length;
  bool get isEmpty => _rules.isEmpty;

  (String, Color) entryAt(int index) =>
      (_rules[index].text, _rules[index].color);

  BuiValueMappings value(String wanted, String text, Color color) =>
      BuiValueMappings._(<_MappingRule>[
        ..._rules,
        _MappingRule(exactValue: wanted, text: text, color: color),
      ]);

  BuiValueMappings range(double from, double to, String text, Color color) =>
      BuiValueMappings._(<_MappingRule>[
        ..._rules,
        _MappingRule(rangeBounds: (from, to), text: text, color: color),
      ]);

  BuiValueMappings regex(String pattern, String text, Color color) {
    try {
      final re = RegExp(pattern);
      return BuiValueMappings._(<_MappingRule>[
        ..._rules,
        _MappingRule(regex: re, text: text, color: color),
      ]);
    } on FormatException {
      return this;
    }
  }

  BuiValueMappings special(BuiSpecialMatch match, String text, Color color) =>
      BuiValueMappings._(<_MappingRule>[
        ..._rules,
        _MappingRule(special: match, text: text, color: color),
      ]);

  /// Evaluates rules in insertion order; first match wins.
  BuiMappedState? find(BuiStateValue state) {
    final rendered = state.displayText;
    for (var i = 0; i < _rules.length; i++) {
      final rule = _rules[i];
      var hit = false;
      if (rule.exactValue != null) {
        hit = !state.isNull && rendered == rule.exactValue;
      } else if (rule.rangeBounds != null) {
        final n = state.finiteNumber;
        hit =
            n != null && n >= rule.rangeBounds!.$1 && n <= rule.rangeBounds!.$2;
      } else if (rule.regex != null) {
        hit = !state.isNull && rule.regex!.hasMatch(rendered);
      } else if (rule.special != null) {
        hit = switch (rule.special!) {
          BuiSpecialMatch.nullOnly =>
            state.numberValue == null &&
                state.textValue == null &&
                state.boolValue == null,
          BuiSpecialMatch.nan =>
            state.numberValue != null && state.numberValue!.isNaN,
          BuiSpecialMatch.nullOrNan => state.isNull,
          BuiSpecialMatch.trueValue => state.boolValue == true,
          BuiSpecialMatch.falseValue => state.boolValue == false,
          BuiSpecialMatch.empty =>
            state.textValue != null && state.textValue!.isEmpty,
        };
      }
      if (hit) {
        return BuiMappedState(
          index: i,
          text: rule.text.isEmpty ? rendered : rule.text,
          color: rule.color,
        );
      }
    }
    return null;
  }
}
