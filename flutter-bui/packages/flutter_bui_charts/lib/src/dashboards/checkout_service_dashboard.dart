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

/// Multi-panel `Checkout service` workspace dashboard (`dashboard.rs` in
/// `BUI/addons/bui-charts/examples/gallery/dashboard.rs`).
///
/// Composes latency vs load (`xy-chart`), p95 time series (`time-series`),
/// distributed traces (`traces`), CPU flame graphs (`flame-graph`), disk usage
/// gauges (`bar-gauge`), and service map (`node-graph`) inside resizable,
/// tabbed Blender workspace panels.
class BuiCheckoutServiceDashboard extends StatefulWidget {
  const BuiCheckoutServiceDashboard({
    super.key,
    this.seed = 0,
    this.specResolver,
  });

  final int seed;
  final BuiChartSpecResolver? specResolver;

  @override
  State<BuiCheckoutServiceDashboard> createState() =>
      _BuiCheckoutServiceDashboardState();
}

class _BuiCheckoutServiceDashboardState
    extends State<BuiCheckoutServiceDashboard>
    with BuiDashboardWorkspaceChromeMixin<BuiCheckoutServiceDashboard> {
  int get _effectiveSeed => widget.seed * 31 + refreshTick;

  Widget _buildPanel(String id, List<BuiWorkspaceViewSpec> views) =>
      buildWorkspacePanel(id, views);

  @override
  Widget build(BuildContext context) {
    final seed = _effectiveSeed;

    final latencyPanel = _buildPanel('latency', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'latency-vs-load',
        title: 'Latency vs load',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'xy-chart',
          exampleIndex: 1,
          seed: seed,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'p95-latency',
        title: 'p95 Latency',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'time-series',
          exampleIndex: 0,
          seed: seed + 3,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'traces',
        title: 'Traces',
        icon: BuiIcons.outliner,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'traces',
          exampleIndex: 1,
          seed: seed + 7,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final profilesPanel = _buildPanel('profiles', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'flame',
        title: 'CPU profile',
        icon: BuiIcons.console,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'flame-graph',
          exampleIndex: 1,
          seed: seed + 11,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'calls',
        title: 'Call tree',
        icon: BuiIcons.outliner,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'flame-graph',
          exampleIndex: 9,
          seed: seed + 13,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'top',
        title: 'Top functions',
        icon: BuiIcons.fileText,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'flame-graph',
          exampleIndex: 10,
          seed: seed + 17,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final disksPanel = _buildPanel('disks', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'disks-gradient',
        title: 'Disk usage',
        icon: BuiIcons.fileFolder,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'bar-gauge',
          exampleIndex: 0,
          seed: seed + 19,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'disks-lcd',
        title: 'Disk usage (LCD)',
        icon: BuiIcons.fileFolder,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'bar-gauge',
          exampleIndex: 1,
          seed: seed + 23,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final trafficPanel = _buildPanel('traffic', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'requests-sec',
        title: 'Requests / s',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'bar-gauge',
          exampleIndex: 3,
          seed: seed + 29,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'service-health',
        title: 'Service health',
        icon: BuiIcons.nodetree,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'node-graph',
          exampleIndex: 0,
          seed: seed + 31,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final panelsById = <String, Widget>{
      'latency': latencyPanel,
      'profiles': profilesPanel,
      'disks': disksPanel,
      'traffic': trafficPanel,
    };

    return buildDashboardChrome(
      semanticLabel: 'Checkout service workspace dashboard',
      title: 'Checkout service',
      note:
          'Drag tabs or resize dividers. Space frames a panel; Ctrl+scroll or pinch zooms a chart.',
      panelsById: panelsById,
      workspaceBody: BuiSplitter(
        axis: Axis.horizontal,
        initialRatio: 0.60,
        minExtent: 48.0,
        first: BuiSplitter(
          axis: Axis.vertical,
          initialRatio: 0.45,
          minExtent: 48.0,
          first: latencyPanel,
          second: profilesPanel,
        ),
        second: BuiSplitter(
          axis: Axis.vertical,
          initialRatio: 0.50,
          minExtent: 48.0,
          first: disksPanel,
          second: trafficPanel,
        ),
      ),
    );
  }
}
