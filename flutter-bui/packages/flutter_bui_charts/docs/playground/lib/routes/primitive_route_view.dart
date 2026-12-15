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

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

/// Canonical URL slugs for the 8 core chart primitives.
const List<String> kPlaygroundPrimitiveSlugs = <String>[
  'bui-cartesian-chart-scaffold',
  'bui-chart-crosshair-and-tooltip-overlay',
  'bui-chart-legend',
  'bui-chart-empty-state',
  'bui-chart-error-state',
  'bui-chart-control-icon',
  'bui-scene-view',
  'bui-chart-theme-scope',
];

/// Renders interactive demos for all 8 core chart primitives
/// (`#/primitive/<slug>?variant=<v>`).
class PrimitiveRouteView extends StatelessWidget {
  const PrimitiveRouteView({super.key, required this.slug, this.variant = 0});

  final String slug;
  final int variant;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final normalized = slug.trim().toLowerCase();

    final Widget child = switch (normalized) {
      'bui-cartesian-chart-scaffold' => _CartesianScaffoldDemo(
        variant: variant,
      ),
      'bui-chart-crosshair-and-tooltip-overlay' => _CrosshairOverlayDemo(
        variant: variant,
      ),
      'bui-chart-legend' => _LegendDemo(variant: variant),
      'bui-chart-empty-state' => _EmptyStateDemo(variant: variant),
      'bui-chart-error-state' => _ErrorStateDemo(variant: variant),
      'bui-chart-control-icon' => _ControlIconGalleryDemo(variant: variant),
      'bui-scene-view' => _SceneViewDemo(variant: variant),
      'bui-chart-theme-scope' => _ThemeScopeDemo(variant: variant),
      _ => BuiChartErrorState(message: 'Unknown primitive "$slug".'),
    };

    return ColoredBox(
      color: chartTheme.frame.background,
      child: Padding(
        padding: EdgeInsets.all(12.0 * chartTheme.metrics.scale),
        child: KeyedSubtree(
          key: ValueKey<String>('primitive:$normalized:$variant'),
          child: child,
        ),
      ),
    );
  }
}

class _CartesianScaffoldDemo extends StatelessWidget {
  const _CartesianScaffoldDemo({required this.variant});

  final int variant;

  static final List<(double, double, double)> _samples =
      List<(double, double, double)>.generate(48, (int i) {
        final x = i.toDouble();
        final y0 = 50.0 + 32.0 * math.sin(x * 0.24) + 6.0 * math.cos(x * 0.6);
        final y1 = 44.0 + 24.0 * math.cos(x * 0.19) + 5.0 * math.sin(x * 0.45);
        return (x, y0, y1);
      });

