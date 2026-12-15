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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

/// Renders any of the 80 registered charts and any of its 867 variants
/// (`#/chart/<slug>?variant=<0..N-1>`).
class ChartRouteView extends StatefulWidget {
  const ChartRouteView({
    super.key,
    required this.slug,
    required this.variantIndex,
    this.initialSeed = 0,
    this.isEmbedded = false,
    this.onToggleTheme,
    this.isDark = true,
  });

  final String slug;
  final int variantIndex;
  final int initialSeed;
  final bool isEmbedded;
  final VoidCallback? onToggleTheme;
  final bool isDark;

  @override
  State<ChartRouteView> createState() => _ChartRouteViewState();
}

class _ChartRouteViewState extends State<ChartRouteView> {
  late int _variantIndex;
  late int _seed;
  int _resetGeneration = 0;

  @override
  void initState() {
    super.initState();
    _variantIndex = widget.variantIndex;
    _seed = widget.initialSeed;
  }

  @override
  void didUpdateWidget(ChartRouteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug ||
        oldWidget.variantIndex != widget.variantIndex) {
      _variantIndex = widget.variantIndex;
      _resetGeneration = 0;
    }
    if (oldWidget.initialSeed != widget.initialSeed) {
      _seed = widget.initialSeed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;

    final spec = BuiChartRegistry.bySlug(widget.slug);
    if (spec == null) {
      return Container(
        color: chartTheme.frame.background,
        padding: EdgeInsets.all(16.0 * scale),
        child: BuiChartErrorState(
          message: 'Unknown chart slug "${widget.slug}".',
        ),
      );
    }

    if (spec.examples.isEmpty) {
      return Container(
        color: chartTheme.frame.background,
        child: const BuiChartEmptyState(message: 'No examples registered.'),
      );
    }

    final clampedIndex = _variantIndex.clamp(0, spec.examples.length - 1);
    final example = spec.examples[clampedIndex];
    final indexLabel = (clampedIndex + 1).toString().padLeft(2, '0');
    final totalLabel = spec.examples.length.toString().padLeft(2, '0');

    return ColoredBox(
      color: chartTheme.frame.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * scale,
              vertical: 6.0 * scale,
            ),
            decoration: BoxDecoration(
              color: chartTheme.buiTheme.tabsBg,
              border: Border(
                bottom: BorderSide(
                  color: chartTheme.frame.border,
                  width: metrics.px,
                ),
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.0 * scale,
                          vertical: 2.0 * scale,
                        ),
                        decoration: BoxDecoration(
                          color: chartTheme.frame.primary.withValues(
                            alpha: 0.18,
                          ),
                          borderRadius: BorderRadius.circular(3.0 * scale),
                        ),
                        child: Text(
                          '$indexLabel / $totalLabel',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: chartTheme.frame.foreground,
                            fontSizeOverride: 10.5 * scale,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.0 * scale),
                      Flexible(
                        child: Text(
                          '${spec.name} — ${example.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: chartTheme.frame.foreground,
                            fontSizeOverride: 11.5 * scale,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.0 * scale),
                if (!widget.isEmbedded) ...<Widget>[
                  _ToolbarChip(
                    label: '‹',
                    enabled: clampedIndex > 0,
                    onTap: () =>
                        setState(() => _variantIndex = clampedIndex - 1),
                    chartTheme: chartTheme,
                  ),
                  SizedBox(width: 4.0 * scale),
                  _ToolbarChip(
                    label: '›',
                    enabled: clampedIndex < spec.examples.length - 1,
                    onTap: () =>
                        setState(() => _variantIndex = clampedIndex + 1),
                    chartTheme: chartTheme,
                  ),
                  SizedBox(width: 6.0 * scale),
                ],
                _ToolbarChip(
                  label: 'Shuffle',
                  enabled: true,
                  onTap: () => setState(() => _seed++),
                  chartTheme: chartTheme,
                ),
                SizedBox(width: 4.0 * scale),
                _ToolbarChip(
                  label: 'Reset',
                  enabled: true,
                  onTap: () => setState(() {
                    _seed = widget.initialSeed;
                    _resetGeneration++;
                  }),
                  chartTheme: chartTheme,
                ),
                if (!widget.isEmbedded &&
                    widget.onToggleTheme != null) ...<Widget>[
                  SizedBox(width: 4.0 * scale),
                  _ToolbarChip(
                    label: widget.isDark ? 'Light' : 'Dark',
                    enabled: true,
                    onTap: widget.onToggleTheme!,
                    chartTheme: chartTheme,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(10.0 * scale),
              child: KeyedSubtree(
                key: ValueKey<String>(
                  'chart:${spec.slug}:$clampedIndex:$_seed:$_resetGeneration',
                ),
                child: Builder(
                  builder: (BuildContext chartContext) =>
                      example.builder(chartContext, seed: _seed),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  const _ToolbarChip({
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.chartTheme,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.4,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 7.0 * scale,
              vertical: 3.0 * scale,
            ),
            decoration: BoxDecoration(
              color: chartTheme.frame.secondary,
              borderRadius: BorderRadius.circular(3.0 * scale),
              border: Border.all(
                color: chartTheme.frame.border,
                width: chartTheme.metrics.px,
              ),
            ),
            child: Text(
              label,
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.foreground,
                fontSizeOverride: 10.5 * scale,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
