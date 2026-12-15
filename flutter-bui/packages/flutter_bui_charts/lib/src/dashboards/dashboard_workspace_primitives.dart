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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../core/core.dart';
import '../registry/bui_chart_registry.dart';

/// Optional lookup hook allowing tests or hosts to override [BuiChartRegistry.bySlug].
typedef BuiChartSpecResolver = BuiChartSpec? Function(String slug);

/// Single view tab specification inside a [BuiWorkspacePanel] (`<View>` in `bui-panels`).
@immutable
class BuiWorkspaceViewSpec {
  const BuiWorkspaceViewSpec({
    required this.id,
    required this.title,
    this.icon = BuiIcons.graph,
    required this.builder,
  });

  final String id;
  final String title;
  final Object icon;
  final WidgetBuilder builder;
}

/// Top header strip for a multi-panel workspace dashboard (`dash_header` in `dashboards.rs`).
class BuiDashboardHeader extends StatelessWidget {
  const BuiDashboardHeader({
    super.key,
    required this.title,
    required this.note,
    this.onRefresh,
    this.trailing = const <Widget>[],
  });

  final String title;
  final String note;
  final VoidCallback? onRefresh;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10.0 * scale,
        vertical: 5.0 * scale,
      ),
      decoration: BoxDecoration(
        color: chartTheme.buiTheme.headerBg,
        border: Border(
          bottom: BorderSide(color: chartTheme.frame.border, width: metrics.px),
        ),
      ),
      child: Row(
        children: <Widget>[
          BuiIcon(
            BuiIcons.workspace,
            size: metrics.iconSize,
            color: chartTheme.colors.series(0),
          ),
          SizedBox(width: 6.0 * scale),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BuiTypography.style(
              metrics: metrics,
              color: chartTheme.buiTheme.textHi,
              bold: true,
              fontSizeOverride: 12.5 * scale,
            ),
          ),
          SizedBox(width: 10.0 * scale),
          Expanded(
            child: Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BuiTypography.style(
                metrics: metrics,
                color: chartTheme.frame.mutedForeground,
                fontSizeOverride: 11.0 * scale,
              ),
            ),
          ),
          for (final item in trailing) ...<Widget>[
            SizedBox(width: 6.0 * scale),
            item,
          ],
          if (onRefresh != null) ...<Widget>[
            SizedBox(width: 6.0 * scale),
            BuiButton(
              text: 'Refresh',
              icon: BuiIcons.fileRefresh,
              tooltip: 'Refresh synthetic telemetry',
              onPressed: onRefresh,
            ),
          ],
        ],
      ),
    );
  }
}

/// Multi-view tabbed workspace panel (`<Panel>` in `bui-panels`) supporting
/// tab switching, `Space` keyboard framing, and maximize/restore toggle.
class BuiWorkspacePanel extends StatefulWidget {
  const BuiWorkspacePanel({
    super.key,
    required this.panelId,
    required this.views,
    this.isMaximized = false,
    this.onToggleMaximize,
  });

  final String panelId;
  final List<BuiWorkspaceViewSpec> views;
  final bool isMaximized;
  final VoidCallback? onToggleMaximize;

  @override
  State<BuiWorkspacePanel> createState() => _BuiWorkspacePanelState();
}

class _BuiWorkspacePanelState extends State<BuiWorkspacePanel> {
  int _activeTab = 0;

  int get _clampedTab =>
      widget.views.isEmpty ? 0 : _activeTab.clamp(0, widget.views.length - 1);

