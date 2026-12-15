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

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

import '../showcase_catalog.dart';

/// Per-Chart Interactive Detail Page (`/charts/<slug>`, matching `chart-page.tsx`,
/// `stage.tsx`, and `example-list.tsx` on `https://bui.preetham.top/charts`).
class ChartDetailView extends StatefulWidget {
  const ChartDetailView({
    super.key,
    required this.item,
    required this.catalog,
    required this.seed,
    required this.onShuffleSeed,
    required this.onOpenChart,
    required this.onBackToAll,
    this.initialExampleIndex = 0,
  });

  final ShowcaseChartItem item;
  final ShowcaseCatalog catalog;
  final int seed;
  final VoidCallback onShuffleSeed;
  final void Function(String slug, {int? exampleIndex, String? section})
  onOpenChart;
  final VoidCallback onBackToAll;
  final int initialExampleIndex;

  @override
  State<ChartDetailView> createState() => _ChartDetailViewState();
}

class _ChartDetailViewState extends State<ChartDetailView> {
  final ScrollController _scrollController = ScrollController();
  late int _stageExampleIndex;
  int _zoomResetGeneration = 0;
  bool _stageCodeOpen = false;
  bool _stageCopied = false;
  final Set<int> _expandedExampleCodes = <int>{};
  int? _copiedExampleIndex;
  Timer? _copyResetTimer;

  @override
  void initState() {
    super.initState();
    _stageExampleIndex = _clampEx(widget.initialExampleIndex);
  }

