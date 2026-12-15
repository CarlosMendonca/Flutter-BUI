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

import '../../core/core.dart';
import 'bui_science_math.dart';

const double _kKappa = 0.2857;
const double _kKelvinOffset = 273.15;

const List<double> _kIsobars = <double>[
  1000.0,
  900.0,
  800.0,
  700.0,
  600.0,
  500.0,
  400.0,
  300.0,
  200.0,
  100.0,
];

const List<double> _kMixingRatiosGrams = <double>[
  0.4,
  1.0,
  2.0,
  3.0,
  5.0,
  8.0,
  12.0,
  16.0,
  20.0,
];

enum _SoundingKind { stuve, tephigram }

class _SoundingProjector {
  factory _SoundingProjector({
    required _SoundingKind kind,
    required (double, double) pressures,
    required (double, double) temperatures,
    required BuiSceneArea area,
  }) {
    final (bottom, top) = pressures;
    final (cold, warm) = temperatures;
    final low = _raw(kind, cold, bottom);
    final high = _raw(kind, warm, bottom);
    final midBottom = _raw(kind, (cold + warm) * 0.5, bottom);
    final floor = math.min(midBottom.$2, math.min(low.$2, high.$2));
    final ceiling = _raw(kind, (cold + warm) * 0.5 - 50.0, top).$2;
    final wSpan = math.max(1e-6, high.$1 - low.$1);
    final hSpan = math.max(1e-6, ceiling - floor);
    var sx = area.width / wSpan;
    var sy = area.height / hSpan;
    if (kind == _SoundingKind.tephigram) {
      final even = math.min(sx, sy);
      sx = even;
      sy = even;
    }
    return _SoundingProjector._(
      kind: kind,
      area: area,
      originX: low.$1,
      originY: floor,
      scaleX: sx,
      scaleY: sy,
    );
  }

  const _SoundingProjector._({
    required this.kind,
    required this.area,
    required this.originX,
    required this.originY,
    required this.scaleX,
    required this.scaleY,
  });

  final _SoundingKind kind;
  final BuiSceneArea area;
  final double originX;
  final double originY;
  final double scaleX;
  final double scaleY;

  static (double, double) _raw(
    _SoundingKind kind,
    double celsius,
    double pressureHpa,
  ) {
    final safeP = math.max(1.0, pressureHpa);
    switch (kind) {
      case _SoundingKind.stuve:
        return (celsius, -math.pow(safeP, _kKappa).toDouble());
      case _SoundingKind.tephigram:
        final a = celsius + _kKelvinOffset;
        final th = math.max(1.0, BuiScienceMath.soundingTheta(celsius, safeP));
        final b = _kKelvinOffset * math.log(th);
        return ((a + b) / math.sqrt2, (b - a) / math.sqrt2);
    }
  }

  Offset at(double celsius, double pressureHpa) {
    final (rx, ry) = _raw(kind, celsius, pressureHpa);
    return Offset(
      area.left + (rx - originX) * scaleX,
      area.bottom - (ry - originY) * scaleY,
    );
  }
}

class _SoundingDiagram<T> extends StatelessWidget {
  const _SoundingDiagram({
    super.key,
    required this.kind,
    required this.data,
    required this.pressure,
    required this.temperature,
    this.dewpoint,
    required this.pressureRange,
    required this.temperatureRange,
    required this.adiabats,
    required this.moist,
    required this.mixing,
    required this.tooltip,
    required this.zoom,
    this.controller,
    required this.semanticLabel,
  });

  final _SoundingKind kind;
  final BuiDataset<T> data;
  final double Function(T row) pressure;
  final double Function(T row) temperature;
  final double Function(T row)? dewpoint;
  final (double, double) pressureRange;
  final (double, double) temperatureRange;
  final bool adiabats;
  final bool moist;
  final bool mixing;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  static Iterable<double> _spanSteps(double from, double to, int steps) =>
      Iterable<double>.generate(
        steps + 1,
        (int s) => from + (to - from) * (s / steps),
      );

