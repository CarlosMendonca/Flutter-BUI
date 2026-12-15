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
import 'dart:ui' show Color, Offset;

import 'package:meta/meta.dart';

import 'bui_chart_format.dart';
import 'bui_chart_palettes.dart';

/// Scale transformation kind (`ScaleKind` in `plot/scale.rs` + `pow` support).
enum BuiScaleTransform { linear, log, symlog, pow }

/// Mathematical scale configuration (`linear`, `log`, `symlog`, `pow`).
@immutable
class BuiScaleKind {
  const BuiScaleKind._({
    required this.transform,
    this.base = 10.0,
    this.linearThreshold = 1.0,
    this.exponent = 1.0,
  });

  const BuiScaleKind.linear() : this._(transform: BuiScaleTransform.linear);

  const BuiScaleKind.log({double base = 10.0})
    : this._(transform: BuiScaleTransform.log, base: base);

  const BuiScaleKind.symlog({double base = 10.0, double linearThreshold = 1.0})
    : this._(
        transform: BuiScaleTransform.symlog,
        base: base,
        linearThreshold: linearThreshold,
      );

  const BuiScaleKind.pow({double exponent = 2.0})
    : this._(transform: BuiScaleTransform.pow, exponent: exponent);

  final BuiScaleTransform transform;
  final double base;
  final double linearThreshold;
  final double exponent;

  double forward(double value) {
    switch (transform) {
      case BuiScaleTransform.linear:
        return value;
      case BuiScaleTransform.log:
        final safeBase = base > 1.0 ? base : 10.0;
        if (value <= 0.0) return double.nan;
        return math.log(value) / math.log(safeBase);
      case BuiScaleTransform.symlog:
        final safeBase = base > 1.0 ? base : 10.0;
        final thresh = linearThreshold > 0.0 ? linearThreshold : 1.0;
        return _asinh(value / thresh) / math.log(safeBase);
      case BuiScaleTransform.pow:
        final exp = exponent != 0.0 ? exponent : 1.0;
        if (value == 0.0) return 0.0;
        return value.sign * math.pow(value.abs(), exp).toDouble();
    }
  }

  double backward(double transformed) {
    switch (transform) {
      case BuiScaleTransform.linear:
        return transformed;
      case BuiScaleTransform.log:
        final safeBase = base > 1.0 ? base : 10.0;
        return math.pow(safeBase, transformed).toDouble();
      case BuiScaleTransform.symlog:
        final safeBase = base > 1.0 ? base : 10.0;
        final thresh = linearThreshold > 0.0 ? linearThreshold : 1.0;
        return _sinh(transformed * math.log(safeBase)) * thresh;
      case BuiScaleTransform.pow:
        final exp = exponent != 0.0 ? exponent : 1.0;
        if (transformed == 0.0) return 0.0;
        return transformed.sign *
            math.pow(transformed.abs(), 1.0 / exp).toDouble();
    }
  }

  static double _sinh(double x) => 0.5 * (math.exp(x) - math.exp(-x));

  static double _asinh(double x) {
    if (x == 0.0) return 0.0;
    final ax = x.abs();
    final val = math.log(ax + math.sqrt(ax * ax + 1.0));
    return x < 0.0 ? -val : val;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiScaleKind &&
          other.transform == transform &&
          other.base == base &&
          other.linearThreshold == linearThreshold &&
          other.exponent == exponent);

  @override
  int get hashCode => Object.hash(transform, base, linearThreshold, exponent);
}

/// Tracks both finite and strictly-positive extents (`Extent` in `plot/extent.rs`).
@immutable
class BuiExtent {
  const BuiExtent({this.finite, this.positive});

  factory BuiExtent.of(Iterable<double> values) {
    var acc = const BuiExtent();
    for (final v in values) {
      acc = acc.add(v);
    }
    return acc;
  }

  final (double, double)? finite;
  final (double, double)? positive;

