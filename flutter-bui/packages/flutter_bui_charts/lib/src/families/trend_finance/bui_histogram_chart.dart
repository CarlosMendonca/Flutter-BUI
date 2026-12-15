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
import 'bui_trend_engine.dart';
import 'bui_trend_options.dart';

/// Derived chart `#9`: `<Histogram>` (`BuiHistogramChart` — named to avoid
/// colliding with `flutter_bui`'s `BuiHistogram` image scope).
///
/// Ports 1:1 binning math from `addons/bui-charts/src/histogram/{mod,buckets}.rs`.
class BuiHistogramChart<T> extends StatelessWidget {
  const BuiHistogramChart({
    super.key,
    required this.data,
    this.series = const <BuiHistogramSeriesSpec<Never>>[],
    this.xMin,
    this.xMax,
    this.bucketCount = 30,
    this.bucketSize,
    this.bucketOffset = 0.0,
    this.combine = false,
    this.fillOpacity = 0.8,
    this.gradient = BuiTrendGradientMode.none,
    this.lineWidth = 1.0,
    this.stacking = const BuiTrendStacking.none(),
    this.hideFrom = BuiHideFrom.none,
    this.thresholds,
    this.scheme,
    this.xAxis = const BuiAxisConfig(),
    this.yAxis = const BuiAxisConfig(),
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Histogram chart',
  });

  static const List<double> _kBucketSizes = <double>[
    1e-9,
    2e-9,
    2.5e-9,
    4e-9,
    5e-9,
    1e-8,
    2e-8,
    2.5e-8,
    4e-8,
    5e-8,
    1e-7,
    2e-7,
    2.5e-7,
    4e-7,
    5e-7,
    1e-6,
    2e-6,
    2.5e-6,
    4e-6,
    5e-6,
    1e-5,
    2e-5,
    2.5e-5,
    4e-5,
    5e-5,
    1e-4,
    2e-4,
    2.5e-4,
    4e-4,
    5e-4,
    1e-3,
    2e-3,
    2.5e-3,
    4e-3,
    5e-3,
    1e-2,
    2e-2,
    2.5e-2,
    4e-2,
    5e-2,
    1e-1,
    2e-1,
    2.5e-1,
    4e-1,
    5e-1,
    1.0,
    2.0,
    4.0,
    5.0,
    1e1,
    2e1,
    2.5e1,
    4e1,
    5e1,
    1e2,
    2e2,
    2.5e2,
    4e2,
    5e2,
    1e3,
    2e3,
    2.5e3,
    4e3,
    5e3,
    1e4,
    2e4,
    2.5e4,
    4e4,
    5e4,
    1e5,
    2e5,
    2.5e5,
    4e5,
    5e5,
    1e6,
    2e6,
    2.5e6,
    4e6,
    5e6,
    1e7,
    2e7,
    2.5e7,
    4e7,
    5e7,
    1e8,
    2e8,
    2.5e8,
    4e8,
    5e8,
    1e9,
    2e9,
    2.5e9,
    4e9,
    5e9,
  ];

  final BuiDataset<T> data;
  final List<BuiHistogramSeriesSpec<T>> series;
  final double Function(T row)? xMin;
  final double Function(T row)? xMax;
  final int bucketCount;
  final double? bucketSize;
  final double bucketOffset;
  final bool combine;
  final double fillOpacity;
  final BuiTrendGradientMode gradient;
  final double lineWidth;
  final BuiTrendStacking stacking;
  final BuiHideFrom hideFrom;
  final BuiThresholds? thresholds;
  final BuiChartColorRamp? scheme;
  final BuiAxisConfig xAxis;
  final BuiAxisConfig yAxis;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Rounds [value] to [decimals] decimal places (`buckets::round`).
  static double roundDecimals(double value, int decimals) {
    final p = math.pow(10.0, decimals).toDouble();
    return (value * p).roundToDouble() / p;
  }

