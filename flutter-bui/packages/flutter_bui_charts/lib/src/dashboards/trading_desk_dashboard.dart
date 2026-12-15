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

/// Multi-panel `Trading desk` workspace dashboard (`trading()` in
/// `BUI/addons/bui-charts/examples/gallery/dashboards.rs`).
///
/// Composes `candlestick`, `heikin-ashi`, `renko`, intraday P&L `time-series`,
/// `stat`, `gauge`, sector `honeycomb`, P&L attribution `waterfall`, desk
/// exposure `spider`, and Markowitz `efficient-frontier` panels.
class BuiTradingDeskDashboard extends StatefulWidget {
  const BuiTradingDeskDashboard({super.key, this.seed = 0, this.specResolver});

  final int seed;
  final BuiChartSpecResolver? specResolver;

  @override
  State<BuiTradingDeskDashboard> createState() =>
      _BuiTradingDeskDashboardState();
}

class _BuiTradingDeskDashboardState extends State<BuiTradingDeskDashboard>
    with BuiDashboardWorkspaceChromeMixin<BuiTradingDeskDashboard> {
  int get _effectiveSeed => widget.seed * 37 + refreshTick;

  Widget _buildPanel(String id, List<BuiWorkspaceViewSpec> views) =>
      buildWorkspacePanel(id, views);

  @override
  Widget build(BuildContext context) {
    final seed = _effectiveSeed;

    final pricesPanel = _buildPanel('prices', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'candles',
        title: 'ACME daily',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'candlestick',
          exampleIndex: 0,
          seed: seed,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'heikin',
        title: 'Heikin-Ashi',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'heikin-ashi',
          exampleIndex: 0,
          seed: seed + 5,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'renko',
        title: 'Renko',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'renko',
          exampleIndex: 0,
          seed: seed + 9,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final pnlPanel = _buildPanel('pnl', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'pnl-chart',
        title: 'Intraday P&L',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'time-series',
          exampleIndex: 10,
          seed: seed + 13,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'order-volume',
        title: 'Order volume',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'candlestick',
          exampleIndex: 2,
          seed: seed + 17,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final statsPanel = _buildPanel('stats', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'pnl-stat',
        title: 'P&L',
        icon: BuiIcons.info,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'stat',
          exampleIndex: 6,
          seed: seed + 21,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'var-gauge',
        title: 'VaR',
        icon: BuiIcons.info,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'gauge',
          exampleIndex: 0,
          seed: seed + 25,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'sectors',
        title: 'Sector map',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'honeycomb',
          exampleIndex: 0,
          seed: seed + 29,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final attributionPanel = _buildPanel('attribution', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'waterfall',
        title: 'P&L attribution',
        icon: BuiIcons.grid,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'waterfall',
          exampleIndex: 0,
          seed: seed + 33,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final exposurePanel = _buildPanel('exposure', <BuiWorkspaceViewSpec>[
      BuiWorkspaceViewSpec(
        id: 'spider',
        title: 'Exposure',
        icon: BuiIcons.outliner,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'spider',
          exampleIndex: 0,
          seed: seed + 37,
          specResolver: widget.specResolver,
        ),
      ),
      BuiWorkspaceViewSpec(
        id: 'frontier',
        title: 'Allocation',
        icon: BuiIcons.graph,
        builder: (_) => BuiDashboardChartSlot(
          slug: 'efficient-frontier',
          exampleIndex: 0,
          seed: seed + 41,
          specResolver: widget.specResolver,
        ),
      ),
    ]);

    final panelsById = <String, Widget>{
      'prices': pricesPanel,
      'pnl': pnlPanel,
      'stats': statsPanel,
      'attribution': attributionPanel,
      'exposure': exposurePanel,
    };

    return buildDashboardChrome(
      semanticLabel: 'Trading desk workspace dashboard',
      title: 'Trading desk',
      note:
          'Prices, P&L, attribution and risk. Space steps into a panel; Ctrl+scroll or pinch zooms a chart.',
      panelsById: panelsById,
      workspaceBody: BuiSplitter(
        axis: Axis.horizontal,
        initialRatio: 0.60,
        minExtent: 48.0,
        first: BuiSplitter(
          axis: Axis.vertical,
          initialRatio: 0.61,
          minExtent: 48.0,
          first: pricesPanel,
          second: pnlPanel,
        ),
        second: BuiSplitter(
          axis: Axis.vertical,
          initialRatio: 0.26,
          minExtent: 44.0,
          first: statsPanel,
          second: BuiSplitter(
            axis: Axis.vertical,
            initialRatio: 0.45,
            minExtent: 44.0,
            first: attributionPanel,
            second: exposurePanel,
          ),
        ),
      ),
    );
  }
}