  BuiExtent add(double value) {
    if (!value.isFinite) return this;
    final nextFinite = finite == null
        ? (value, value)
        : (math.min(finite!.$1, value), math.max(finite!.$2, value));
    final nextPos = value > 0.0
        ? (positive == null
              ? (value, value)
              : (math.min(positive!.$1, value), math.max(positive!.$2, value)))
        : positive;
    return BuiExtent(finite: nextFinite, positive: nextPos);
  }

  BuiExtent merge(BuiExtent other) {
    (double, double)? union((double, double)? a, (double, double)? b) {
      if (a != null && b != null) {
        return (math.min(a.$1, b.$1), math.max(a.$2, b.$2));
      }
      return a ?? b;
    }

    return BuiExtent(
      finite: union(finite, other.finite),
      positive: union(positive, other.positive),
    );
  }

  (double, double)? forScale(BuiScaleKind kind) =>
      kind.transform == BuiScaleTransform.log ? positive : finite;
}

/// Generated axis tick values and step (`Ticks` in `plot/scale.rs`).
@immutable
class BuiTicks {
  const BuiTicks({required this.values, this.step});

  final List<double> values;
  final double? step;
}

/// Continuous numeric / logarithmic / symlog / power / time scale ported 1:1
/// from `addons/bui-charts/src/plot/scale.rs`.
@immutable
class BuiNumericScale {
  const BuiNumericScale._({
    required this.kind,
    required this.min,
    required this.max,
    required this._from,
    required this._span,
    required this.isTime,
    required this.utcOffsetMinutes,
    required this.reverse,
  });

  /// Builds a nice-rounded continuous scale (or exact time scale when `isTime`).
  factory BuiNumericScale.nice({
    BuiScaleKind kind = const BuiScaleKind.linear(),
    (double, double)? extent,
    double? softMin,
    double? softMax,
    double? hardMin,
    double? hardMax,
    bool centeredZero = false,
    bool isTime = false,
    int utcOffsetMinutes = 0,
    bool reverse = false,
  }) {
    if (isTime) {
      return BuiNumericScale.exact(
        kind: kind,
        extent: extent,
        softMin: softMin,
        softMax: softMax,
        hardMin: hardMin,
        hardMax: hardMax,
        centeredZero: centeredZero,
        isTime: true,
        utcOffsetMinutes: utcOffsetMinutes,
        reverse: reverse,
      );
    }
    final raw =
        extent ??
        (kind.transform == BuiScaleTransform.log ? (1.0, 10.0) : (0.0, 1.0));
    final niceBounds = _nice(kind, raw.$1, raw.$2);
    return BuiNumericScale._within(
      kind: kind,
      lo: niceBounds.$1,
      hi: niceBounds.$2,
      softMin: softMin,
      softMax: softMax,
      hardMin: hardMin,
      hardMax: hardMax,
      centeredZero: centeredZero,
      isTime: false,
      utcOffsetMinutes: utcOffsetMinutes,
      reverse: reverse,
    );
  }

  /// Builds an exact-domain scale (`Scale::exact`, used on Trend/TimeSeries X).
  factory BuiNumericScale.exact({
    BuiScaleKind kind = const BuiScaleKind.linear(),
    (double, double)? extent,
    double? softMin,
    double? softMax,
    double? hardMin,
    double? hardMax,
    bool centeredZero = false,
    bool isTime = false,
    int utcOffsetMinutes = 0,
    bool reverse = false,
  }) {
    double lo;
    double hi;
    if (extent != null && extent.$2 > extent.$1) {
      lo = extent.$1;
      hi = extent.$2;
    } else if (extent != null && isTime) {
      lo = extent.$1 - 30000.0;
      hi = extent.$1 + 30000.0;
    } else if (extent == null && isTime) {
      lo = 0.0;
      hi = 60000.0;
    } else {
      final fallback = _nice(
        kind,
        extent?.$1 ?? (kind.transform == BuiScaleTransform.log ? 1.0 : 0.0),
        extent?.$2 ?? (kind.transform == BuiScaleTransform.log ? 10.0 : 1.0),
      );
      lo = fallback.$1;
      hi = fallback.$2;
    }
    return BuiNumericScale._within(
      kind: kind,
      lo: lo,
      hi: hi,
      softMin: softMin,
      softMax: softMax,
      hardMin: hardMin,
      hardMax: hardMax,
      centeredZero: centeredZero,
      isTime: isTime,
      utcOffsetMinutes: utcOffsetMinutes,
      reverse: reverse,
    );
  }

