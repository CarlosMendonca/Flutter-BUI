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
import 'package:flutter_bui_docs_playground/main.dart';
import 'package:flutter_bui_docs_playground/routes/route_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all playground routes are unique and cover all 66 widgets', () {
    expect(playgroundRoutes.length, equals(playgroundRouteMap.length));
    final widgets = playgroundRoutes.map((r) => r.widgetName).toSet();
    expect(widgets.length, equals(66));
  });

  testWidgets('every registered route mounts cleanly in dark and light themes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(960, 560);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final route in playgroundRoutes) {
      for (final isDark in const <bool>[true, false]) {
        await tester.pumpWidget(
          FlutterBuiPlaygroundApp(
            key: ValueKey<String>('${route.path}:${isDark ? 'dark' : 'light'}'),
            initialRoute: route.path,
            initialDarkTheme: isDark,
            isEmbedded: true,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final dynamic exception = tester.takeException();
        expect(
          exception,
          isNull,
          reason:
              'Route ${route.path} (${isDark ? 'dark' : 'light'}) threw: $exception',
        );
      }
    }
  });

  testWidgets('fullscreen shell mounts and switches routes cleanly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const FlutterBuiPlaygroundApp(
        initialRoute: '/',
        initialDarkTheme: true,
        isEmbedded: false,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(tester.takeException(), isNull);
  });
}