  Widget _buildFromRows(List<T> rows) {
    final levels = <(double, double, double)>[];
    for (final item in rows) {
      final p = pressure(item);
      if (!p.isFinite || p <= 0.0) continue;
      final t = temperature(item);
      final td = dewpoint != null ? dewpoint!(item) : double.nan;
      levels.add((p, t, td));
    }
    if (levels.isEmpty) {
      return const BuiChartEmptyState();
    }
    // Descending pressure (ground 1000 hPa -> upper air 100 hPa).
    levels.sort(
      ((double, double, double) a, (double, double, double) b) =>
          b.$1.compareTo(a.$1),
    );

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${levels.length} atmospheric sounding levels (${BuiChartFormat.trimmed(levels.first.$1)}–${BuiChartFormat.trimmed(levels.last.$1)} hPa)',
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final area = BuiSceneArea.inset(frame.width, frame.height, const (
          44.0,
          12.0,
          12.0,
          22.0,
        ));
        final map = _SoundingProjector(
          kind: kind,
          pressures: pressureRange,
          temperatures: temperatureRange,
          area: area,
        );
        final (bottomP, topP) = pressureRange;
        final (coldT, warmT) = temperatureRange;
        final ink = frame.ink;

        scene.shapes.add(
          BuiSceneShape.line(
            <Offset>[
              Offset(area.left, area.top),
              Offset(area.right, area.top),
              Offset(area.right, area.bottom),
              Offset(area.left, area.bottom),
              Offset(area.left, area.top),
            ],
            ink.muted,
            1.0,
          ),
        );

        for (final p in _kIsobars) {
          if (p > bottomP || p < topP) continue;
          final pts = <Offset>[
            for (final c in _spanSteps(coldT - 120.0, warmT + 60.0, 90))
              map.at(c, p),
          ];
          final clippedRuns = BuiSceneGeom.clip(pts, area);
          if (clippedRuns.isNotEmpty && clippedRuns.first.isNotEmpty) {
            final start = clippedRuns.first.first;
            scene.addLabel(
              BuiChartFormat.trimmed(p),
              Offset(
                start.dx - 4.0,
                start.dy - BuiAxisLabelsLayout.textSize * 0.5,
              ),
              align: TextAlign.right,
              color: ink.muted,
            );
          }
          scene.addLines(pts, area, ink.rule, 1.0);
        }

        var isothermC = (coldT / 10.0).floorToDouble() * 10.0 - 100.0;
        while (isothermC <= warmT + 0.5) {
          final pts = <Offset>[
            for (final p in _spanSteps(bottomP, topP, 60)) map.at(isothermC, p),
          ];
          if (pts.isNotEmpty && area.holds(pts.first)) {
            scene.addLabel(
              BuiChartFormat.trimmed(isothermC),
              Offset(pts.first.dx, area.bottom + 4.0),
              align: TextAlign.center,
              color: ink.muted,
            );
          }
          scene.addLines(pts, area, ink.rule, 1.0);
          isothermC += 10.0;
        }

        if (adiabats) {
          final dryColor = ink.colors.series(1).withValues(alpha: 0.35);
          for (var step = 22; step <= 48; step++) {
            final thetaK = step * 10.0;
            final pts = _spanSteps(bottomP, topP, 60).map(
              (double p) => map.at(
                thetaK * math.pow(p / 1000.0, _kKappa).toDouble() -
                    _kKelvinOffset,
                p,
              ),
            );
            scene.addLines(pts, area, dryColor, 1.0);
          }
        }

        if (moist) {
          final moistColor = ink.colors.series(2).withValues(alpha: 0.45);
          for (var step = -5; step <= 10; step++) {
            final startC = step * 4.0;
            var path = BuiScienceMath.soundingMoistAdiabat(
              startC,
              1000.0,
              topP,
              10.0,
            );
            if (bottomP > 1000.0) {
              final below = BuiScienceMath.soundingMoistAdiabat(
                startC,
                1000.0,
                bottomP,
                10.0,
              ).reversed.toList();
              if (below.isNotEmpty) below.removeLast();
              path = <(double, double)>[...below, ...path];
            }
            scene.addLines(
              path.map(((double, double) cp) => map.at(cp.$1, cp.$2)),
              area,
              moistColor,
              1.0,
            );
          }
        }

        if (mixing) {
          final mixColor = ink.colors.series(4).withValues(alpha: 0.55);
          double? lastLabelX;
          for (final grams in _kMixingRatiosGrams) {
            final pts = <Offset>[
              for (final p in _spanSteps(bottomP, math.max(600.0, topP), 20))
                map.at(
                  BuiScienceMath.soundingDewPointForMixingRatio(
                    grams / 1000.0,
                    p,
                  ),
                  p,
                ),
            ];
            if (pts.isNotEmpty && area.holds(pts.last)) {
              if (lastLabelX == null ||
                  (pts.last.dx - lastLabelX).abs() >= 18.0) {
                scene.addLabel(
                  BuiChartFormat.trimmed(grams),
                  Offset(
                    pts.last.dx,
                    pts.last.dy - BuiAxisLabelsLayout.textSize - 1.0,
                  ),
                  align: TextAlign.center,
                  size: BuiAxisLabelsLayout.textSize - 2.0,
                  color: mixColor.withValues(alpha: 1.0),
                );
                lastLabelX = pts.last.dx;
              }
            }
            scene.addLines(pts, area, mixColor, 1.0);
          }
        }

        final heatColor = ink.colors.bad;
        final dewColor = ink.colors.good;

        scene
          ..addLines(
            <Offset>[
              for (final lvl in levels)
                if (lvl.$3.isFinite) map.at(lvl.$3, lvl.$1),
            ],
            area,
            dewColor,
            2.5,
          )
          ..addLines(
            <Offset>[
              for (final lvl in levels)
                if (lvl.$2.isFinite) map.at(lvl.$2, lvl.$1),
            ],
            area,
            heatColor,
            2.5,
          );

        for (final lvl in levels) {
          final (p, tempC, dewC) = lvl;
          if (!tempC.isFinite) continue;
          final noteRows = <(Color?, String, String)>[
            (heatColor, 'Temperature', '${BuiChartFormat.fixed(tempC, 1)} °C'),
            if (dewC.isFinite) ...<(Color?, String, String)>[
              (dewColor, 'Dew point', '${BuiChartFormat.fixed(dewC, 1)} °C'),
              (
                null,
                'Mixing ratio',
                '${BuiChartFormat.fixed(BuiScienceMath.soundingSaturationMixingRatio(dewC, p) * 1000.0, 1)} g/kg',
              ),
            ],
            (
              null,
              'θ',
              '${BuiChartFormat.fixed(BuiScienceMath.soundingTheta(tempC, p), 1)} K',
            ),
          ];
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: '${BuiChartFormat.trimmed(p)} hPa',
              rows: noteRows,
            ),
          );
          final dryPt = map.at(tempC, p);
          if (area.holds(dryPt)) {
            scene.shapes.add(
              BuiSceneShape.filled(
                BuiSceneGeom.ellipse(dryPt, const (3.5, 3.5), 12),
                heatColor,
                tip: tip,
              ),
            );
          }
          if (dewC.isFinite) {
            final wetPt = map.at(dewC, p);
            if (area.holds(wetPt)) {
              scene.shapes.add(
                BuiSceneShape.filled(
                  BuiSceneGeom.ellipse(wetPt, const (3.5, 3.5), 12),
                  dewColor,
                  tip: tip,
                ),
              );
            }
          }
        }
        return scene;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = data.listenable;
    if (listenable == null) {
      return _buildFromRows(data.rows);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext context, _) => _buildFromRows(data.rows),
    );
  }
}