  factory BuiNumericScale._within({
    required BuiScaleKind kind,
    required double lo,
    required double hi,
    double? softMin,
    double? softMax,
    double? hardMin,
    double? hardMax,
    required bool centeredZero,
    required bool isTime,
    required int utcOffsetMinutes,
    required bool reverse,
  }) {
    var effLo = softMin != null ? math.min(lo, softMin) : lo;
    var effHi = softMax != null ? math.max(hi, softMax) : hi;
    if (centeredZero && kind.transform != BuiScaleTransform.log) {
      final reach = math.max(effLo.abs(), effHi.abs());
      effLo = -reach;
      effHi = reach;
    }
    var minVal = hardMin ?? effLo;
    var maxVal = hardMax ?? effHi;
    if (kind.transform == BuiScaleTransform.log) {
      if (minVal <= 0.0) minVal = 1.0;
      if (maxVal <= minVal) maxVal = minVal * kind.base;
    }
    final from = kind.forward(minVal);
    final to = kind.forward(maxVal);
    final span = (to - from).isFinite && (to - from) != 0.0 ? (to - from) : 1.0;
    return BuiNumericScale._(
      kind: kind,
      min: minVal,
      max: maxVal,
      from: from,
      span: span,
      isTime: isTime,
      utcOffsetMinutes: utcOffsetMinutes,
      reverse: reverse,
    );
  }

  static const int maxTicks = 32;
  static const List<double> _niceSteps = <double>[1.0, 2.0, 2.5, 5.0, 10.0];

  final BuiScaleKind kind;
  final double min;
  final double max;
  final double _from;
  final double _span;
  final bool isTime;
  final int utcOffsetMinutes;
  final bool reverse;

  (double, double) get range => (min, max);

  /// Baseline for bars and area fills (`0` clamped to `[min, max]`, or `min` for log).
  double get baseline =>
      kind.transform == BuiScaleTransform.log ? min : 0.0.clamp(min, max);

  /// Maps domain [value] to normalized `[0, 1]` screen fraction.
  double fraction(double value) {
    final fwd = kind.forward(value);
    if (!fwd.isFinite) return double.nan;
    final raw = (fwd - _from) / _span;
    return reverse ? 1.0 - raw : raw;
  }

  /// Maps domain [value] to pixel coordinate in `[rangeStartPx, rangeEndPx]`.
  double mapToPixels(double value, double rangeStartPx, double rangeEndPx) {
    final f = fraction(value);
    if (!f.isFinite) return double.nan;
    return rangeStartPx + (rangeEndPx - rangeStartPx) * f;
  }

  /// Inverse maps normalized `[0, 1]` [fractionValue] back to domain value.
  double invert(double fractionValue) {
    final eff = reverse ? 1.0 - fractionValue : fractionValue;
    return kind.backward(_from + _span * eff);
  }

  /// Inverse maps pixel coordinate in `[rangeStartPx, rangeEndPx]` to domain value.
  double invertPixels(double px, double rangeStartPx, double rangeEndPx) {
    final len = rangeEndPx - rangeStartPx;
    final frac = len != 0.0 ? ((px - rangeStartPx) / len).clamp(0.0, 1.0) : 0.5;
    return invert(frac);
  }