  /// Picks canonical bucket size from the 94-step ladder (`buckets::auto_size`).
  static double autoBucketSize(List<double> sorted, int targetCount) {
    if (sorted.isEmpty) return 1.0;
    final first = sorted.first;
    final last = sorted.last;
    var smallest = 1.0;
    if (sorted.length > 1) {
      smallest = double.infinity;
      for (var i = 0; i + 1 < sorted.length; i++) {
        final d = sorted[i + 1] - sorted[i];
        if (d > 0.0 && d < smallest) smallest = d;
      }
      if (!smallest.isFinite) smallest = 1.0;
    }
    final target = (last - first) / math.max(1, targetCount);
    for (final candidate in _kBucketSizes) {
      if (target < candidate && candidate >= smallest) {
        return candidate;
      }
    }
    return 1.0;
  }

  /// Computes lower bucket edge (`buckets::start`).
  static double bucketStart(double value, double size, double offset) =>
      roundDecimals(
        ((value - offset) / size).floorToDouble() * size + offset,
        9,
      );

  /// Computes decimal precision implied by [size] (`buckets::decimals`).
  static int bucketDecimals(double size) {
    final text = BuiChartFormat.trimmed(size);
    final dot = text.indexOf('.');
    return dot < 0 ? 0 : (text.length - dot - 1);
  }

  /// Counts raw values per bucket across [seriesValues] (`buckets::count`).
  static List<List<double>> countBuckets(
    List<List<double>> seriesValues,
    double size,
    double offset,
    bool combine,
  ) {
    final keyed = <(double, int)>[];
    for (var sIdx = 0; sIdx < seriesValues.length; sIdx++) {
      for (final v in seriesValues[sIdx]) {
        if (v.isFinite) {
          keyed.add((bucketStart(v, size, offset), sIdx));
        }
      }
    }
    keyed.sort((a, b) => a.$1.compareTo(b.$1));
    final width = combine ? 1 : seriesValues.length;
    final rows = <List<double>>[];
    for (final entry in keyed) {
      final b = entry.$1;
      final idx = entry.$2;
      if (rows.isEmpty || (rows.last[0] - b).abs() > 1e-12) {
        final row = List<double>.filled(width + 2, 0.0);
        row[0] = b;
        row[1] = b + size;
        rows.add(row);
      }
      rows.last[2 + (combine ? 0 : idx)] += 1.0;
    }
    return rows;
  }

  /// Builds rows from pre-counted bucket edges (`buckets::counted`).
  static List<List<double>> countedBuckets(
    List<double> starts,
    List<double> ends,
    List<List<double>> counts,
    bool combine,
  ) {
    double guess(List<double> edges) =>
        edges.length >= 2 ? roundDecimals(edges[1] - edges[0], 6) : 1.0;

    final width = combine ? 1 : counts.length;
    final maxLen = math.max(starts.length, ends.length);
    final out = <List<double>>[];
    for (var i = 0; i < maxLen; i++) {
      final hasLow = i < starts.length;
      final hasHigh = i < ends.length;
      if (!hasLow && !hasHigh) continue;
      final low = hasLow ? starts[i] : (ends[i] - guess(ends));
      final high = hasHigh ? ends[i] : (starts[i] + guess(starts));
      if (!low.isFinite || !high.isFinite) continue;
      final row = List<double>.filled(width + 2, 0.0);
      row[0] = low;
      row[1] = high;
      for (var s = 0; s < counts.length; s++) {
        final raw = i < counts[s].length ? counts[s][i] : 0.0;
        row[2 + (combine ? 0 : s)] += raw.isFinite ? raw : 0.0;
      }
      out.add(row);
    }
    return out;
  }

