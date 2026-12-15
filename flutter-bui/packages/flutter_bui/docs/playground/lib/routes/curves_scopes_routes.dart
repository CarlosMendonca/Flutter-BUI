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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import 'playground_entry.dart';

final List<PlaygroundRoute> curvesScopesRoutes = <PlaygroundRoute>[
  PlaygroundRoute(
    path: '/curves-and-scopes/bui-curve-mapping/rgb-curves',
    group: 'Curves & Scopes',
    widgetName: 'BuiCurveMapping',
    title: 'Multi-Channel C / R / G / B Curves',
    builder: (BuildContext context) => const _CurveMappingRgbDemo(),
  ),
  PlaygroundRoute(
    path: '/curves-and-scopes/bui-curve-mapping/single-falloff',
    group: 'Curves & Scopes',
    widgetName: 'BuiCurveMapping',
    title: 'Single-Channel Sculpt Falloff',
    builder: (BuildContext context) => const _CurveMappingFalloffDemo(),
  ),
  PlaygroundRoute(
    path: '/curves-and-scopes/bui-normal-ball/unit-normal',
    group: 'Curves & Scopes',
    widgetName: 'BuiNormalBall',
    title: 'Interactive Blinn-Phong Normal Ball',
    builder: (BuildContext context) => const _NormalBallBasicDemo(),
  ),
  PlaygroundRoute(
    path: '/curves-and-scopes/bui-normal-ball/compact-pair',
    group: 'Curves & Scopes',
    widgetName: 'BuiNormalBall',
    title: 'Dual Key / Rim Light Directions',
    builder: (BuildContext context) => const _NormalBallPairDemo(),
  ),
  PlaygroundRoute(
    path: '/curves-and-scopes/bui-histogram/luma-scope',
    group: 'Curves & Scopes',
    widgetName: 'BuiHistogram',
    title: 'Single-Channel Luma Scope',
    builder: (BuildContext context) => const _HistogramLumaDemo(),
  ),
  PlaygroundRoute(
    path: '/curves-and-scopes/bui-histogram/rgb-additive',
    group: 'Curves & Scopes',
    widgetName: 'BuiHistogram',
    title: 'Additive RGB Parade Scope',
    builder: (BuildContext context) => const _HistogramRgbDemo(),
  ),
];

class _CurveMappingRgbDemo extends StatefulWidget {
  const _CurveMappingRgbDemo();

  @override
  State<_CurveMappingRgbDemo> createState() => _CurveMappingRgbDemoState();
}

class _CurveMappingRgbDemoState extends State<_CurveMappingRgbDemo> {
  Map<int, List<Offset>> _channels = <int, List<Offset>>{
    0: const <Offset>[
      Offset(0.0, 0.0),
      Offset(0.28, 0.22),
      Offset(0.72, 0.80),
      Offset(1.0, 1.0),
    ],
    1: const <Offset>[Offset(0.0, 0.0), Offset(0.5, 0.56), Offset(1.0, 1.0)],
    2: const <Offset>[Offset(0.0, 0.0), Offset(0.5, 0.50), Offset(1.0, 1.0)],
    3: const <Offset>[Offset(0.0, 0.05), Offset(0.5, 0.46), Offset(1.0, 0.95)],
  };

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 400,
      status: 'Click to add point, drag to shape, X/Delete to remove',
      child: BuiCurveMapping(
        channelPoints: _channels,
        heightUnits: 7.5,
        onChannelsChanged: (Map<int, List<Offset>> next) =>
            setState(() => _channels = next),
      ),
    );
  }
}

class _CurveMappingFalloffDemo extends StatefulWidget {
  const _CurveMappingFalloffDemo();

  @override
  State<_CurveMappingFalloffDemo> createState() =>
      _CurveMappingFalloffDemoState();
}