  /// Generates at most [maxTicks] clean ticks spaced at least [spacingPx] apart
  /// over [lengthPx].
  BuiTicks ticks(double lengthPx, double spacingPx) {
    final effLen = math.max(1.0, lengthPx);
    final effSpacing = math.max(1.0, spacingPx);
    if (isTime) {
      final count = (effLen / effSpacing).clamp(1.0, (maxTicks - 1).toDouble());
      final step = BuiChartTime.step(max - min, count);
      final first = BuiChartTime.first(min, step, utcOffsetMinutes);
      final out = <double>[];
      for (var i = 0; i < maxTicks; i++) {
        final v = first + i * step;
        if (v > max) break;
        out.add(v);
      }
      return BuiTicks(values: out, step: step);
    }

    switch (kind.transform) {
      case BuiScaleTransform.linear:
      case BuiScaleTransform.pow:
        final count = (effLen / effSpacing).clamp(
          1.0,
          (maxTicks - 1).toDouble(),
        );
        final step = niceStep((max - min) / count);
        final first = (min / step).ceilToDouble() * step;
        final out = <double>[];
        for (var i = 0; i < maxTicks; i++) {
          final v = first + i * step;
          if (v > max + step * 1e-9) break;
          out.add(v.abs() < step * 1e-12 ? 0.0 : v);
        }
        if (kind.transform == BuiScaleTransform.pow) {
          return _thin(out, effLen, effSpacing, step: step);
        }
        return BuiTicks(values: out, step: step);
      case BuiScaleTransform.log:
        return _thin(_powers(kind.base, min, max), effLen, effSpacing);
      case BuiScaleTransform.symlog:
        final reach = math.max(min.abs(), max.abs());
        final candidates = <double>[0.0];
        for (final p in _powers(kind.base, 1.0, reach)) {
          candidates.add(-p);
          candidates.add(p);
        }
        final filtered = <double>[
          for (final c in candidates)
            if (c >= min && c <= max) c,
        ];
        return _thin(filtered, effLen, effSpacing);
    }
  }

  BuiTicks _thin(
    List<double> candidates,
    double lengthPx,
    double spacingPx, {
    double? step,
  }) {
    final kept = <(double, double)>[];
    for (final v in candidates) {
      if (kept.length >= maxTicks) break;
      final at = fraction(v) * lengthPx;
      if (!at.isFinite) continue;
      final fits = kept.every((other) => (at - other.$1).abs() >= spacingPx);
      if (fits) {
        kept.add((at, v));
      }
    }
    kept.sort((a, b) => a.$1.compareTo(b.$1));
    return BuiTicks(
      values: <double>[for (final entry in kept) entry.$2],
      step: step,
    );
  }

  static List<double> _powers(double base, double from, double to) {
    final safeBase = base > 1.0 ? base : 10.0;
    if (from <= 0.0 || to <= 0.0 || to < from) return const <double>[];
    final first = _exponent(from, safeBase).ceil();
    final last = _exponent(to, safeBase).floor();
    final out = <double>[];
    for (var exp = first; exp <= last && out.length < 256; exp++) {
      out.add(math.pow(safeBase, exp).toDouble());
    }
    return out;
  }

  static (double, double) _nice(BuiScaleKind kind, double lo, double hi) {
    if (kind.transform == BuiScaleTransform.log) {
      final safeBase = kind.base > 1.0 ? kind.base : 10.0;
      final safeLo = lo > 0.0 ? lo : 1.0;
      final safeHi = hi > safeLo ? hi : safeLo * safeBase;
      final fl = _exponent(safeLo, safeBase).floorToDouble();
      final ce = math.max(fl + 1.0, _exponent(safeHi, safeBase).ceilToDouble());
      return (
        math.pow(safeBase, fl).toDouble(),
        math.pow(safeBase, ce).toDouble(),
      );
    }
    var a = lo;
    var b = hi;
    if (b <= a) {
      final pad = a == 0.0 ? 1.0 : a.abs() * 0.1;
      a -= pad;
      b += pad;
    }
    final step = niceStep((b - a) / 5.0);
    return (
      (a / step).floorToDouble() * step,
      (b / step).ceilToDouble() * step,
    );
  }