/// Chart `#78` (`stuve`): Atmospheric sounding diagram on `(T, p^κ)` coordinates
/// with straight dry adiabats, curved moist pseudo-adiabats, and saturation
/// mixing-ratio lines.
class BuiStuve<T> extends StatelessWidget {
  const BuiStuve({
    super.key,
    required this.data,
    required this.pressure,
    required this.temperature,
    this.dewpoint,
    this.pressureRange = const (1050.0, 100.0),
    this.temperatureRange = const (-80.0, 40.0),
    this.adiabats = true,
    this.moist = true,
    this.mixing = true,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheel,
    this.controller,
    this.semanticLabel = 'Stüve',
  });

  final BuiDataset<T> data;
  final double Function(T row) pressure;
  final double Function(T row) temperature;
  final double Function(T row)? dewpoint;
  final (double, double) pressureRange;
  final (double, double) temperatureRange;
  final bool adiabats;
  final bool moist;
  final bool mixing;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return _SoundingDiagram<T>(
      kind: _SoundingKind.stuve,
      data: data,
      pressure: pressure,
      temperature: temperature,
      dewpoint: dewpoint,
      pressureRange: pressureRange,
      temperatureRange: temperatureRange,
      adiabats: adiabats,
      moist: moist,
      mixing: mixing,
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}

/// Chart `#79` (`tephigram`): Equal-area `(T, ln θ)` thermodynamic sounding
/// diagram rotated 45° so enclosed parcel loops represent convective energy.
class BuiTephigram<T> extends StatelessWidget {
  const BuiTephigram({
    super.key,
    required this.data,
    required this.pressure,
    required this.temperature,
    this.dewpoint,
    this.pressureRange = const (1050.0, 100.0),
    this.temperatureRange = const (-40.0, 40.0),
    this.adiabats = true,
    this.moist = true,
    this.mixing = true,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheel,
    this.controller,
    this.semanticLabel = 'Tephigram',
  });

