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

import '../showcase_catalog.dart';

/// Interactive chart preview card matching `chart-card.tsx` on
/// `https://bui.preetham.top/charts`.
class ShowcaseChartCard extends StatefulWidget {
  const ShowcaseChartCard({
    super.key,
    required this.item,
    required this.seed,
    required this.onOpenChart,
    this.rationaleOverride,
    this.compact = false,
  });

  final ShowcaseChartItem item;
  final int seed;
  final void Function(String slug, {int? exampleIndex, String? section})
  onOpenChart;
  final String? rationaleOverride;
  final bool compact;

  @override
  State<ShowcaseChartCard> createState() => _ShowcaseChartCardState();
}

class _ShowcaseChartCardState extends State<ShowcaseChartCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final buiTheme = chartTheme.buiTheme;
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final item = widget.item;
    final accent = chartTheme.colors.series((item.order - 1) % 12);
    final description = widget.rationaleOverride ?? item.resolvedDoc.tagline;

    return Semantics(
      container: true,
      button: true,
      label: 'Open ${item.name} chart (${item.exampleCount} examples)',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onOpenChart(item.slug),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _hovered ? chartTheme.frame.muted : buiTheme.box.inner,
              borderRadius: BorderRadius.circular(5.0 * scale),
              border: Border.all(
                color: _hovered ? accent : chartTheme.frame.border,
                width: _hovered ? 1.5 * metrics.px : metrics.px,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(10.0 * scale),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // Live interactive preview canvas (scaled cleanly from a
                  // 480x260 virtual stage so multi-pane charts never overflow
                  // compact gallery cards or hijack card click/focus).
                  SizedBox(
                    height: (widget.compact ? 126.0 : 154.0) * scale,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: chartTheme.frame.background,
                        borderRadius: BorderRadius.circular(4.0 * scale),
                        border: Border.all(
                          color: chartTheme.frame.border,
                          width: metrics.px,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4.0 * scale),
                        child: Padding(
                          padding: EdgeInsets.all(6.0 * scale),
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width: 480.0 * scale,
                              height: (widget.compact ? 240.0 : 280.0) * scale,
                              child: IgnorePointer(
                                child: ExcludeFocus(
                                  child: ExcludeSemantics(
                                    child: item.buildHero(
                                      context,
                                      seed: widget.seed,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 8.0 * scale),
                  // Title + badges row
                  Row(
                    children: <Widget>[
                      Text(
                        '#${item.order.toString().padLeft(2, '0')}',
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: accent,
                          bold: true,
                          fontSizeOverride: 10.5 * scale,
                        ),
                      ),
                      SizedBox(width: 6.0 * scale),
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: buiTheme.textHi,
                            bold: true,
                            fontSizeOverride: 12.5 * scale,
                          ),
                        ),
                      ),
                      _CardBadge(
                        text: item.group.label,
                        color: item.group == BuiChartGroup.base
                            ? chartTheme.colors.good
                            : chartTheme.frame.mutedForeground,
                        chartTheme: chartTheme,
                      ),
                    ],
                  ),
                  SizedBox(height: 3.0 * scale),
                  // <Tag> + example count row
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '<${item.tag}> · ${item.dartClassName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: accent,
                            fontSizeOverride: 10.5 * scale,
                          ),
                        ),
                      ),
                      Text(
                        '${item.exampleCount} examples',
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: chartTheme.frame.mutedForeground,
                          fontSizeOverride: 10.5 * scale,
                        ),
                      ),
                    ],
                  ),
                  if (description.isNotEmpty) ...<Widget>[
                    SizedBox(height: 6.0 * scale),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.frame.mutedForeground,
                        fontSizeOverride: 11.0 * scale,
                      ),
                    ),
                  ],
                  SizedBox(height: 8.0 * scale),
                  // Quick jump links matching chart-card.tsx (Stage, Examples, Math)
                  Wrap(
                    spacing: 6.0 * scale,
                    runSpacing: 4.0 * scale,
                    children: <Widget>[
                      _QuickActionPill(
                        label: 'Live stage',
                        chartTheme: chartTheme,
                        onTap: () =>
                            widget.onOpenChart(item.slug, section: 'stage'),
                      ),
                      _QuickActionPill(
                        label: 'Examples (${item.exampleCount})',
                        chartTheme: chartTheme,
                        onTap: () =>
                            widget.onOpenChart(item.slug, section: 'examples'),
                      ),
                      _QuickActionPill(
                        label: 'Math & Docs',
                        chartTheme: chartTheme,
                        onTap: () =>
                            widget.onOpenChart(item.slug, section: 'docs'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBadge extends StatelessWidget {
  const _CardBadge({
    required this.text,
    required this.color,
    required this.chartTheme,
  });

  final String text;
  final Color color;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(3.0 * scale),
        border: Border.all(
          color: color.withValues(alpha: 0.38),
          width: chartTheme.metrics.px,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 5.0 * scale,
          vertical: 1.5 * scale,
        ),
        child: Text(
          text,
          style: BuiTypography.style(
            metrics: chartTheme.metrics,
            color: color,
            bold: true,
            fontSizeOverride: 9.5 * scale,
          ),
        ),
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  const _QuickActionPill({
    required this.label,
    required this.chartTheme,
    required this.onTap,
  });

  final String label;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: chartTheme.frame.background,
          borderRadius: BorderRadius.circular(3.0 * scale),
          border: Border.all(
            color: chartTheme.frame.border,
            width: chartTheme.metrics.px,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 6.0 * scale,
            vertical: 2.5 * scale,
          ),
          child: Text(
            label,
            style: BuiTypography.style(
              metrics: chartTheme.metrics,
              color: chartTheme.frame.foreground.withValues(alpha: 0.85),
              fontSizeOverride: 10.0 * scale,
            ),
          ),
        ),
      ),
    );
  }
}

/// Computes responsive grid column count (`1..4`) for a given viewport width.
int computeShowcaseGridColumns(double availableWidth, double scale) {
  final normalized = availableWidth / scale;
  if (normalized >= 1180.0) return 4;
  if (normalized >= 840.0) return 3;
  if (normalized >= 520.0) return 2;
  return 1;
}