  static double _exponent(double value, double base) {
    final exp = math.log(value) / math.log(base);
    final rounded = exp.roundToDouble();
    return (exp - rounded).abs() < 1e-9 ? rounded : exp;
  }

  /// Rounds [raw] up to `{1, 2, 2.5, 5, 10} * 10^k` (`nice_step` in `scale.rs`).
  static double niceStep(double raw) {
    if (!raw.isFinite || raw <= 0.0) return 1.0;
    final mag = math
        .pow(10.0, (math.log(raw) / math.ln10).floorToDouble())
        .toDouble();
    final normalized = raw / mag;
    for (final step in _niceSteps) {
      if (normalized <= step) return step * mag;
    }
    return 10.0 * mag;
  }
}

/// Dedicated UTC/timezone epoch-millisecond scale wrapper (`time` scale).
@immutable
class BuiTimeScale {
  factory BuiTimeScale({
    required (double, double)? extentMs,
    int utcOffsetMinutes = 0,
    double? hardMinMs,
    double? hardMaxMs,
    bool reverse = false,
  }) {
    return BuiTimeScale._(
      BuiNumericScale.exact(
        extent: extentMs,
        hardMin: hardMinMs,
        hardMax: hardMaxMs,
        isTime: true,
        utcOffsetMinutes: utcOffsetMinutes,
        reverse: reverse,
      ),
    );
  }

  const BuiTimeScale._(this.inner);

  final BuiNumericScale inner;

  double get minMs => inner.min;
  double get maxMs => inner.max;
  int get utcOffsetMinutes => inner.utcOffsetMinutes;

  double fraction(double epochMs) => inner.fraction(epochMs);
  double invert(double fractionValue) => inner.invert(fractionValue);
  BuiTicks ticks(double lengthPx, [double spacingPx = 80.0]) =>
      inner.ticks(lengthPx, spacingPx);

  String formatTick(double epochMs, double? stepMs) {
    if (stepMs == null) return BuiChartTime.full(epochMs, utcOffsetMinutes);
    return BuiChartTime.tick(epochMs, stepMs, maxMs - minMs, utcOffsetMinutes);
  }
}

/// Categorical band scale (`band` scale) mapping discrete domain items to
/// uniform bands with configurable inner/outer padding.
@immutable
class BuiBandScale<T> {
  factory BuiBandScale({
    required List<T> domain,
    required double rangeStart,
    required double rangeEnd,
    double paddingInner = 0.2,
    double paddingOuter = 0.1,
    double align = 0.5,
  }) {
    final n = domain.length;
    final total = rangeEnd - rangeStart;
    final pIn = paddingInner.clamp(0.0, 0.95);
    final pOut = paddingOuter.clamp(0.0, 2.0);
    final al = align.clamp(0.0, 1.0);
    if (n == 0) {
      return BuiBandScale<T>._(
        domain: const <Never>[],
        indexMap: const <Never, int>{},
        rangeStart: rangeStart,
        rangeEnd: rangeEnd,
        step: 0.0,
        bandwidth: 0.0,
        firstStart: rangeStart,
      );
    }
    final denom = math.max(1e-6, n - pIn + pOut * 2.0);
    final step = total / denom;
    final bandwidth = step * (1.0 - pIn);
    final firstStart = rangeStart + (total - step * (n - pIn)) * al;
    final indexMap = <T, int>{for (var i = 0; i < n; i++) domain[i]: i};
    return BuiBandScale<T>._(
      domain: List<T>.unmodifiable(domain),
      indexMap: indexMap,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      step: step,
      bandwidth: bandwidth.abs(),
      firstStart: firstStart,
    );
  }

  const BuiBandScale._({
    required this.domain,
    required this._indexMap,
    required this.rangeStart,
    required this.rangeEnd,
    required this.step,
    required this.bandwidth,
    required this._firstStart,
  });

