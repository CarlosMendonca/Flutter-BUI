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

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'bui_chart_color_math.dart';

/// Built-in 11 theme gradient names from `addons/bui-charts/src/theme.rs`.
enum BuiChartScheme {
  greenYellowRed('green-yellow-red'),
  redYellowGreen('red-yellow-green'),
  blueYellowRed('blue-yellow-red'),
  yellowRed('yellow-red'),
  bluePurple('blue-purple'),
  yellowBlue('yellow-blue'),
  blues('blues'),
  reds('reds'),
  greens('greens'),
  purples('purples'),
  oranges('oranges');

  const BuiChartScheme(this.key);

  final String key;
}

/// Color ramp descriptor matching `Scheme` in `addons/bui-charts/src/theme.rs`.
@immutable
class BuiChartColorRamp {
  const BuiChartColorRamp.builtin(this.builtin)
    : namedKey = null,
      gradientStops = null,
      thresholdSteps = null;

  const BuiChartColorRamp.named(String this.namedKey)
    : builtin = null,
      gradientStops = null,
      thresholdSteps = null;

  const BuiChartColorRamp.gradient(List<Color> this.gradientStops)
    : builtin = null,
      namedKey = null,
      thresholdSteps = null;

  const BuiChartColorRamp.thresholds(List<(double, Color)> this.thresholdSteps)
    : builtin = null,
      namedKey = null,
      gradientStops = null;

  static const int gradientLutSteps = 32;
  static const int noTone = 255;

  final BuiChartScheme? builtin;
  final String? namedKey;
  final List<Color>? gradientStops;
  final List<(double, Color)>? thresholdSteps;

  List<Color> stopsIn(BuiChartColors colors) {
    if (thresholdSteps != null) return const <Color>[];
    if (gradientStops != null) return gradientStops!;
    final key = builtin?.key ?? namedKey;
    if (key == null) return const <Color>[];
    return colors.schemes[key] ?? const <Color>[];
  }

  /// Samples continuous color at `t` in `[0, 1]`.
  Color? sample(BuiChartColors colors, double t) {
    if (thresholdSteps != null && thresholdSteps!.isNotEmpty) {
      final clamped = t.isFinite ? t.clamp(0.0, 1.0) : 0.0;
      final idx = (clamped * (thresholdSteps!.length - 1)).round().clamp(
        0,
        thresholdSteps!.length - 1,
      );
      return thresholdSteps![idx].$2;
    }
    final stops = stopsIn(colors);
    if (stops.isEmpty) return null;
    if (stops.length == 1) return stops.first;
    return _sampleStops(stops, t.isFinite ? t.clamp(0.0, 1.0) : 0.0);
  }

  /// Builds the 32-entry LUT (or threshold color list) matching `Scheme::palette`.
  List<Color> buildPalette(BuiChartColors colors) {
    if (thresholdSteps != null) {
      return <Color>[for (final step in thresholdSteps!.take(noTone)) step.$2];
    }
    final stops = stopsIn(colors);
    if (stops.isEmpty) return const <Color>[];
    if (stops.length == 1) return <Color>[stops.first];
    return <Color>[
      for (var i = 0; i < gradientLutSteps; i++)
        _sampleStops(stops, i / (gradientLutSteps - 1)),
    ];
  }

  /// Resolves LUT index (`0 .. lutLength - 1`, or [noTone] if `NaN`) for [value].
  int tone(double value, (double, double) domain, int lutLength) {
    if (!value.isFinite || lutLength <= 0) return noTone;
    if (thresholdSteps != null) {
      final limit = math.min(lutLength, thresholdSteps!.length);
      for (var i = limit - 1; i >= 0; i--) {
        if (value >= thresholdSteps![i].$1) return i;
      }
      return 0;
    }
    final span = domain.$2 - domain.$1;
    final t = span > 0.0 ? ((value - domain.$1) / span).clamp(0.0, 1.0) : 0.0;
    return (t * (lutLength - 1)).round().clamp(0, lutLength - 1);
  }

  /// Directly maps [value] in [domain] to a resolved [Color].
  Color resolve(double value, (double, double) domain, BuiChartColors colors) {
    final lut = buildPalette(colors);
    final idx = tone(value, domain, lut.length);
    if (idx == noTone || idx >= lut.length) return colors.fallback;
    return lut[idx];
  }

  static Color _sampleStops(List<Color> stops, double t) {
    final position = t * (stops.length - 1);
    final index = math.min(position.floor(), stops.length - 2);
    return BuiChartColorMath.mix(
      stops[index],
      stops[index + 1],
      position - index,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BuiChartColorRamp) return false;
    const colorEq = ListEquality<Color>();
    const stepEq = ListEquality<(double, Color)>();
    return other.builtin == builtin &&
        other.namedKey == namedKey &&
        colorEq.equals(other.gradientStops, gradientStops) &&
        stepEq.equals(other.thresholdSteps, thresholdSteps);
  }

  @override
  int get hashCode => Object.hash(
    builtin,
    namedKey,
    gradientStops == null ? null : Object.hashAll(gradientStops!),
    thresholdSteps == null ? null : Object.hashAll(thresholdSteps!),
  );
}