class _CurveMappingFalloffDemoState extends State<_CurveMappingFalloffDemo> {
  List<Offset> _points = const <Offset>[
    Offset(0.0, 1.0),
    Offset(0.35, 0.78),
    Offset(0.75, 0.22),
    Offset(1.0, 0.0),
  ];

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 380,
      child: BuiCurveMapping(
        channels: const <String>['Falloff'],
        points: _points,
        heightUnits: 7.0,
        onPointsChanged: (List<Offset> next) => setState(() => _points = next),
      ),
    );
  }
}

class _NormalBallBasicDemo extends StatefulWidget {
  const _NormalBallBasicDemo();

  @override
  State<_NormalBallBasicDemo> createState() => _NormalBallBasicDemoState();
}

class _NormalBallBasicDemoState extends State<_NormalBallBasicDemo> {
  (double, double, double) _normal = (0.32, 0.44, 0.84);

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      maxWidth: 320,
      status:
          'Normal: (${_normal.$1.toStringAsFixed(2)}, ${_normal.$2.toStringAsFixed(2)}, ${_normal.$3.toStringAsFixed(2)}) — double-click to reset',
      child: Center(
        child: BuiNormalBall(
          label: 'Sun Direction',
          normal: _normal,
          sizeUnits: 5.5,
          onChanged: ((double, double, double) next) =>
              setState(() => _normal = next),
        ),
      ),
    );
  }
}

class _NormalBallPairDemo extends StatefulWidget {
  const _NormalBallPairDemo();

  @override
  State<_NormalBallPairDemo> createState() => _NormalBallPairDemoState();
}

class _NormalBallPairDemoState extends State<_NormalBallPairDemo> {
  (double, double, double) _keyLight = (-0.45, 0.45, 0.77);
  (double, double, double) _rimLight = (0.60, 0.25, 0.76);

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: <Widget>[
          BuiNormalBall(
            label: 'Key Light',
            normal: _keyLight,
            sizeUnits: 4.5,
            onChanged: ((double, double, double) n) =>
                setState(() => _keyLight = n),
          ),
          BuiNormalBall(
            label: 'Rim Light',
            normal: _rimLight,
            sizeUnits: 4.5,
            onChanged: ((double, double, double) n) =>
                setState(() => _rimLight = n),
          ),
        ],
      ),
    );
  }
}

class _HistogramLumaDemo extends StatefulWidget {
  const _HistogramLumaDemo();

  @override
  State<_HistogramLumaDemo> createState() => _HistogramLumaDemoState();
}

class _HistogramLumaDemoState extends State<_HistogramLumaDemo> {
  double _exposure = 0.0;

  List<double> _buildBins() {
    return List<double>.generate(64, (int i) {
      final x = i / 63.0;
      final peak1 = math.exp(
        -math.pow((x - (0.34 + _exposure * 0.12)) / 0.14, 2),
      );
      final peak2 =
          0.65 * math.exp(-math.pow((x - (0.72 + _exposure * 0.12)) / 0.11, 2));
      return (peak1 + peak2).clamp(0.0, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiColumn(
        children: <Widget>[
          BuiHistogram(bins: _buildBins(), channels: 1, heightUnits: 6.0),
          BuiNumberSlider(
            label: 'Exposure Shift',
            value: _exposure,
            min: -2.0,
            max: 2.0,
            suffix: ' EV',
            onChanged: (double v) => setState(() => _exposure = v),
          ),
        ],
      ),
    );
  }
}

class _HistogramRgbDemo extends StatelessWidget {
  const _HistogramRgbDemo();

  static List<double> _rgbBins() {
    final out = <double>[];
    for (var i = 0; i < 64; i++) {
      final x = i / 63.0;
      final r = math.exp(-math.pow((x - 0.62) / 0.18, 2));
      final g = 0.9 * math.exp(-math.pow((x - 0.48) / 0.16, 2));
      final b = 0.85 * math.exp(-math.pow((x - 0.32) / 0.15, 2));
      out.addAll(<double>[r, g, b]);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return PlaygroundCard(
      child: BuiHistogram(bins: _rgbBins(), channels: 3, heightUnits: 6.5),
    );
  }
}
