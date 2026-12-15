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

/// Landing Picker View (`/charts`) featuring the hero banner and the 3
/// interactive tabs from `https://bui.preetham.top/charts`:
/// 1. `Pick a chart` — 15 question-driven analytical intent groups (`kBuiChartIntents`)
/// 2. `By field` — 10 domain-specific collections (`kBuiChartDomains`)
/// 3. `All 80` — 11 `BuiChartFamily` sections with live search across all 80
///    charts and 867 examples.
class LandingPickerView extends StatefulWidget {
  const LandingPickerView({
    super.key,
    required this.catalog,
    required this.activeTab,
    required this.onTabChanged,
    required this.searchQuery,
    required this.seed,
    required this.onOpenChart,
    required this.onOpenAllGrid,
    required this.onOpenDashboards,
  });

  final ShowcaseCatalog catalog;
  final BuiPickerTab activeTab;
  final ValueChanged<BuiPickerTab> onTabChanged;
  final String searchQuery;
  final int seed;
  final void Function(String slug, {int? exampleIndex, String? section})
  onOpenChart;
  final VoidCallback onOpenAllGrid;
  final VoidCallback onOpenDashboards;

  @override
  State<LandingPickerView> createState() => _LandingPickerViewState();
}

class _LandingPickerViewState extends State<LandingPickerView> {
  String? _selectedIntentId;
  String? _selectedDomainId;
  BuiChartFamily? _selectedFamily;

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final needle = widget.searchQuery.trim();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final cols = computeShowcaseGridColumns(
          constraints.maxWidth - 28.0 * scale,
          scale,
        );

        final slivers = <Widget>[
          SliverToBoxAdapter(
            child: _buildHeroAndTabs(chartTheme, metrics, scale),
          ),
        ];

        switch (widget.activeTab) {
          case BuiPickerTab.pickAChart:
            slivers.addAll(
              _buildIntentSlivers(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                cols: cols,
                needle: needle,
              ),
            );
          case BuiPickerTab.byField:
            slivers.addAll(
              _buildDomainSlivers(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                cols: cols,
                needle: needle,
              ),
            );
          case BuiPickerTab.all80:
            slivers.addAll(
              _buildAll80FamilySlivers(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                cols: cols,
                needle: needle,
              ),
            );
        }

        slivers.add(SliverToBoxAdapter(child: SizedBox(height: 28.0 * scale)));