  @override
  Widget build(BuildContext context) {
    final isTableLegend = variant == 1;
    return BuiCartesianChartScaffold(
      xExtent: const (0.0, 47.0),
      yExtent: const (0.0, 100.0),
      xAxis: const BuiAxisConfig(label: 'Frame'),
      yAxis: const BuiAxisConfig(label: 'Utilization %'),
      seriesCount: 2,
      legendConfig: isTableLegend
          ? BuiLegendConfig.table(
              calcs: BuiCalcSet.of(const <BuiCalc>[
                BuiCalc.min,
                BuiCalc.mean,
                BuiCalc.max,
              ]),
            )
          : const BuiLegendConfig.list(),
      legendEntriesBuilder: (BuiChartTheme theme, Set<int> hidden) =>
          <BuiLegendSeriesEntry>[
            BuiLegendSeriesEntry(
              index: 0,
              name: 'GPU Pipeline',
              color: theme.colors.series(0),
              hidden: hidden.contains(0),
              values: <double>[for (final s in _samples) s.$2],
            ),
            BuiLegendSeriesEntry(
              index: 1,
              name: 'CPU Worker',
              color: theme.colors.series(1),
              hidden: hidden.contains(1),
              values: <double>[for (final s in _samples) s.$3],
            ),
          ],
      tooltipConfig: const BuiTooltipConfig.multi(),
      selectionMode: BuiSelectionMode.xy,
      semanticLabel: 'Cartesian scaffold demonstration',
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController controller,
          ) {
            final colors = layout.chartTheme.colors;
            for (var seriesIdx = 0; seriesIdx < 2; seriesIdx++) {
              if (controller.isSeriesHidden(seriesIdx)) continue;
              final path = Path();
              for (var i = 0; i < _samples.length; i++) {
                final sample = _samples[i];
                final pt = layout.mapDomain(
                  sample.$1,
                  seriesIdx == 0 ? sample.$2 : sample.$3,
                );
                if (i == 0) {
                  path.moveTo(pt.dx, pt.dy);
                } else {
                  path.lineTo(pt.dx, pt.dy);
                }
              }
              canvas.drawPath(
                path,
                Paint()
                  ..color = colors.series(seriesIdx)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 2.0
                  ..strokeJoin = StrokeJoin.round,
              );
            }
          },
      resolveHover:
          (
            Offset local,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController controller,
          ) {
            final (domainX, _) = layout.unmapLocal(local);
            final idx = domainX.round().clamp(0, _samples.length - 1);
            final s = _samples[idx];
            final pt0 = layout.mapDomain(s.$1, s.$2);
            final colors = layout.chartTheme.colors;
            return BuiTooltipPayload(
              localAnchor: local,
              viewportSize: layout.canvasBounds.size,
              crosshairX: pt0.dx,
              crosshairY: local.dy,
              title: 'Frame ${s.$1.toInt()}',
              rows: <BuiTooltipRow>[
                if (!controller.isSeriesHidden(0))
                  BuiTooltipRow(
                    color: colors.series(0),
                    label: 'GPU Pipeline',
                    value: '${s.$2.toStringAsFixed(1)}%',
                    numericValue: s.$2,
                  ),
                if (!controller.isSeriesHidden(1))
                  BuiTooltipRow(
                    color: colors.series(1),
                    label: 'CPU Worker',
                    value: '${s.$3.toStringAsFixed(1)}%',
                    numericValue: s.$3,
                  ),
              ],
            );
          },
    );
  }
}

class _CrosshairOverlayDemo extends StatefulWidget {
  const _CrosshairOverlayDemo({required this.variant});

  final int variant;

  @override
  State<_CrosshairOverlayDemo> createState() => _CrosshairOverlayDemoState();
}