  final BuiDataset<T> data;
  final double Function(T row) pressure;
  final double Function(T row) temperature;
  final double Function(T row)? dewpoint;
  final (double, double) pressureRange;
  final (double, double) temperatureRange;
  final bool adiabats;
  final bool moist;
  final bool mixing;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return _SoundingDiagram<T>(
      kind: _SoundingKind.tephigram,
      data: data,
      pressure: pressure,
      temperature: temperature,
      dewpoint: dewpoint,
      pressureRange: pressureRange,
      temperatureRange: temperatureRange,
      adiabats: adiabats,
      moist: moist,
      mixing: mixing,
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }
}

/// Named geographic or schematic multi-ring polygon (`Region` in `src/derived/geo.rs`).
@immutable
class BuiChoroplethRegion {
  const BuiChoroplethRegion({required this.name, required this.rings});

  final String name;
  final List<List<(double, double)>> rings;
}

/// Map coordinate projection (`Projection` in `src/derived/geo.rs`).
enum BuiChoroplethProjection {
  equirectangular,
  mercator,
  plane;

  (double, double) apply((double, double) lonLat) {
    switch (this) {
      case BuiChoroplethProjection.equirectangular:
      case BuiChoroplethProjection.plane:
        return lonLat;
      case BuiChoroplethProjection.mercator:
        final latRad = lonLat.$2.clamp(-85.0, 85.0) * (math.pi / 180.0);
        final yDeg =
            math.log(math.tan(math.pi * 0.25 + latRad * 0.5)) *
            (180.0 / math.pi);
        return (lonLat.$1, yDeg);
    }
  }
}

/// Built-in map geometry generators ported from `examples/gallery/earth.rs`.
abstract final class BuiChoroplethMaps {
  static const List<(String, int, int)> usStateGrid51 = <(String, int, int)>[
    ('AK', 0, 0),
    ('ME', 11, 0),
    ('VT', 10, 1),
    ('NH', 11, 1),
    ('WA', 1, 2),
    ('ID', 2, 2),
    ('MT', 3, 2),
    ('ND', 4, 2),
    ('MN', 5, 2),
    ('IL', 6, 2),
    ('WI', 7, 2),
    ('MI', 8, 2),
    ('NY', 9, 2),
    ('RI', 10, 2),
    ('MA', 11, 2),
    ('OR', 1, 3),
    ('NV', 2, 3),
    ('WY', 3, 3),
    ('SD', 4, 3),
    ('IA', 5, 3),
    ('IN', 6, 3),
    ('OH', 7, 3),
    ('PA', 8, 3),
    ('NJ', 9, 3),
    ('CT', 10, 3),
    ('CA', 1, 4),
    ('UT', 2, 4),
    ('CO', 3, 4),
    ('NE', 4, 4),
    ('MO', 5, 4),
    ('KY', 6, 4),
    ('WV', 7, 4),
    ('VA', 8, 4),
    ('MD', 9, 4),
    ('DE', 10, 4),
    ('AZ', 2, 5),
    ('NM', 3, 5),
    ('KS', 4, 5),
    ('AR', 5, 5),
    ('TN', 6, 5),
    ('NC', 7, 5),
    ('SC', 8, 5),
    ('DC', 9, 5),
    ('OK', 4, 6),
    ('LA', 5, 6),
    ('MS', 6, 6),
    ('AL', 7, 6),
    ('GA', 8, 6),
    ('HI', 0, 7),
    ('TX', 4, 7),
    ('FL', 9, 7),
  ];