/// Data series & semantic palette for one brightness mode (`ChartColors` in
/// `addons/bui-charts/src/theme.rs` & `themes/catppuccin.json`).
@immutable
class BuiChartColors {
  const BuiChartColors({
    required this.palette,
    required this.schemes,
    required this.namedColors,
    required this.fallback,
    required this.good,
    required this.bad,
    required this.neutral,
    required this.hover,
  });

  /// Bundled Catppuccin Mocha dark data palette (`mode: "dark"`).
  factory BuiChartColors.dark() => _kCatppuccinMocha;

  /// Bundled Catppuccin Latte light data palette (`mode: "light"`).
  factory BuiChartColors.light() => _kCatppuccinLatte;

  /// 12-color categorical series palette cycled via `index % palette.length`.
  final List<Color> palette;

  /// Named color gradient stops (`green-yellow-red`, `blues`, etc.).
  final Map<String, List<Color>> schemes;

  /// Named theme colors (`rosewater`, `blue`, `peach`, `surface`, etc.).
  final Map<String, Color> namedColors;

  final Color fallback;
  final Color good;
  final Color bad;
  final Color neutral;
  final Color hover;

  /// Picks categorical series color at [index], cycling deterministically.
  Color series(int index) {
    if (palette.isEmpty) return fallback;
    final normalized = index % palette.length;
    return palette[normalized < 0 ? normalized + palette.length : normalized];
  }

  static const BuiChartColors _kCatppuccinLatte = BuiChartColors(
    palette: <Color>[
      Color(0xFF1E66F5), // blue
      Color(0xFFFE640B), // peach
      Color(0xFF40A02B), // green
      Color(0xFFD20F39), // red
      Color(0xFF8839EF), // mauve
      Color(0xFF179299), // teal
      Color(0xFFDF8E1D), // yellow
      Color(0xFFEA76CB), // pink
      Color(0xFF209FB5), // sapphire
      Color(0xFFE64553), // maroon
      Color(0xFF7287FD), // lavender
      Color(0xFFDD7878), // flamingo
    ],
    namedColors: <String, Color>{
      'rosewater': Color(0xFFDC8A78),
      'flamingo': Color(0xFFDD7878),
      'pink': Color(0xFFEA76CB),
      'mauve': Color(0xFF8839EF),
      'red': Color(0xFFD20F39),
      'maroon': Color(0xFFE64553),
      'peach': Color(0xFFFE640B),
      'yellow': Color(0xFFDF8E1D),
      'green': Color(0xFF40A02B),
      'teal': Color(0xFF179299),
      'sky': Color(0xFF04A5E5),
      'sapphire': Color(0xFF209FB5),
      'blue': Color(0xFF1E66F5),
      'lavender': Color(0xFF7287FD),
      'text': Color(0xFF4C4F69),
      'overlay': Color(0xFF9CA0B0),
      'surface': Color(0xFFCCD0DA),
      'base': Color(0xFFEFF1F5),
    },
    schemes: <String, List<Color>>{
      'green-yellow-red': <Color>[
        Color(0xFF40A02B),
        Color(0xFFDF8E1D),
        Color(0xFFD20F39),
      ],
      'red-yellow-green': <Color>[
        Color(0xFFD20F39),
        Color(0xFFDF8E1D),
        Color(0xFF40A02B),
      ],
      'blue-yellow-red': <Color>[
        Color(0xFF1E66F5),
        Color(0xFFDF8E1D),
        Color(0xFFD20F39),
      ],
      'yellow-red': <Color>[Color(0xFFDF8E1D), Color(0xFFD20F39)],
      'blue-purple': <Color>[Color(0xFF1E66F5), Color(0xFF8839EF)],
      'yellow-blue': <Color>[Color(0xFFDF8E1D), Color(0xFF1E66F5)],
      'blues': <Color>[Color(0xFFCCD0DA), Color(0xFF1E66F5)],
      'reds': <Color>[Color(0xFFCCD0DA), Color(0xFFD20F39)],
      'greens': <Color>[Color(0xFFCCD0DA), Color(0xFF40A02B)],
      'purples': <Color>[Color(0xFFCCD0DA), Color(0xFF8839EF)],
      'oranges': <Color>[Color(0xFFCCD0DA), Color(0xFFFE640B)],
    },
    fallback: Color(0xFF9CA0B0),
    good: Color(0xFF40A02B),
    bad: Color(0xFFD20F39),
    neutral: Color(0xFF9CA0B0),
    hover: Color(0xFFEFF1F5),
  );