class _CrosshairOverlayDemoState extends State<_CrosshairOverlayDemo> {
  final BuiChartInteractionController _controller =
      BuiChartInteractionController();
  BuiSortOrder _sort = BuiSortOrder.descending;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateHover(Offset local, Size size, BuiChartTheme theme) {
    final nx = (local.dx / math.max(1.0, size.width)).clamp(0.0, 1.0);
    final ny = (1.0 - local.dy / math.max(1.0, size.height)).clamp(0.0, 1.0);
    final p50 = 12.0 + nx * 38.0 + ny * 8.0;
    final p95 = p50 * 1.85;
    final p99 = p50 * 2.9;

    _controller.setHover(
      localPosition: local,
      pointIndex: (nx * 100).round(),
      tooltip: BuiTooltipPayload(
        localAnchor: local,
        viewportSize: size,
        crosshairX: local.dx,
        crosshairY: local.dy,
        title: 't = ${(nx * 60).toStringAsFixed(1)} s',
        rows: <BuiTooltipRow>[
          BuiTooltipRow(
            color: theme.colors.series(0),
            label: 'p50 latency',
            value: '${p50.toStringAsFixed(1)} ms',
            numericValue: p50,
          ),
          BuiTooltipRow(
            color: theme.colors.series(1),
            label: 'p95 latency',
            value: '${p95.toStringAsFixed(1)} ms',
            numericValue: p95,
          ),
          BuiTooltipRow(
            color: theme.colors.series(2),
            label: 'p99 latency',
            value: '${p99.toStringAsFixed(1)} ms',
            numericValue: p99,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    final scale = theme.metrics.scale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Move pointer across the plot to inspect quadrant-aware crosshair & tooltip placement.',
                style: BuiTypography.style(
                  metrics: theme.metrics,
                  color: theme.frame.mutedForeground,
                  fontSizeOverride: 11.0 * scale,
                ),
              ),
            ),
            SizedBox(width: 8.0 * scale),
            GestureDetector(
              onTap: () => setState(() {
                _sort = _sort == BuiSortOrder.descending
                    ? BuiSortOrder.ascending
                    : BuiSortOrder.descending;
              }),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.0 * scale,
                    vertical: 4.0 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: theme.frame.secondary,
                    borderRadius: BorderRadius.circular(4.0 * scale),
                    border: Border.all(
                      color: theme.frame.border,
                      width: theme.metrics.px,
                    ),
                  ),
                  child: Text(
                    'Sort: ${_sort.name}',
                    style: BuiTypography.style(
                      metrics: theme.metrics,
                      color: theme.frame.foreground,
                      fontSizeOverride: 10.5 * scale,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.0 * scale),
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final size = Size(
                math.max(1.0, constraints.maxWidth),
                math.max(1.0, constraints.maxHeight),
              );
              final plotRect = Offset.zero & size;
              return MouseRegion(
                onHover: (PointerHoverEvent e) =>
                    _updateHover(e.localPosition, size, theme),
                onExit: (_) => _controller.clearHover(),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.frame.muted,
                    borderRadius: BorderRadius.circular(4.0 * scale),
                    border: Border.all(
                      color: theme.frame.border,
                      width: theme.metrics.px,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Center(
                        child: Text(
                          'Hover anywhere inside this surface',
                          style: BuiTypography.style(
                            metrics: theme.metrics,
                            color: theme.frame.mutedForeground,
                            fontSizeOverride: 12.0 * scale,
                          ),
                        ),
                      ),
                      BuiChartCrosshairAndTooltipOverlay(
                        controller: _controller,
                        plotRect: plotRect,
                        tooltipConfig: BuiTooltipConfig.multi(sort: _sort),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LegendDemo extends StatefulWidget {
  const _LegendDemo({required this.variant});

  final int variant;

  @override
  State<_LegendDemo> createState() => _LegendDemoState();
}

class _LegendDemoState extends State<_LegendDemo> {
  final Set<int> _hidden = <int>{};
  late BuiLegendMode _mode;

  @override
  void initState() {
    super.initState();
    _mode = widget.variant == 1 ? BuiLegendMode.table : BuiLegendMode.list;
  }

  void _toggle(int index, {required bool append}) {
    setState(() {
      if (append) {
        if (!_hidden.add(index)) {
          _hidden.remove(index);
        }
      } else {
        final others = <int>{0, 1, 2, 3}..remove(index);
        if (_hidden.length == others.length && _hidden.containsAll(others)) {
          _hidden.clear();
        } else {
          _hidden
            ..clear()
            ..addAll(others);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    final scale = theme.metrics.scale;
    final entries = <BuiLegendSeriesEntry>[
      BuiLegendSeriesEntry(
        index: 0,
        name: 'API Gateway',
        color: theme.colors.series(0),
        hidden: _hidden.contains(0),
        values: const <double>[18.4, 21.2, 24.8, 19.6, 22.1],
      ),
      BuiLegendSeriesEntry(
        index: 1,
        name: 'Auth Service',
        color: theme.colors.series(1),
        hidden: _hidden.contains(1),
        values: const <double>[8.2, 9.5, 11.1, 8.9, 9.7],
      ),
      BuiLegendSeriesEntry(
        index: 2,
        name: 'Checkout Worker',
        color: theme.colors.series(2),
        hidden: _hidden.contains(2),
        values: const <double>[31.0, 34.4, 42.9, 36.2, 38.5],
      ),
      BuiLegendSeriesEntry(
        index: 3,
        name: 'Ledger DB',
        color: theme.colors.series(3),
        hidden: _hidden.contains(3),
        values: const <double>[12.1, 14.3, 15.0, 13.8, 14.9],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (final mode in const <BuiLegendMode>[
              BuiLegendMode.list,
              BuiLegendMode.table,
            ]) ...<Widget>[
              GestureDetector(
                onTap: () => setState(() => _mode = mode),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    margin: EdgeInsets.only(right: 6.0 * scale),
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.0 * scale,
                      vertical: 4.0 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: _mode == mode
                          ? theme.frame.primary
                          : theme.frame.secondary,
                      borderRadius: BorderRadius.circular(4.0 * scale),
                      border: Border.all(
                        color: theme.frame.border,
                        width: theme.metrics.px,
                      ),
                    ),
                    child: Text(
                      mode == BuiLegendMode.list ? 'List mode' : 'Table mode',
                      style: BuiTypography.style(
                        metrics: theme.metrics,
                        color: theme.frame.foreground,
                        fontSizeOverride: 11.0 * scale,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const Spacer(),
            Text(
              'Click to isolate · Ctrl/Cmd+Click to toggle',
              style: BuiTypography.style(
                metrics: theme.metrics,
                color: theme.frame.mutedForeground,
                fontSizeOverride: 10.5 * scale,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.0 * scale),
        Expanded(
          child: SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.all(10.0 * scale),
              decoration: BoxDecoration(
                color: theme.frame.muted,
                borderRadius: BorderRadius.circular(5.0 * scale),
                border: Border.all(
                  color: theme.frame.border,
                  width: theme.metrics.px,
                ),
              ),
              child: BuiChartLegend(
                config: BuiLegendConfig(
                  mode: _mode,
                  wrap: true,
                  calcs: BuiCalcSet.of(const <BuiCalc>[
                    BuiCalc.min,
                    BuiCalc.mean,
                    BuiCalc.max,
                    BuiCalc.last,
                  ]),
                ),
                entries: entries,
                onToggleSeries: _toggle,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyStateDemo extends StatelessWidget {
  const _EmptyStateDemo({required this.variant});

  final int variant;

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    final scale = theme.metrics.scale;
    final message = variant == 1
        ? 'No metrics matched filter "region=eu-west-1" in the last 15m.'
        : 'No data';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.frame.muted,
        borderRadius: BorderRadius.circular(5.0 * scale),
        border: Border.all(color: theme.frame.border, width: theme.metrics.px),
      ),
      child: BuiChartEmptyState(message: message),
    );
  }
}

class _ErrorStateDemo extends StatelessWidget {
  const _ErrorStateDemo({required this.variant});

  final int variant;

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    final scale = theme.metrics.scale;
    final message = variant == 1
        ? 'Logarithmic scale requires strictly positive values (> 0).'
        : 'Values must be in ascending order along the X axis.';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.frame.muted,
        borderRadius: BorderRadius.circular(5.0 * scale),
        border: Border.all(color: theme.frame.border, width: theme.metrics.px),
      ),
      child: BuiChartErrorState(message: message),
    );
  }
}

class _ControlIconGalleryDemo extends StatefulWidget {
  const _ControlIconGalleryDemo({required this.variant});

  final int variant;

  @override
  State<_ControlIconGalleryDemo> createState() =>
      _ControlIconGalleryDemoState();
}

class _ControlIconGalleryDemoState extends State<_ControlIconGalleryDemo> {
  double _iconSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final theme = BuiChartTheme.of(context);
    final scale = theme.metrics.scale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              'All 22 BuiChartControlIconName glyphs',
              style: BuiTypography.style(
                metrics: theme.metrics,
                color: theme.frame.foreground,
                fontSizeOverride: 11.5 * scale,
              ),
            ),
            const Spacer(),
            for (final sz in const <double>[14.0, 18.0, 24.0])
              GestureDetector(
                onTap: () => setState(() => _iconSize = sz),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    margin: EdgeInsets.only(left: 4.0 * scale),
                    padding: EdgeInsets.symmetric(
                      horizontal: 7.0 * scale,
                      vertical: 3.0 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: _iconSize == sz
                          ? theme.frame.primary
                          : theme.frame.secondary,
                      borderRadius: BorderRadius.circular(3.0 * scale),
                    ),
                    child: Text(
                      '${sz.toInt()}px',
                      style: BuiTypography.style(
                        metrics: theme.metrics,
                        color: theme.frame.foreground,
                        fontSizeOverride: 10.5 * scale,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 10.0 * scale),
        Expanded(
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8.0 * scale,
              runSpacing: 8.0 * scale,
              children: <Widget>[
                for (final name in BuiChartControlIconName.values)
                  Container(
                    width: 112.0 * scale,
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.0 * scale,
                      vertical: 8.0 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: theme.frame.muted,
                      borderRadius: BorderRadius.circular(4.0 * scale),
                      border: Border.all(
                        color: theme.frame.border,
                        width: theme.metrics.px,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        BuiChartControlIcon(
                          name: name,
                          color: theme.frame.foreground,
                          size: _iconSize * scale,
                        ),
                        SizedBox(height: 6.0 * scale),
                        Text(
                          name.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: theme.metrics,
                            color: theme.frame.mutedForeground,
                            fontSizeOverride: 9.5 * scale,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SceneViewDemo extends StatelessWidget {
  const _SceneViewDemo({required this.variant});

  final int variant;

  @override
  Widget build(BuildContext context) {
    return BuiSceneView(
      groups: const <String>['Compute', 'Storage', 'Network'],
      clickable: true,
      zoom: BuiSceneZoomMode.wheelAndDrag,
      semanticLabel: 'Vector scene view demonstration',
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final cx = frame.width * 0.5;
        final cy = frame.height * 0.5;
        final radius = math.min(frame.width, frame.height) * 0.34;
        const nodes = <(String, double, double, String)>[
          ('Compute', -0.95, 0.35, '42% cluster share'),
          ('Storage', 0.95, 0.35, '33% cluster share'),
          ('Network', 0.0, -0.95, '25% cluster share'),
        ];

        final centers = <Offset>[];
        for (var i = 0; i < nodes.length; i++) {
          final n = nodes[i];
          centers.add(Offset(cx + n.$2 * radius, cy + n.$3 * radius * 0.72));
        }

        for (var i = 0; i < centers.length; i++) {
          final next = centers[(i + 1) % centers.length];
          scene.shapes.add(
            BuiSceneShape.line(<Offset>[centers[i], next], frame.ink.rule, 1.5),
          );
        }

        for (var i = 0; i < nodes.length; i++) {
          if (frame.hidden.contains(i)) continue;
          final c = centers[i];
          final color = frame.ink.colors.series(i);
          final r = (frame.focus == i ? 34.0 : 26.0);
          final hex = <Offset>[
            for (var k = 0; k < 6; k++)
              Offset(
                c.dx + r * math.cos(k * math.pi / 3.0),
                c.dy + r * math.sin(k * math.pi / 3.0),
              ),
          ];
          final tipIdx = scene.addNote(
            BuiSceneNote.simple(
              title: nodes[i].$1,
              accent: color,
              rows: <(Color?, String, String)>[
                (color, 'Allocation', nodes[i].$4),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              hex,
              color.withValues(alpha: 0.85),
              tip: tipIdx,
            ).outlined(frame.ink.text.withValues(alpha: 0.45), 1.25),
          );
          scene.addLabel(
            nodes[i].$1,
            Offset(c.dx, c.dy + r + 8.0),
            align: TextAlign.center,
            size: 11.0,
            color: frame.ink.text,
            bold: true,
          );
        }
        return scene;
      },
    );
  }
}

class _ThemeScopeDemo extends StatefulWidget {
  const _ThemeScopeDemo({required this.variant});

  final int variant;

  @override
  State<_ThemeScopeDemo> createState() => _ThemeScopeDemoState();
}

class _ThemeScopeDemoState extends State<_ThemeScopeDemo> {
  static const String _oceanThemeJson = '''
{
  "themes": [
    {
      "mode": "dark",
      "palette": ["#38bdf8", "#fbbf24", "#34d399", "#f472b6", "#a78bfa"],
      "fallback": "#64748b",
      "hover": "#38bdf8",
      "good": "#34d399",
      "bad": "#fb7185"
    },
    {
      "mode": "light",
      "palette": ["#0284c7", "#d97706", "#059669", "#db2777", "#7c3aed"],
      "fallback": "#64748b",
      "hover": "#0284c7",
      "good": "#059669",
      "bad": "#e11d48"
    }
  ]
}
''';

  static final BuiChartThemeData _oceanTheme = BuiChartThemeData.parseJson(
    _oceanThemeJson,
  );

  late bool _useCustomPalette;

  static const List<(double, double, double, double)> _rows =
      <(double, double, double, double)>[
        (0, 22, 14, 9),
        (1, 29, 19, 13),
        (2, 26, 23, 17),
        (3, 38, 28, 20),
        (4, 44, 31, 25),
        (5, 41, 35, 29),
        (6, 52, 40, 32),
        (7, 58, 43, 36),
      ];

  @override
  void initState() {
    super.initState();
    _useCustomPalette = widget.variant == 1;
  }

  @override
  Widget build(BuildContext context) {
    final parentTheme = BuiChartTheme.of(context);
    final scale = parentTheme.metrics.scale;
    final activeData = _useCustomPalette
        ? _oceanTheme
        : BuiChartThemeData.bundled();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            _scopeTab(
              label: 'Bundled Catppuccin',
              selected: !_useCustomPalette,
              onTap: () => setState(() => _useCustomPalette = false),
              theme: parentTheme,
            ),
            SizedBox(width: 6.0 * scale),
            _scopeTab(
              label: 'Custom JSON Palette',
              selected: _useCustomPalette,
              onTap: () => setState(() => _useCustomPalette = true),
              theme: parentTheme,
            ),
          ],
        ),
        SizedBox(height: 10.0 * scale),
        Expanded(
          child: BuiChartThemeScope(
            data: activeData,
            child: BuiTrend<(double, double, double, double)>(
              data: BuiDataset.list(_rows),
              x: ((double, double, double, double) r) => r.$1,
              lineWidth: 2.2,
              fillOpacity: 0.16,
              series: <BuiTrendSeriesSpec<(double, double, double, double)>>[
                BuiTrendSeriesSpec(
                  name: 'Render',
                  y: ((double, double, double, double) r) => r.$2,
                ),
                BuiTrendSeriesSpec(
                  name: 'Physics',
                  y: ((double, double, double, double) r) => r.$3,
                ),
                BuiTrendSeriesSpec(
                  name: 'Audio',
                  y: ((double, double, double, double) r) => r.$4,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _scopeTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required BuiChartTheme theme,
  }) {
    final scale = theme.metrics.scale;
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 9.0 * scale,
            vertical: 4.0 * scale,
          ),
          decoration: BoxDecoration(
            color: selected ? theme.frame.primary : theme.frame.secondary,
            borderRadius: BorderRadius.circular(4.0 * scale),
            border: Border.all(
              color: theme.frame.border,
              width: theme.metrics.px,
            ),
          ),
          child: Text(
            label,
            style: BuiTypography.style(
              metrics: theme.metrics,
              color: theme.frame.foreground,
              fontSizeOverride: 10.5 * scale,
            ),
          ),
        ),
      ),
    );
  }
}