  /// Built-in 51-cell US states + DC tile grid (`Plane` coordinates).
  static List<BuiChoroplethRegion> usStateTiles({bool includeDc = true}) {
    return <BuiChoroplethRegion>[
      for (final cell in usStateGrid51)
        if (includeDc || cell.$1 != 'DC')
          () {
            final x = cell.$2.toDouble();
            final y = -cell.$3.toDouble();
            return BuiChoroplethRegion(
              name: cell.$1,
              rings: <List<(double, double)>>[
                <(double, double)>[
                  (x, y),
                  (x + 0.92, y),
                  (x + 0.92, y - 0.92),
                  (x, y - 0.92),
                ],
              ],
            );
          }(),
    ];
  }

  /// Pointy-top honeycomb district grid (`D01..Dnn`).
  static List<BuiChoroplethRegion> hexDistricts(int columns, int rows) {
    final sqrt3 = math.sqrt(3.0);
    final out = <BuiChoroplethRegion>[];
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        final x = c * sqrt3 + (r.isOdd ? sqrt3 * 0.5 : 0.0);
        final y = -r * 1.5;
        final corners = <(double, double)>[
          for (var k = 0; k < 6; k++)
            () {
              final angle = (math.pi / 3.0) * k + (math.pi / 6.0);
              return (x + math.cos(angle) * 0.97, y + math.sin(angle) * 0.97);
            }(),
        ];
        final idx = r * columns + c + 1;
        out.add(
          BuiChoroplethRegion(
            name: 'D${idx.toString().padLeft(2, "0")}',
            rings: <List<(double, double)>>[corners],
          ),
        );
      }
    }
    return out;
  }

  /// Irregular island coast & upland province polygons (`island()` in `earth.rs`).
  static List<BuiChoroplethRegion> islandProvinces({int sectors = 9}) {
    (double, double) edge(double angle, double scale) {
      final wobble =
          1.0 +
          0.18 * math.sin(angle * 3.0) +
          0.10 * math.cos(angle * 7.0 + 1.0);
      return (
        math.cos(angle) * wobble * scale * 1.4,
        math.sin(angle) * wobble * scale,
      );
    }

    final out = <BuiChoroplethRegion>[];
    for (var s = 0; s < sectors; s++) {
      final from = (math.pi * 2.0 * s) / sectors;
      final to = (math.pi * 2.0 * (s + 1)) / sectors;
      List<(double, double)> arc(double scale) => <(double, double)>[
        for (var step = 0; step <= 12; step++)
          edge(from + (to - from) * (step / 12.0), scale),
      ];
      final outer = <(double, double)>[...arc(1.0), ...arc(0.45).reversed];
      out.add(
        BuiChoroplethRegion(
          name: 'Coast ${s + 1}',
          rings: <List<(double, double)>>[outer],
        ),
      );
      final inner = <(double, double)>[...arc(0.45), const (0.0, 0.0)];
      out.add(
        BuiChoroplethRegion(
          name: 'Upland ${s + 1}',
          rings: <List<(double, double)>>[inner],
        ),
      );
    }
    return out;
  }

  /// World continent coastlines in `(longitude, latitude)` degrees.
  static List<BuiChoroplethRegion> worldContinents() {
    return const <BuiChoroplethRegion>[
      BuiChoroplethRegion(
        name: 'North America',
        rings: <List<(double, double)>>[
          <(double, double)>[
            (-168, 66),
            (-140, 70),
            (-110, 73),
            (-80, 72),
            (-56, 52),
            (-66, 44),
            (-76, 35),
            (-81, 25),
            (-90, 21),
            (-84, 9),
            (-98, 16),
            (-106, 23),
            (-117, 32),
            (-124, 48),
            (-148, 60),
            (-166, 60),
          ],
          <(double, double)>[
            (-52, 60),
            (-42, 60),
            (-20, 72),
            (-36, 82),
            (-60, 80),
            (-55, 68),
          ],
        ],
      ),
      BuiChoroplethRegion(
        name: 'South America',
        rings: <List<(double, double)>>[
          <(double, double)>[
            (-78, 9),
            (-62, 11),
            (-50, 1),
            (-35, -6),
            (-39, -18),
            (-48, -28),
            (-58, -38),
            (-68, -54),
            (-74, -52),
            (-72, -36),
            (-70, -18),
            (-81, -5),
          ],
        ],
      ),
      BuiChoroplethRegion(
        name: 'Europe',
        rings: <List<(double, double)>>[
          <(double, double)>[
            (-9, 37),
            (-9, 43),
            (-2, 44),
            (-5, 48),
            (4, 52),
            (8, 57),
            (5, 62),
            (16, 69),
            (30, 71),
            (48, 68),
            (56, 56),
            (42, 44),
            (28, 41),
            (23, 37),
            (15, 38),
            (12, 44),
            (4, 43),
            (-5, 36),
          ],
        ],
      ),
      BuiChoroplethRegion(
        name: 'Africa',
        rings: <List<(double, double)>>[
          <(double, double)>[
            (-17, 15),
            (-13, 28),
            (-5, 35),
            (10, 37),
            (32, 31),
            (43, 12),
            (51, 11),
            (40, -10),
            (35, -24),
            (26, -34),
            (18, -34),
            (14, -22),
            (12, -6),
            (9, 4),
            (-8, 5),
          ],
          <(double, double)>[(44, -25), (49, -13), (50, -19), (47, -25)],
        ],
      ),
      BuiChoroplethRegion(
        name: 'Asia',
        rings: <List<(double, double)>>[
          <(double, double)>[
            (36, 36),
            (44, 42),
            (56, 56),
            (60, 70),
            (100, 76),
            (140, 72),
            (170, 66),
            (155, 52),
            (142, 46),
            (130, 35),
            (122, 23),
            (108, 12),
            (102, 2),
            (96, 16),
            (88, 22),
            (78, 8),
            (68, 24),
            (56, 25),
            (48, 30),
            (38, 14),
            (34, 28),
          ],
        ],
      ),
      BuiChoroplethRegion(
        name: 'Oceania',
        rings: <List<(double, double)>>[
          <(double, double)>[
            (114, -22),
            (122, -16),
            (132, -12),
            (142, -11),
            (153, -26),
            (149, -38),
            (138, -35),
            (129, -32),
            (115, -34),
          ],
          <(double, double)>[(167, -46), (175, -37), (178, -39), (170, -46)],
        ],
      ),
      BuiChoroplethRegion(
        name: 'Antarctica',
        rings: <List<(double, double)>>[
          <(double, double)>[
            (-180, -84),
            (-180, -72),
            (-120, -73),
            (-60, -65),
            (-20, -72),
            (40, -68),
            (110, -67),
            (165, -72),
            (180, -74),
            (180, -84),
          ],
        ],
      ),
    ];
  }
}