  static const BuiChartColors _kCatppuccinMocha = BuiChartColors(
    palette: <Color>[
      Color(0xFF89B4FA), // blue
      Color(0xFFFAB387), // peach
      Color(0xFFA6E3A1), // green
      Color(0xFFF38BA8), // red
      Color(0xFFCBA6F7), // mauve
      Color(0xFF94E2D5), // teal
      Color(0xFFF9E2AF), // yellow
      Color(0xFFF5C2E7), // pink
      Color(0xFF74C7EC), // sapphire
      Color(0xFFEBA0AC), // maroon
      Color(0xFFB4BEFE), // lavender
      Color(0xFFF2CDCD), // flamingo
    ],
    namedColors: <String, Color>{
      'rosewater': Color(0xFFF5E0DC),
      'flamingo': Color(0xFFF2CDCD),
      'pink': Color(0xFFF5C2E7),
      'mauve': Color(0xFFCBA6F7),
      'red': Color(0xFFF38BA8),
      'maroon': Color(0xFFEBA0AC),
      'peach': Color(0xFFFAB387),
      'yellow': Color(0xFFF9E2AF),
      'green': Color(0xFFA6E3A1),
      'teal': Color(0xFF94E2D5),
      'sky': Color(0xFF89DCEB),
      'sapphire': Color(0xFF74C7EC),
      'blue': Color(0xFF89B4FA),
      'lavender': Color(0xFFB4BEFE),
      'text': Color(0xFFCDD6F4),
      'overlay': Color(0xFF6C7086),
      'surface': Color(0xFF313244),
      'base': Color(0xFF1E1E2E),
    },
    schemes: <String, List<Color>>{
      'green-yellow-red': <Color>[
        Color(0xFFA6E3A1),
        Color(0xFFF9E2AF),
        Color(0xFFF38BA8),
      ],
      'red-yellow-green': <Color>[
        Color(0xFFF38BA8),
        Color(0xFFF9E2AF),
        Color(0xFFA6E3A1),
      ],
      'blue-yellow-red': <Color>[
        Color(0xFF89B4FA),
        Color(0xFFF9E2AF),
        Color(0xFFF38BA8),
      ],
      'yellow-red': <Color>[Color(0xFFF9E2AF), Color(0xFFF38BA8)],
      'blue-purple': <Color>[Color(0xFF89B4FA), Color(0xFFCBA6F7)],
      'yellow-blue': <Color>[Color(0xFFF9E2AF), Color(0xFF89B4FA)],
      'blues': <Color>[Color(0xFF313244), Color(0xFF89B4FA)],
      'reds': <Color>[Color(0xFF313244), Color(0xFFF38BA8)],
      'greens': <Color>[Color(0xFF313244), Color(0xFFA6E3A1)],
      'purples': <Color>[Color(0xFF313244), Color(0xFFCBA6F7)],
      'oranges': <Color>[Color(0xFF313244), Color(0xFFFAB387)],
    },
    fallback: Color(0xFF6C7086),
    good: Color(0xFFA6E3A1),
    bad: Color(0xFFF38BA8),
    neutral: Color(0xFF6C7086),
    hover: Color(0xFFCDD6F4),
  );
}

enum _HeatmapInvertRule { always, dark, light }

/// All 38 scientific / Grafana `d3-scale-chromatic` palettes ported 1:1 from
/// `addons/bui-charts/src/heatmap/schemes.rs` & `d3_data.rs`.
enum BuiHeatmapScheme {
  brBG('BrBG'),
  piYG('PiYG'),
  pRGn('PRGn'),
  puOr('PuOr'),
  rdBu('RdBu'),
  rdGy('RdGy'),
  rdYlBu('RdYlBu'),
  rdYlGn('RdYlGn'),
  spectral('Spectral'),
  blues('Blues'),
  greens('Greens'),
  greys('Greys'),
  oranges('Oranges'),
  purples('Purples'),
  reds('Reds'),
  turbo('Turbo'),
  cividis('Cividis'),
  viridis('Viridis'),
  magma('Magma'),
  inferno('Inferno'),
  plasma('Plasma'),
  warm('Warm'),
  cool('Cool'),
  cubehelix('Cubehelix'),
  buGn('BuGn'),
  buPu('BuPu'),
  gnBu('GnBu'),
  orRd('OrRd'),
  puBuGn('PuBuGn'),
  puBu('PuBu'),
  puRd('PuRd'),
  rdPu('RdPu'),
  ylGnBu('YlGnBu'),
  ylGn('YlGn'),
  ylOrBr('YlOrBr'),
  ylOrRd('YlOrRd'),
  rainbow('Rainbow'),
  sinebow('Sinebow');

  const BuiHeatmapScheme(this.label);

  final String label;

