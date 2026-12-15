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

import '../core/core.dart';
import 'dashboard_workspace_chrome.dart';
import 'dashboard_workspace_primitives.dart';

/// Multi-region nested `Operations (nested)` workspace dashboard (`fractal.rs`
/// in `BUI/addons/bui-charts/examples/gallery/fractal.rs`).
///
/// Organizes 4 datacenter regions (`North`, `South`, `East`, `West`) into
/// deeply nested, resizable multi-split Blender panels combining `time-series`,
/// `histogram`, `stat`, `flame-graph`, `status-history`, `heatmap`, `gauge`,
/// and `bar-gauge` tiles, with region drill-down and a Catppuccin Mocha/Latte
/// palette toggle.
class BuiOperationsNestedDashboard extends StatefulWidget {
  const BuiOperationsNestedDashboard({
    super.key,
    this.seed = 0,
    this.specResolver,
  });

  final int seed;
  final BuiChartSpecResolver? specResolver;

  @override
  State<BuiOperationsNestedDashboard> createState() =>
      _BuiOperationsNestedDashboardState();
}

class _BuiOperationsNestedDashboardState
    extends State<BuiOperationsNestedDashboard>
    with BuiDashboardWorkspaceChromeMixin<BuiOperationsNestedDashboard> {
  static const List<String> _regions = <String>[
    'North',
    'South',
    'East',
    'West',
  ];

  int _selectedRegionFilter = 0; // 0 = All 4 regions, 1..4 = single region
  bool? _forceMochaPalette;

  int get _effectiveSeed => widget.seed * 53 + refreshTick;

  Widget _panel(String id, List<BuiWorkspaceViewSpec> views) =>
      buildWorkspacePanel(id, views);

  Widget _buildRegionColumn({
    required int regionIdx,
    required int baseSeed,
    required Map<String, Widget> registry,
  }) {
    final name = _regions[regionIdx];
    final rSeed = baseSeed + regionIdx * 101;

    final overviewId = '$name-overview';
    final overviewPanel = _panel(overviewId, <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: '$name-traffic',
        title: '$name Traffic',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'time-series',
          exampleIndex: 0,
          seed: rSeed + 1,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: '$name-dist',
        title: '$name Distribution',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'histogram',
          exampleIndex: 0,
          seed: rSeed + 2,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: '$name-summary',
        title: '$name Summary',
        icon: BuiIcons.info,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'stat',
          exampleIndex: 0,
          seed: rSeed + 3,
          specResolver: widget.specResolver,
        ),
      ),
    ]);
    registry[overviewId] = overviewPanel;

    const deepSlugs = <String>[
      'flame-graph',
      'status-history',
      'heatmap',
      'bar-gauge',
    ];
    const deepTitles = <String>[
      'CPU Flame',
      'Checks',
      'Latency Map',
      'Pool Load',
    ];
    final deepSlug = deepSlugs[regionIdx % deepSlugs.length];
    final deepTitle = deepTitles[regionIdx % deepTitles.length];

    final midLeftId = '$name-kpi';
    final midLeftPanel = _panel(midLeftId, <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: '$name-stat-tile',
        title: '$name KPI',
        icon: BuiIcons.info,
        builder: (_) => BuiDashboardChartSlot(
          slug: regionIdx.isEven ? 'stat' : 'gauge',
          exampleIndex: 0,
          seed: rSeed + 11,
          specResolver: widget.specResolver,
        ),
      ),
    ]);
    registry[midLeftId] = midLeftPanel;

    final midRightId = '$name-queue';
    final midRightPanel = _panel(midRightId, <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: '$name-gauge-tile',
        title: '$name Saturation',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: regionIdx.isEven ? 'gauge' : 'bar-gauge',
          exampleIndex: 0,
          seed: rSeed + 17,
          specResolver: widget.specResolver,
        ),
      ),
    ]);
    registry[midRightId] = midRightPanel;

    final bottomId = '$name-deep';
    final bottomPanel = _panel(bottomId, <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: '$name-deep-primary',
        title: '$name $deepTitle',
        icon: BuiIcons.console,
        builder: (_) => BuiDashboardChartSlot(
          slug: deepSlug,
          exampleIndex: 0,
          seed: rSeed + 23,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: '$name-deep-secondary',
        title: '$name Heatmap',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'heatmap',
          exampleIndex: 0,
          seed: rSeed + 29,
          specResolver: widget.specResolver,
        ),
      ),
    ]);
    registry[bottomId] = bottomPanel;

    return BuiSplitter(
      axis: Axis.vertical,
      initialRatio: 0.36,
      minExtent: 42.0,
      first: overviewPanel,
      second: BuiSplitter(
        axis: Axis.vertical,
        initialRatio: 0.44,
        minExtent: 42.0,
        first: BuiSplitter(
          axis: Axis.horizontal,
          initialRatio: 0.50,
          minExtent: 36.0,
          first: midLeftPanel,
          second: midRightPanel,
        ),
        second: bottomPanel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ambientChartTheme = BuiChartTheme.of(context);
    final metrics = ambientChartTheme.metrics;
    final useMocha = _forceMochaPalette ?? ambientChartTheme.isDark;
    final paletteOverride = BuiChartThemeData(
      lightColors: useMocha ? BuiChartColors.dark() : BuiChartColors.light(),
      darkColors: useMocha ? BuiChartColors.dark() : BuiChartColors.light(),
    );

    final seed = _effectiveSeed;
    final panelsById = <String, Widget>{};
    final regionColumns = <Widget>[
      for (var r = 0; r < _regions.length; r++)
        _buildRegionColumn(regionIdx: r, baseSeed: seed, registry: panelsById),
    ];

    final Widget workspaceBody =
        (_selectedRegionFilter > 0 &&
            _selectedRegionFilter <= regionColumns.length)
        ? regionColumns[_selectedRegionFilter - 1]
        : LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              // On compact widths (< 900px), arrange the 4 nested region trees as
              // a 2x2 quad grid so every nested tile retains comfortable legibility;
              // on wide desktop viewports (>= 900px), lay out all 4 regional columns
              // side-by-side just like `fractal.rs` (`North | South | East | West`).
              if (constraints.maxWidth < 900.0) {
                return BuiSplitter(
                  axis: Axis.vertical,
                  initialRatio: 0.50,
                  minExtent: 64.0,
                  first: BuiSplitter(
                    axis: Axis.horizontal,
                    initialRatio: 0.50,
                    minExtent: 64.0,
                    first: regionColumns[0],
                    second: regionColumns[1],
                  ),
                  second: BuiSplitter(
                    axis: Axis.horizontal,
                    initialRatio: 0.50,
                    minExtent: 64.0,
                    first: regionColumns[2],
                    second: regionColumns[3],
                  ),
                );
              }
              return BuiSplitter(
                axis: Axis.horizontal,
                initialRatio: 0.51,
                minExtent: 80.0,
                first: BuiSplitter(
                  axis: Axis.horizontal,
                  initialRatio: 0.56,
                  minExtent: 64.0,
                  first: regionColumns[0],
                  second: regionColumns[1],
                ),
                second: BuiSplitter(
                  axis: Axis.horizontal,
                  initialRatio: 0.54,
                  minExtent: 64.0,
                  first: regionColumns[2],
                  second: regionColumns[3],
                ),
              );
            },
          );

    return BuiChartThemeScope(
      data: paletteOverride,
      child: buildDashboardChrome(
        semanticLabel: 'Operations nested workspace dashboard',
        title: 'Operations (nested)',
        note:
            '16 nested panels across 4 regions (North, South, East, West) combining flame graphs, status history, heatmaps and KPIs.',
        panelsById: panelsById,
        workspaceBody: workspaceBody,
        trailing: <Widget>[
          SizedBox(
            width: 128.0 * metrics.scale,
            child: BuiDropdown(
              items: const <String>[
                'All 4 Regions',
                'North Region',
                'South Region',
                'East Region',
                'West Region',
              ],
              value: _selectedRegionFilter,
              tooltip: 'Focus a single regional nested workspace or view all 4',
              onChanged: (int v) => setState(() {
                _selectedRegionFilter = v;
                resetMaximizedPanel();
              }),
            ),
          ),
          BuiButton(
            text: useMocha ? 'Mocha' : 'Latte',
            icon: useMocha ? BuiIcons.shadingRendered : BuiIcons.lightSun,
            tooltip: 'Toggle Catppuccin Mocha / Latte chart palette',
            onPressed: () => setState(() {
              _forceMochaPalette = !useMocha;
            }),
          ),
        ],
      ),
    );
  }
}