  final List<T> domain;
  final Map<T, int> _indexMap;
  final double rangeStart;
  final double rangeEnd;
  final double step;
  final double bandwidth;
  final double _firstStart;

  double? bandStart(T item) {
    final idx = _indexMap[item];
    if (idx == null) return null;
    return bandStartAt(idx);
  }

  double bandStartAt(int index) => _firstStart + index * step;

  double bandCenterAt(int index) =>
      bandStartAt(index) + (step >= 0 ? bandwidth * 0.5 : -bandwidth * 0.5);

  double? bandCenter(T item) {
    final idx = _indexMap[item];
    if (idx == null) return null;
    return bandCenterAt(idx);
  }

  /// Hit-tests which band index contains or is nearest to [px].
  int? indexAt(double px) {
    if (domain.isEmpty || step == 0.0) return null;
    final minR = math.min(rangeStart, rangeEnd);
    final maxR = math.max(rangeStart, rangeEnd);
    if (px < minR || px > maxR) return null;
    final raw = ((px - _firstStart) / step).floor();
    return raw.clamp(0, domain.length - 1);
  }
}

/// Categorical point scale (`point` scale) placing discrete items with zero
/// bandwidth across `[rangeStart, rangeEnd]`.
@immutable
class BuiPointScale<T> {
  factory BuiPointScale({
    required List<T> domain,
    required double rangeStart,
    required double rangeEnd,
    double padding = 0.5,
    double align = 0.5,
  }) {
    final n = domain.length;
    final total = rangeEnd - rangeStart;
    final pad = math.max(0.0, padding);
    final al = align.clamp(0.0, 1.0);
    if (n == 0) {
      return BuiPointScale<T>._(
        domain: const <Never>[],
        indexMap: const <Never, int>{},
        rangeStart: rangeStart,
        rangeEnd: rangeEnd,
        step: 0.0,
        firstPoint: rangeStart,
      );
    }
    if (n == 1) {
      final mid = rangeStart + total * al;
      return BuiPointScale<T>._(
        domain: List<T>.unmodifiable(domain),
        indexMap: <T, int>{domain.first: 0},
        rangeStart: rangeStart,
        rangeEnd: rangeEnd,
        step: 0.0,
        firstPoint: mid,
      );
    }
    final denom = math.max(1e-6, (n - 1) + pad * 2.0);
    final step = total / denom;
    final firstPoint = rangeStart + (total - step * (n - 1)) * al;
    return BuiPointScale<T>._(
      domain: List<T>.unmodifiable(domain),
      indexMap: <T, int>{for (var i = 0; i < n; i++) domain[i]: i},
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
      step: step,
      firstPoint: firstPoint,
    );
  }

  const BuiPointScale._({
    required this.domain,
    required this._indexMap,
    required this.rangeStart,
    required this.rangeEnd,
    required this.step,
    required this._firstPoint,
  });

  final List<T> domain;
  final Map<T, int> _indexMap;
  final double rangeStart;
  final double rangeEnd;
  final double step;
  final double _firstPoint;

  double positionAt(int index) => _firstPoint + index * step;

  double? position(T item) {
    final idx = _indexMap[item];
    if (idx == null) return null;
    return positionAt(idx);
  }

  int? nearestIndex(double px) {
    if (domain.isEmpty) return null;
    if (domain.length == 1 || step == 0.0) return 0;
    final idx = ((px - _firstPoint) / step).round();
    return idx.clamp(0, domain.length - 1);
  }
}

/// Polar coordinate scale (`polar` scale) mapping `(angleFraction, value)` to
/// 2D canvas coordinates around [center], supporting clockwise-from-top (`0°`
/// north, matching `scene::polar`) and area-proportional (`√value`) radii.
@immutable
class BuiPolarScale {
  const BuiPolarScale({
    this.minValue = 0.0,
    this.maxValue = 100.0,
    this.innerRadius = 0.0,
    required this.outerRadius,
    this.startAngleRadians = 0.0,
    this.sweepAngleRadians = math.pi * 2.0,
    this.clockwiseFromTop = true,
    this.areaScaled = false,
  });