  _HeatmapInvertRule get _invertRule {
    switch (this) {
      case BuiHeatmapScheme.brBG:
      case BuiHeatmapScheme.piYG:
      case BuiHeatmapScheme.pRGn:
      case BuiHeatmapScheme.puOr:
      case BuiHeatmapScheme.rdBu:
      case BuiHeatmapScheme.rdGy:
      case BuiHeatmapScheme.rdYlBu:
      case BuiHeatmapScheme.rdYlGn:
      case BuiHeatmapScheme.spectral:
      case BuiHeatmapScheme.rainbow:
      case BuiHeatmapScheme.sinebow:
        return _HeatmapInvertRule.always;
      case BuiHeatmapScheme.turbo:
      case BuiHeatmapScheme.cividis:
      case BuiHeatmapScheme.viridis:
      case BuiHeatmapScheme.magma:
      case BuiHeatmapScheme.inferno:
      case BuiHeatmapScheme.plasma:
      case BuiHeatmapScheme.warm:
      case BuiHeatmapScheme.cool:
      case BuiHeatmapScheme.cubehelix:
        return _HeatmapInvertRule.light;
      case BuiHeatmapScheme.blues:
      case BuiHeatmapScheme.greens:
      case BuiHeatmapScheme.greys:
      case BuiHeatmapScheme.oranges:
      case BuiHeatmapScheme.purples:
      case BuiHeatmapScheme.reds:
      case BuiHeatmapScheme.buGn:
      case BuiHeatmapScheme.buPu:
      case BuiHeatmapScheme.gnBu:
      case BuiHeatmapScheme.orRd:
      case BuiHeatmapScheme.puBuGn:
      case BuiHeatmapScheme.puBu:
      case BuiHeatmapScheme.puRd:
      case BuiHeatmapScheme.rdPu:
      case BuiHeatmapScheme.ylGnBu:
      case BuiHeatmapScheme.ylGn:
      case BuiHeatmapScheme.ylOrBr:
      case BuiHeatmapScheme.ylOrRd:
        return _HeatmapInvertRule.dark;
    }
  }

  /// Samples the raw `d3-scale-chromatic` color at `t` (`0.0 .. 1.0`).
  Color sampleRaw(double t) {
    final rgb = _rgb(t);
    final r = rgb.$1.round().clamp(0, 255);
    final g = rgb.$2.round().clamp(0, 255);
    final b = rgb.$3.round().clamp(0, 255);
    return Color.fromARGB(255, r, g, b);
  }

  /// Samples with automatic Dark/Light mode polarity rules applied.
  Color sample(double t, {required bool dark, bool reverse = false}) {
    final clamped = t.isFinite ? t.clamp(0.0, 1.0) : 0.0;
    final invert = switch (_invertRule) {
      _HeatmapInvertRule.always => true,
      _HeatmapInvertRule.dark => dark,
      _HeatmapInvertRule.light => !dark,
    };
    final effectiveT = (invert != reverse) ? (1.0 - clamped) : clamped;
    return sampleRaw(effectiveT);
  }

  /// Quantizes into [steps] (`>= 2`) colors with automatic Dark/Light polarity
  /// flipping (`HeatmapScheme::quantize` in `schemes.rs`).
  List<Color> quantize({
    int steps = 64,
    required bool dark,
    bool reverse = false,
  }) {
    final count = math.max(2, steps);
    final last = count - 1;
    final out = <Color>[for (var i = 0; i <= last; i++) sampleRaw(i / last)];
    final invert = switch (_invertRule) {
      _HeatmapInvertRule.always => true,
      _HeatmapInvertRule.dark => dark,
      _HeatmapInvertRule.light => !dark,
    };
    if (invert != reverse) {
      return out.reversed.toList(growable: false);
    }
    return out;
  }

  (double, double, double) _rgb(double t) {
    switch (this) {
      case BuiHeatmapScheme.viridis:
        return _ramp(_kViridisHex, t);
      case BuiHeatmapScheme.magma:
        return _ramp(_kMagmaHex, t);
      case BuiHeatmapScheme.inferno:
        return _ramp(_kInfernoHex, t);
      case BuiHeatmapScheme.plasma:
        return _ramp(_kPlasmaHex, t);
      case BuiHeatmapScheme.turbo:
        return _polynomial(
          t,
          const <double>[
            34.61,
            1172.33,
            -10793.56,
            33300.12,
            -38394.49,
            14825.05,
          ],
          const <double>[23.31, 557.33, 1225.33, -3574.96, 1073.77, 707.56],
          const <double>[27.2, 3211.1, -15327.97, 27814.0, -22569.18, 6838.66],
        );
      case BuiHeatmapScheme.cividis:
        return _polynomial(
          t,
          const <double>[-4.54, -35.34, 2381.73, -6402.7, 7024.72, -2710.57],
          const <double>[32.49, 170.73, 52.82, -131.46, 176.58, -67.37],
          const <double>[81.24, 442.36, -2482.43, 6167.24, -6614.94, 2475.67],
        );
      case BuiHeatmapScheme.cubehelix:
        return _cubehelixLong((300.0, 0.5, 0.0), (-240.0, 0.5, 1.0), t);
      case BuiHeatmapScheme.warm:
        return _cubehelixLong((-100.0, 0.75, 0.35), (80.0, 1.5, 0.8), t);
      case BuiHeatmapScheme.cool:
        return _cubehelixLong((260.0, 0.75, 0.35), (80.0, 1.5, 0.8), t);
      case BuiHeatmapScheme.rainbow:
        final wrapped = (t >= 0.0 && t <= 1.0) ? t : (t - t.floorToDouble());
        final ts = (wrapped - 0.5).abs();
        return _cubehelix(
          360.0 * wrapped - 100.0,
          1.5 - 1.5 * ts,
          0.8 - 0.9 * ts,
        );
      case BuiHeatmapScheme.sinebow:
        final angle = (0.5 - t) * math.pi;
        double ch(double shift) {
          final s = math.sin(angle + shift);
          return 255.0 * s * s;
        }
        return (ch(0.0), ch(math.pi / 3.0), ch(math.pi * 2.0 / 3.0));
      default:
        final hex = _kBasisHex[label] ?? '000000000000';
        return _spline(hex, t);
    }
  }

