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

import '../core/bui_chart_catalog_models.dart';
import 'checkout_service_dashboard.dart';
import 'factory_floor_dashboard.dart';
import 'operations_nested_dashboard.dart';
import 'trading_desk_dashboard.dart';

/// Returns all 4 multi-panel [BuiDashboardSpec] workspaces owned by Slice 8
/// in canonical `BUI/addons/bui-charts/examples/gallery/registry.rs` order.
List<BuiDashboardSpec> buildWorkspaceDashboards() => <BuiDashboardSpec>[
  BuiDashboardSpec(
    id: 'checkout_service',
    title: 'Checkout service',
    subtitle:
        'Latency vs load, p95 time series, distributed traces, CPU flame profiles, disk usage and service health.',
    builder: (BuildContext context, {int seed = 0}) =>
        BuiCheckoutServiceDashboard(seed: seed),
  ),
  BuiDashboardSpec(
    id: 'trading_desk',
    title: 'Trading desk',
    subtitle:
        'Candlestick, Heikin-Ashi & Renko price action, intraday P&L, waterfall attribution, sector honeycomb and portfolio frontier.',
    builder: (BuildContext context, {int seed = 0}) =>
        BuiTradingDeskDashboard(seed: seed),
  ),
  BuiDashboardSpec(
    id: 'factory_floor',
    title: 'Factory floor',
    subtitle:
        'Machine status history & timeline, furnace telemetry, Shewhart SPC control chart, vibration scope, OEE gauge, Pareto defects and energy Sankey.',
    builder: (BuildContext context, {int seed = 0}) =>
        BuiFactoryFloorDashboard(seed: seed),
  ),
  BuiDashboardSpec(
    id: 'operations_nested',
    title: 'Operations (nested)',
    subtitle:
        'Multi-region nested Blender workspace combining regional overviews, flame graphs, status history, heatmaps and KPIs with Catppuccin palette toggle.',
    builder: (BuildContext context, {int seed = 0}) =>
        BuiOperationsNestedDashboard(seed: seed),
  ),
];
