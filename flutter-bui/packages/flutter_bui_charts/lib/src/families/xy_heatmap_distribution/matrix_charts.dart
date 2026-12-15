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
import 'heatmap.dart';

/// Native 100% Dart/Flutter port of `<Spectrogram>` (`src/derived/matrix.rs`).
///
/// Computes a Hann-windowed short-time Fourier transform (STFT) using an
/// in-place radix-2 Cooley–Tukey FFT, converts bin power to decibels
/// (`10 * log10(power + 1e-12)`), and renders the time–frequency matrix via
/// [BuiHeatmap].
class BuiSpectrogram<T> extends StatefulWidget {
  const BuiSpectrogram({
    super.key,
    required this.data,
    required this.x,
    required this.value,
    this.windowSize = 256,
    this.overlap = 0.5,
    this.scheme = BuiHeatmapScheme.magma,
    this.xAxis,
    this.yAxis,
    this.tooltip = const BuiHeatmapTooltip.single(),
    this.legend = const BuiHeatmapLegend.shown(),
    this.semanticLabel = 'Spectrogram',
  });

  final BuiDataset<T> data;
  final double Function(T row) x;
  final double Function(T row) value;
  final int windowSize;
  final double overlap;
  final BuiHeatmapScheme scheme;
  final BuiAxisConfig? xAxis;
  final BuiAxisConfig? yAxis;
  final BuiHeatmapTooltip tooltip;
  final BuiHeatmapLegend legend;
  final String semanticLabel;

  /// In-place radix-2 Cooley–Tukey FFT (`fft` in `addons/bui-charts/src/derived/matrix.rs`).
  static void radix2Fft(List<double> re, List<double> im) {
    final size = re.length;
    if (size <= 1) return;
    var target = 0;
    for (var index = 1; index < size; index++) {
      var bit = size >> 1;
      while ((target & bit) != 0) {
        target ^= bit;
        bit >>= 1;
      }
      target |= bit;
      if (index < target) {
        final tmpR = re[index];
        re[index] = re[target];
        re[target] = tmpR;
        final tmpI = im[index];
        im[index] = im[target];
        im[target] = tmpI;
      }
    }

    var length = 2;
    while (length <= size) {
      final angle = -2.0 * math.pi / length;
      final half = length >> 1;
      for (var start = 0; start < size; start += length) {
        for (var offset = 0; offset < half; offset++) {
          final theta = angle * offset;
          final cosVal = math.cos(theta);
          final sinVal = math.sin(theta);
          final a = start + offset;
          final b = a + half;
          final tr = re[b] * cosVal - im[b] * sinVal;
          final ti = re[b] * sinVal + im[b] * cosVal;
          re[b] = re[a] - tr;
          im[b] = im[a] - ti;
          re[a] += tr;
          im[a] += ti;
        }
      }
      length <<= 1;
    }
  }

  static int _nextPowerOfTwo(int v) {
    var p = 8;
    while (p < v && p < 65536) {
      p <<= 1;
    }
    return p;
  }

  @override
  State<BuiSpectrogram<T>> createState() => _BuiSpectrogramState<T>();
}

class _BuiSpectrogramState<T> extends State<BuiSpectrogram<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiSpectrogram<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.data.rows;
    if (rows.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final size = BuiSpectrogram._nextPowerOfTwo(math.max(8, widget.windowSize));
    final effOverlap = widget.overlap.clamp(0.0, 0.95);

    final times = List<double>.generate(
      rows.length,
      (int i) => widget.x(rows[i]),
    );
    final samples = List<double>.generate(rows.length, (int i) {
      final s = widget.value(rows[i]);
      return s.isFinite ? s : 0.0;
    });

    if (samples.length < size) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final gaps = <double>[];
    for (var i = 0; i < times.length - 1; i++) {
      final gap = times[i + 1] - times[i];
      if (gap.isFinite && gap > 0.0) gaps.add(gap);
    }
    gaps.sort();
    final step = gaps.isNotEmpty ? gaps[gaps.length ~/ 2] : 1.0;
    final rate = 1.0 / step;
    final hop = math.max(1, (size * (1.0 - effOverlap)).floor());

    final hann = List<double>.generate(
      size,
      (int idx) => 0.5 - 0.5 * math.cos(2.0 * math.pi * idx / (size - 1)),
    );
    final re = List<double>.filled(size, 0.0);
    final im = List<double>.filled(size, 0.0);
    final cells = <List<double>>[];

    final halfBins = size ~/ 2;
    final freqStep = rate / size;

    var start = 0;
    while (start + size <= samples.length) {
      for (var i = 0; i < size; i++) {
        re[i] = samples[start + i] * hann[i];
        im[i] = 0.0;
      }
      BuiSpectrogram.radix2Fft(re, im);
      final fromT = times[start];
      final toT = fromT + hop * step;
      for (var bin = 0; bin < halfBins; bin++) {
        final power = (re[bin] * re[bin] + im[bin] * im[bin]) / size;
        final db = 10.0 * (math.log(power + 1e-12) / math.ln10);
        final freq = bin * freqStep;
        cells.add(<double>[fromT, freq, db, toT, freq + freqStep]);
      }
      start += hop;
    }

    return BuiHeatmap<List<double>>(
      data: BuiDataset.list(cells),
      x: (List<double> r) => r[0],
      y: (List<double> r) => r[1],
      value: (List<double> r) => r[2],
      xEnd: (List<double> r) => r[3],
      yEnd: (List<double> r) => r[4],
      color: BuiHeatmapColor.scheme(widget.scheme),
      xAxis: widget.xAxis ?? const BuiAxisConfig(label: 'Time (s)'),
      yAxis: widget.yAxis ?? const BuiAxisConfig(label: 'Frequency (Hz)'),
      cellDecimals: 1,
      tooltip: widget.tooltip,
      legend: widget.legend,
      semanticLabel: widget.semanticLabel,
    );
  }
}

