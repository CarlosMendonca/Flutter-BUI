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
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizePlaygroundRoute', () {
    test('normalizes null, blank, bare, hashed, and leading-slash routes', () {
      expect(normalizePlaygroundRoute(null), '/');
      expect(normalizePlaygroundRoute(''), '/');
      expect(normalizePlaygroundRoute('   '), '/');
      expect(normalizePlaygroundRoute('buttons/basic'), '/buttons/basic');
      expect(normalizePlaygroundRoute('/buttons/basic'), '/buttons/basic');
      expect(normalizePlaygroundRoute('#/buttons/basic'), '/buttons/basic');
      expect(normalizePlaygroundRoute('#buttons/basic'), '/buttons/basic');
    });
  });

  group('PlaygroundLaunchConfig', () {
    test('parses embed, theme, and fragment from URI', () {
      final uri = Uri.parse(
        'https://example.com/playground/?embed=1&theme=light#/buttons/basic',
      );
      final config = PlaygroundLaunchConfig.fromUri(uri);
      expect(config.embedded, isTrue);
      expect(config.isDark, isFalse);
      expect(config.route, '/buttons/basic');
    });

    test('defaults to dark standalone root when query and fragment absent', () {
      final uri = Uri.parse('https://example.com/playground/');
      final config = PlaygroundLaunchConfig.fromUri(uri);
      expect(config.embedded, isFalse);
      expect(config.isDark, isTrue);
      expect(config.route, '/');
    });

    test('supports copyWith and value equality', () {
      const base = PlaygroundLaunchConfig(route: '/a');
      final next = base.copyWith(route: 'b', isDark: false, embedded: true);
      expect(
        next,
        const PlaygroundLaunchConfig(
          route: '/b',
          isDark: false,
          embedded: true,
        ),
      );
      expect(
        next.hashCode,
        const PlaygroundLaunchConfig(
          route: '/b',
          isDark: false,
          embedded: true,
        ).hashCode,
      );
    });
  });

  group('PlaygroundBridge', () {
    test('guards double-attach and ignores events after dispose', () {
      final bridge = PlaygroundBridge(
        initialConfig: const PlaygroundLaunchConfig(
          route: '/start',
          isDark: true,
          embedded: false,
        ),
      );

      final themeEvents = <bool>[];
      final routeEvents = <String>[];

      bridge.attach(
        onThemeChanged: themeEvents.add,
        onRouteChanged: routeEvents.add,
      );
      expect(bridge.isAttached, isTrue);

      // Second attach must be ignored without replacing original listeners.
      bridge.attach(
        onThemeChanged: (_) => fail('duplicate attach should be ignored'),
        onRouteChanged: (_) => fail('duplicate attach should be ignored'),
      );

      bridge.simulateThemeChange(false);
      bridge.simulateNavigate('buttons/icon');
      expect(themeEvents, <bool>[false]);
      expect(routeEvents, <String>['/buttons/icon']);

      bridge.notifyReady();
      expect(bridge.readyNotificationCount, 1);

      bridge.updateHash('buttons/icon');
      expect(bridge.lastUpdatedHash, '/buttons/icon');

      bridge.dispose();
      expect(bridge.isDisposed, isTrue);
      expect(bridge.isAttached, isFalse);

      bridge.simulateThemeChange(true);
      bridge.simulateNavigate('/after-dispose');
      bridge.notifyReady();
      expect(themeEvents, <bool>[false]);
      expect(routeEvents, <String>['/buttons/icon']);
      expect(bridge.readyNotificationCount, 1);
    });

    test('updateHash is suppressed in embedded mode', () {
      final bridge = PlaygroundBridge(
        initialConfig: const PlaygroundLaunchConfig(
          route: '/a',
          embedded: true,
        ),
      );
      bridge.updateHash('/b');
      expect(bridge.lastUpdatedHash, isNull);
      bridge.dispose();
    });
  });

  group('BuiPlaygroundApp', () {
    final routes = <PlaygroundRouteSpec>[
      PlaygroundRouteSpec(
        route: '/alpha',
        title: 'Alpha View',
        group: 'Core',
        builder: (BuildContext context) => const Text('ROUTE_ALPHA'),
      ),
      PlaygroundRouteSpec(
        route: '/beta',
        title: 'Beta View',
        group: 'Core',
        builder: (BuildContext context) => const Text('ROUTE_BETA'),
      ),
    ];

    testWidgets('embedded mode renders minimal frame and handles bridge sync', (
      WidgetTester tester,
    ) async {
      final bridge = PlaygroundBridge(
        initialConfig: const PlaygroundLaunchConfig(
          route: '/alpha',
          isDark: true,
          embedded: true,
        ),
      );

      await tester.pumpWidget(
        BuiPlaygroundApp(
          title: 'Test Playground',
          routes: routes,
          bridge: bridge,
        ),
      );
      await tester.pumpAndSettle();

      expect(bridge.readyNotificationCount, 1);
      expect(find.text('ROUTE_ALPHA'), findsOneWidget);
      // Embedded mode must not render standalone header bar.
      expect(find.byType(BuiAreaHeader), findsNothing);

      // Verify initial dark theme.
      final darkTheme = BuiScope.themeOf(
        tester.element(find.text('ROUTE_ALPHA')),
      );
      expect(darkTheme.brightness, Brightness.dark);

      // Simulate host theme change to light and navigate to /beta.
      bridge.simulateThemeChange(false);
      bridge.simulateNavigate('/beta');
      await tester.pumpAndSettle();

      expect(find.text('ROUTE_BETA'), findsOneWidget);
      final lightTheme = BuiScope.themeOf(
        tester.element(find.text('ROUTE_BETA')),
      );
      expect(lightTheme.brightness, Brightness.light);

      // Unmounting must not dispose an externally supplied bridge.
      await tester.pumpWidget(const SizedBox.shrink());
      expect(bridge.isDisposed, isFalse);
      bridge.dispose();
    });

    testWidgets('standalone mode renders catalog shell and updates hash', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final bridge = PlaygroundBridge(
        initialConfig: const PlaygroundLaunchConfig(
          route: '/alpha',
          isDark: true,
          embedded: false,
        ),
      );

      await tester.pumpWidget(
        BuiPlaygroundApp(
          title: 'Test Playground',
          routes: routes,
          bridge: bridge,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BuiAreaHeader), findsOneWidget);
      expect(find.byType(BuiSearchField), findsOneWidget);
      expect(find.text('ROUTE_ALPHA'), findsOneWidget);

      final listFinder = find.byType(BuiListView);
      expect(listFinder, findsOneWidget);
      final listWidget = tester.widget<BuiListView>(listFinder);
      expect(listWidget.items, <String>[
        'Core · Alpha View',
        'Core · Beta View',
      ]);

      // Select second row directly via BuiListView callback (list rows are
      // custom-painted on canvas) and verify route + hash update.
      listWidget.onSelected!(1);
      await tester.pumpAndSettle();

      expect(find.text('ROUTE_BETA'), findsOneWidget);
      expect(bridge.lastUpdatedHash, '/beta');

      bridge.dispose();
    });

    testWidgets('supports dynamic routeBuilder mode', (
      WidgetTester tester,
    ) async {
      final bridge = PlaygroundBridge(
        initialConfig: const PlaygroundLaunchConfig(
          route: '/chart/time-series?variant=2',
          isDark: false,
          embedded: true,
        ),
      );

      await tester.pumpWidget(
        BuiPlaygroundApp(
          title: 'Charts Playground',
          bridge: bridge,
          routeBuilder:
              (
                BuildContext context,
                String route,
                bool isDark,
                bool embedded,
                VoidCallback toggleTheme,
              ) {
                return Text('DYN:$route:$isDark:$embedded');
              },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('DYN:/chart/time-series?variant=2:false:true'),
        findsOneWidget,
      );

      bridge.simulateNavigate('/dashboard/telemetry');
      bridge.simulateThemeChange(true);
      await tester.pumpAndSettle();

      expect(find.text('DYN:/dashboard/telemetry:true:true'), findsOneWidget);
      bridge.dispose();
    });
  });
}