  Widget _buildFromRows(List<T> rows, BuiDataFrame? schema) {
    var effMin = xMin;
    var effMax = xMax;
    var effSeries = series;

    if (effSeries.isEmpty && schema != null && schema.names.isNotEmpty) {
      final lowIdx = schema.indexOfField('xMin');
      final highIdx = schema.indexOfField('xMax');
      if (effMin == null && effMax == null) {
        if (lowIdx != null) {
          effMin = (T r) {
            final list = r as List<double>;
            return lowIdx < list.length ? list[lowIdx] : double.nan;
          };
        }
        if (highIdx != null) {
          effMax = (T r) {
            final list = r as List<double>;
            return highIdx < list.length ? list[highIdx] : double.nan;
          };
        }
      }
      effSeries = <BuiHistogramSeriesSpec<T>>[
        for (var c = 0; c < schema.names.length; c++)
          if (c != lowIdx && c != highIdx)
            () {
              final colIdx = c;
              return BuiHistogramSeriesSpec<T>(
                name: schema.names[colIdx],
                value: (T r) {
                  final list = r as List<double>;
                  return colIdx < list.length ? list[colIdx] : double.nan;
                },
              );
            }(),
      ];
    }

    if (effSeries.isEmpty || rows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final seriesColumns = <List<double>>[
      for (final s in effSeries) <double>[for (final r in rows) s.value(r)],
    ];

    late final List<List<double>> bucketRows;
    late final double resolvedSize;

    if (effMin != null || effMax != null) {
      final starts = effMin != null
          ? <double>[for (final r in rows) effMin(r)]
          : const <double>[];
      final ends = effMax != null
          ? <double>[for (final r in rows) effMax(r)]
          : const <double>[];
      bucketRows = countedBuckets(starts, ends, seriesColumns, combine);
      resolvedSize = bucketRows.isNotEmpty
          ? (bucketRows.first[1] - bucketRows.first[0])
          : 1.0;
    } else {
      final finiteColumns = <List<double>>[
        for (final col in seriesColumns)
          <double>[
            for (final v in col)
              if (v.isFinite) v,
          ],
      ];
      if (bucketSize != null && bucketSize! > 0.0) {
        resolvedSize = bucketSize!;
      } else {
        final allSorted = <double>[for (final col in finiteColumns) ...col]
          ..sort();
        resolvedSize = autoBucketSize(allSorted, math.max(1, bucketCount));
      }
      bucketRows = countBuckets(
        finiteColumns,
        resolvedSize,
        bucketOffset,
        combine,
      );
    }

    if (bucketRows.isEmpty) {
      return const BuiChartEmptyState();
    }

    final defaultStyle = BuiResolvedTrendStyle(
      drawStyle: BuiTrendDrawStyle.bars,
      showPoints: BuiPointsMode.never,
      fillOpacity: fillOpacity,
      gradient: gradient,
      lineWidth: lineWidth,
      stacking: stacking,
      hideFrom: hideFrom,
    );

    final fields = combine
        ? <BuiInternalTrendField<List<double>>>[
            BuiInternalTrendField<List<double>>(
              name: 'Count',
              y: (List<double> r) => r[2],
              style: defaultStyle,
            ),
          ]
        : <BuiInternalTrendField<List<double>>>[
            for (var i = 0; i < effSeries.length; i++)
              () {
                final s = effSeries[i];
                final col = i + 2;
                return BuiInternalTrendField<List<double>>(
                  name: s.name ?? 'Series ${i + 1}',
                  color: s.color,
                  y: (List<double> r) => col < r.length ? r[col] : 0.0,
                  style: defaultStyle.copyWith(
                    fillOpacity: s.fillOpacity,
                    lineWidth: s.lineWidth,
                    gradient: s.gradient,
                    hideFrom: s.hideFrom,
                  ),
                );
              }(),
          ];

    final resolvedXAxis = (xAxis.decimals == null && xAxis.format == null)
        ? xAxis.copyWith(decimals: bucketDecimals(resolvedSize))
        : xAxis;
    final resolvedYAxis = yAxis.softMin == null
        ? yAxis.copyWith(softMin: 0.0)
        : yAxis;

    return BuiTrendEngineWidget<List<double>>(
      data: BuiDataset<List<double>>.list(bucketRows),
      x: (List<double> r) => r[0],
      ends: (List<double> r) => r[1],
      fields: fields,
      defaultStyle: defaultStyle,
      xAxis: resolvedXAxis,
      yAxis: resolvedYAxis,
      thresholds: thresholds,
      scheme: scheme,
      legend: legend,
      tooltip: tooltip,
      controller: controller,
      semanticLabel: semanticLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data.listenable != null) {
      return ListenableBuilder(
        listenable: data.listenable!,
        builder: (BuildContext context, _) =>
            _buildFromRows(data.rows, data.frameSchema),
      );
    }
    return _buildFromRows(data.rows, data.frameSchema);
  }
}
