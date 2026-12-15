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
import 'dart:ui' show Offset;

import 'package:meta/meta.dart';

const double _kKappa = 0.2857;
const double _kKelvinOffset = 273.15;
const double _kDryGasR = 287.04;
const double _kDryHeatCp = 1005.7;
const double _kLatentHeatLv = 2.501e6;
const double _kEpsilon = 0.622;

@immutable
class _Complex {
  const _Complex(this.re, this.im);

  final double re;
  final double im;

  _Complex operator +(_Complex other) => _Complex(re + other.re, im + other.im);
  _Complex operator -(_Complex other) => _Complex(re - other.re, im - other.im);

  _Complex operator *(_Complex other) =>
      _Complex(re * other.re - im * other.im, re * other.im + im * other.re);

  _Complex operator /(_Complex other) {
    final denom = other.re * other.re + other.im * other.im;
    if (denom <= 1e-30) return const _Complex(0.0, 0.0);
    return _Complex(
      (re * other.re + im * other.im) / denom,
      (im * other.re - re * other.im) / denom,
    );
  }

  double distanceTo(_Complex other) {
    final dx = re - other.re;
    final dy = im - other.im;
    return math.sqrt(dx * dx + dy * dy);
  }
}

/// Pure scientific and earth-science math helpers shared by the `science_earth`
/// charts (atmospheric thermodynamics, marching-triangles contouring,
/// Durand-Kerner complex polynomial roots, and Smith chart bilinear transforms).
abstract final class BuiScienceMath {
  /// Potential temperature `θ` in Kelvin for [celsius] at [pressureHpa]
  /// (`theta` in `addons/bui-charts/src/derived/thermo.rs`).
  static double soundingTheta(double celsius, double pressureHpa) =>
      (celsius + _kKelvinOffset) *
      math.pow(1000.0 / math.max(1e-3, pressureHpa), _kKappa).toDouble();

  static double _boltonVapourPressure(double celsius) =>
      6.112 * math.exp((17.67 * celsius) / (celsius + 243.5));

  /// Saturation mixing ratio (`kg/kg`) at [celsius] and [pressureHpa]
  /// (`saturation` in `thermo.rs`).
  static double soundingSaturationMixingRatio(
    double celsius,
    double pressureHpa,
  ) {
    final es = _boltonVapourPressure(celsius);
    return _kEpsilon * es / math.max(1e-3, pressureHpa - es);
  }

  /// Inverts Bolton's formula to find dew point (°C) for [mixingRatioKgKg] at
  /// [pressureHpa] (`dew_for` in `thermo.rs`).
  static double soundingDewPointForMixingRatio(
    double mixingRatioKgKg,
    double pressureHpa,
  ) {
    final partial =
        (mixingRatioKgKg * pressureHpa) / (_kEpsilon + mixingRatioKgKg);
    final lnRatio = math.log(math.max(1e-9, partial / 6.112));
    return (243.5 * lnRatio) / (17.67 - lnRatio);
  }

  static double _moistLapseSlope(double celsius, double pressureHpa) {
    final kelvin = celsius + _kKelvinOffset;
    final mixing = soundingSaturationMixingRatio(celsius, pressureHpa);
    return (_kDryGasR * kelvin + _kLatentHeatLv * mixing) /
        (pressureHpa *
            (_kDryHeatCp +
                (_kLatentHeatLv * _kLatentHeatLv * mixing * _kEpsilon) /
                    (_kDryGasR * kelvin * kelvin)));
  }

  /// Integrates a saturated pseudo-adiabat using midpoint steps
  /// (`moist_adiabat` in `thermo.rs`), returning `(celsius, pressureHpa)` pairs.
  static List<(double, double)> soundingMoistAdiabat(
    double startCelsius,
    double fromHpa,
    double toHpa,
    double stepHpa,
  ) {
    final out = <(double, double)>[(startCelsius, fromHpa)];
    var celsius = startCelsius;
    var pressure = fromHpa;
    final delta = toHpa < fromHpa ? -stepHpa.abs() : stepHpa.abs();
    if (delta == 0.0) return out;
    while ((toHpa - pressure) * delta.sign > 0.0) {
      final half = _moistLapseSlope(celsius, pressure) * delta * 0.5;
      final slope = _moistLapseSlope(celsius + half, pressure + delta * 0.5);
      celsius += slope * delta;
      pressure += delta;
      out.add((celsius, pressure));
    }
    return out;
  }

  /// Linear edge crossing helper for marching triangles (`crossing` in
  /// `ternary.rs`). Returns the interpolated [Offset] where [level] crosses
  /// between [first] and [second], or `null` if no crossing occurs.
  static Offset? ternaryIsoCrossing(
    double level,
    (Offset, double) first,
    (Offset, double) second,
  ) {
    final (a, va) = first;
    final (b, vb) = second;
    if (!va.isFinite || !vb.isFinite) return null;
    if ((va - level) * (vb - level) >= 0.0 || (va - vb).abs() < 1e-15) {
      return null;
    }
    final t = (level - va) / (vb - va);
    return Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);
  }

  /// Durand-Kerner complex polynomial root finder ported 1:1 from `roots` in
  /// `addons/bui-charts/src/derived/science.rs`. Returns `(real, imag)` root
  /// pairs for highest-degree-first [coefficients].
  static List<(double, double)> solvePolynomialRoots(
    List<double> coefficients,
  ) {
    var start = 0;
    while (start < coefficients.length && coefficients[start].abs() <= 1e-12) {
      start++;
    }
    if (start >= coefficients.length) return const <(double, double)>[];
    final poly = coefficients.sublist(start);
    final degree = poly.length - 1;
    if (degree <= 0) return const <(double, double)>[];

    final lead = poly.first;
    final monic = <double>[for (final v in poly) v / lead];

    _Complex evalAt(_Complex z) {
      var acc = const _Complex(0.0, 0.0);
      for (final c in monic) {
        acc = acc * z + _Complex(c, 0.0);
      }
      return acc;
    }

    const seed = _Complex(0.4, 0.9);
    final found = <_Complex>[];
    var power = const _Complex(1.0, 0.0);
    for (var i = 0; i < degree; i++) {
      found.add(power);
      power = power * seed;
    }

    for (var iter = 0; iter < 500; iter++) {
      var maxMoved = 0.0;
      for (var i = 0; i < degree; i++) {
        final current = found[i];
        var denom = const _Complex(1.0, 0.0);
        for (var j = 0; j < degree; j++) {
          if (j != i) {
            denom = denom * (current - found[j]);
          }
        }
        final next = current - (evalAt(current) / denom);
        final moved = next.distanceTo(current);
        if (moved > maxMoved) maxMoved = moved;
        found[i] = next;
      }
      if (maxMoved < 1e-12) break;
    }

    return <(double, double)>[
      for (final root in found)
        (root.re, root.im.abs() < 1e-10 ? 0.0 : root.im),
    ];
  }

  /// Bilinear reflection transform `Γ = (z - 1) / (z + 1)` for normalized
  /// impedance `z = r + jx` (`reflection` in `src/derived/vector.rs`).
  static (double, double) smithReflection(
    double resistanceNorm,
    double reactanceNorm,
  ) {
    final denom =
        (resistanceNorm + 1.0) * (resistanceNorm + 1.0) +
        reactanceNorm * reactanceNorm;
    if (denom <= 1e-30) return (1.0, 0.0);
    return (
      (resistanceNorm * resistanceNorm + reactanceNorm * reactanceNorm - 1.0) /
          denom,
      (2.0 * reactanceNorm) / denom,
    );
  }
}