        return CustomScrollView(
          key: ValueKey<String>('picker-scroll-${widget.activeTab.name}'),
          slivers: slivers,
        );
      },
    );
  }

  Widget _buildHeroAndTabs(
    BuiChartTheme chartTheme,
    BuiMetrics metrics,
    double scale,
  ) {
    final buiTheme = chartTheme.buiTheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
        16.0 * scale,
        16.0 * scale,
        16.0 * scale,
        0.0,
      ),
      decoration: BoxDecoration(
        color: buiTheme.headerBg,
        border: Border(
          bottom: BorderSide(color: chartTheme.frame.border, width: metrics.px),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8.0 * scale,
            runSpacing: 6.0 * scale,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'GETTING STARTED · BUI CHARTS',
                style: BuiTypography.style(
                  metrics: metrics,
                  color: chartTheme.colors.series(0),
                  bold: true,
                  fontSizeOverride: 10.5 * scale,
                ),
              ),
              Text(
                '· ${widget.catalog.items.length} charts · '
                '${widget.catalog.totalExamples} runnable examples · '
                '${widget.catalog.dashboards.length} workspaces',
                style: BuiTypography.style(
                  metrics: metrics,
                  color: chartTheme.frame.mutedForeground,
                  fontSizeOverride: 10.5 * scale,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.0 * scale),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '80 charts, 867 examples',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: buiTheme.textHi,
                        bold: true,
                        fontSizeOverride: 20.0 * scale,
                      ),
                    ),
                    SizedBox(height: 4.0 * scale),
                    Text(
                      '7 foundational base charts and 73 domain-specific derived charts with live Blender Dark & Light theming, interactive hover crosshairs, zoom/pan, math write-ups, and 4 resizable workspaces.',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.frame.mutedForeground,
                        fontSizeOverride: 11.5 * scale,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.0 * scale),
              Wrap(
                spacing: 6.0 * scale,
                runSpacing: 6.0 * scale,
                children: <Widget>[
                  BuiButton(
                    text: 'Visual All 80 Grid',
                    icon: BuiIcons.grid,
                    onPressed: widget.onOpenAllGrid,
                  ),
                  BuiButton(
                    text: 'Workspaces (4)',
                    icon: BuiIcons.workspace,
                    onPressed: widget.onOpenDashboards,
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 14.0 * scale),
          // 3 Picker Tabs: Pick a chart | By field | All 80
          Wrap(
            spacing: 6.0 * scale,
            runSpacing: 4.0 * scale,
            children: <Widget>[
              for (final tab in BuiPickerTab.values)
                _PickerTabButton(
                  label: tab.label,
                  badge: switch (tab) {
                    BuiPickerTab.pickAChart => '${kBuiChartIntents.length}',
                    BuiPickerTab.byField => '${kBuiChartDomains.length}',
                    BuiPickerTab.all80 => '${widget.catalog.items.length}',
                  },
                  selected: widget.activeTab == tab,
                  chartTheme: chartTheme,
                  onTap: () => widget.onTabChanged(tab),
                ),
            ],
          ),
          SizedBox(height: 10.0 * scale),
        ],
      ),
    );
  }

  List<Widget> _buildIntentSlivers({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required int cols,
    required String needle,
  }) {
    final visibleIntents = <BuiChartIntentSpec>[];
    for (final intent in kBuiChartIntents) {
      if (_selectedIntentId != null && intent.id != _selectedIntentId) continue;
      if (needle.isNotEmpty) {
        final q = needle.toLowerCase();
        final headerMatches =
            intent.question.toLowerCase().contains(q) ||
            intent.blurb.toLowerCase().contains(q);
        final anyPickMatches = intent.picks.any((BuiChartIntentPick p) {
          final item = widget.catalog.bySlug(p.slug);
          return p.when.toLowerCase().contains(q) ||
              (item?.matchesQuery(needle) ?? false);
        });
        if (!headerMatches && !anyPickMatches) continue;
      }
      visibleIntents.add(intent);
    }

    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: _buildSubFilterStrip(
          chartTheme: chartTheme,
          scale: scale,
          allLabel: 'All 15 questions',
          allSelected: _selectedIntentId == null,
          onSelectAll: () => setState(() => _selectedIntentId = null),
          chips: <(String, String, bool, VoidCallback)>[
            for (var i = 0; i < kBuiChartIntents.length; i++)
              (
                kBuiChartIntents[i].id,
                '${(i + 1).toString().padLeft(2, '0')} ${_shortQuestion(kBuiChartIntents[i].question)}',
                _selectedIntentId == kBuiChartIntents[i].id,
                () => setState(() {
                  final id = kBuiChartIntents[i].id;
                  _selectedIntentId = _selectedIntentId == id ? null : id;
                }),
              ),
          ],
        ),
      ),
    ];

    if (visibleIntents.isEmpty) {
      slivers.add(
        SliverToBoxAdapter(child: _buildEmptySearchState(chartTheme, scale)),
      );
      return slivers;
    }

    for (final intent in visibleIntents) {
      final canonicalIdx = kBuiChartIntents.indexOf(intent) + 1;
      final picks = <BuiChartIntentPick>[
        for (final p in intent.picks)
          if (needle.isEmpty ||
              intent.question.toLowerCase().contains(needle.toLowerCase()) ||
              p.when.toLowerCase().contains(needle.toLowerCase()) ||
              (widget.catalog.bySlug(p.slug)?.matchesQuery(needle) ?? false))
            p,
      ];
      if (picks.isEmpty) continue;

      slivers.add(
        SliverToBoxAdapter(
          child: _SectionBanner(
            kicker: 'INTENT ${canonicalIdx.toString().padLeft(2, '0')} / 15',
            title: intent.question,
            blurb: intent.blurb,
            countText: '${picks.length} recommended charts',
            chartTheme: chartTheme,
          ),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: 14.0 * scale,
            vertical: 8.0 * scale,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 10.0 * scale,
              crossAxisSpacing: 10.0 * scale,
              mainAxisExtent: 268.0 * scale,
            ),
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              final pick = picks[index];
              final item = widget.catalog.bySlug(pick.slug);
              if (item == null) return const SizedBox.shrink();
              return ShowcaseChartCard(
                item: item,
                seed: widget.seed,
                rationaleOverride: pick.when,
                compact: true,
                onOpenChart: widget.onOpenChart,
              );
            }, childCount: picks.length),
          ),
        ),
      );
    }
    return slivers;
  }

  List<Widget> _buildDomainSlivers({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required int cols,
    required String needle,
  }) {
    final visibleDomains = <BuiChartDomainSpec>[];
    for (final domain in kBuiChartDomains) {
      if (_selectedDomainId != null && domain.id != _selectedDomainId) continue;
      if (needle.isNotEmpty) {
        final q = needle.toLowerCase();
        final headerMatches =
            domain.title.toLowerCase().contains(q) ||
            domain.blurb.toLowerCase().contains(q);
        final anySlugMatches = domain.chartSlugs.any(
          (String slug) =>
              widget.catalog.bySlug(slug)?.matchesQuery(needle) ?? false,
        );
        if (!headerMatches && !anySlugMatches) continue;
      }
      visibleDomains.add(domain);
    }

    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: _buildSubFilterStrip(
          chartTheme: chartTheme,
          scale: scale,
          allLabel: 'All 10 fields',
          allSelected: _selectedDomainId == null,
          onSelectAll: () => setState(() => _selectedDomainId = null),
          chips: <(String, String, bool, VoidCallback)>[
            for (final domain in kBuiChartDomains)
              (
                domain.id,
                domain.title,
                _selectedDomainId == domain.id,
                () => setState(() {
                  _selectedDomainId = _selectedDomainId == domain.id
                      ? null
                      : domain.id;
                }),
              ),
          ],
        ),
      ),
    ];

    if (visibleDomains.isEmpty) {
      slivers.add(
        SliverToBoxAdapter(child: _buildEmptySearchState(chartTheme, scale)),
      );
      return slivers;
    }

    for (final domain in visibleDomains) {
      final items = <ShowcaseChartItem>[
        for (final slug in domain.chartSlugs)
          if (widget.catalog.bySlug(slug) != null &&
              (needle.isEmpty ||
                  domain.title.toLowerCase().contains(needle.toLowerCase()) ||
                  widget.catalog.bySlug(slug)!.matchesQuery(needle)))
            widget.catalog.bySlug(slug)!,
      ];
      if (items.isEmpty) continue;

      slivers.add(
        SliverToBoxAdapter(
          child: _SectionBanner(
            kicker: 'BY FIELD · ${domain.id.toUpperCase()}',
            title: domain.title,
            blurb: domain.blurb,
            countText: '${items.length} charts',
            chartTheme: chartTheme,
          ),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: 14.0 * scale,
            vertical: 8.0 * scale,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 10.0 * scale,
              crossAxisSpacing: 10.0 * scale,
              mainAxisExtent: 268.0 * scale,
            ),
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              return ShowcaseChartCard(
                item: items[index],
                seed: widget.seed,
                compact: true,
                onOpenChart: widget.onOpenChart,
              );
            }, childCount: items.length),
          ),
        ),
      );
    }
    return slivers;
  }

  List<Widget> _buildAll80FamilySlivers({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required int cols,
    required String needle,
  }) {
    final slivers = <Widget>[
      SliverToBoxAdapter(
        child: _buildSubFilterStrip(
          chartTheme: chartTheme,
          scale: scale,
          allLabel: 'All 11 families (80)',
          allSelected: _selectedFamily == null,
          onSelectAll: () => setState(() => _selectedFamily = null),
          chips: <(String, String, bool, VoidCallback)>[
            for (final fam in BuiChartFamily.values)
              (
                fam.id,
                fam.title,
                _selectedFamily == fam,
                () => setState(() {
                  _selectedFamily = _selectedFamily == fam ? null : fam;
                }),
              ),
          ],
        ),
      ),
    ];

    var anyShown = false;
    for (final fam in BuiChartFamily.values) {
      if (_selectedFamily != null && _selectedFamily != fam) continue;
      final famItems = <ShowcaseChartItem>[
        for (final item in widget.catalog.items)
          if (item.family == fam && item.matchesQuery(needle)) item,
      ];
      if (famItems.isEmpty) continue;
      anyShown = true;

      var famExampleSum = 0;
      for (final c in famItems) {
        famExampleSum += c.exampleCount;
      }

      slivers.add(
        SliverToBoxAdapter(
          child: _SectionBanner(
            kicker: 'FAMILY · ${fam.id.toUpperCase()}',
            title: fam.title,
            blurb: fam.blurb,
            countText: '${famItems.length} charts · $famExampleSum examples',
            chartTheme: chartTheme,
          ),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: 14.0 * scale,
            vertical: 8.0 * scale,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 10.0 * scale,
              crossAxisSpacing: 10.0 * scale,
              mainAxisExtent: 268.0 * scale,
            ),
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              return ShowcaseChartCard(
                item: famItems[index],
                seed: widget.seed,
                compact: true,
                onOpenChart: widget.onOpenChart,
              );
            }, childCount: famItems.length),
          ),
        ),
      );
    }

    if (!anyShown) {
      slivers.add(
        SliverToBoxAdapter(child: _buildEmptySearchState(chartTheme, scale)),
      );
    }
    return slivers;
  }

  Widget _buildSubFilterStrip({
    required BuiChartTheme chartTheme,
    required double scale,
    required String allLabel,
    required bool allSelected,
    required VoidCallback onSelectAll,
    required List<(String, String, bool, VoidCallback)> chips,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14.0 * scale,
        vertical: 10.0 * scale,
      ),
      decoration: BoxDecoration(
        color: chartTheme.frame.background,
        border: Border(
          bottom: BorderSide(
            color: chartTheme.frame.border,
            width: chartTheme.metrics.px,
          ),
        ),
      ),
      child: Wrap(
        spacing: 6.0 * scale,
        runSpacing: 6.0 * scale,
        children: <Widget>[
          _FilterChipButton(
            label: allLabel,
            selected: allSelected,
            chartTheme: chartTheme,
            onTap: onSelectAll,
          ),
          for (final chip in chips)
            _FilterChipButton(
              label: chip.$2,
              selected: chip.$3,
              chartTheme: chartTheme,
              onTap: chip.$4,
            ),
        ],
      ),
    );
  }

  Widget _buildEmptySearchState(BuiChartTheme chartTheme, double scale) {
    return Padding(
      padding: EdgeInsets.all(32.0 * scale),
      child: Center(
        child: Text(
          'No charts or examples match "${widget.searchQuery}". Try clearing a filter or searching by family (e.g. Finance, Heatmap, Sankey).',
          textAlign: TextAlign.center,
          style: BuiTypography.style(
            metrics: chartTheme.metrics,
            color: chartTheme.frame.mutedForeground,
            fontSizeOverride: 12.0 * scale,
          ),
        ),
      ),
    );
  }

  static String _shortQuestion(String q) {
    final trimmed = q
        .replaceFirst('I want to ', '')
        .replaceFirst('I work with ', '')
        .replaceFirst('I study ', '')
        .replaceFirst('I am ', '');
    if (trimmed.isEmpty) return q;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}