  static int _hexByte(String hex, int index, int channelOffset) {
    final at = index * 6 + channelOffset * 2;
    if (at < 0 || at + 2 > hex.length) return 0;
    return int.tryParse(hex.substring(at, at + 2), radix: 16) ?? 0;
  }

  static double _basis(double t1, double v0, double v1, double v2, double v3) {
    final t2 = t1 * t1;
    final t3 = t2 * t1;
    return ((1.0 - 3.0 * t1 + 3.0 * t2 - t3) * v0 +
            (4.0 - 6.0 * t2 + 3.0 * t3) * v1 +
            (1.0 + 3.0 * t1 + 3.0 * t2 - 3.0 * t3) * v2 +
            t3 * v3) /
        6.0;
  }

  static (double, double, double) _spline(String hex, double t) {
    final n = (hex.length ~/ 6) - 1;
    final int i;
    final double clamped;
    if (t <= 0.0) {
      i = 0;
      clamped = 0.0;
    } else if (t >= 1.0) {
      i = n - 1;
      clamped = 1.0;
    } else {
      i = (t * n).floor();
      clamped = t;
    }
    final localT = (clamped - i / n) * n;

    double evalChannel(int offset) {
      final v1 = _hexByte(hex, i, offset).toDouble();
      final v2 = _hexByte(hex, i + 1, offset).toDouble();
      final v0 = i > 0
          ? _hexByte(hex, i - 1, offset).toDouble()
          : (2.0 * v1 - v2);
      final v3 = i < n - 1
          ? _hexByte(hex, i + 2, offset).toDouble()
          : (2.0 * v2 - v1);
      return _basis(localT, v0, v1, v2, v3);
    }

    return (evalChannel(0), evalChannel(1), evalChannel(2));
  }

  static (double, double, double) _ramp(String hex, double t) {
    final n = hex.length ~/ 6;
    final index = math.min(math.max(0, (t * n).floor()), n - 1);
    return (
      _hexByte(hex, index, 0).toDouble(),
      _hexByte(hex, index, 1).toDouble(),
      _hexByte(hex, index, 2).toDouble(),
    );
  }

  static (double, double, double) _cubehelix(double h, double s, double l) {
    const aCoef = -0.14861;
    const bCoef = 1.78277;
    const cCoef = -0.29227;
    const dCoef = -0.90649;
    const eCoef = 1.97294;
    final rad = (h + 120.0) * math.pi / 180.0;
    final amp = s * l * (1.0 - l);
    final cosH = math.cos(rad);
    final sinH = math.sin(rad);
    return (
      255.0 * (l + amp * (aCoef * cosH + bCoef * sinH)),
      255.0 * (l + amp * (cCoef * cosH + dCoef * sinH)),
      255.0 * (l + amp * (eCoef * cosH)),
    );
  }

  static (double, double, double) _cubehelixLong(
    (double, double, double) from,
    (double, double, double) to,
    double t,
  ) {
    return _cubehelix(
      from.$1 + (to.$1 - from.$1) * t,
      from.$2 + (to.$2 - from.$2) * t,
      from.$3 + (to.$3 - from.$3) * t,
    );
  }

  static (double, double, double) _polynomial(
    double t,
    List<double> r,
    List<double> g,
    List<double> b,
  ) {
    final ct = t.clamp(0.0, 1.0);
    double horner(List<double> c) =>
        ((((c[5] * ct + c[4]) * ct + c[3]) * ct + c[2]) * ct + c[1]) * ct +
        c[0];
    return (horner(r), horner(g), horner(b));
  }
}

/// Heatmap color configuration (`HeatmapColor` in `heatmap/options.rs`).
@immutable
class BuiHeatmapColor {
  const BuiHeatmapColor.scheme(
    BuiHeatmapScheme this.heatmapScheme, {
    this.steps = 64,
    this.reverse = false,
  }) : themeScheme = null,
       opacityColor = null,
       exponent = 1.0;

  const BuiHeatmapColor.theme(
    BuiChartScheme this.themeScheme, {
    this.steps = 64,
    this.reverse = false,
  }) : heatmapScheme = null,
       opacityColor = null,
       exponent = 1.0;

  const BuiHeatmapColor.opacity(
    Color this.opacityColor, {
    this.steps = 64,
    this.reverse = false,
    this.exponent = 1.0,
  }) : heatmapScheme = null,
       themeScheme = null;

  final BuiHeatmapScheme? heatmapScheme;
  final BuiChartScheme? themeScheme;
  final Color? opacityColor;
  final int steps;
  final bool reverse;
  final double exponent;

