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

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';
import 'bui_gauge_options.dart';

/// Color application mode for [BuiStat] tiles (`StatColorMode` in `stat/options.rs`).
enum BuiStatColorMode {
  /// Tints only the headline value text and sparkline.
  value,

  /// Fills the tile with a subtle shifted gradient in the value's color.
  background,

  /// Fills the tile with a solid color block and high-contrast foreground text.
  backgroundSolid,

  /// Uses standard neutral foreground text without threshold tinting.
  none,
}

/// Embedded sparkline mode for [BuiStat] tiles (`GraphMode` in `stat/options.rs`).
enum BuiStatGraphMode {
  /// Sparkline stroke with translucent area fill underneath.
  area,

  /// Sparkline stroke only without fill.
  line,

  /// Hides the sparkline.
  none,
}

/// Horizontal text alignment inside [BuiStat] tiles (`JustifyMode`).
enum BuiStatJustifyMode { auto, center }

/// Polarity rule for [BuiStat] percent-change badges (`PercentChangeColor`).
enum BuiPercentChangeColor {
  /// Positive changes are green (`good`), negative changes are red (`bad`).
  standard,

  /// Positive changes are red (`bad`), negative changes are green (`good`).
  inverted,

  /// Uses the same color as the primary value text.
  sameAsValue,
}

/// `#11` `stat` (`<Stat>`) — big-number KPI tiles with responsive typography,
/// percent-change arrows, value mappings, background tinting, and sparklines.
///
/// Ported 1:1 from `addons/bui-charts/src/stat/`.
class BuiStat<T> extends StatefulWidget {
  /// Creates one or more responsive big-number KPI stat tiles from [data].
  const BuiStat({
    super.key,
    required this.data,
    this.name,
    this.value,
    this.x,
    this.xField,
    this.reduce = BuiGaugeReduce.last,
    this.fields,
    this.colorMode = BuiStatColorMode.value,
    this.graphMode = BuiStatGraphMode.area,
    this.justifyMode = BuiStatJustifyMode.auto,
    this.textMode = BuiGaugeTextMode.auto,
    this.orientation = BuiBarOrientation.auto,
    this.wideLayout = true,
    this.showPercentChange = false,
    this.percentChangeColor = BuiPercentChangeColor.standard,
    this.titleSize,
    this.valueSize,
    this.percentSize,
    this.min,
    this.max,
    this.thresholds,
    this.color = const BuiGaugeColor.thresholds(),
    this.mappings,
    this.format,
    this.decimals,
    this.tooltip = const BuiTooltipConfig.single(),
    this.controller,
    this.semanticLabel = 'Stat',
  });

  /// Dataset supplying rows or time-series columns for each KPI tile.
  final BuiDataset<T> data;

  /// Accessor returning the display title for each row.
  final String Function(T row)? name;

  /// Accessor returning the numeric value for each row.
  final double Function(T row)? value;

  /// Optional X-axis accessor ordering sparkline history samples.
  final double Function(T row)? x;

  /// Optional column name used as the X axis when reading a `BuiDataFrame`.
  final String? xField;

  /// Reduction applied to series columns (`last`, `mean`, `max`, etc.).
  final BuiGaugeReduce reduce;

  /// Optional list of frame column names to render as separate tiles.
  final List<String>? fields;

  /// Controls whether threshold color styles the value text, background, or none.
  final BuiStatColorMode colorMode;

  /// Controls whether a background sparkline area is painted (`area` or `none`).
  final BuiStatGraphMode graphMode;

  /// Text alignment inside each tile (`auto` or `center`).
  final BuiStatJustifyMode justifyMode;

  /// Controls which text elements (title, value, or both) are rendered.
  final BuiGaugeTextMode textMode;

  /// Multi-tile grid orientation (`auto`, `horizontal`, or `vertical`).
  final BuiBarOrientation orientation;

  /// Places title and value side-by-side in wide single-row layouts when `true`.
  final bool wideLayout;

  /// Displays a delta percentage indicator comparing first and last samples.
  final bool showPercentChange;

  /// Color semantics (`standard` vs `inverted`) for the percent-change badge.
  final BuiPercentChangeColor percentChangeColor;

  /// Explicit font size in logical pixels for tile titles (`null` auto-fits).
  final double? titleSize;