  @override
  void didUpdateWidget(ChartDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.slug != widget.item.slug) {
      _stageExampleIndex = _clampEx(widget.initialExampleIndex);
      _zoomResetGeneration = 0;
      _expandedExampleCodes.clear();
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
    } else if (oldWidget.initialExampleIndex != widget.initialExampleIndex) {
      _stageExampleIndex = _clampEx(widget.initialExampleIndex);
    }
  }

  @override
  void dispose() {
    _copyResetTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  int _clampEx(int idx) {
    final len = widget.item.resolvedExamples.length;
    if (len <= 0) return 0;
    return idx.clamp(0, len - 1);
  }

  void _stepExample(int delta) {
    final len = widget.item.resolvedExamples.length;
    if (len <= 0) return;
    setState(() {
      _stageExampleIndex = (_stageExampleIndex + delta + len) % len;
    });
  }

  void _runInStage(int index) {
    setState(() {
      _stageExampleIndex = _clampEx(index);
    });
    if (_scrollController.hasClients) {
      unawaited(
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  Future<void> _copySnippet(String code, {int? exampleIdx}) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    setState(() {
      if (exampleIdx == null) {
        _stageCopied = true;
      } else {
        _copiedExampleIndex = exampleIdx;
      }
    });
    _copyResetTimer?.cancel();
    _copyResetTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      setState(() {
        _stageCopied = false;
        _copiedExampleIndex = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    final item = widget.item;
    final doc = item.resolvedDoc;
    final examples = item.resolvedExamples;
    final activeEx = examples[_clampEx(_stageExampleIndex)];
    final (prevChart, nextChart) = widget.catalog.neighbours(item.slug);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final twoColExamples =
            item.galleryLayout == BuiChartGalleryLayout.grid2 &&
            constraints.maxWidth >= 820.0 * scale;

        return SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.all(16.0 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Page Header & Breadcrumb
              _buildPageHeader(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                item: item,
                doc: doc,
                prevChart: prevChart,
                nextChart: nextChart,
              ),
              SizedBox(height: 14.0 * scale),

              // 2. Interactive Live Stage + Collapsible Copyable Source Drawer
              _buildLiveStageCard(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                item: item,
                examples: examples,
                activeEx: activeEx,
              ),
              SizedBox(height: 18.0 * scale),

              // 3. Responsive ExampleList of ALL N Runnable Examples
              _buildExampleListSection(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                examples: examples,
                twoColumns: twoColExamples,
              ),
              SizedBox(height: 18.0 * scale),

              // 4. Full Editorial Documentation Cards
              _buildEditorialDocs(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                doc: doc,
              ),
              SizedBox(height: 18.0 * scale),

              // 5. Previous / Next Chart Navigation Footer
              _buildPrevNextFooter(
                chartTheme: chartTheme,
                metrics: metrics,
                scale: scale,
                prevChart: prevChart,
                nextChart: nextChart,
              ),
              SizedBox(height: 20.0 * scale),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPageHeader({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required ShowcaseChartItem item,
    required BuiChartDocSpec doc,
    required ShowcaseChartItem prevChart,
    required ShowcaseChartItem nextChart,
  }) {
    final accent = chartTheme.colors.series((item.order - 1) % 12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: chartTheme.buiTheme.box.inner,
        borderRadius: BorderRadius.circular(6.0 * scale),
        border: Border.all(color: chartTheme.frame.border, width: metrics.px),
      ),
      child: Padding(
        padding: EdgeInsets.all(14.0 * scale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                GestureDetector(
                  onTap: widget.onBackToAll,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Text(
                      'Charts',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.colors.series(0),
                        bold: true,
                        fontSizeOverride: 11.0 * scale,
                      ),
                    ),
                  ),
                ),
                Text(
                  '  /  ${item.group == BuiChartGroup.base ? 'Base' : item.family.title}  /  #${item.order.toString().padLeft(2, '0')}',
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: chartTheme.frame.mutedForeground,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
                const Spacer(),
                BuiButton(
                  text: prevChart.name,
                  icon: BuiIcons.triaLeft,
                  tooltip:
                      'Previous chart (#${prevChart.order} ${prevChart.name})',
                  onPressed: () => widget.onOpenChart(prevChart.slug),
                ),
                SizedBox(width: 6.0 * scale),
                BuiButton(
                  text: nextChart.name,
                  icon: BuiIcons.triaRight,
                  tooltip: 'Next chart (#${nextChart.order} ${nextChart.name})',
                  onPressed: () => widget.onOpenChart(nextChart.slug),
                ),
              ],
            ),
            SizedBox(height: 8.0 * scale),
            Wrap(
              spacing: 8.0 * scale,
              runSpacing: 6.0 * scale,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  item.name,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: chartTheme.buiTheme.textHi,
                    bold: true,
                    fontSizeOverride: 20.0 * scale,
                  ),
                ),
                _DetailPill(
                  text: '<${item.tag} />',
                  color: accent,
                  chartTheme: chartTheme,
                ),
                _DetailPill(
                  text: item.dartClassName,
                  color: chartTheme.colors.series(2),
                  chartTheme: chartTheme,
                ),
                _DetailPill(
                  text: '${item.exampleCount} examples',
                  color: chartTheme.frame.mutedForeground,
                  chartTheme: chartTheme,
                ),
                _DetailPill(
                  text: item.upstreamSource,
                  color: chartTheme.frame.mutedForeground,
                  chartTheme: chartTheme,
                ),
              ],
            ),
            if (doc.tagline.isNotEmpty) ...<Widget>[
              SizedBox(height: 8.0 * scale),
              Text(
                doc.tagline,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: chartTheme.frame.foreground.withValues(alpha: 0.90),
                  fontSizeOverride: 12.5 * scale,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLiveStageCard({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required ShowcaseChartItem item,
    required List<BuiChartExample> examples,
    required BuiChartExample activeEx,
  }) {
    final snippet = activeEx.codeSnippet.isNotEmpty
        ? activeEx.codeSnippet
        : '// ${item.dartClassName} — ${activeEx.title}\nreturn ${item.dartClassName}(...);';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: chartTheme.buiTheme.box.inner,
        borderRadius: BorderRadius.circular(6.0 * scale),
        border: Border.all(color: chartTheme.frame.border, width: metrics.px),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Stage controls bar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * scale,
              vertical: 6.0 * scale,
            ),
            child: Row(
              children: <Widget>[
                BuiButton(
                  icon: BuiIcons.triaLeft,
                  tooltip: 'Previous example',
                  onPressed: () => _stepExample(-1),
                ),
                SizedBox(width: 6.0 * scale),
                Text(
                  '${(_stageExampleIndex + 1).toString().padLeft(2, '0')} / '
                  '${examples.length.toString().padLeft(2, '0')}',
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: chartTheme.buiTheme.textHi,
                    bold: true,
                    fontSizeOverride: 11.5 * scale,
                  ),
                ),
                SizedBox(width: 6.0 * scale),
                BuiButton(
                  icon: BuiIcons.triaRight,
                  tooltip: 'Next example',
                  onPressed: () => _stepExample(1),
                ),
                SizedBox(width: 12.0 * scale),
                BuiButton(
                  text: 'Shuffle stage',
                  icon: BuiIcons.fileRefresh,
                  tooltip: 'Reseed synthetic data',
                  onPressed: widget.onShuffleSeed,
                ),
                SizedBox(width: 6.0 * scale),
                BuiButton(
                  text: 'Reset zoom',
                  icon: BuiIcons.fullscreenExit,
                  tooltip: 'Reset stage zoom and selection',
                  onPressed: () => setState(() => _zoomResetGeneration++),
                ),
                SizedBox(width: 6.0 * scale),
                BuiToggle(
                  value: _stageCodeOpen,
                  label: 'Source code',
                  icon: BuiIcons.fileText,
                  tooltip: 'Show or hide Dart source code for active example',
                  onChanged: (bool open) =>
                      setState(() => _stageCodeOpen = open),
                ),
                SizedBox(width: 6.0 * scale),
                BuiButton(
                  text: _stageCopied ? 'Copied!' : 'Copy code',
                  icon: BuiIcons.copydown,
                  tooltip: 'Copy active example source snippet to clipboard',
                  onPressed: () => _copySnippet(snippet),
                ),
              ],
            ),
          ),
          Container(height: metrics.px, color: chartTheme.frame.border),
          // Quick example switcher strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * scale,
              vertical: 6.0 * scale,
            ),
            child: Row(
              children: <Widget>[
                for (var i = 0; i < examples.length; i++) ...<Widget>[
                  if (i > 0) SizedBox(width: 5.0 * scale),
                  _ExampleSelectorPill(
                    index: i,
                    title: examples[i].title,
                    selected: i == _stageExampleIndex,
                    chartTheme: chartTheme,
                    onTap: () => setState(() => _stageExampleIndex = i),
                  ),
                ],
              ],
            ),
          ),
          Container(height: metrics.px, color: chartTheme.frame.border),
          // Main interactive stage canvas
          Container(
            height: 350.0 * scale,
            color: chartTheme.frame.background,
            padding: EdgeInsets.all(12.0 * scale),
            child: KeyedSubtree(
              key: ValueKey<String>(
                'stage:${item.slug}:${activeEx.id}:$_zoomResetGeneration',
              ),
              child: RepaintBoundary(
                child: activeEx.builder(context, seed: widget.seed),
              ),
            ),
          ),
          Container(height: metrics.px, color: chartTheme.frame.border),
          // Active example caption
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 12.0 * scale,
              vertical: 8.0 * scale,
            ),
            child: Row(
              children: <Widget>[
                Text(
                  (_stageExampleIndex + 1).toString().padLeft(2, '0'),
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: chartTheme.colors.series(0),
                    bold: true,
                    fontSizeOverride: 11.5 * scale,
                  ),
                ),
                SizedBox(width: 8.0 * scale),
                Text(
                  activeEx.title,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: chartTheme.buiTheme.textHi,
                    bold: true,
                    fontSizeOverride: 12.0 * scale,
                  ),
                ),
                if (activeEx.description.isNotEmpty) ...<Widget>[
                  SizedBox(width: 10.0 * scale),
                  Expanded(
                    child: Text(
                      activeEx.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.frame.mutedForeground,
                        fontSizeOverride: 11.5 * scale,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Collapsible copyable source code drawer
          if (_stageCodeOpen) ...<Widget>[
            Container(height: metrics.px, color: chartTheme.frame.border),
            _CodeDrawerBox(
              code: snippet,
              copied: _stageCopied,
              onCopy: () => _copySnippet(snippet),
              chartTheme: chartTheme,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildExampleListSection({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required List<BuiChartExample> examples,
    required bool twoColumns,
  }) {
    Widget buildExampleCard(int i) {
      final ex = examples[i];
      final isStageActive = i == _stageExampleIndex;
      final isCodeOpen = _expandedExampleCodes.contains(i);
      final snippet = ex.codeSnippet.isNotEmpty
          ? ex.codeSnippet
          : '// ${widget.item.dartClassName} — ${ex.title}\nreturn ${widget.item.dartClassName}(...);';

      return DecoratedBox(
        decoration: BoxDecoration(
          color: chartTheme.buiTheme.box.inner,
          borderRadius: BorderRadius.circular(5.0 * scale),
          border: Border.all(
            color: isStageActive
                ? chartTheme.colors.series(0)
                : chartTheme.frame.border,
            width: isStageActive ? 1.5 * metrics.px : metrics.px,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.all(10.0 * scale),
              child: Row(
                children: <Widget>[
                  Text(
                    (i + 1).toString().padLeft(2, '0'),
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: chartTheme.colors.series(0),
                      bold: true,
                      fontSizeOverride: 11.5 * scale,
                    ),
                  ),
                  SizedBox(width: 8.0 * scale),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          ex.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: chartTheme.buiTheme.textHi,
                            bold: true,
                            fontSizeOverride: 12.0 * scale,
                          ),
                        ),
                        if (ex.description.isNotEmpty)
                          Text(
                            ex.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: chartTheme.frame.mutedForeground,
                              fontSizeOverride: 10.5 * scale,
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6.0 * scale),
                  BuiButton(
                    text: isStageActive ? 'Active' : 'Run',
                    icon: BuiIcons.play,
                    tooltip: 'Load example ${i + 1} into top live stage',
                    onPressed: () => _runInStage(i),
                  ),
                  SizedBox(width: 4.0 * scale),
                  BuiToggle(
                    value: isCodeOpen,
                    label: 'Code',
                    tooltip: 'Toggle source snippet for ${ex.title}',
                    onChanged: (bool open) {
                      setState(() {
                        if (open) {
                          _expandedExampleCodes.add(i);
                        } else {
                          _expandedExampleCodes.remove(i);
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            Container(height: metrics.px, color: chartTheme.frame.border),
            SizedBox(
              height: 220.0 * scale,
              child: ColoredBox(
                color: chartTheme.frame.background,
                child: Padding(
                  padding: EdgeInsets.all(8.0 * scale),
                  child: RepaintBoundary(
                    child: ex.builder(context, seed: widget.seed),
                  ),
                ),
              ),
            ),
            if (isCodeOpen) ...<Widget>[
              Container(height: metrics.px, color: chartTheme.frame.border),
              _CodeDrawerBox(
                code: snippet,
                copied: _copiedExampleIndex == i,
                onCopy: () => _copySnippet(snippet, exampleIdx: i),
                chartTheme: chartTheme,
              ),
            ],
          ],
        ),
      );
    }

    final rows = <Widget>[];
    if (twoColumns) {
      for (var i = 0; i < examples.length; i += 2) {
        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: 10.0 * scale),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(child: buildExampleCard(i)),
                SizedBox(width: 10.0 * scale),
                Expanded(
                  child: i + 1 < examples.length
                      ? buildExampleCard(i + 1)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        );
      }
    } else {
      for (var i = 0; i < examples.length; i++) {
        rows.add(
          Padding(
            padding: EdgeInsets.only(bottom: 10.0 * scale),
            child: buildExampleCard(i),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'RUN THEM · ${examples.length} EXAMPLES',
          style: BuiTypography.style(
            metrics: metrics,
            color: chartTheme.colors.series(0),
            bold: true,
            fontSizeOverride: 10.5 * scale,
          ),
        ),
        SizedBox(height: 3.0 * scale),
        Text(
          '${examples.length} runnable examples',
          style: BuiTypography.style(
            metrics: metrics,
            color: chartTheme.buiTheme.textHi,
            bold: true,
            fontSizeOverride: 16.0 * scale,
          ),
        ),
        SizedBox(height: 8.0 * scale),
        ...rows,
      ],
    );
  }

  Widget _buildEditorialDocs({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required BuiChartDocSpec doc,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Summary & Anatomy
        if (doc.summary.isNotEmpty || doc.anatomy.isNotEmpty) ...<Widget>[
          _DocSectionCard(
            kicker: 'OVERVIEW & ANATOMY',
            title: 'Summary',
            chartTheme: chartTheme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (doc.summary.isNotEmpty)
                  Text(
                    doc.summary,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: chartTheme.frame.foreground,
                      fontSizeOverride: 12.0 * scale,
                    ),
                  ),
                if (doc.summary.isNotEmpty && doc.anatomy.isNotEmpty)
                  SizedBox(height: 8.0 * scale),
                if (doc.anatomy.isNotEmpty)
                  Text(
                    doc.anatomy,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: chartTheme.frame.mutedForeground,
                      fontSizeOverride: 11.5 * scale,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 12.0 * scale),
        ],

        // When to use / When to avoid
        if (doc.useWhen.isNotEmpty || doc.avoidWhen.isNotEmpty) ...<Widget>[
          _DocSectionCard(
            kicker: 'DECISION GUIDE',
            title: 'When to use it, and when not to',
            chartTheme: chartTheme,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: _BulletColumn(
                    heading: 'Reach for it when',
                    accent: chartTheme.colors.good,
                    items: doc.useWhen,
                    chartTheme: chartTheme,
                  ),
                ),
                SizedBox(width: 14.0 * scale),
                Expanded(
                  child: _BulletColumn(
                    heading: 'Skip it when',
                    accent: chartTheme.colors.bad,
                    items: doc.avoidWhen,
                    chartTheme: chartTheme,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.0 * scale),
        ],

        // How to read
        if (doc.reading.isNotEmpty) ...<Widget>[
          _DocSectionCard(
            kicker: 'INTERPRETATION',
            title: 'How to read it',
            chartTheme: chartTheme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (var i = 0; i < doc.reading.length; i++) ...<Widget>[
                  if (i > 0) SizedBox(height: 6.0 * scale),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${(i + 1).toString().padLeft(2, '0')}  ',
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: chartTheme.colors.series(0),
                          bold: true,
                          fontSizeOverride: 11.5 * scale,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          doc.reading[i],
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: chartTheme.frame.foreground,
                            fontSizeOverride: 11.5 * scale,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 12.0 * scale),
        ],

        // Practical tips / pitfalls
        if (doc.tips.isNotEmpty) ...<Widget>[
          _DocSectionCard(
            kicker: 'PRACTICAL ADVICE',
            title: 'Tips & pitfalls',
            chartTheme: chartTheme,
            child: _BulletColumn(
              heading: 'Keep in mind',
              accent: chartTheme.frame.warning,
              items: doc.tips,
              chartTheme: chartTheme,
            ),
          ),
          SizedBox(height: 12.0 * scale),
        ],

        // Mathematics
        if (doc.math.isNotEmpty) ...<Widget>[
          _DocSectionCard(
            kicker: 'FORMULAS & PROJECTIONS',
            title: 'The math behind it',
            chartTheme: chartTheme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (var i = 0; i < doc.math.length; i++) ...<Widget>[
                  if (i > 0) SizedBox(height: 10.0 * scale),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: chartTheme.frame.background,
                      borderRadius: BorderRadius.circular(4.0 * scale),
                      border: Border.all(
                        color: chartTheme.frame.border,
                        width: metrics.px,
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(10.0 * scale),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            doc.math[i].name,
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: chartTheme.buiTheme.textHi,
                              bold: true,
                              fontSizeOverride: 12.0 * scale,
                            ),
                          ),
                          if (doc.math[i].formula.isNotEmpty) ...<Widget>[
                            SizedBox(height: 5.0 * scale),
                            Text(
                              doc.math[i].formula,
                              style: BuiTypography.style(
                                metrics: metrics,
                                color: chartTheme.colors.series(1),
                                bold: true,
                                fontSizeOverride: 11.5 * scale,
                              ),
                            ),
                          ],
                          if (doc.math[i].note.isNotEmpty) ...<Widget>[
                            SizedBox(height: 5.0 * scale),
                            Text(
                              doc.math[i].note,
                              style: BuiTypography.style(
                                metrics: metrics,
                                color: chartTheme.frame.mutedForeground,
                                fontSizeOverride: 11.5 * scale,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 12.0 * scale),
        ],

        // Origin Story
        if (doc.story != null) ...<Widget>[
          _DocSectionCard(
            kicker: 'ORIGIN STORY · ${doc.story!.year}',
            title: doc.story!.who,
            chartTheme: chartTheme,
            child: Text(
              doc.story!.body,
              style: BuiTypography.style(
                metrics: metrics,
                color: chartTheme.frame.foreground,
                fontSizeOverride: 12.0 * scale,
              ),
            ),
          ),
          SizedBox(height: 12.0 * scale),
        ],

        // Related Charts
        if (doc.related.isNotEmpty)
          _DocSectionCard(
            kicker: 'KEEP GOING',
            title: 'Related charts',
            chartTheme: chartTheme,
            child: Wrap(
              spacing: 8.0 * scale,
              runSpacing: 8.0 * scale,
              children: <Widget>[
                for (final rel in doc.related)
                  _buildRelatedChip(rel, chartTheme, metrics, scale),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildRelatedChip(
    BuiChartRelatedRef rel,
    BuiChartTheme chartTheme,
    BuiMetrics metrics,
    double scale,
  ) {
    final target = widget.catalog.bySlug(rel.slug);
    final label = target?.name ?? rel.slug;
    return Semantics(
      button: true,
      label: 'Related chart $label',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onOpenChart(rel.slug),
          child: Container(
            width: 280.0 * scale,
            padding: EdgeInsets.all(10.0 * scale),
            decoration: BoxDecoration(
              color: chartTheme.frame.background,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: chartTheme.frame.border,
                width: metrics.px,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: chartTheme.colors.series(0),
                          bold: true,
                          fontSizeOverride: 12.0 * scale,
                        ),
                      ),
                    ),
                    if (target != null)
                      Text(
                        '<${target.tag}>',
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: chartTheme.frame.mutedForeground,
                          fontSizeOverride: 10.5 * scale,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 4.0 * scale),
                Text(
                  rel.why,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: chartTheme.frame.mutedForeground,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrevNextFooter({
    required BuiChartTheme chartTheme,
    required BuiMetrics metrics,
    required double scale,
    required ShowcaseChartItem prevChart,
    required ShowcaseChartItem nextChart,
  }) {
    return Row(
      children: <Widget>[
        Expanded(
          child: BuiButton(
            text: '← #${prevChart.order} ${prevChart.name}',
            onPressed: () => widget.onOpenChart(prevChart.slug),
          ),
        ),
        SizedBox(width: 10.0 * scale),
        Expanded(
          child: BuiButton(
            text: '#${nextChart.order} ${nextChart.name} →',
            onPressed: () => widget.onOpenChart(nextChart.slug),
          ),
        ),
      ],
    );
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill({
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
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4.0 * scale),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: chartTheme.metrics.px,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 7.0 * scale,
          vertical: 2.5 * scale,
        ),
        child: Text(
          text,
          style: BuiTypography.style(
            metrics: chartTheme.metrics,
            color: color,
            bold: true,
            fontSizeOverride: 10.5 * scale,
          ),
        ),
      ),
    );
  }
}

class _ExampleSelectorPill extends StatelessWidget {
  const _ExampleSelectorPill({
    required this.index,
    required this.title,
    required this.selected,
    required this.chartTheme,
    required this.onTap,
  });

  final int index;
  final String title;
  final bool selected;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    final accent = chartTheme.colors.series(0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 8.0 * scale,
            vertical: 3.5 * scale,
          ),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.18)
                : chartTheme.frame.background,
            borderRadius: BorderRadius.circular(4.0 * scale),
            border: Border.all(
              color: selected ? accent : chartTheme.frame.border,
              width: chartTheme.metrics.px,
            ),
          ),
          child: Text(
            '${(index + 1).toString().padLeft(2, '0')} $title',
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
    );
  }
}

class _CodeDrawerBox extends StatelessWidget {
  const _CodeDrawerBox({
    required this.code,
    required this.copied,
    required this.onCopy,
    required this.chartTheme,
  });

  final String code;
  final bool copied;
  final VoidCallback onCopy;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    return ColoredBox(
      color: chartTheme.frame.background,
      child: Padding(
        padding: EdgeInsets.all(12.0 * scale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  'DART SOURCE SNIPPET',
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: chartTheme.frame.mutedForeground,
                    bold: true,
                    fontSizeOverride: 10.0 * scale,
                  ),
                ),
                const Spacer(),
                BuiButton(
                  text: copied ? 'Copied!' : 'Copy snippet',
                  icon: BuiIcons.copydown,
                  onPressed: onCopy,
                ),
              ],
            ),
            SizedBox(height: 6.0 * scale),
            Text(
              code,
              style: BuiTypography.style(
                metrics: metrics,
                color: chartTheme.frame.foreground,
                fontSizeOverride: 11.0 * scale,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocSectionCard extends StatelessWidget {
  const _DocSectionCard({
    required this.kicker,
    required this.title,
    required this.chartTheme,
    required this.child,
  });

  final String kicker;
  final String title;
  final BuiChartTheme chartTheme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: chartTheme.buiTheme.box.inner,
        borderRadius: BorderRadius.circular(6.0 * scale),
        border: Border.all(color: chartTheme.frame.border, width: metrics.px),
      ),
      child: Padding(
        padding: EdgeInsets.all(14.0 * scale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
            SizedBox(height: 10.0 * scale),
            child,
          ],
        ),
      ),
    );
  }
}

class _BulletColumn extends StatelessWidget {
  const _BulletColumn({
    required this.heading,
    required this.accent,
    required this.items,
    required this.chartTheme,
  });

  final String heading;
  final Color accent;
  final List<String> items;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final metrics = chartTheme.metrics;
    final scale = metrics.scale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          heading,
          style: BuiTypography.style(
            metrics: metrics,
            color: accent,
            bold: true,
            fontSizeOverride: 11.5 * scale,
          ),
        ),
        SizedBox(height: 6.0 * scale),
        for (final line in items)
          Padding(
            padding: EdgeInsets.only(bottom: 5.0 * scale),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '•  ',
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: accent,
                    bold: true,
                    fontSizeOverride: 11.5 * scale,
                  ),
                ),
                Expanded(
                  child: Text(
                    line,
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
      ],
    );
  }
}