/// Native 100% Dart/Flutter port of `<AttentionMap>` (`src/derived/matrix.rs`).
///
/// Renders self-attention or cross-attention `Query × Key` token weight
/// matrices over [BuiHeatmap] with automatic in-cell decimals up to 12 columns.
class BuiAttentionMap extends StatelessWidget {
  const BuiAttentionMap({
    super.key,
    required this.tokens,
    this.queries,
    required this.weights,
    this.scheme = BuiHeatmapScheme.blues,
    this.showValues,
    this.tooltip = const BuiHeatmapTooltip.single(),
    this.legend = const BuiHeatmapLegend.shown(),
    this.semanticLabel = 'Attention Map',
  });

  final List<String> tokens;
  final List<String>? queries;
  final List<double> weights;
  final BuiHeatmapScheme scheme;
  final bool? showValues;
  final BuiHeatmapTooltip tooltip;
  final BuiHeatmapLegend legend;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effQueries = queries ?? tokens;
    final cols = tokens.length;
    final lines = effQueries.length;
    if (cols == 0 || lines == 0 || weights.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final cells = <List<double>>[];
    for (var line = 0; line < lines; line++) {
      for (var col = 0; col < cols; col++) {
        final idx = line * cols + col;
        final w = idx < weights.length ? weights[idx] : double.nan;
        cells.add(<double>[col - 0.5, line - 0.5, w, col + 0.5, line + 0.5]);
      }
    }

    final xAxis = BuiAxisConfig.categorical(tokens, label: 'Key');
    final yAxis = BuiAxisConfig.categorical(
      effQueries,
      label: 'Query',
      reverse: true,
    );
    final visibility = (showValues ?? (cols <= 12))
        ? BuiVisibilityMode.auto
        : BuiVisibilityMode.never;

    return BuiHeatmap<List<double>>(
      data: BuiDataset.list(cells),
      x: (List<double> r) => r[0],
      y: (List<double> r) => r[1],
      value: (List<double> r) => r[2],
      xEnd: (List<double> r) => r[3],
      yEnd: (List<double> r) => r[4],
      color: BuiHeatmapColor.scheme(scheme),
      xAxis: xAxis,
      yAxis: yAxis,
      showValue: visibility,
      cellDecimals: 2,
      cellGap: 1.0,
      tooltip: tooltip,
      legend: legend,
      semanticLabel: semanticLabel,
    );
  }
}

/// Native 100% Dart/Flutter port of `<Waffle>` (`src/derived/matrix.rs`).
///
/// Apportions `rows × columns` unit cells across categories via Hamilton's
/// largest-remainder method (`apportion`), supporting interactive legends,
/// hover tooltips, and `Semantics`.
class BuiWaffle<T> extends StatefulWidget {
  const BuiWaffle({
    super.key,
    required this.data,
    required this.name,
    required this.value,
    this.rows = 10,
    this.columns = 10,
    this.gap = 0.12,
    this.legend = const BuiLegendConfig.list(),
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Waffle',
  });

  final BuiDataset<T> data;
  final String Function(T row) name;
  final double Function(T row) value;
  final int rows;
  final int columns;
  final double gap;
  final BuiLegendConfig legend;
  final BuiTooltipConfig tooltip;
  final BuiChartInteractionController? controller;
  final String semanticLabel;

  /// Largest-remainder Hamilton apportionment (`apportion` in `matrix.rs`).
  static List<int> apportion(List<double> values, int totalCells) {
    if (values.isEmpty || totalCells <= 0) {
      return List<int>.filled(values.length, 0);
    }
    var total = 0.0;
    for (final v in values) {
      if (v.isFinite && v > 0.0) total += v;
    }
    if (total <= 0.0) {
      return List<int>.filled(values.length, 0);
    }

    final exact = <double>[
      for (final v in values)
        (v.isFinite && v > 0.0) ? (v / total) * totalCells : 0.0,
    ];
    final counts = <int>[for (final s in exact) s.floor()];
    final used = counts.fold<int>(0, (int a, int b) => a + b);
    var rest = math.max(0, totalCells - used);

    final order = List<int>.generate(values.length, (int i) => i)
      ..sort((int a, int b) {
        final remA = exact[a] - exact[a].floorToDouble();
        final remB = exact[b] - exact[b].floorToDouble();
        return remB.compareTo(remA);
      });

    for (final idx in order) {
      if (rest == 0) break;
      if (exact[idx] > 0.0) {
        counts[idx] += 1;
        rest -= 1;
      }
    }
    return counts;
  }