  /// Explicit font size in logical pixels for tile values (`null` auto-fits).
  final double? valueSize;

  /// Explicit font size in logical pixels for percent-change text (`null` auto-fits).
  final double? percentSize;

  /// Optional explicit lower bound for percentage thresholds and sparklines.
  final double? min;

  /// Optional explicit upper bound for percentage thresholds and sparklines.
  final double? max;

  /// Stepped threshold bands determining tile text or background color.
  final BuiThresholds? thresholds;

  /// Coloring mode (`thresholds`, `scheme`, `palette`, or `fixed`).
  final BuiGaugeColor color;

  /// Value-to-text/color mappings overriding raw numeric readouts.
  final BuiValueMappings? mappings;

  /// Custom formatter applied to displayed values and tooltip entries.
  final String Function(double value)? format;

  /// Fixed decimal precision used by the default formatter.
  final int? decimals;

  /// Hover tooltip configuration.
  final BuiTooltipConfig tooltip;

  /// Optional external interaction controller.
  final BuiChartInteractionController? controller;

  /// Screen-reader label announced for the stat widget.
  final String semanticLabel;

  @override
  State<BuiStat<T>> createState() => _BuiStatState<T>();
}

class _BuiStatState<T> extends State<BuiStat<T>> {
  BuiChartInteractionController? _ownedController;

  BuiChartInteractionController get _controller =>
      widget.controller ??
      (_ownedController ??= BuiChartInteractionController());

  @override
  void initState() {
    super.initState();
    widget.data.listenable?.addListener(_onDataChanged);
  }