  KeyEventResult _handlePanelKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.space &&
        widget.onToggleMaximize != null) {
      widget.onToggleMaximize!();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.views.isEmpty) {
      return const SizedBox.shrink();
    }
    final chartTheme = BuiChartTheme.of(context);
    final buiTheme = chartTheme.buiTheme;
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final activeView = widget.views[_clampedTab];

    final maximizeButton = widget.onToggleMaximize == null
        ? null
        : Semantics(
            container: true,
            child: BuiIconButton(
              icon: widget.isMaximized
                  ? BuiIcons.fullscreenExit
                  : BuiIcons.fullscreenEnter,
              tooltip: widget.isMaximized
                  ? 'Restore panel ${activeView.title}'
                  : 'Maximize panel ${activeView.title}',
              onPressed: widget.onToggleMaximize,
            ),
          );

    Widget content;
    if (widget.views.length == 1) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiAreaHeader(
            children: <Widget>[
              BuiIcon(activeView.icon, size: metrics.iconSize),
              Expanded(
                child: Text(
                  activeView.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: buiTheme.textHi,
                    bold: true,
                  ),
                ),
              ),
              ?maximizeButton,
            ],
          ),
          Container(height: metrics.px, color: buiTheme.panelOutline),
          Expanded(
            child: ColoredBox(
              color: buiTheme.regionBg,
              child: Padding(
                padding: EdgeInsets.all(6.0 * scale),
                child: KeyedSubtree(
                  key: ValueKey<String>('${widget.panelId}:${activeView.id}'),
                  child: Builder(builder: activeView.builder),
                ),
              ),
            ),
          ),
        ],
      );
    } else {
      content = Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          BuiTabs(
            current: _clampedTab,
            onChanged: (int idx) => setState(() => _activeTab = idx),
            tabs: <BuiTab>[
              for (final view in widget.views)
                BuiTab(label: view.title, icon: view.icon),
            ],
            body: Padding(
              padding: EdgeInsets.all(6.0 * scale),
              child: KeyedSubtree(
                key: ValueKey<String>('${widget.panelId}:${activeView.id}'),
                child: Builder(builder: activeView.builder),
              ),
            ),
          ),
          if (maximizeButton != null)
            Positioned(
              top: 1.0 * scale,
              right: 4.0 * scale,
              child: maximizeButton,
            ),
        ],
      );
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Focus(
        canRequestFocus:
            BuiScope.effectiveFocusModeOf(context) ==
            BuiFocusMode.fullAccessible,
        onKeyEvent: _handlePanelKey,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: buiTheme.regionBg,
            border: Border.all(
              color: chartTheme.frame.border,
              width: metrics.px,
            ),
          ),
          child: content,
        ),
      ),
    );
  }
}

/// Renders a chart dynamically via [BuiChartRegistry.bySlug] (or [specResolver]),
/// with a live, interactive `core`-powered fallback preview if the target slice
/// has not been merged yet.
class BuiDashboardChartSlot extends StatelessWidget {
  const BuiDashboardChartSlot({
    super.key,
    required this.slug,
    this.exampleIndex = 0,
    this.exampleId,
    this.seed = 0,
    this.specResolver,
  });

  final String slug;
  final int exampleIndex;
  final String? exampleId;
  final int seed;
  final BuiChartSpecResolver? specResolver;

  static BuiCanonicalChartMeta? _lookupCanonical(String slug) {
    for (final meta in kBuiCanonicalChartIndex) {
      if (meta.slug == slug) return meta;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final spec = specResolver != null
        ? specResolver!(slug)
        : BuiChartRegistry.bySlug(slug);
    if (spec != null && spec.examples.isNotEmpty) {
      BuiChartExample? chosen;
      if (exampleId != null) {
        for (final ex in spec.examples) {
          if (ex.id == exampleId) {
            chosen = ex;
            break;
          }
        }
      }
      chosen ??= spec.examples[exampleIndex.clamp(0, spec.examples.length - 1)];
      return RepaintBoundary(
        child: Semantics(
          container: true,
          label: 'Dashboard chart ${spec.name}',
          child: chosen.builder(context, seed: seed),
        ),
      );
    }

    final meta = _lookupCanonical(slug);
    return RepaintBoundary(
      child: BuiCanonicalFallbackChart(
        slug: slug,
        meta: meta,
        variantIndex: exampleIndex,
        seed: seed,
      ),
    );
  }
}

/// Live, interactive `core`-engine fallback chart used whenever a chart's slice
/// has not yet been merged into [BuiChartRegistry].
///
/// Once all Stage-2 slices merge, [BuiChartRegistry.bySlug] resolves all 80
/// charts directly to their dedicated family widgets.
class BuiCanonicalFallbackChart extends StatelessWidget {
  const BuiCanonicalFallbackChart({
    super.key,
    required this.slug,
    this.meta,
    this.variantIndex = 0,
    this.seed = 0,
  });