  List<Color> buildLut({
    required BuiChartColors chartColors,
    required bool dark,
  }) {
    final clampedSteps = steps.clamp(2, 128);
    if (opacityColor != null) {
      final base = opacityColor!;
      final exp = exponent.clamp(0.1, 2.0);
      final out = <Color>[
        for (var i = 0; i < clampedSteps; i++)
          base.withValues(
            alpha: (base.a * math.pow(i / (clampedSteps - 1), exp)).clamp(
              0.0,
              1.0,
            ),
          ),
      ];
      return reverse ? out.reversed.toList(growable: false) : out;
    }
    if (themeScheme != null) {
      final ramp = BuiChartColorRamp.builtin(themeScheme!);
      final out = <Color>[
        for (var i = 0; i < clampedSteps; i++)
          ramp.sample(chartColors, i / (clampedSteps - 1)) ??
              chartColors.fallback,
      ];
      return reverse ? out.reversed.toList(growable: false) : out;
    }
    return (heatmapScheme ?? BuiHeatmapScheme.oranges).quantize(
      steps: clampedSteps,
      dark: dark,
      reverse: reverse,
    );
  }
}

const Map<String, String> _kBasisHex = <String, String>{
  'BrBG': '5430058c510abf812ddfc27df6e8c3f5f5f5c7eae580cdc135978f01665e003c30',
  'PRGn': '40004b762a839970abc2a5cfe7d4e8f7f7f7d9f0d3a6dba05aae611b783700441b',
  'PiYG': '8e0152c51b7dde77aef1b6dafde0eff7f7f7e6f5d0b8e1867fbc414d9221276419',
  'PuOr': '2d004b5427888073acb2abd2d8daebf7f7f7fee0b6fdb863e08214b358067f3b08',
  'RdBu': '67001fb2182bd6604df4a582fddbc7f7f7f7d1e5f092c5de4393c32166ac053061',
  'RdGy': '67001fb2182bd6604df4a582fddbc7ffffffe0e0e0bababa8787874d4d4d1a1a1a',
  'RdYlBu':
      'a50026d73027f46d43fdae61fee090ffffbfe0f3f8abd9e974add14575b4313695',
  'RdYlGn':
      'a50026d73027f46d43fdae61fee08bffffbfd9ef8ba6d96a66bd631a9850006837',
  'Spectral':
      '9e0142d53e4ff46d43fdae61fee08bffffbfe6f598abdda466c2a53288bd5e4fa2',
  'BuGn': 'f7fcfde5f5f9ccece699d8c966c2a441ae76238b45006d2c00441b',
  'BuPu': 'f7fcfde0ecf4bfd3e69ebcda8c96c68c6bb188419d810f7c4d004b',
  'GnBu': 'f7fcf0e0f3dbccebc5a8ddb57bccc44eb3d32b8cbe0868ac084081',
  'OrRd': 'fff7ecfee8c8fdd49efdbb84fc8d59ef6548d7301fb300007f0000',
  'PuBuGn': 'fff7fbece2f0d0d1e6a6bddb67a9cf3690c002818a016c59014636',
  'PuBu': 'fff7fbece7f2d0d1e6a6bddb74a9cf3690c00570b0045a8d023858',
  'PuRd': 'f7f4f9e7e1efd4b9dac994c7df65b0e7298ace125698004367001f',
  'RdPu': 'fff7f3fde0ddfcc5c0fa9fb5f768a1dd3497ae017e7a017749006a',
  'YlGnBu': 'ffffd9edf8b1c7e9b47fcdbb41b6c41d91c0225ea8253494081d58',
  'YlGn': 'ffffe5f7fcb9d9f0a3addd8e78c67941ab5d238443006837004529',
  'YlOrBr': 'ffffe5fff7bcfee391fec44ffe9929ec7014cc4c02993404662506',
  'YlOrRd': 'ffffccffeda0fed976feb24cfd8d3cfc4e2ae31a1cbd0026800026',
  'Blues': 'f7fbffdeebf7c6dbef9ecae16baed64292c62171b508519c08306b',
  'Greens': 'f7fcf5e5f5e0c7e9c0a1d99b74c47641ab5d238b45006d2c00441b',
  'Greys': 'fffffff0f0f0d9d9d9bdbdbd969696737373525252252525000000',
  'Purples': 'fcfbfdefedf5dadaebbcbddc9e9ac8807dba6a51a354278f3f007d',
  'Reds': 'fff5f0fee0d2fcbba1fc9272fb6a4aef3b2ccb181da50f1567000d',
  'Oranges': 'fff5ebfee6cefdd0a2fdae6bfd8d3cf16913d94801a636037f2704',
};