  @override
  void didUpdateWidget(BuiStat<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.listenable != widget.data.listenable) {
      oldWidget.data.listenable?.removeListener(_onDataChanged);
      widget.data.listenable?.addListener(_onDataChanged);
    }
    if (widget.controller != null && _ownedController != null) {
      _ownedController!.dispose();
      _ownedController = null;
    }
  }

  @override
  void dispose() {
    widget.data.listenable?.removeListener(_onDataChanged);
    _ownedController?.dispose();
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  BuiTooltipPayload _buildTileTooltip({
    required Offset anchor,
    required Size viewport,
    required int index,
    required BuiSingleStatItem item,
    required String displayText,
    required Color resolvedColor,
  }) {
    final rows = <BuiTooltipRow>[
      BuiTooltipRow(
        color: resolvedColor,
        label: item.name.isEmpty ? 'Value' : item.name,
        value: displayText,
        numericValue: item.value,
      ),
      if (widget.showPercentChange && item.change != null)
        BuiTooltipRow(
          label: 'Change',
          value: BuiSingleStatEngine.formatPercentChange(item.change!),
          numericValue: item.change,
        ),
    ];
    return BuiTooltipPayload(
      localAnchor: anchor,
      viewportSize: viewport,
      title: item.name.isEmpty ? 'Stat ${index + 1}' : item.name,
      accentColor: resolvedColor,
      rows: rows,
    );
  }

  @override
  Widget build(BuildContext context) {
    final values = BuiSingleStatEngine.extract<T>(
      data: widget.data,
      name: widget.name,
      value: widget.value,
      x: widget.x,
      xField: widget.xField,
      fields: widget.fields,
      reduce: widget.reduce,
      format: widget.format,
      decimals: widget.decimals,
      needSparkline: widget.graphMode != BuiStatGraphMode.none,
      needPercentChange: widget.showPercentChange,
    );

    if (values.items.isEmpty) {
      return const BuiChartEmptyState();
    }

    final chartTheme = BuiChartTheme.of(context);
    final colors = chartTheme.colors;
    final steps = widget.thresholds ?? BuiThresholds.fallback(colors);
    final range = (
      widget.min ?? values.extent.$1,
      widget.max ?? values.extent.$2,
    );

    final resolved = <(String, Color)>[
      for (var i = 0; i < values.items.length; i++)
        () {
          final item = values.items[i];
          if (widget.mappings != null) {
            final found = widget.mappings!.find(
              BuiStateValue.number(item.value),
            );
            if (found != null) {
              return (found.text.isEmpty ? item.text : found.text, found.color);
            }
          }
          return (
            item.text,
            widget.color.resolveAt(
              value: item.value,
              index: i,
              steps: steps,
              range: range,
              colors: colors,
            ),
          );
        }(),
    ];

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final width = math.max(
              1.0,
              constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0,
            );
            final height = math.max(
              1.0,
              constraints.maxHeight.isFinite ? constraints.maxHeight : 160.0,
            );
            final canvasSize = Size(width, height);
            final canvasBounds = Offset.zero & canvasSize;
            final scale = chartTheme.metrics.scale;
            final cells = BuiSingleStatEngine.layoutCells(
              bounds: canvasBounds,
              count: values.items.length,
              orientation: widget.orientation,
              spacing: 3.0 * scale,
            );

            Widget surface = CustomPaint(
              size: canvasSize,
              painter: _StatPainter(
                items: values.items,
                resolved: resolved,
                cells: cells,
                colorMode: widget.colorMode,
                graphMode: widget.graphMode,
                justifyMode: widget.justifyMode,
                textMode: widget.textMode,
                wideLayout: widget.wideLayout,
                showPercentChange: widget.showPercentChange,
                percentChangeColor: widget.percentChangeColor,
                titleSize: widget.titleSize,
                valueSize: widget.valueSize,
                percentSize: widget.percentSize,
                hoveredIndex: _controller.hoveredPointIndex,
                chartTheme: chartTheme,
              ),
            );

            surface = Stack(
              fit: StackFit.passthrough,
              children: <Widget>[
                surface,
                BuiChartCrosshairAndTooltipOverlay(
                  controller: _controller,
                  plotRect: canvasBounds,
                  tooltipConfig: widget.tooltip,
                ),
              ],
            );

            surface = MouseRegion(
              onHover: (PointerHoverEvent e) {
                int? hit;
                for (var i = 0; i < cells.length; i++) {
                  if (cells[i].contains(e.localPosition)) {
                    hit = i;
                    break;
                  }
                }
                if (hit == null) {
                  _controller.clearHover();
                } else {
                  _controller.setHover(
                    localPosition: e.localPosition,
                    pointIndex: hit,
                    tooltip: _buildTileTooltip(
                      anchor: e.localPosition,
                      viewport: canvasSize,
                      index: hit,
                      item: values.items[hit],
                      displayText: resolved[hit].$1,
                      resolvedColor: resolved[hit].$2,
                    ),
                  );
                }
              },
              onExit: (_) => _controller.clearHover(),
              child: surface,
            );

            final marks = <BuiSemanticMark>[
              for (var i = 0; i < cells.length && i < 48; i++)
                () {
                  final idx = i;
                  final item = values.items[idx];
                  return BuiSemanticMark(
                    bounds: cells[idx].intersect(canvasBounds),
                    label: item.name.isEmpty ? 'Stat ${idx + 1}' : item.name,
                    value: resolved[idx].$1,
                    onTap: () {
                      final anchor = cells[idx].center;
                      _controller.setHover(
                        localPosition: anchor,
                        pointIndex: idx,
                        tooltip: _buildTileTooltip(
                          anchor: anchor,
                          viewport: canvasSize,
                          index: idx,
                          item: item,
                          displayText: resolved[idx].$1,
                          resolvedColor: resolved[idx].$2,
                        ),
                      );
                    },
                  );
                }(),
            ];

            final summary = values.items.length == 1
                ? resolved.first.$1
                : '${values.items.length} stats';

            return BuiChartSemantics.wrapChart(
              context: context,
              chartLabel: widget.semanticLabel,
              summaryValue: summary,
              marks: marks,
              onKeyEvent: cells.isEmpty
                  ? null
                  : (FocusNode _, KeyEvent event) =>
                        _controller.handlePointStepKey(
                          event,
                          pointCount: cells.length,
                          onActivateIndex: (int idx) {
                            final anchor = cells[idx].center;
                            _controller.setHover(
                              localPosition: anchor,
                              pointIndex: idx,
                              tooltip: _buildTileTooltip(
                                anchor: anchor,
                                viewport: canvasSize,
                                index: idx,
                                item: values.items[idx],
                                displayText: resolved[idx].$1,
                                resolvedColor: resolved[idx].$2,
                              ),
                            );
                          },
                        ),
              child: surface,
            );
          },
        );
      },
    );
  }
}

enum _StatTileKind { wideText, wideChart, stackedChart, stackedText }