  final String slug;
  final BuiCanonicalChartMeta? meta;
  final int variantIndex;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final chartName = meta?.name ?? slug;
    final family = meta?.family ?? BuiChartFamily.core;
    final combinedSeed =
        (seed * 977) ^ (slug.hashCode & 0x7FFFFFFF) ^ (variantIndex * 131);

    // Choose an authentic core geometry matching the chart's domain!
    if (slug == 'stat' ||
        slug == 'gauge' ||
        slug == 'bar-gauge' ||
        slug == 'bullet') {
      return _buildGaugeOrStatScene(
        context: context,
        chartName: chartName,
        combinedSeed: combinedSeed,
      );
    }
    if (slug == 'candlestick' ||
        slug == 'heikin-ashi' ||
        slug == 'renko' ||
        slug == 'kagi' ||
        slug == 'point-figure') {
      return _buildFinanceCartesian(
        context: context,
        chartName: chartName,
        combinedSeed: combinedSeed,
      );
    }
    if (slug == 'heatmap' ||
        slug == 'status-history' ||
        slug == 'state-timeline' ||
        slug == 'waffle' ||
        slug == 'honeycomb' ||
        slug == 'attention-map' ||
        slug == 'spectrogram' ||
        slug == 'flame-graph' ||
        slug == 'icicle' ||
        slug == 'traces') {
      return _buildMatrixOrTimelineScene(
        context: context,
        chartName: chartName,
        combinedSeed: combinedSeed,
      );
    }
    if (family == BuiChartFamily.diagram ||
        family == BuiChartFamily.flow ||
        family == BuiChartFamily.hybrid ||
        slug == 'spider' ||
        slug == 'sankey' ||
        slug == 'node-graph' ||
        slug == 'choropleth' ||
        slug == 'ternary' ||
        slug == 'ternary-contour' ||
        slug == 'piper' ||
        slug == 'smith-chart' ||
        slug == 'radiation-pattern' ||
        slug == 'hodograph') {
      return _buildRadialOrFlowScene(
        context: context,
        chartName: chartName,
        combinedSeed: combinedSeed,
      );
    }

    return _buildMultiSeriesCartesian(
      context: context,
      chartName: chartName,
      combinedSeed: combinedSeed,
      scatterMode:
          slug == 'xy-chart' ||
          slug == 'efficient-frontier' ||
          slug == 'bland-altman' ||
          slug == 'beeswarm' ||
          slug == 'h-r-diagram' ||
          slug == 'ramachandran' ||
          slug == 'harker' ||
          slug == 'poincare-map' ||
          slug == 'bifurcation',
      barMode:
          slug == 'histogram' ||
          slug == 'pareto' ||
          slug == 'waterfall' ||
          slug == 'lollipop' ||
          slug == 'funnel' ||
          slug == 'back-to-back',
    );
  }

