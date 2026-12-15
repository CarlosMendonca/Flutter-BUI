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
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

/// Canonical URL slugs for the 4 multi-panel workspace dashboards.
const List<String> kPlaygroundDashboardSlugs = <String>[
  'checkout-service',
  'trading-desk',
  'factory-floor',
  'operations-nested',
];

/// Renders one of the 4 multi-panel workspace dashboards (`#/dashboard/<slug>`).
class DashboardRouteView extends StatelessWidget {
  const DashboardRouteView({super.key, required this.slug, this.seed = 0});

  final String slug;
  final int seed;

  static String _normalizeSlug(String raw) =>
      raw.trim().toLowerCase().replaceAll('_', '-');

  @override
  Widget build(BuildContext context) {
    final chartTheme = BuiChartTheme.of(context);
    final normalized = _normalizeSlug(slug);

    final Widget? child = switch (normalized) {
      'checkout-service' => BuiCheckoutServiceDashboard(seed: seed),
      'trading-desk' => BuiTradingDeskDashboard(seed: seed),
      'factory-floor' => BuiFactoryFloorDashboard(seed: seed),
      'operations-nested' => BuiOperationsNestedDashboard(seed: seed),
      _ => null,
    };

    if (child == null) {
      return ColoredBox(
        color: chartTheme.frame.background,
        child: BuiChartErrorState(message: 'Unknown dashboard slug "$slug".'),
      );
    }

    return ColoredBox(
      color: chartTheme.frame.background,
      child: KeyedSubtree(
        key: ValueKey<String>('dashboard:$normalized:$seed'),
        child: child,
      ),
    );
  }
}
