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
import '../widgets/chart_preview_card.dart';

/// Visual `All 80` Live Grid View (`/charts/all`, matching `all-page.tsx` and
/// `all-grid.tsx` on `https://bui.preetham.top/charts`).
class AllChartsGridView extends StatefulWidget {
  const AllChartsGridView({
    super.key,
    required this.catalog,
    required this.searchQuery,
    required this.seed,
    required this.onOpenChart,
    required this.onClearSearch,
  });

  final ShowcaseCatalog catalog;
  final String searchQuery;
  final int seed;
  final void Function(String slug, {int? exampleIndex, String? section})
  onOpenChart;
  final VoidCallback onClearSearch;

  @override
  State<AllChartsGridView> createState() => _AllChartsGridViewState();
}

class _AllChartsGridViewState extends State<AllChartsGridView> {
  BuiGroupFilter _groupFilter = BuiGroupFilter.everything;
  BuiChartFamily? _familyFilter;

  List<ShowcaseChartItem> _filteredItems() {
    final needle = widget.searchQuery.trim();
    return <ShowcaseChartItem>[
      for (final item in widget.catalog.items)
        if ((_groupFilter == BuiGroupFilter.everything ||
                (_groupFilter == BuiGroupFilter.base &&
                    item.group == BuiChartGroup.base) ||
                (_groupFilter == BuiGroupFilter.derived &&
                    item.group == BuiChartGroup.derived)) &&
            (_familyFilter == null || item.family == _familyFilter) &&
            item.matchesQuery(needle))
          item,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final shown = _filteredItems();
    var shownExampleSum = 0;
    for (final item in shown) {
      shownExampleSum += item.exampleCount;
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final cols = computeShowcaseGridColumns(
          constraints.maxWidth - 28.0 * scale,
          scale,
        );

        return CustomScrollView(
          key: const ValueKey<String>('all-80-grid-scroll'),
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.all(14.0 * scale),
                decoration: BoxDecoration(
                  color: chartTheme.buiTheme.headerBg,
                  border: Border(
                    bottom: BorderSide(
                      color: chartTheme.frame.border,
                      width: metrics.px,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'OVERVIEW · /charts/all',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.colors.series(0),
                        bold: true,
                        fontSizeOverride: 10.5 * scale,
                      ),
                    ),
                    SizedBox(height: 4.0 * scale),
                    Text(
                      'All charts',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.buiTheme.textHi,
                        bold: true,
                        fontSizeOverride: 18.0 * scale,
                      ),
                    ),
                    SizedBox(height: 4.0 * scale),
                    Text(
                      '${shown.length} of ${widget.catalog.items.length} charts · '
                      '$shownExampleSum runnable examples. Click any card to open its interactive stage, runnable examples and mathematical write-up.',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.frame.mutedForeground,
                        fontSizeOverride: 11.5 * scale,
                      ),
                    ),
                    SizedBox(height: 10.0 * scale),
                    Wrap(
                      spacing: 6.0 * scale,
                      runSpacing: 6.0 * scale,
                      children: <Widget>[
                        for (final grp in BuiGroupFilter.values)
                          _GridFilterPill(
                            label: grp.label,
                            selected: _groupFilter == grp,
                            chartTheme: chartTheme,
                            onTap: () => setState(() => _groupFilter = grp),
                          ),
                        SizedBox(width: 6.0 * scale),
                        for (final fam in BuiChartFamily.values)
                          _GridFilterPill(
                            label: fam.title,
                            selected: _familyFilter == fam,
                            chartTheme: chartTheme,
                            onTap: () => setState(() {
                              _familyFilter = _familyFilter == fam ? null : fam;
                            }),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (shown.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(36.0 * scale),
                  child: Column(
                    children: <Widget>[
                      Text(
                        'No chart matches that filter. Charts are many, typos are fewer.',
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: chartTheme.frame.mutedForeground,
                          fontSizeOverride: 12.0 * scale,
                        ),
                      ),
                      SizedBox(height: 10.0 * scale),
                      BuiButton(
                        text: 'Reset filters',
                        icon: BuiIcons.x,
                        onPressed: () {
                          setState(() {
                            _groupFilter = BuiGroupFilter.everything;
                            _familyFilter = null;
                          });
                          widget.onClearSearch();
                        },
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.all(14.0 * scale),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisSpacing: 10.0 * scale,
                    crossAxisSpacing: 10.0 * scale,
                    mainAxisExtent: 292.0 * scale,
                  ),
                  delegate: SliverChildBuilderDelegate((
                    BuildContext context,
                    int index,
                  ) {
                    return ShowcaseChartCard(
                      item: shown[index],
                      seed: widget.seed,
                      onOpenChart: widget.onOpenChart,
                    );
                  }, childCount: shown.length),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GridFilterPill extends StatelessWidget {
  const _GridFilterPill({
    required this.label,
    required this.selected,
    required this.chartTheme,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    final accent = chartTheme.colors.series(0);
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: 'Filter $label',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 9.0 * scale,
              vertical: 4.0 * scale,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.20)
                  : chartTheme.buiTheme.box.inner,
              borderRadius: BorderRadius.circular(12.0 * scale),
              border: Border.all(
                color: selected ? accent : chartTheme.frame.border,
                width: chartTheme.metrics.px,
              ),
            ),
            child: Text(
              label,
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: selected
                    ? chartTheme.buiTheme.textHi
                    : chartTheme.frame.foreground,
                bold: selected,
                fontSizeOverride: 10.5 * scale,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