/// Chart `#80` (`choropleth`): Region-shaded thematic map supporting
/// `Equirectangular`, `Mercator`, and `Plane` projections, missing-data neutral
/// fills, colorbar legend, and wheel/drag zoom.
class BuiChoropleth<T> extends StatelessWidget {
  const BuiChoropleth({
    super.key,
    required this.data,
    required this.regions,
    required this.name,
    required this.value,
    this.projection = BuiChoroplethProjection.equirectangular,
    this.scheme = BuiHeatmapScheme.blues,
    this.range,
    this.decimals,
    this.scaleBar = true,
    this.showTileLabels = false,
    this.tooltip = const BuiTooltipConfig.single(),
    this.zoom = BuiSceneZoomMode.wheelAndDrag,
    this.controller,
    this.semanticLabel = 'Choropleth',
  });

  final BuiDataset<T> data;
  final BuiDataset<BuiChoroplethRegion> regions;
  final String Function(T row) name;
  final double Function(T row) value;
  final BuiChoroplethProjection projection;
  final BuiHeatmapScheme scheme;
  final (double, double)? range;
  final int? decimals;
  final bool scaleBar;
  final bool showTileLabels;
  final BuiTooltipConfig tooltip;
  final BuiSceneZoomMode zoom;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  Widget _buildMap(List<T> rows, List<BuiChoroplethRegion> regionList) {
    if (regionList.isEmpty) {
      return const BuiChartEmptyState();
    }

    final valueMap = <String, double>{
      for (final item in rows) name(item): value(item),
    };

    final projected = <(String, List<List<(double, double)>>, double)>[];
    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    var left = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.infinity;
    var top = double.negativeInfinity;

    for (final reg in regionList) {
      final pRings = <List<(double, double)>>[];
      for (final ring in reg.rings) {
        final pRing = <(double, double)>[];
        for (final corner in ring) {
          final pt = projection.apply(corner);
          if (!pt.$1.isFinite || !pt.$2.isFinite) continue;
          pRing.add(pt);
          if (pt.$1 < left) left = pt.$1;
          if (pt.$1 > right) right = pt.$1;
          if (pt.$2 < bottom) bottom = pt.$2;
          if (pt.$2 > top) top = pt.$2;
        }
        if (pRing.length >= 3) {
          pRings.add(pRing);
        }
      }
      final v = valueMap[reg.name] ?? double.nan;
      if (v.isFinite) {
        if (v < minVal) minVal = v;
        if (v > maxVal) maxVal = v;
      }
      projected.add((reg.name, pRings, v));
    }

    if (left >= right || bottom >= top) {
      return const BuiChartEmptyState();
    }

    final resolvedRange =
        range ?? ((minVal <= maxVal) ? (minVal, maxVal) : const (0.0, 1.0));
    final valSpan = math.max(1e-12, resolvedRange.$2 - resolvedRange.$1);

    return BuiSceneView(
      semanticLabel: semanticLabel,
      semanticSummary:
          '${regionList.length} map regions, ${valueMap.length} matched values (${projection.name})',
      tooltip: tooltip,
      zoom: zoom,
      controller: controller,
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final isDark = frame.chartTheme.isDark;
        final rightInset = scaleBar ? 56.0 : 8.0;
        final area = BuiSceneArea.inset(frame.width, frame.height, (
          8.0,
          8.0,
          rightInset,
          8.0,
        ));

        final k = math.min(
          area.width / (right - left),
          area.height / (top - bottom),
        );
        final ox = area.left + (area.width - (right - left) * k) * 0.5;
        final oy = area.top + (area.height - (top - bottom) * k) * 0.5;

        Offset mapAt((double, double) pt) =>
            Offset((pt.$1 - left) * k + ox, (top - pt.$2) * k + oy);

        for (final entry in projected) {
          final (regName, rings, regVal) = entry;
          final filled = regVal.isFinite;
          final fillColor = filled
              ? scheme.sample(
                  ((regVal - resolvedRange.$1) / valSpan).clamp(0.0, 1.0),
                  dark: isDark,
                )
              : frame.ink.rule;
          final formattedVal = filled
              ? (decimals != null
                    ? BuiChartFormat.fixed(regVal, decimals!)
                    : BuiChartFormat.trimmed(regVal))
              : 'No data';

          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: regName,
              accent: filled ? fillColor : null,
              rows: <(Color?, String, String)>[(null, 'Value', formattedVal)],
            ),
          );

          for (final ring in rings) {
            final pts = <Offset>[for (final c in ring) mapAt(c)];
            scene.shapes.add(
              BuiSceneShape.filled(
                pts,
                fillColor,
                tip: tip,
              ).outlined(frame.ink.background, 0.8),
            );
            if (showTileLabels && regName.length <= 4 && pts.length >= 3) {
              var cx = 0.0;
              var cy = 0.0;
              for (final p in pts) {
                cx += p.dx;
                cy += p.dy;
              }
              cx /= pts.length;
              cy /= pts.length;
              final b = BuiSceneShape.filled(pts, fillColor).bounds;
              if (b.width >= 18.0 && b.height >= 14.0) {
                scene.addLabel(
                  regName,
                  Offset(cx, cy - 4.5),
                  align: TextAlign.center,
                  size: 8.5,
                  color: filled
                      ? BuiChartColorMath.contrastingText(fillColor)
                      : frame.ink.muted,
                );
              }
            }
          }
        }

        if (scaleBar && frame.height > 54.0) {
          final barLeft = math.max(0.0, frame.width - 46.0);
          scene.addScaleBar(
            (double t) => scheme.sample(t, dark: isDark),
            resolvedRange,
            BuiSceneArea(
              left: barLeft,
              top: 24.0,
              right: barLeft + 12.0,
              bottom: frame.height - 24.0,
            ),
            frame.ink,
          );
        }

        return scene;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dataListenable = data.listenable;
    final regionListenable = regions.listenable;
    if (dataListenable == null && regionListenable == null) {
      return _buildMap(data.rows, regions.rows);
    }
    final merged = Listenable.merge(<Listenable?>[
      dataListenable,
      regionListenable,
    ]);
    return ListenableBuilder(
      listenable: merged,
      builder: (BuildContext context, _) => _buildMap(data.rows, regions.rows),
    );
  }
}
