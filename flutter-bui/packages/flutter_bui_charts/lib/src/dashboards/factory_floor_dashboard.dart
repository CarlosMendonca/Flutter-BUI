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

import 'dashboard_workspace_chrome.dart';
import 'dashboard_workspace_primitives.dart';

/// Multi-panel `Factory floor` workspace dashboard (`factory()` in
/// `BUI/addons/bui-charts/examples/gallery/dashboards.rs`).
///
/// Composes machine `status-history` & `state-timeline`, furnace/coolant
/// `time-series`, Shewhart `control-chart`, spindle vibration `oscilloscope`,
/// OEE `gauge`, yield `waffle`, defect `pareto`, and energy flow `sankey`.
class BuiFactoryFloorDashboard extends StatefulWidget {
  const BuiFactoryFloorDashboard({super.key, this.seed = 0, this.specResolver});

  final int seed;
  final BuiChartSpecResolver? specResolver;

  @override
  State<BuiFactoryFloorDashboard> createState() =>
      _BuiFactoryFloorDashboardState();
}

class _BuiFactoryFloorDashboardState extends State<BuiFactoryFloorDashboard>
    with BuiDashboardWorkspaceChromeMixin<BuiFactoryFloorDashboard> {
  int get _effectiveSeed => widget.seed * 43 + refreshTick;

  Widget _buildPanel(String id, List<BuiWorkspaceViewSpec> views) =>
      buildWorkspacePanel(id, views);

  @override
  Widget build(BuildContext context) {
    final seed = _effectiveSeed;

    final machinesPanel = _buildPanel('machines', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'states',
        title: 'Machine states',
        icon: BuiIcons.console,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'status-history',
          exampleIndex: 0,
          seed: seed,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'timeline',
        title: 'Line timeline',
        icon: BuiIcons.time,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'state-timeline',
          exampleIndex: 0,
          seed: seed + 5,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final temperaturesPanel =
        _buildPanel('temperatures', <BuiWorkspaceViewSpec>[
          BuiWorkspaceViewSpec(
            id: 'furnace',
            title: 'Furnace',
            icon: BuiIcons.graph,
            builder: (_) => BuiDashboardChartSlot(
              slug: 'time-series',
              exampleIndex: 1,
              seed: seed + 11,
              specResolver: widget.specResolver,
            ),
          ),
        ]);

    final controlPanel = _buildPanel('control', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'spc',
        title: 'Shaft diameter',
        icon: BuiIcons.fileText,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'control-chart',
          exampleIndex: 0,
          seed: seed + 17,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'scope',
        title: 'Vibration',
        icon: BuiIcons.console,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'oscilloscope',
          exampleIndex: 0,
          seed: seed + 23,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final kpisPanel = _buildPanel('kpis', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'oee',
        title: 'OEE',
        icon: BuiIcons.info,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'gauge',
          exampleIndex: 0,
          seed: seed + 29,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'yield',
        title: 'Yield',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'waffle',
          exampleIndex: 0,
          seed: seed + 31,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final defectsPanel = _buildPanel('defects', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'pareto',
        title: 'Defects',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'pareto',
          exampleIndex: 0,
          seed: seed + 37,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final energyPanel = _buildPanel('energy', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'sankey',
        title: 'Energy flow',
        icon: BuiIcons.nodetree,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'sankey',
          exampleIndex: 0,
          seed: seed + 41,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final panelsById = <String, Widget>{
      'machines': machinesPanel,
      'temperatures': temperaturesPanel,
      'control': controlPanel,
      'kpis': kpisPanel,
      'defects': defectsPanel,
      'energy': energyPanel,
    };

    return buildDashboardChrome(
      semanticLabel: 'Factory floor workspace dashboard',
      title: 'Factory floor',
      note:
          'Machine states, process control, quality and energy. Space steps into a panel; Ctrl+scroll or pinch zooms a chart.',
      panelsById: panelsById,
      workspaceBody: BuiSplitter(
        axis: Axis.horizontal,
        initialRatio: 0.60,
        minExtent: 48.0,
        first: BuiSplitter(
          axis: Axis.vertical,
          initialRatio: 0.33,
          minExtent: 44.0,
          first: machinesPanel,
          second: BuiSplitter(
            axis: Axis.vertical,
            initialRatio: 0.50,
            minExtent: 44.0,
            first: temperaturesPanel,
            second: controlPanel,
          ),
        ),
        second: BuiSplitter(
          axis: Axis.vertical,
          initialRatio: 0.28,
          minExtent: 44.0,
          first: kpisPanel,
          second: BuiSplitter(
            axis: Axis.vertical,
            initialRatio: 0.48,
            minExtent: 44.0,
            first: defectsPanel,
            second: energyPanel,
          ),
        ),
      ),
    );
  }
}