  @override
  State<BuiWaffle<T>> createState() => _BuiWaffleState<T>();
}

class _BuiWaffleState<T> extends State<BuiWaffle<T>> {
  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiWaffle<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.data.rows;
    if (items.isEmpty) {
      return const BuiChartEmptyState(message: 'No data');
    }

    final gridRows = math.max(1, widget.rows);
    final gridCols = math.max(1, widget.columns);
    final totalCells = gridRows * gridCols;
    final spacing = widget.gap.clamp(0.0, 0.9);

    final names = List<String>.generate(
      items.length,
      (int i) => widget.name(items[i]),
    );
    final rawValues = List<double>.generate(
      items.length,
      (int i) => widget.value(items[i]),
    );

    final effLegend = (widget.legend.isOnRight && widget.legend.width == null)
        ? BuiLegendConfig(
            mode: widget.legend.mode,
            placement: widget.legend.placement,
            calcs: widget.legend.calcs,
            sortBy: widget.legend.sortBy,
            sortDesc: widget.legend.sortDesc,
            width: widget.legend.mode == BuiLegendMode.table ? 200.0 : 136.0,
            limit: widget.legend.limit,
            wrap: widget.legend.wrap,
          )
        : widget.legend;

    return BuiSceneView(
      groups: names,
      legend: effLegend,
      tooltip: widget.tooltip,
      controller: widget.controller,
      semanticLabel: widget.semanticLabel,
      semanticSummary: '$totalCells cells across ${names.length} shares',
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final pad = 6.0 * frame.ink.metrics.scale;
        final area = BuiSceneArea.inset(frame.width, frame.height, (
          pad,
          pad,
          pad,
          pad,
        ));

        final visibleValues = <double>[
          for (var i = 0; i < rawValues.length; i++)
            frame.hidden.contains(i) ? 0.0 : rawValues[i],
        ];
        var sumVisible = 0.0;
        for (final v in visibleValues) {
          if (v.isFinite && v > 0.0) sumVisible += v;
        }
        final counts = BuiWaffle.apportion(visibleValues, totalCells);

        final tipIndices = List<int?>.filled(names.length, null);
        for (var i = 0; i < names.length; i++) {
          if (frame.hidden.contains(i)) continue;
          final sharePct = sumVisible > 0.0 && visibleValues[i] > 0.0
              ? (visibleValues[i] / sumVisible) * 100.0
              : 0.0;
          final color = frame.ink.colors.series(i);
          tipIndices[i] = scene.addNote(
            BuiSceneNote.simple(
              title: names[i],
              accent: color,
              rows: <(Color?, String, String)>[
                (color, 'Value', BuiChartFormat.trimmed(rawValues[i])),
                (null, 'Cells', '${counts[i]} / $totalCells'),
                (null, 'Share', '${BuiChartFormat.fixed(sharePct, 1)}%'),
              ],
            ),
          );
        }

        final cellAssignments = <int?>[];
        for (var i = 0; i < counts.length; i++) {
          for (var c = 0; c < counts[i]; c++) {
            cellAssignments.add(i);
          }
        }
        while (cellAssignments.length < totalCells) {
          cellAssignments.add(null);
        }

        final stepX = area.width / gridCols;
        final stepY = area.height / gridRows;
        final cellW = math.max(1.0, stepX * (1.0 - spacing));
        final cellH = math.max(1.0, stepY * (1.0 - spacing));
        final offsetX = (stepX - cellW) * 0.5;
        final offsetY = (stepY - cellH) * 0.5;

        for (var r = 0; r < gridRows; r++) {
          for (var c = 0; c < gridCols; c++) {
            final slot = r * gridCols + c;
            final catIdx = cellAssignments[slot];
            final x = area.left + c * stepX + offsetX;
            final y = area.top + r * stepY + offsetY;
            if (catIdx == null) {
              scene.shapes.add(
                BuiSceneShape.filled(
                  BuiSceneGeom.rect(x, y, cellW, cellH),
                  frame.ink.frame.muted,
                ),
              );
            } else {
              scene.shapes.add(
                BuiSceneShape.filled(
                  BuiSceneGeom.rect(x, y, cellW, cellH),
                  frame.ink.colors.series(catIdx),
                  tip: tipIndices[catIdx],
                ),
              );
            }
          }
        }

        return scene;
      },
    );
  }
}