  final double minValue;
  final double maxValue;
  final double innerRadius;
  final double outerRadius;
  final double startAngleRadians;
  final double sweepAngleRadians;
  final bool clockwiseFromTop;

  /// When `true` (`NightingaleRose`), radius grows with `sqrt(normalizedValue)`.
  final bool areaScaled;

  double radiusFor(double value) {
    final span = maxValue - minValue;
    var t = span > 0.0 ? ((value - minValue) / span).clamp(0.0, 1.0) : 0.0;
    if (areaScaled) t = math.sqrt(t);
    return innerRadius + (outerRadius - innerRadius) * t;
  }

  double angleForFraction(double angleFraction) =>
      startAngleRadians + sweepAngleRadians * angleFraction;

  Offset toOffset(
    Offset center, {
    required double angleFraction,
    required double value,
  }) {
    final r = radiusFor(value);
    final theta = angleForFraction(angleFraction);
    if (clockwiseFromTop) {
      return Offset(
        center.dx + r * math.sin(theta),
        center.dy - r * math.cos(theta),
      );
    }
    return Offset(
      center.dx + r * math.cos(theta),
      center.dy + r * math.sin(theta),
    );
  }

  /// Inverse maps [point] relative to [center] into `(angleRadians, radiusPx)`.
  (double, double) fromOffset(Offset center, Offset point) {
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    final radius = math.sqrt(dx * dx + dy * dy);
    var angle = clockwiseFromTop ? math.atan2(dx, -dy) : math.atan2(dy, dx);
    if (angle < 0.0) angle += math.pi * 2.0;
    return (angle, radius);
  }
}

/// Color scale (`color` scale) mapping numeric domain values to continuous,
/// quantized, or thresholded [Color]s.
@immutable
class BuiColorScale {
  const BuiColorScale.heatmap({
    required this.domain,
    this.heatmapColor = const BuiHeatmapColor.scheme(BuiHeatmapScheme.oranges),
    required this.dark,
  }) : ramp = null,
       thresholds = null,
       chartColors = null;

  const BuiColorScale.ramp({
    required this.domain,
    required BuiChartColorRamp this.ramp,
    required BuiChartColors this.chartColors,
    this.dark = true,
  }) : heatmapColor = null,
       thresholds = null;

  const BuiColorScale.thresholds({
    required this.domain,
    required BuiThresholds this.thresholds,
    required BuiChartColors this.chartColors,
    this.dark = true,
  }) : heatmapColor = null,
       ramp = null;

  final (double, double) domain;
  final BuiHeatmapColor? heatmapColor;
  final BuiChartColorRamp? ramp;
  final BuiThresholds? thresholds;
  final BuiChartColors? chartColors;
  final bool dark;

  Color map(double value) {
    final fallback =
        chartColors?.fallback ??
        (dark ? const Color(0xFF6C7086) : const Color(0xFF9CA0B0));
    if (!value.isFinite) return fallback;

    if (thresholds != null) {
      return thresholds!.colorFor(value, domain) ?? fallback;
    }
    if (ramp != null && chartColors != null) {
      return ramp!.resolve(value, domain, chartColors!);
    }
    final hc =
        heatmapColor ?? const BuiHeatmapColor.scheme(BuiHeatmapScheme.oranges);
    final lut = hc.buildLut(
      chartColors:
          chartColors ??
          (dark ? BuiChartColors.dark() : BuiChartColors.light()),
      dark: dark,
    );
    if (lut.isEmpty) return fallback;
    final span = domain.$2 - domain.$1;
    final t = span > 0.0 ? ((value - domain.$1) / span).clamp(0.0, 1.0) : 0.0;
    final idx = (t * (lut.length - 1)).round().clamp(0, lut.length - 1);
    return lut[idx];
  }
}
