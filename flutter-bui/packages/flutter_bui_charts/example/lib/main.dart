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

import 'src/showcase_catalog.dart';
import 'src/views/all_charts_grid_view.dart';
import 'src/views/chart_detail_view.dart';
import 'src/views/dashboards_view.dart';
import 'src/views/landing_picker_view.dart';

export 'src/showcase_catalog.dart';

void main() {
  final themeParam = Uri.base.queryParameters['theme']?.toLowerCase();
  final initialIsDark = themeParam != 'light';
  runApp(BuiChartsShowcaseShell(initialIsDark: initialIsDark));
}

/// Full Interactive BUI Charts Showcase Sample App recreating
/// `https://bui.preetham.top/charts` and `BUI/addons/bui-charts/examples/gallery/`
/// inside native Blender 5.x desktop/web chrome.
class BuiChartsShowcaseShell extends StatefulWidget {
  const BuiChartsShowcaseShell({
    super.key,
    this.initialViewMode = BuiShowcaseViewMode.picker,
    this.initialPickerTab = BuiPickerTab.pickAChart,
    this.initialChartSlug,
    this.initialExampleIndex = 0,
    this.initialDashboardId = 'checkout_service',
    this.initialIsDark = true,
    this.initialScale = 1.0,
    this.initialFocusMode = BuiFocusMode.blenderClassic,
    this.initialSeed = 0,
    this.initialSidebarOpen = true,
    this.customCharts,
    this.customDashboards,
  });

  final BuiShowcaseViewMode initialViewMode;
  final BuiPickerTab initialPickerTab;
  final String? initialChartSlug;
  final int initialExampleIndex;
  final String initialDashboardId;
  final bool initialIsDark;
  final double initialScale;
  final BuiFocusMode initialFocusMode;
  final int initialSeed;
  final bool initialSidebarOpen;
  final List<BuiChartSpec>? customCharts;
  final List<BuiDashboardSpec>? customDashboards;

  @override
  State<BuiChartsShowcaseShell> createState() => _BuiChartsShowcaseShellState();
}

