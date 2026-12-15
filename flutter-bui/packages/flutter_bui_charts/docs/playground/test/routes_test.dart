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
import 'package:flutter_bui_charts_playground/main.dart';
import 'package:flutter_bui_charts_playground/routes/dashboard_route_view.dart';
import 'package:flutter_bui_charts_playground/routes/primitive_route_view.dart';
import 'package:flutter_bui_charts_playground/routes/route_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'PlaygroundRoute.parse resolves chart, dashboard, primitive, and default routes',
    () {
      expect(
        PlaygroundRoute.parse('/chart/time-series?variant=5&seed=2'),
        const PlaygroundRoute(
          kind: PlaygroundRouteKind.chart,
          slug: 'time-series',
          variant: 5,
          seed: 2,
        ),
      );
      expect(
        PlaygroundRoute.parse('#/dashboard/trading-desk'),
        const PlaygroundRoute(
          kind: PlaygroundRouteKind.dashboard,
          slug: 'trading-desk',
        ),
      );
      expect(
        PlaygroundRoute.parse('/primitive/bui-chart-legend?variant=1'),
        const PlaygroundRoute(
          kind: PlaygroundRouteKind.primitive,
          slug: 'bui-chart-legend',
          variant: 1,
        ),
      );
      expect(
        PlaygroundRoute.parse('/'),
        const PlaygroundRoute(
          kind: PlaygroundRouteKind.chart,
          slug: 'xy-chart',
        ),
      );
    },
  );

  testWidgets(
    'all 80 chart slugs mount cleanly at variant 0 and high-index variant in dark & light themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(960, 560);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final charts = BuiChartRegistry.allCharts;
      expect(charts.length, 80);

      final bridge = PlaygroundBridge();
      addTearDown(bridge.dispose);
      await tester.pumpWidget(
        BuiChartsPlaygroundApp(
          initialRoute: '/chart/${charts.first.slug}?variant=0',
          initialIsDark: true,
          bridge: bridge,
        ),
      );
      await tester.pump();
      expect(bridge.readyNotificationCount, 1);
      expect(tester.takeException(), isNull);

      for (final spec in charts) {
        final highIndex = spec.examples.length - 1;
        for (final isDark in const <bool>[true, false]) {
          bridge.simulateThemeChange(isDark);
          for (final variant in <int>[0, highIndex]) {
            bridge.simulateNavigate('/chart/${spec.slug}?variant=$variant');
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'Exception mounting chart "${spec.slug}" variant $variant '
                  '(${isDark ? 'dark' : 'light'})',
            );
          }
        }
      }
    },
  );

  testWidgets(
    'all 4 workspace dashboards mount cleanly in dark & light themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      expect(kPlaygroundDashboardSlugs.length, 4);

      final bridge = PlaygroundBridge();
      addTearDown(bridge.dispose);
      await tester.pumpWidget(
        BuiChartsPlaygroundApp(
          initialRoute: '/dashboard/${kPlaygroundDashboardSlugs.first}',
          initialIsDark: true,
          bridge: bridge,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      for (final slug in kPlaygroundDashboardSlugs) {
        for (final isDark in const <bool>[true, false]) {
          bridge.simulateThemeChange(isDark);
          bridge.simulateNavigate('/dashboard/$slug');
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason:
                'Exception mounting dashboard "$slug" '
                '(${isDark ? 'dark' : 'light'})',
          );
        }
      }
    },
  );

  testWidgets('all 8 core primitives mount cleanly in dark & light themes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(960, 520);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    expect(kPlaygroundPrimitiveSlugs.length, 8);

    final bridge = PlaygroundBridge();
    addTearDown(bridge.dispose);
    await tester.pumpWidget(
      BuiChartsPlaygroundApp(
        initialRoute: '/primitive/${kPlaygroundPrimitiveSlugs.first}?variant=0',
        initialIsDark: true,
        bridge: bridge,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    for (final slug in kPlaygroundPrimitiveSlugs) {
      for (final isDark in const <bool>[true, false]) {
        bridge.simulateThemeChange(isDark);
        for (final variant in const <int>[0, 1]) {
          bridge.simulateNavigate('/primitive/$slug?variant=$variant');
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason:
                'Exception mounting primitive "$slug" variant $variant '
                '(${isDark ? 'dark' : 'light'})',
          );
        }
      }
    }
  });
}
