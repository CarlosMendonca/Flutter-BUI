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
import 'package:flutter_test/flutter_test.dart';

Widget _wrapBui(
  Widget child, {
  bool dark = true,
  double scale = 1.0,
  BuiFocusMode focusMode = BuiFocusMode.fullAccessible,
}) {
  return BuiApp(
    title: 'Dashboards Test',
    theme: dark ? BuiThemeData.dark() : BuiThemeData.light(),
    scale: scale,
    focusMode: focusMode,
    home: SizedBox(width: 1280, height: 800, child: child),
  );
}

void main() {
  group('BuiChartRegistry.dashboards & Workspace Dashboards', () {
    test('registers all 4 canonical workspace dashboards in order', () {
      BuiChartRegistry.invalidateCache();
      final dashboards = BuiChartRegistry.dashboards;
      expect(dashboards.length, 4);
      expect(dashboards.map((BuiDashboardSpec d) => d.id).toList(), <String>[
        'checkout_service',
        'trading_desk',
        'factory_floor',
        'operations_nested',
      ]);
      expect(dashboards.map((BuiDashboardSpec d) => d.title).toList(), <String>[
        'Checkout service',
        'Trading desk',
        'Factory floor',
        'Operations (nested)',
      ]);
      for (final d in dashboards) {
        expect(d.subtitle, isNotEmpty);
      }
    });

    testWidgets(
      'all 4 workspace dashboards render cleanly in Dark and Light themes and respond to Refresh',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final dashboards = BuiChartRegistry.dashboards;
        for (final spec in dashboards) {
          for (final dark in <bool>[true, false]) {
            await tester.pumpWidget(
              _wrapBui(
                Builder(
                  builder: (BuildContext ctx) => spec.builder(ctx, seed: 7),
                ),
                dark: dark,
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
            expect(find.text(spec.title), findsOneWidget);
            expect(find.bySemanticsLabel('Refresh'), findsOneWidget);

            await tester.tap(find.bySemanticsLabel('Refresh'));
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'Checkout service dashboard switches panel tabs and maximizes/restores panels',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _wrapBui(const BuiCheckoutServiceDashboard(seed: 3)),
        );
        await tester.pump();

        expect(
          find.bySemanticsLabel('Checkout service workspace dashboard'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('p95 Latency'), findsOneWidget);
        expect(find.bySemanticsLabel('Call tree'), findsOneWidget);
        expect(find.bySemanticsLabel('Disk usage (LCD)'), findsOneWidget);

        // Switch tabs inside panels
        await tester.tap(find.bySemanticsLabel('p95 Latency'));
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.tap(find.bySemanticsLabel('Disk usage (LCD)'));
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Maximize and restore a workspace panel
        final maxBtn = find.bySemanticsLabel('Maximize panel p95 Latency');
        expect(maxBtn, findsOneWidget);
        await tester.tap(maxBtn);
        await tester.pump();
        expect(
          find.bySemanticsLabel('Restore panel p95 Latency'),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel('Restore panel p95 Latency'));
        await tester.pump();
        expect(
          find.bySemanticsLabel('Maximize panel p95 Latency'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Trading desk, Factory floor, and Operations (nested) interactive controls work cleanly',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Trading desk tabs
        await tester.pumpWidget(
          _wrapBui(const BuiTradingDeskDashboard(seed: 11)),
        );
        await tester.pump();
        expect(
          find.bySemanticsLabel('Trading desk workspace dashboard'),
          findsOneWidget,
        );
        await tester.tap(find.bySemanticsLabel('Heikin-Ashi'));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Allocation'));
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Factory floor tabs
        await tester.pumpWidget(
          _wrapBui(const BuiFactoryFloorDashboard(seed: 19)),
        );
        await tester.pump();
        expect(
          find.bySemanticsLabel('Factory floor workspace dashboard'),
          findsOneWidget,
        );
        await tester.tap(find.bySemanticsLabel('Vibration'));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Yield'));
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Operations (nested) Mocha/Latte palette toggle
        await tester.pumpWidget(
          _wrapBui(const BuiOperationsNestedDashboard(seed: 23)),
        );
        await tester.pump();
        expect(
          find.bySemanticsLabel('Operations nested workspace dashboard'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Mocha'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Mocha'));
        await tester.pump();
        expect(find.bySemanticsLabel('Latte'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BuiDashboardChartSlot resolves live BuiChartSpec when registered and falls back cleanly when absent',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final customSpec = BuiChartSpec(
          order: 1,
          slug: 'xy-chart',
          name: 'XY Chart',
          tag: 'XYChart',
          dartClassName: 'BuiXyChart',
          group: BuiChartGroup.base,
          family: BuiChartFamily.core,
          blurb: 'Live custom XY chart',
          upstreamSource: 'src/xy_chart/mod.rs',
          examples: <BuiChartExample>[
            BuiChartExample(
              index: 0,
              id: 'basic_scatter',
              title: 'Basic scatter',
              builder: (BuildContext context, {int seed = 0}) =>
                  Text('LIVE_SPEC_SEED_$seed'),
            ),
            BuiChartExample(
              index: 1,
              id: 'lines_and_points',
              title: 'Lines and points',
              builder: (BuildContext context, {int seed = 0}) =>
                  Text('LIVE_LINES_SEED_$seed'),
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapBui(
            BuiCheckoutServiceDashboard(
              seed: 2,
              specResolver: (String slug) =>
                  slug == 'xy-chart' ? customSpec : null,
            ),
          ),
        );
        await tester.pump();

        // Checkout service requests exampleIndex 1 on xy-chart -> LIVE_LINES_SEED_62
        expect(find.text('LIVE_LINES_SEED_62'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