class _BuiChartsShowcaseShellState extends State<BuiChartsShowcaseShell> {
  late BuiShowcaseViewMode _viewMode;
  late BuiPickerTab _pickerTab;
  late String _selectedChartSlug;
  late int _selectedExampleIndex;
  late String _selectedDashboardId;
  late bool _isDark;
  late double _scale;
  late BuiFocusMode _focusMode;
  late int _seed;
  late bool _sidebarOpen;
  double _sidebarRatio = 0.20;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _viewMode = widget.initialChartSlug != null
        ? BuiShowcaseViewMode.chartDetail
        : widget.initialViewMode;
    _pickerTab = widget.initialPickerTab;
    _selectedChartSlug = widget.initialChartSlug ?? 'xy-chart';
    _selectedExampleIndex = widget.initialExampleIndex;
    _selectedDashboardId = widget.initialDashboardId;
    _isDark = widget.initialIsDark;
    _scale = widget.initialScale.clamp(0.85, 1.5);
    _focusMode = widget.initialFocusMode;
    _seed = widget.initialSeed;
    _sidebarOpen = widget.initialSidebarOpen;
  }

  void _openChart(String slug, {int? exampleIndex, String? section}) {
    setState(() {
      _selectedChartSlug = slug;
      _selectedExampleIndex = exampleIndex ?? 0;
      _viewMode = BuiShowcaseViewMode.chartDetail;
    });
  }

  void _openPicker([BuiPickerTab? tab]) {
    setState(() {
      _viewMode = BuiShowcaseViewMode.picker;
      if (tab != null) {
        _pickerTab = tab;
      }
    });
  }

  void _openAllGrid() {
    setState(() {
      _viewMode = BuiShowcaseViewMode.allGrid;
    });
  }

  void _openDashboards([String? dashboardId]) {
    setState(() {
      _viewMode = BuiShowcaseViewMode.dashboards;
      if (dashboardId != null) {
        _selectedDashboardId = dashboardId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ShowcaseCatalog(
      customCharts: widget.customCharts,
      customDashboards: widget.customDashboards,
    );

    return BuiApp(
      title: 'BUI Charts Showcase',
      theme: _isDark ? BuiThemeData.dark() : BuiThemeData.light(),
      scale: _scale,
      focusMode: _focusMode,
      home: Builder(
        builder: (BuildContext innerContext) =>
            _buildShell(innerContext, catalog),
      ),
    );
  }

  Widget _buildShell(BuildContext context, ShowcaseCatalog catalog) {
    final chartTheme = BuiChartTheme.of(context);
    final buiTheme = chartTheme.buiTheme;
    final metrics = chartTheme.metrics;

    final mainViewport = _buildMainViewport(catalog);

    Widget body;
    if (_sidebarOpen && MediaQuery.sizeOf(context).width >= 760.0) {
      final sidebar = _buildSidebar(chartTheme, metrics, catalog);
      body = BuiSplitter(
        axis: Axis.horizontal,
        ratio: _sidebarRatio,
        minExtent: 180.0 * metrics.scale,
        onRatioChanged: (double r) {
          setState(() => _sidebarRatio = r.clamp(0.14, 0.36));
        },
        first: sidebar,
        second: mainViewport,
      );
    } else {
      body = mainViewport;
    }

    return ColoredBox(
      color: buiTheme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildTopChrome(context, chartTheme, metrics, catalog),
          Container(height: metrics.px, color: buiTheme.panelOutline),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildTopChrome(
    BuildContext context,
    BuiChartTheme chartTheme,
    BuiMetrics metrics,
    ShowcaseCatalog catalog,
  ) {
    final buiTheme = chartTheme.buiTheme;
    final scale = metrics.scale;
    final barHeight = (34.0 * scale).roundToDouble();

    final String trailSegment = switch (_viewMode) {
      BuiShowcaseViewMode.picker => '/charts',
      BuiShowcaseViewMode.allGrid => '/charts/all',
      BuiShowcaseViewMode.chartDetail => '/charts/$_selectedChartSlug',
      BuiShowcaseViewMode.dashboards => '/dashboards/$_selectedDashboardId',
    };

    return ColoredBox(
      color: buiTheme.headerBg,
      child: SizedBox(
        height: barHeight,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 8.0 * scale),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: MediaQuery.sizeOf(context).width - 16.0 * scale,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                // Left cluster: Outliner toggle + Breadcrumb + Primary View Switchers
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    BuiToggle(
                      value: _sidebarOpen,
                      icon: BuiIcons.outliner,
                      tooltip: _sidebarOpen
                          ? 'Collapse Charts Sidebar'
                          : 'Expand Charts Sidebar',
                      onChanged: (bool open) =>
                          setState(() => _sidebarOpen = open),
                    ),
                    SizedBox(width: 6.0 * scale),
                    BuiIcon(BuiIcons.blender, size: metrics.iconSize * 1.1),
                    SizedBox(width: 5.0 * scale),
                    // Brand / Home Breadcrumb
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _openPicker(),
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Text(
                          'BUI Charts',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: buiTheme.textHi,
                            bold: true,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 6.0 * scale),
                    Text(
                      trailSegment,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: chartTheme.frame.mutedForeground,
                        fontSizeOverride: 10.5 * scale,
                      ),
                    ),
                    SizedBox(width: 10.0 * scale),
                    _NavModeChip(
                      label: 'Picker',
                      selected: _viewMode == BuiShowcaseViewMode.picker,
                      chartTheme: chartTheme,
                      onTap: () => _openPicker(),
                    ),
                    SizedBox(width: 4.0 * scale),
                    _NavModeChip(
                      label: 'All 80 charts',
                      selected: _viewMode == BuiShowcaseViewMode.allGrid,
                      chartTheme: chartTheme,
                      onTap: _openAllGrid,
                    ),
                    SizedBox(width: 4.0 * scale),
                    _NavModeChip(
                      label: 'Dashboards (${catalog.dashboards.length})',
                      selected: _viewMode == BuiShowcaseViewMode.dashboards,
                      chartTheme: chartTheme,
                      onTap: _openDashboards,
                    ),
                  ],
                ),
                SizedBox(width: 10.0 * scale),
                // Right cluster: Search + Shuffle data + Dark/Light + Scale + Focus Mode
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 200.0 * scale,
                      child: BuiSearchField(
                        value: _searchQuery,
                        placeholder: 'Search 80 charts & 867 examples…',
                        tooltip:
                            'Filter all 80 charts and 867 runnable examples by name, tag, family, or topic',
                        onChanged: (String query) {
                          setState(() {
                            _searchQuery = query;
                            if (query.trim().isNotEmpty &&
                                (_viewMode == BuiShowcaseViewMode.chartDetail ||
                                    _viewMode ==
                                        BuiShowcaseViewMode.dashboards)) {
                              _viewMode = BuiShowcaseViewMode.allGrid;
                            }
                          });
                        },
                      ),
                    ),
                    SizedBox(width: 6.0 * scale),
                    _HeaderActionChip(
                      label: 'Shuffle data',
                      icon: BuiIcons.fileRefresh,
                      chartTheme: chartTheme,
                      onTap: () => setState(() => _seed++),
                    ),
                    SizedBox(width: 6.0 * scale),
                    _HeaderActionChip(
                      label: _isDark ? 'Blender Dark' : 'Blender Light',
                      icon: _isDark
                          ? BuiIcons.shadingRendered
                          : BuiIcons.lightSun,
                      chartTheme: chartTheme,
                      onTap: () => setState(() => _isDark = !_isDark),
                    ),
                    SizedBox(width: 6.0 * scale),
                    SizedBox(
                      width: 118.0 * scale,
                      child: BuiNumberSlider(
                        label: 'Scale',
                        value: _scale,
                        min: 0.85,
                        max: 1.50,
                        softMin: 0.85,
                        softMax: 1.50,
                        step: 5.0,
                        precision: 2,
                        suffix: 'x',
                        defaultValue: 1.0,
                        tooltip: 'UI Scale (0.85x – 1.50x)',
                        onChanged: (double v) =>
                            setState(() => _scale = v.clamp(0.85, 1.50)),
                      ),
                    ),
                    SizedBox(width: 6.0 * scale),
                    SizedBox(
                      width: 138.0 * scale,
                      child: BuiEnumRow(
                        items: const <String>['Desktop', 'Accessible'],
                        value: _focusMode == BuiFocusMode.blenderClassic
                            ? 0
                            : 1,
                        tooltip:
                            'Toggle Blender Classic Desktop vs Full Accessible Focus Mode',
                        onChanged: (int idx) {
                          setState(() {
                            _focusMode = idx == 0
                                ? BuiFocusMode.blenderClassic
                                : BuiFocusMode.fullAccessible;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebar(
    BuiChartTheme chartTheme,
    BuiMetrics metrics,
    ShowcaseCatalog catalog,
  ) {
    final buiTheme = chartTheme.buiTheme;
    final scale = metrics.scale;
    final needle = _searchQuery.trim();
    final filteredBase = <ShowcaseChartItem>[
      for (final c in catalog.baseCharts)
        if (c.matchesQuery(needle)) c,
    ];
    final filteredDerived = <ShowcaseChartItem>[
      for (final c in catalog.derivedCharts)
        if (c.matchesQuery(needle)) c,
    ];

    return ColoredBox(
      color: buiTheme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiAreaHeader(
            children: <Widget>[
              BuiIcon(BuiIcons.graph, size: metrics.iconSize),
              Expanded(
                child: Text(
                  '80 Charts · ${catalog.totalExamples}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: buiTheme.textHi,
                    bold: true,
                  ),
                ),
              ),
            ],
          ),
          Container(height: metrics.px, color: buiTheme.panelOutline),
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(6.0 * scale),
              children: <Widget>[
                _SidebarGroupLabel(text: 'GUIDE', chartTheme: chartTheme),
                _SidebarNavRow(
                  label: 'Getting started (All 80)',
                  selected:
                      _viewMode == BuiShowcaseViewMode.picker &&
                      _pickerTab == BuiPickerTab.all80,
                  chartTheme: chartTheme,
                  onTap: () => _openPicker(BuiPickerTab.all80),
                ),
                _SidebarNavRow(
                  label: 'All charts grid',
                  selected: _viewMode == BuiShowcaseViewMode.allGrid,
                  chartTheme: chartTheme,
                  onTap: _openAllGrid,
                ),
                _SidebarNavRow(
                  label: 'Which chart to use?',
                  selected:
                      _viewMode == BuiShowcaseViewMode.picker &&
                      _pickerTab == BuiPickerTab.pickAChart,
                  chartTheme: chartTheme,
                  onTap: () => _openPicker(BuiPickerTab.pickAChart),
                ),
                _SidebarNavRow(
                  label: 'Domain specific',
                  selected:
                      _viewMode == BuiShowcaseViewMode.picker &&
                      _pickerTab == BuiPickerTab.byField,
                  chartTheme: chartTheme,
                  onTap: () => _openPicker(BuiPickerTab.byField),
                ),
                SizedBox(height: 8.0 * scale),
                _SidebarGroupLabel(
                  text: 'WORKSPACES (${catalog.dashboards.length})',
                  chartTheme: chartTheme,
                ),
                for (final dash in catalog.dashboards)
                  _SidebarNavRow(
                    label: dash.title,
                    selected:
                        _viewMode == BuiShowcaseViewMode.dashboards &&
                        _selectedDashboardId == dash.id,
                    chartTheme: chartTheme,
                    onTap: () => _openDashboards(dash.id),
                  ),
                SizedBox(height: 8.0 * scale),
                _SidebarGroupLabel(
                  text: 'BASE CHARTS (${filteredBase.length})',
                  chartTheme: chartTheme,
                ),
                for (final c in filteredBase)
                  _SidebarNavRow(
                    label: '${c.order.toString().padLeft(2, '0')}  ${c.name}',
                    trailing: '${c.exampleCount}',
                    selected:
                        _viewMode == BuiShowcaseViewMode.chartDetail &&
                        _selectedChartSlug == c.slug,
                    chartTheme: chartTheme,
                    onTap: () => _openChart(c.slug),
                  ),
                SizedBox(height: 8.0 * scale),
                _SidebarGroupLabel(
                  text: 'DERIVED CHARTS (${filteredDerived.length})',
                  chartTheme: chartTheme,
                ),
                for (final c in filteredDerived)
                  _SidebarNavRow(
                    label: '${c.order.toString().padLeft(2, '0')}  ${c.name}',
                    trailing: '${c.exampleCount}',
                    selected:
                        _viewMode == BuiShowcaseViewMode.chartDetail &&
                        _selectedChartSlug == c.slug,
                    chartTheme: chartTheme,
                    onTap: () => _openChart(c.slug),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainViewport(ShowcaseCatalog catalog) {
    switch (_viewMode) {
      case BuiShowcaseViewMode.picker:
        return LandingPickerView(
          catalog: catalog,
          activeTab: _pickerTab,
          onTabChanged: (BuiPickerTab next) =>
              setState(() => _pickerTab = next),
          searchQuery: _searchQuery,
          seed: _seed,
          onOpenChart: _openChart,
          onOpenAllGrid: _openAllGrid,
          onOpenDashboards: _openDashboards,
        );
      case BuiShowcaseViewMode.allGrid:
        return AllChartsGridView(
          catalog: catalog,
          searchQuery: _searchQuery,
          seed: _seed,
          onOpenChart: _openChart,
          onClearSearch: () => setState(() => _searchQuery = ''),
        );
      case BuiShowcaseViewMode.chartDetail:
        final item = catalog.bySlug(_selectedChartSlug) ?? catalog.items.first;
        return ChartDetailView(
          item: item,
          catalog: catalog,
          seed: _seed,
          initialExampleIndex: _selectedExampleIndex,
          onShuffleSeed: () => setState(() => _seed++),
          onOpenChart: _openChart,
          onBackToAll: _openAllGrid,
        );
      case BuiShowcaseViewMode.dashboards:
        return DashboardsWorkspaceView(
          dashboards: catalog.dashboards,
          selectedDashboardId: _selectedDashboardId,
          onSelectDashboard: (String id) =>
              setState(() => _selectedDashboardId = id),
          seed: _seed,
        );
    }
  }
}

class _NavModeChip extends StatelessWidget {
  const _NavModeChip({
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
              horizontal: 8.0 * scale,
              vertical: 3.5 * scale,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.22)
                  : chartTheme.frame.secondary,
              borderRadius: BorderRadius.circular(4.0 * scale),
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

class _HeaderActionChip extends StatelessWidget {
  const _HeaderActionChip({
    required this.label,
    required this.icon,
    required this.chartTheme,
    required this.onTap,
  });

  final String label;
  final Object icon;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Semantics(
      button: true,
      label: label,
      child: MouseRegion(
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
              color: chartTheme.frame.secondary,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: chartTheme.frame.border,
                width: chartTheme.metrics.px,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                BuiIcon(icon, size: chartTheme.metrics.iconSize * 0.88),
                SizedBox(width: 4.0 * scale),
                Text(
                  label,
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: chartTheme.frame.foreground,
                    fontSizeOverride: 10.5 * scale,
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

class _SidebarGroupLabel extends StatelessWidget {
  const _SidebarGroupLabel({required this.text, required this.chartTheme});

  final String text;
  final BuiChartTheme chartTheme;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        6.0 * scale,
        4.0 * scale,
        6.0 * scale,
        3.0 * scale,
      ),
      child: Text(
        text,
        style: BuiTypography.style(
          metrics: chartTheme.metrics,
          color: chartTheme.frame.mutedForeground,
          bold: true,
          fontSizeOverride: 9.5 * scale,
        ),
      ),
    );
  }
}

class _SidebarNavRow extends StatelessWidget {
  const _SidebarNavRow({
    required this.label,
    required this.selected,
    required this.chartTheme,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final bool selected;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;
  final String? trailing;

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
            horizontal: 6.0 * scale,
            vertical: 3.5 * scale,
          ),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.18)
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(4.0 * scale),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: selected
                        ? chartTheme.buiTheme.textHi
                        : chartTheme.frame.foreground,
                    bold: selected,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
              ),
              if (trailing != null)
                Text(
                  trailing!,
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: chartTheme.frame.mutedForeground,
                    fontSizeOverride: 10.0 * scale,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