const String _kViridisHex =
    '44015444025645045745055946075a46085c460a5d460b5e470d60470e61471063471164'
    '47136548146748166848176948186a481a6c481b6d481c6e481d6f481f70482071482173'
    '482374482475482576482677482878482979472a7a472c7a472d7b472e7c472f7d46307e'
    '46327e46337f463480453581453781453882443983443a83443b84433d84433e85423f85'
    '4240864241864142874144874045884046883f47883f48893e49893e4a893e4c8a3d4d8a'
    '3d4e8a3c4f8a3c508b3b518b3b528b3a538b3a548c39558c39568c38588c38598c375a8c'
    '375b8d365c8d365d8d355e8d355f8d34608d34618d33628d33638d32648e32658e31668e'
    '31678e31688e30698e306a8e2f6b8e2f6c8e2e6d8e2e6e8e2e6f8e2d708e2d718e2c718e'
    '2c728e2c738e2b748e2b758e2a768e2a778e2a788e29798e297a8e297b8e287c8e287d8e'
    '277e8e277f8e27808e26818e26828e26828e25838e25848e25858e24868e24878e23888e'
    '23898e238a8d228b8d228c8d228d8d218e8d218f8d21908d21918c20928c20928c20938c'
    '1f948c1f958b1f968b1f978b1f988b1f998a1f9a8a1e9b8a1e9c891e9d891f9e891f9f88'
    '1fa0881fa1881fa1871fa28720a38620a48621a58521a68522a78522a88423a98324aa83'
    '25ab8225ac8226ad8127ad8128ae8029af7f2ab07f2cb17e2db27d2eb37c2fb47c31b57b'
    '32b67a34b67935b77937b87838b9773aba763bbb753dbc743fbc7340bd7242be7144bf70'
    '46c06f48c16e4ac16d4cc26c4ec36b50c46a52c56954c56856c66758c7655ac8645cc863'
    '5ec96260ca6063cb5f65cb5e67cc5c69cd5b6ccd5a6ece5870cf5773d05675d05477d153'
    '7ad1517cd2507fd34e81d34d84d44b86d54989d5488bd6468ed64590d74393d74195d840'
    '98d83e9bd93c9dd93ba0da39a2da37a5db36a8db34aadc32addc30b0dd2fb2dd2db5de2b'
    'b8de29bade28bddf26c0df25c2df23c5e021c8e020cae11fcde11dd0e11cd2e21bd5e21a'
    'd8e219dae319dde318dfe318e2e418e5e419e7e419eae51aece51befe51cf1e51df4e61e'
    'f6e620f8e621fbe723fde725';

const String _kMagmaHex =
    '00000401000501010601010802010902020b02020d03030f030312040414050416060518'
    '06051a07061c08071e0907200a08220b09240c09260d0a290e0b2b100b2d110c2f120d31'
    '130d34140e36150e38160f3b180f3d19103f1a10421c10441d11471e114920114b21114e'
    '22115024125325125527125829115a2a115c2c115f2d11612f1163311165331067341069'
    '36106b38106c390f6e3b0f703d0f713f0f72400f74420f75440f76451077471078491078'
    '4a10794c117a4e117b4f127b51127c52137c54137d56147d57157e59157e5a167e5c167f'
    '5d177f5f187f601880621980641a80651a80671b80681c816a1c816b1d816d1d816e1e81'
    '701f81721f817320817521817621817822817922827b23827c23827e2482802582812581'
    '8326818426818627818827818928818b29818c29818e2a81902a81912b81932b80942c80'
    '962c80982d80992d809b2e7f9c2e7f9e2f7fa02f7fa1307ea3307ea5317ea6317da8327d'
    'aa337dab337cad347cae347bb0357bb2357bb3367ab5367ab73779b83779ba3878bc3978'
    'bd3977bf3a77c03a76c23b75c43c75c53c74c73d73c83e73ca3e72cc3f71cd4071cf4070'
    'd0416fd2426fd3436ed5446dd6456cd8456cd9466bdb476adc4869de4968df4a68e04c67'
    'e24d66e34e65e44f64e55064e75263e85362e95462ea5661eb5760ec5860ed5a5fee5b5e'
    'ef5d5ef05f5ef1605df2625df2645cf3655cf4675cf4695cf56b5cf66c5cf66e5cf7705c'
    'f7725cf8745cf8765cf9785df9795df97b5dfa7d5efa7f5efa815ffb835ffb8560fb8761'
    'fc8961fc8a62fc8c63fc8e64fc9065fd9266fd9467fd9668fd9869fd9a6afd9b6bfe9d6c'
    'fe9f6dfea16efea36ffea571fea772fea973feaa74feac76feae77feb078feb27afeb47b'
    'feb67cfeb77efeb97ffebb81febd82febf84fec185fec287fec488fec68afec88cfeca8d'
    'fecc8ffecd90fecf92fed194fed395fed597fed799fed89afdda9cfddc9efddea0fde0a1'
    'fde2a3fde3a5fde5a7fde7a9fde9aafdebacfcecaefceeb0fcf0b2fcf2b4fcf4b6fcf6b8'
    'fcf7b9fcf9bbfcfbbdfcfdbf';