class _PickerTabButton extends StatelessWidget {
  const _PickerTabButton({
    required this.label,
    required this.badge,
    required this.selected,
    required this.chartTheme,
    required this.onTap,
  });

  final String label;
  final String badge;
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
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 12.0 * scale,
              vertical: 6.0 * scale,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.18)
                  : chartTheme.frame.secondary,
              borderRadius: BorderRadius.circular(5.0 * scale),
              border: Border.all(
                color: selected ? accent : chartTheme.frame.border,
                width: selected
                    ? 1.5 * chartTheme.metrics.px
                    : chartTheme.metrics.px,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: selected
                        ? chartTheme.buiTheme.textHi
                        : chartTheme.frame.foreground,
                    bold: selected,
                    fontSizeOverride: 11.5 * scale,
                  ),
                ),
                SizedBox(width: 6.0 * scale),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected
                        ? accent.withValues(alpha: 0.25)
                        : chartTheme.frame.muted,
                    borderRadius: BorderRadius.circular(3.0 * scale),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 5.0 * scale,
                      vertical: 1.0 * scale,
                    ),
                    child: Text(
                      badge,
                      style: BuiTypography.style(
                        metrics: chartTheme.metrics,
                        color: selected
                            ? accent
                            : chartTheme.frame.mutedForeground,
                        bold: true,
                        fontSizeOverride: 10.0 * scale,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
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
      label: label,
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
                  ? accent.withValues(alpha: 0.18)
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

class _SectionBanner extends StatelessWidget {
  const _SectionBanner({
    required this.kicker,
    required this.title,
    required this.blurb,
    required this.countText,
    required this.chartTheme,
  });

  final String kicker;
  final String title;
  final String blurb;
  final String countText;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.0 * scale,
        14.0 * scale,
        14.0 * scale,
        4.0 * scale,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                kicker,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: chartTheme.colors.series(0),
                  bold: true,
                  fontSizeOverride: 10.0 * scale,
                ),
              ),
              const Spacer(),
              Text(
                countText,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: chartTheme.frame.mutedForeground,
                  fontSizeOverride: 10.5 * scale,
                ),
              ),
            ],
          ),
          SizedBox(height: 3.0 * scale),
          Text(
            title,
            style: BuiTypography.style(
              metrics: metrics,
              color: chartTheme.buiTheme.textHi,
              bold: true,
              fontSizeOverride: 15.0 * scale,
            ),
          ),
          if (blurb.isNotEmpty) ...<Widget>[
            SizedBox(height: 2.0 * scale),
            Text(
              blurb,
              style: BuiTypography.style(
                metrics: metrics,
                color: chartTheme.frame.mutedForeground,
                fontSizeOverride: 11.5 * scale,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