@immutable
class _TextPiece {
  const _TextPiece({
    required this.origin,
    required this.fontSize,
    required this.align,
  });

  final Offset origin;
  final double fontSize;
  final TextAlign align;
}

class _StatPainter extends CustomPainter {
  const _StatPainter({
    required this.items,
    required this.resolved,
    required this.cells,
    required this.colorMode,
    required this.graphMode,
    required this.justifyMode,
    required this.textMode,
    required this.wideLayout,
    required this.showPercentChange,
    required this.percentChangeColor,
    required this.titleSize,
    required this.valueSize,
    required this.percentSize,
    required this.hoveredIndex,
    required this.chartTheme,
  });

  static const double _lineHeight = 1.2;
  static const double _maxTitleSize = 30.0;
  static const double _valueToPercent = 2.5;
  static const double _minPercentSize = 12.0;
  static const double _rowGap = 6.0;
  static const double _baselineShift = 0.9;

  final List<BuiSingleStatItem> items;
  final List<(String, Color)> resolved;
  final List<Rect> cells;
  final BuiStatColorMode colorMode;
  final BuiStatGraphMode graphMode;
  final BuiStatJustifyMode justifyMode;
  final BuiGaugeTextMode textMode;
  final bool wideLayout;
  final bool showPercentChange;
  final BuiPercentChangeColor percentChangeColor;
  final double? titleSize;
  final double? valueSize;
  final double? percentSize;
  final int? hoveredIndex;
  final BuiChartTheme chartTheme;

  static Color _contrastInk(Color bg, {required bool dark}) {
    const lightInk = Color(0xFFF7F8FA);
    const darkInk = Color(0xFF202226);
    if (bg.a < 0.3) return dark ? lightInk : darkInk;
    final brightness =
        (bg.r * 299.0 + bg.g * 587.0 + bg.b * 114.0) / 1000.0 * 255.0;
    return brightness > 180.0 ? darkInk : lightInk;
  }