const String _kInfernoHex =
    '00000401000501010601010802010a02020c02020e030210040312040314050417060419'
    '07051b08051d09061f0a07220b07240c08260d08290e092b10092d110a30120a32140b34'
    '150b37160b39180c3c190c3e1b0c411c0c431e0c451f0c48210c4a230c4c240c4f260c51'
    '280b53290b552b0b572d0b592f0a5b310a5c320a5e340a5f3609613809623909633b0964'
    '3d09653e0966400a67420a68440a68450a69470b6a490b6a4a0c6b4c0c6b4d0d6c4f0d6c'
    '510e6c520e6d540f6d550f6d57106e59106e5a116e5c126e5d126e5f136e61136e62146e'
    '64156e65156e67166e69166e6a176e6c186e6d186e6f196e71196e721a6e741a6e751b6e'
    '771c6d781c6d7a1d6d7c1d6d7d1e6d7f1e6c801f6c82206c84206b85216b87216b88226a'
    '8a226a8c23698d23698f24699025689225689326679526679727669827669a28659b2964'
    '9d29649f2a63a02a63a22b62a32c61a52c60a62d60a82e5fa92e5eab2f5ead305dae305c'
    'b0315bb1325ab3325ab43359b63458b73557b93556ba3655bc3754bd3853bf3952c03a51'
    'c13a50c33b4fc43c4ec63d4dc73e4cc83f4bca404acb4149cc4248ce4347cf4446d04545'
    'd24644d34743d44842d54a41d74b3fd84c3ed94d3dda4e3cdb503bdd513ade5238df5337'
    'e05536e15635e25734e35933e45a31e55c30e65d2fe75e2ee8602de9612bea632aeb6429'
    'eb6628ec6726ed6925ee6a24ef6c23ef6e21f06f20f1711ff1731df2741cf3761bf37819'
    'f47918f57b17f57d15f67e14f68013f78212f78410f8850ff8870ef8890cf98b0bf98c0a'
    'f98e09fa9008fa9207fa9407fb9606fb9706fb9906fb9b06fb9d07fc9f07fca108fca309'
    'fca50afca60cfca80dfcaa0ffcac11fcae12fcb014fcb216fcb418fbb61afbb81dfbba1f'
    'fbbc21fbbe23fac026fac228fac42afac62df9c72ff9c932f9cb35f8cd37f8cf3af7d13d'
    'f7d340f6d543f6d746f5d949f5db4cf4dd4ff4df53f4e156f3e35af3e55df2e661f2e865'
    'f2ea69f1ec6df1ed71f1ef75f1f179f2f27df2f482f3f586f3f68af4f88ef5f992f6fa96'
    'f8fb9af9fc9dfafda1fcffa4';

const String _kPlasmaHex =
    '0d088710078813078916078a19068c1b068d1d068e20068f220690240691260591280592'
    '2a05932c05942e05952f059631059733059735049837049938049a3a049a3c049b3e049c'
    '3f049c41049d43039e44039e46039f48039f4903a04b03a14c02a14e02a25002a25102a3'
    '5302a35502a45601a45801a45901a55b01a55c01a65e01a66001a66100a76300a76400a7'
    '6600a76700a86900a86a00a86c00a86e00a86f00a87100a87201a87401a87501a87701a8'
    '7801a87a02a87b02a87d03a87e03a88004a88104a78305a78405a78606a68707a68808a6'
    '8a09a58b0aa58d0ba58e0ca48f0da4910ea3920fa39410a29511a19613a19814a099159f'
    '9a169f9c179e9d189d9e199da01a9ca11b9ba21d9aa31e9aa51f99a62098a72197a82296'
    'aa2395ab2494ac2694ad2793ae2892b02991b12a90b22b8fb32c8eb42e8db52f8cb6308b'
    'b7318ab83289ba3388bb3488bc3587bd3786be3885bf3984c03a83c13b82c23c81c33d80'
    'c43e7fc5407ec6417dc7427cc8437bc9447aca457acb4679cc4778cc4977cd4a76ce4b75'
    'cf4c74d04d73d14e72d24f71d35171d45270d5536fd5546ed6556dd7566cd8576bd9586a'
    'da5a6ada5b69db5c68dc5d67dd5e66de5f65de6164df6263e06363e16462e26561e26660'
    'e3685fe4695ee56a5de56b5de66c5ce76e5be76f5ae87059e97158e97257ea7457eb7556'
    'eb7655ec7754ed7953ed7a52ee7b51ef7c51ef7e50f07f4ff0804ef1814df1834cf2844b'
    'f3854bf3874af48849f48948f58b47f58c46f68d45f68f44f79044f79143f79342f89441'
    'f89540f9973ff9983ef99a3efa9b3dfa9c3cfa9e3bfb9f3afba139fba238fca338fca537'
    'fca636fca835fca934fdab33fdac33fdae32fdaf31fdb130fdb22ffdb42ffdb52efeb72d'
    'feb82cfeba2cfebb2bfebd2afebe2afec029fdc229fdc328fdc527fdc627fdc827fdca26'
    'fdcb26fccd25fcce25fcd025fcd225fbd324fbd524fbd724fad824fada24f9dc24f9dd25'
    'f8df25f8e125f7e225f7e425f6e626f6e826f5e926f5eb27f4ed27f3ee27f3f027f2f227'
    'f1f426f1f525f0f724f0f921';
