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

import 'package:bui_playground_shared/bui_playground_shared.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui_charts/flutter_bui_charts.dart';

import 'routes/chart_route_view.dart';
import 'routes/dashboard_route_view.dart';
import 'routes/primitive_route_view.dart';
import 'routes/route_parser.dart';

void main() {
  runApp(const BuiChartsPlaygroundApp());
}

/// Interactive Flutter Web playground embedded in `flutter_bui_charts` docs.
///
/// Routes:
/// - `#/chart/<slug>?variant=<0..N-1>` — all 80 charts & 867 variants
/// - `#/dashboard/<slug>` — all 4 workspace dashboards
/// - `#/primitive/<slug>?variant=<v>` — all 8 core chart primitives
class BuiChartsPlaygroundApp extends StatelessWidget {
  const BuiChartsPlaygroundApp({
    super.key,
    this.initialRoute,
    this.initialIsDark,
    this.embedded,
    this.bridge,
  });

  final String? initialRoute;
  final bool? initialIsDark;
  final bool? embedded;
  final PlaygroundBridge? bridge;

  @override
  Widget build(BuildContext context) {
    return BuiPlaygroundApp(
      title: 'flutter_bui_charts Playground',
      initialRoute: initialRoute,
      initialDarkTheme: initialIsDark,
      embedded: embedded,
      bridge: bridge,
      shellWrapper: (BuildContext context, Widget child) =>
          BuiChartThemeScope(data: BuiChartThemeData.bundled(), child: child),
      routeBuilder:
          (
            BuildContext context,
            String rawRoute,
            bool isDark,
            bool isEmbedded,
            VoidCallback toggleTheme,
          ) {
            final route = PlaygroundRoute.parse(rawRoute);
            return switch (route.kind) {
              PlaygroundRouteKind.chart => ChartRouteView(
                slug: route.slug,
                variantIndex: route.variant,
                initialSeed: route.seed,
                isEmbedded: isEmbedded,
                isDark: isDark,
                onToggleTheme: toggleTheme,
              ),
              PlaygroundRouteKind.dashboard => DashboardRouteView(
                slug: route.slug,
                seed: route.seed,
              ),
              PlaygroundRouteKind.primitive => PrimitiveRouteView(
                slug: route.slug,
                variant: route.variant,
              ),
            };
          },
    );
  }
}