  void _paintCellBackground(Canvas canvas, Rect cell, Color color) {
    final scale = chartTheme.metrics.scale;
    final rrect = RRect.fromRectAndRadius(cell, Radius.circular(2.0 * scale));
    switch (colorMode) {
      case BuiStatColorMode.background:
        final factor = chartTheme.isDark ? 1.0 : -0.7;
        final baseHsl = HSLColor.fromColor(color);
        Color shift(double hueDeg, double lightPct) {
          var nextH = (baseHsl.hue + hueDeg) % 360.0;
          if (nextH < 0) nextH += 360.0;
          final nextL = (baseHsl.lightness - (lightPct * factor) / 100.0).clamp(
            0.0,
            1.0,
          );
          return baseHsl
              .withHue(nextH)
              .withLightness(nextL)
              .toColor()
              .withValues(alpha: color.a);
        }

        final from = shift(8.0, 15.0);
        final to = shift(-8.0, 5.0);
        canvas.drawRRect(
          rrect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[from, to],
            ).createShader(cell),
        );
      case BuiStatColorMode.backgroundSolid:
        canvas.drawRRect(rrect, Paint()..color = color);
      case BuiStatColorMode.value:
      case BuiStatColorMode.none:
        break;
    }
  }

  ({
    _TextPiece? title,
    _TextPiece? value,
    _TextPiece? percent,
    Rect? chartBounds,
  })
  _placeTile({
    required Rect cell,
    required (String?, String?, String?) shown,
    required String? alignTitle,
    required String alignValue,
    required String? percentStr,
    required bool hasSparkline,
    required bool hiddenText,
  }) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final w = cell.width;
    final h = cell.height;
    final isWide = wideLayout && h > 0.0 && (w / h) > 2.5;
    final _StatTileKind kind;
    if (isWide && hasSparkline && h > 50.0 * scale) {
      kind = _StatTileKind.wideChart;
    } else if (isWide) {
      kind = _StatTileKind.wideText;
    } else if (!isWide && hasSparkline && h > 100.0 * scale) {
      kind = _StatTileKind.stackedChart;
    } else {
      kind = _StatTileKind.stackedText;
    }

    final pad = (hiddenText ? 2.0 : (h > 100.0 * scale ? 12.0 : 8.0)) * scale;
    final maxW = math.max(0.0, w - pad * 2.0);
    final maxH = math.max(0.0, h - pad * 2.0);

    double fitSz(String txt, double fw, double fh, {double? cap}) {
      final raw = BuiSingleStatEngine.fitFontSize(
        txt,
        maxWidth: fw,
        maxHeight: fh,
        lineHeight: _lineHeight,
        metrics: metrics,
      );
      return cap != null ? math.min(raw, cap) : raw;
    }

    var titleFont = titleSize != null ? titleSize! * scale : 0.0;
    var valueFont = valueSize != null ? valueSize! * scale : 0.0;
    var chartH = 0.0;
    final maxTitlePx = _maxTitleSize * scale;
    final hasPercent = percentStr != null;

    switch (kind) {
      case _StatTileKind.wideText:
        final share = alignTitle != null ? 0.35 : 1.0;
        final tall = hasPercent ? maxH * 0.75 : maxH;
        if (valueSize == null) {
          valueFont = fitSz(alignValue, maxW * share, tall);
        }
        if (titleSize == null && alignTitle != null) {
          titleFont = math.min(
            fitSz(alignTitle, maxW * 0.58, maxH, cap: maxTitlePx),
            valueFont * 0.7,
          );
        }
      case _StatTileKind.wideChart:
        chartH = h * 0.5;
        if (titleSize == null && alignTitle != null) {
          titleFont = fitSz(
            alignTitle,
            maxW * 0.58,
            maxH * 0.4,
            cap: maxTitlePx,
          );
        }
        if (valueSize == null) {
          valueFont = fitSz(alignValue, maxW * 0.4, maxH * 0.5);
        }
      case _StatTileKind.stackedChart:
        final initChart = h * 0.25;
        var titleBoxH = 0.0;
        if (alignTitle != null) {
          if (titleSize == null) {
            titleFont = fitSz(alignTitle, maxW, h * 0.15, cap: maxTitlePx);
          }
          titleBoxH = titleFont * _lineHeight;
        }
        if (valueSize == null) {
          valueFont = fitSz(
            alignValue,
            maxW,
            math.max(8.0, maxH - initChart - titleBoxH),
          );
        }
        if (titleSize == null && alignTitle != null) {
          titleFont = math.min(titleFont, valueFont * 0.7);
        }
        chartH = math.max(
          0.0,
          h - titleFont * _lineHeight - valueFont * _lineHeight,
        );
      case _StatTileKind.stackedText:
        var titleBoxH = 0.0;
        if (alignTitle != null) {
          if (titleSize == null) {
            titleFont = fitSz(alignTitle, maxW, h * 0.15, cap: maxTitlePx);
          }
          titleBoxH = titleFont * _lineHeight;
        }
        if (valueSize == null) {
          final remH = math.max(8.0, maxH - titleBoxH);
          valueFont = fitSz(alignValue, maxW, hasPercent ? remH * 0.75 : remH);
        }
        if (titleSize == null && alignTitle != null) {
          titleFont = math.min(titleFont, valueFont * 0.7);
        }
    }

    var pctFont = percentSize != null
        ? percentSize! * scale
        : math.max(_minPercentSize * scale, valueFont / _valueToPercent);
    if (hiddenText && percentStr != null) {
      pctFont = fitSz(percentStr, maxW * 0.8, maxH * 0.8);
    }

    final centered =
        justifyMode == BuiStatJustifyMode.center ||
        alignTitle == null ||
        alignTitle.isEmpty;

    final entries = <(int, String, double)>[
      if (shown.$1 != null && titleFont > 0.0) (0, shown.$1!, titleFont),
      if (shown.$2 != null && valueFont > 0.0) (1, shown.$2!, valueFont),
      if (shown.$3 != null && pctFont > 0.0) (2, shown.$3!, pctFont),
    ];

    final left = cell.left + pad;
    final top = cell.top + pad;
    final pieces = <_TextPiece?>[null, null, null];

    if (kind == _StatTileKind.wideText || kind == _StatTileKind.wideChart) {
      final widths = <double>[
        for (final e in entries)
          BuiTypography.measureWidth(
            e.$2,
            metrics: metrics,
            fontSizeOverride: e.$3,
          ),
      ];
      final sumW = widths.fold<double>(0.0, (double a, double b) => a + b);
      final cnt = entries.length;
      final gapPx = _rowGap * scale;
      var curX = left;
      var gap = 0.0;
      if (centered) {
        final totalGaps = gapPx * math.max(0, cnt - 1);
        curX = left + (maxW - sumW - totalGaps) * 0.5;
        gap = gapPx;
      } else if (cnt > 1) {
        curX = left;
        gap = math.max(gapPx, (maxW - sumW) / (cnt - 1));
      }

      double? valBoxH;
      var rowH = 0.0;
      for (final e in entries) {
        final bh = e.$3 * _lineHeight;
        if (bh > rowH) rowH = bh;
        if (e.$1 == 1) valBoxH = bh;
      }
      final rowTop = (kind == _StatTileKind.wideText || centered)
          ? top + (maxH - rowH) * 0.5
          : top;
      final valTop = rowTop + (rowH - (valBoxH ?? rowH)) * 0.5;

      for (var i = 0; i < entries.length; i++) {
        final (slot, _, fSz) = entries[i];
        final bh = fSz * _lineHeight;
        final double py;
        if (slot == 2 && valBoxH != null) {
          py =
              valTop +
              (_lineHeight - 1.0) * 0.5 * valueFont +
              _baselineShift * (valueFont - fSz);
        } else {
          py = rowTop + (rowH - bh) * 0.5 + fSz * (_lineHeight - 1.0) * 0.5;
        }
        pieces[slot] = _TextPiece(
          origin: Offset(curX, py),
          fontSize: fSz,
          align: TextAlign.left,
        );
        curX += widths[i] + gap;
      }
    } else {
      double extraSpacing((int, String, double) e) =>
          (e.$1 == 2 && e.$3 > _minPercentSize * scale) ? -e.$3 * 0.25 : 0.0;

      var totalH = 0.0;
      for (final e in entries) {
        totalH += e.$3 * _lineHeight + extraSpacing(e);
      }
      var curY = kind == _StatTileKind.stackedText
          ? top + (maxH - totalH) * 0.5
          : top;
      final anchorX = centered ? left + maxW * 0.5 : left;
      final align = centered ? TextAlign.center : TextAlign.left;

      for (final e in entries) {
        curY += extraSpacing(e);
        pieces[e.$1] = _TextPiece(
          origin: Offset(anchorX, curY + e.$3 * (_lineHeight - 1.0) * 0.5),
          fontSize: e.$3,
          align: align,
        );
        curY += e.$3 * _lineHeight;
      }
    }

    final chartBounds =
        (chartH > 2.0 &&
            (kind == _StatTileKind.wideChart ||
                kind == _StatTileKind.stackedChart))
        ? Rect.fromLTWH(cell.left, cell.bottom - chartH, cell.width, chartH)
        : null;

    return (
      title: pieces[0],
      value: pieces[1],
      percent: pieces[2],
      chartBounds: chartBounds,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty || cells.isEmpty) return;
    final metrics = chartTheme.metrics;
    final colors = chartTheme.colors;
    final count = items.length;

    final effTextMode = switch (textMode) {
      BuiGaugeTextMode.auto =>
        count == 1 ? BuiGaugeTextMode.value : BuiGaugeTextMode.valueAndName,
      final other => other,
    };

    var longestName = '';
    for (final it in items) {
      if (it.name.runes.length > longestName.runes.length) {
        longestName = it.name;
      }
    }
    var longestVal = '';
    for (final r in resolved) {
      if (r.$1.runes.length > longestVal.runes.length) {
        longestVal = r.$1;
      }
    }
    final alignValue = switch (effTextMode) {
      BuiGaugeTextMode.name => longestName.isEmpty ? '1' : longestName,
      BuiGaugeTextMode.none => '1',
      _ => longestVal.isEmpty ? '1' : longestVal,
    };
    final showNamedTitle = effTextMode == BuiGaugeTextMode.valueAndName;
    final filledBg =
        colorMode == BuiStatColorMode.background ||
        colorMode == BuiStatColorMode.backgroundSolid;

    for (var i = 0; i < items.length && i < cells.length; i++) {
      final item = items[i];
      final (dispText, resColor) = resolved[i];
      final cell = cells[i];

      _paintCellBackground(canvas, cell, resColor);

      final ink = filledBg
          ? _contrastInk(resColor, dark: chartTheme.isDark)
          : chartTheme.frame.foreground;
      final valColor = switch (colorMode) {
        BuiStatColorMode.value => resColor,
        BuiStatColorMode.none => chartTheme.frame.foreground,
        _ => ink,
      };

      final changeVal = showPercentChange ? item.change : null;
      String? pctText;
      if (changeVal != null) {
        final arrow = changeVal > 0.0 ? '↑ ' : (changeVal < 0.0 ? '↓ ' : '');
        pctText = '$arrow${BuiSingleStatEngine.formatPercentChange(changeVal)}';
      }

      final hasSpark = graphMode != BuiStatGraphMode.none && item.hasSparkline;

      final shown = (
        (showNamedTitle && item.name.isNotEmpty) ? item.name : null,
        switch (effTextMode) {
          BuiGaugeTextMode.name => item.name,
          BuiGaugeTextMode.none => null,
          _ => dispText,
        },
        pctText,
      );

      final placed = _placeTile(
        cell: cell,
        shown: shown,
        alignTitle: (showNamedTitle && longestName.isNotEmpty)
            ? longestName
            : null,
        alignValue: alignValue,
        percentStr: pctText,
        hasSparkline: hasSpark,
        hiddenText: effTextMode == BuiGaugeTextMode.none,
      );

      if (placed.chartBounds != null && hasSpark) {
        final lineCol = filledBg
            ? BuiSingleStatEngine.shiftLightness(resColor, 28.0)
            : resColor;
        final areaCol = filledBg
            ? const Color(0xFFFFFFFF).withValues(alpha: 0.35)
            : resColor.withValues(alpha: 0.20);
        BuiSingleStatEngine.paintSparkline(
          canvas,
          bounds: placed.chartBounds!,
          xs: item.xs,
          ys: item.ys,
          lineColor: lineCol,
          solidFill: graphMode == BuiStatGraphMode.area ? areaCol : null,
          smooth: false,
          strokeWidth: 1.4 * metrics.scale,
        );
      }

      final Color pctColor;
      if (filledBg) {
        pctColor = ink;
      } else if (percentChangeColor == BuiPercentChangeColor.sameAsValue) {
        pctColor = valColor;
      } else {
        final sign = percentChangeColor == BuiPercentChangeColor.inverted
            ? -1.0
            : 1.0;
        pctColor = ((changeVal ?? 0.0) * sign > 0.0) ? colors.good : colors.bad;
      }

      if (placed.title != null && shown.$1 != null) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          shown.$1!,
          placed.title!.origin,
          metrics: metrics,
          color: ink,
          fontSize: placed.title!.fontSize,
          align: placed.title!.align,
        );
      }
      if (placed.value != null && shown.$2 != null) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          shown.$2!,
          placed.value!.origin,
          metrics: metrics,
          color: valColor,
          fontSize: placed.value!.fontSize,
          align: placed.value!.align,
          bold: true,
        );
      }
      if (placed.percent != null && shown.$3 != null) {
        BuiAxesAndGridPainter.paintChartText(
          canvas,
          shown.$3!,
          placed.percent!.origin,
          metrics: metrics,
          color: pctColor,
          fontSize: placed.percent!.fontSize,
          align: placed.percent!.align,
          bold: true,
        );
      }

      if (hoveredIndex == i) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            cell.deflate(metrics.px * 0.5),
            Radius.circular(2.0 * metrics.scale),
          ),
          Paint()
            ..color = chartTheme.frame.foreground.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = metrics.px,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_StatPainter oldDelegate) =>
      !listEquals(oldDelegate.items, items) ||
      !listEquals(oldDelegate.resolved, resolved) ||
      !listEquals(oldDelegate.cells, cells) ||
      oldDelegate.colorMode != colorMode ||
      oldDelegate.graphMode != graphMode ||
      oldDelegate.justifyMode != justifyMode ||
      oldDelegate.textMode != textMode ||
      oldDelegate.wideLayout != wideLayout ||
      oldDelegate.showPercentChange != showPercentChange ||
      oldDelegate.percentChangeColor != percentChangeColor ||
      oldDelegate.titleSize != titleSize ||
      oldDelegate.valueSize != valueSize ||
      oldDelegate.percentSize != percentSize ||
      oldDelegate.hoveredIndex != hoveredIndex ||
      oldDelegate.chartTheme != chartTheme;
}