  Widget _buildMultiSeriesCartesian({
    required BuildContext context,
    required String chartName,
    required int combinedSeed,
    required bool scatterMode,
    required bool barMode,
  }) {
    final rng = BuiSeededRng(combinedSeed);
    const count = 24;
    final s0 = <double>[];
    final s1 = <double>[];
    var level0 = rng.nextRange(35.0, 62.0);
    var level1 = rng.nextRange(24.0, 50.0);
    for (var i = 0; i < count; i++) {
      level0 =
          (level0 +
                  math.sin(i * 0.36 + variantIndex) * 7.5 +
                  rng.nextRange(-5.5, 5.5))
              .clamp(8.0, 96.0);
      level1 =
          (level1 +
                  math.cos(i * 0.29 + variantIndex) * 6.0 +
                  rng.nextRange(-4.5, 4.5))
              .clamp(5.0, 88.0);
      s0.add(level0);
      s1.add(level1);
    }

    return BuiCartesianChartScaffold(
      semanticLabel: 'Dashboard chart $chartName',
      xExtent: const (0.0, 23.0),
      yExtent: const (0.0, 100.0),
      exactX: true,
      xAxis: BuiAxisConfig(label: meta?.tag ?? 'Sample'),
      yAxis: const BuiAxisConfig(label: 'Value'),
      legendConfig: const BuiLegendConfig.list(),
      seriesCount: 2,
      legendEntriesBuilder: (BuiChartTheme t, Set<int> hidden) =>
          <BuiLegendSeriesEntry>[
            BuiLegendSeriesEntry(
              index: 0,
              name: '$chartName A',
              color: t.colors.series(0),
              hidden: hidden.contains(0),
              values: s0,
            ),
            BuiLegendSeriesEntry(
              index: 1,
              name: '$chartName B',
              color: t.colors.series(1),
              hidden: hidden.contains(1),
              values: s1,
            ),
          ],
      resolveHover:
          (
            Offset local,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController controller,
          ) {
            final (domainX, _) = layout.unmapLocal(local);
            final idx = domainX.round().clamp(0, count - 1);
            final anchor = layout.mapDomain(idx.toDouble(), s0[idx]);
            return BuiTooltipPayload(
              localAnchor: anchor,
              viewportSize: layout.canvasBounds.size,
              title: '$chartName #$idx',
              rows: <BuiTooltipRow>[
                if (!controller.isSeriesHidden(0))
                  BuiTooltipRow(
                    color: layout.chartTheme.colors.series(0),
                    label: 'Series A',
                    value: s0[idx].toStringAsFixed(1),
                  ),
                if (!controller.isSeriesHidden(1))
                  BuiTooltipRow(
                    color: layout.chartTheme.colors.series(1),
                    label: 'Series B',
                    value: s1[idx].toStringAsFixed(1),
                  ),
              ],
            );
          },
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController controller,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final seriesData = <List<double>>[s0, s1];
            for (var s = 0; s < seriesData.length; s++) {
              if (controller.isSeriesHidden(s)) continue;
              final color = layout.chartTheme.colors.series(s);
              final vals = seriesData[s];
              if (barMode) {
                final slotW = layout.plotRect.width / count;
                final barW = math.max(2.0, slotW * 0.36);
                final paint = Paint()..color = color.withValues(alpha: 0.82);
                for (var i = 0; i < vals.length; i++) {
                  final topPt = layout.mapDomain(i.toDouble(), vals[i]);
                  final basePt = layout.mapDomain(i.toDouble(), 0.0);
                  final xOff = (s == 0 ? -barW * 0.55 : barW * 0.55);
                  final rect = Rect.fromLTRB(
                    topPt.dx + xOff - barW * 0.45,
                    math.min(topPt.dy, basePt.dy),
                    topPt.dx + xOff + barW * 0.45,
                    math.max(topPt.dy, basePt.dy),
                  );
                  canvas.drawRRect(
                    RRect.fromRectAndRadius(rect, Radius.circular(2.0 * scale)),
                    paint,
                  );
                }
              } else if (scatterMode) {
                final fill = Paint()..color = color.withValues(alpha: 0.65);
                final stroke = Paint()
                  ..color = color
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.4 * scale;
                for (var i = 0; i < vals.length; i++) {
                  final pt = layout.mapDomain(i.toDouble(), vals[i]);
                  final r = (3.2 + (i % 4) * 1.1) * scale;
                  canvas.drawCircle(pt, r, fill);
                  canvas.drawCircle(pt, r, stroke);
                }
              } else {
                final linePath = Path();
                final fillPath = Path();
                for (var i = 0; i < vals.length; i++) {
                  final pt = layout.mapDomain(i.toDouble(), vals[i]);
                  if (i == 0) {
                    linePath.moveTo(pt.dx, pt.dy);
                    fillPath.moveTo(pt.dx, layout.plotRect.bottom);
                    fillPath.lineTo(pt.dx, pt.dy);
                  } else {
                    linePath.lineTo(pt.dx, pt.dy);
                    fillPath.lineTo(pt.dx, pt.dy);
                  }
                  if (i == vals.length - 1) {
                    fillPath
                      ..lineTo(pt.dx, layout.plotRect.bottom)
                      ..close();
                  }
                }
                canvas.drawPath(
                  fillPath,
                  Paint()..color = color.withValues(alpha: 0.16),
                );
                BuiAxesAndGridPainter.paintStyledPath(
                  canvas,
                  linePath,
                  color: color,
                  strokeWidth: 2.0 * scale,
                );
              }
            }
          },
    );
  }

  Widget _buildFinanceCartesian({
    required BuildContext context,
    required String chartName,
    required int combinedSeed,
  }) {
    final rng = BuiSeededRng(combinedSeed);
    const count = 28;
    final candles = <(double, double, double, double)>[];
    var price = 120.0 + rng.nextRange(-10.0, 15.0);
    var minLow = double.infinity;
    var maxHigh = double.negativeInfinity;
    for (var i = 0; i < count; i++) {
      final open = price;
      final delta = rng.nextRange(-5.2, 5.6);
      final close = (open + delta).clamp(60.0, 220.0);
      final high = math.max(open, close) + rng.nextRange(0.8, 4.2);
      final low = math.min(open, close) - rng.nextRange(0.8, 4.2);
      candles.add((open, high, low, close));
      minLow = math.min(minLow, low);
      maxHigh = math.max(maxHigh, high);
      price = close;
    }

    return BuiCartesianChartScaffold(
      semanticLabel: 'Dashboard chart $chartName',
      xExtent: (0.0, (count - 1).toDouble()),
      yExtent: (minLow - 4.0, maxHigh + 4.0),
      exactX: true,
      xAxis: const BuiAxisConfig(label: 'Session'),
      yAxis: const BuiAxisConfig(label: 'Price'),
      paintPlot:
          (
            Canvas canvas,
            BuiCartesianPlotLayout layout,
            BuiChartInteractionController controller,
          ) {
            final scale = layout.chartTheme.metrics.scale;
            final bull = layout.chartTheme.colors.good;
            final bear = layout.chartTheme.colors.bad;
            final bodyW = math.max(3.0, (layout.plotRect.width / count) * 0.58);
            for (var i = 0; i < candles.length; i++) {
              final (o, h, l, c) = candles[i];
              final up = c >= o;
              final color = up ? bull : bear;
              final pHigh = layout.mapDomain(i.toDouble(), h);
              final pLow = layout.mapDomain(i.toDouble(), l);
              final pOpen = layout.mapDomain(i.toDouble(), o);
              final pClose = layout.mapDomain(i.toDouble(), c);
              canvas.drawLine(
                pHigh,
                pLow,
                Paint()
                  ..color = color
                  ..strokeWidth = 1.3 * scale,
              );
              final top = math.min(pOpen.dy, pClose.dy);
              final bottom = math.max(
                top + 1.5 * scale,
                math.max(pOpen.dy, pClose.dy),
              );
              canvas.drawRect(
                Rect.fromLTRB(
                  pOpen.dx - bodyW * 0.5,
                  top,
                  pOpen.dx + bodyW * 0.5,
                  bottom,
                ),
                Paint()..color = color,
              );
            }
          },
    );
  }

  Widget _buildGaugeOrStatScene({
    required BuildContext context,
    required String chartName,
    required int combinedSeed,
  }) {
    final rng = BuiSeededRng(combinedSeed);
    final pct = rng.nextRange(42.0, 92.0);
    return BuiSceneView(
      semanticLabel: 'Dashboard chart $chartName',
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final area = BuiSceneArea.inset(frame.width, frame.height, (
          12,
          12,
          12,
          12,
        ));
        final center = Offset(
          area.left + area.width * 0.5,
          area.top + area.height * 0.58,
        );
        final radius = math.max(16.0, math.min(area.width, area.height) * 0.38);
        const startA = -math.pi * 0.72;
        const sweepA = math.pi * 1.44;
        final activeEnd = startA + sweepA * (pct / 100.0);
        final tone = pct > 82.0
            ? frame.ink.colors.bad
            : (pct > 65.0 ? frame.ink.frame.warning : frame.ink.colors.good);
        final tip = scene.addNote(
          BuiSceneNote.simple(
            title: chartName,
            accent: tone,
            rows: <(Color?, String, String)>[
              (tone, 'Value', '${pct.toStringAsFixed(1)}%'),
            ],
          ),
        );
        scene.shapes.add(
          BuiSceneShape.filled(
            BuiSceneGeom.wedge(
              center,
              (radius * 0.70, radius),
              (startA, startA + sweepA),
            ),
            frame.ink.rule,
          ),
        );
        scene.shapes.add(
          BuiSceneShape.filled(
            BuiSceneGeom.wedge(
              center,
              (radius * 0.70, radius),
              (startA, activeEnd),
            ),
            tone,
            tip: tip,
          ),
        );
        scene.addLabel(
          '${pct.toStringAsFixed(1)}%',
          Offset(center.dx, center.dy - 8.0),
          align: TextAlign.center,
          size: 14.0,
          color: frame.ink.text,
          bold: true,
        );
        scene.addLabel(
          chartName,
          Offset(center.dx, center.dy + 10.0),
          align: TextAlign.center,
          size: 10.0,
          color: frame.ink.muted,
        );
        return scene;
      },
    );
  }

  Widget _buildMatrixOrTimelineScene({
    required BuildContext context,
    required String chartName,
    required int combinedSeed,
  }) {
    final rng = BuiSeededRng(combinedSeed);
    const rows = 4;
    const cols = 10;
    final cells = <double>[
      for (var i = 0; i < rows * cols; i++) rng.nextDouble(),
    ];
    return BuiSceneView(
      semanticLabel: 'Dashboard chart $chartName',
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final area = BuiSceneArea.inset(frame.width, frame.height, (
          10,
          10,
          10,
          10,
        ));
        final cw = area.width / cols;
        final ch = area.height / rows;
        for (var r = 0; r < rows; r++) {
          for (var c = 0; c < cols; c++) {
            final v = cells[r * cols + c];
            final color = BuiHeatmapScheme.viridis.sample(
              v,
              dark: frame.chartTheme.isDark,
            );
            final tip = scene.addNote(
              BuiSceneNote.simple(
                title: '$chartName ($r, $c)',
                accent: color,
                rows: <(Color?, String, String)>[
                  (color, 'Score', (v * 100).toStringAsFixed(0)),
                ],
              ),
            );
            scene.shapes.add(
              BuiSceneShape.filled(
                BuiSceneGeom.rect(
                  area.left + c * cw + 1.0,
                  area.top + r * ch + 1.0,
                  math.max(1.0, cw - 2.0),
                  math.max(1.0, ch - 2.0),
                ),
                color,
                tip: tip,
              ),
            );
          }
        }
        return scene;
      },
    );
  }

  Widget _buildRadialOrFlowScene({
    required BuildContext context,
    required String chartName,
    required int combinedSeed,
  }) {
    final rng = BuiSeededRng(combinedSeed);
    final weights = <double>[
      for (var i = 0; i < 6; i++) rng.nextRange(18.0, 95.0),
    ];
    return BuiSceneView(
      semanticLabel: 'Dashboard chart $chartName',
      groups: const <String>['Segment A', 'Segment B', 'Segment C'],
      layout: (BuiSceneFrame frame) {
        final scene = BuiChartScene();
        final area = BuiSceneArea.inset(frame.width, frame.height, (
          10,
          10,
          10,
          10,
        ));
        final center = Offset(
          area.left + area.width * 0.5,
          area.top + area.height * 0.5,
        );
        final maxR = math.max(12.0, math.min(area.width, area.height) * 0.42);
        final sum = weights.fold<double>(0.0, (double a, double b) => a + b);
        var angle = 0.0;
        for (var i = 0; i < weights.length; i++) {
          if (frame.hidden.contains(i % 3)) continue;
          final sweep = (weights[i] / sum) * math.pi * 2.0;
          final color = frame.ink.colors.series(i);
          final tip = scene.addNote(
            BuiSceneNote.simple(
              title: '$chartName #${i + 1}',
              accent: color,
              rows: <(Color?, String, String)>[
                (
                  color,
                  'Share',
                  '${((weights[i] / sum) * 100).toStringAsFixed(1)}%',
                ),
              ],
            ),
          );
          scene.shapes.add(
            BuiSceneShape.filled(
              BuiSceneGeom.wedge(
                center,
                (maxR * 0.34, maxR * (0.68 + 0.30 * (weights[i] / 100.0))),
                (angle + 0.03, angle + math.max(0.06, sweep - 0.03)),
              ),
              color.withValues(alpha: 0.85),
              tip: tip,
            ),
          );
          angle += sweep;
        }
        return scene;
      },
    );
  }
}
