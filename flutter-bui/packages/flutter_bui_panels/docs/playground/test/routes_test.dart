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

import 'dart:io';

import 'package:bui_playground_shared/bui_playground_shared.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels_playground/main.dart';
import 'package:flutter_bui_panels_playground/routes/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    final fontFile = File(
      '../../../flutter_bui/assets/fonts/InterVariable.ttf',
    );
    if (fontFile.existsSync()) {
      final bytes = await fontFile.readAsBytes();
      final loader = FontLoader('packages/flutter_bui/InterVariable')
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });

  test('route catalog has unique normalized routes including root', () {
    expect(kPlaygroundRoutes.containsKey('/'), isTrue);
    expect(kPlaygroundRoutes.length, equals(kPlaygroundRouteList.length));
    for (final String route in kPlaygroundRoutes.keys) {
      expect(
        route.startsWith('/'),
        isTrue,
        reason: 'Route "$route" must start with /',
      );
    }
  });

  test(
    'every flutter-preview route referenced in Hugo docs exists in playground',
    () {
      final contentDir = Directory('../content');
      expect(contentDir.existsSync(), isTrue);

      final previewRegex = RegExp(r'flutter-preview[^>]*route="([^"]+)"');
      final docRoutes = <String>{};

      for (final FileSystemEntity entity in contentDir.listSync(
        recursive: true,
      )) {
        if (entity is! File || !entity.path.endsWith('.md')) continue;
        final text = entity.readAsStringSync();
        for (final RegExpMatch m in previewRegex.allMatches(text)) {
          final raw = m.group(1)!;
          final normalized = normalizePlaygroundRoute(raw);
          docRoutes.add(normalized);
          expect(
            kPlaygroundRoutes.containsKey(normalized),
            isTrue,
            reason:
                'Doc file ${entity.path} references missing playground route "$normalized"',
          );
        }
      }

      expect(docRoutes.length, greaterThanOrEqualTo(40));
    },
  );

  group('all playground routes render cleanly in dark and light themes', () {
    for (final PlaygroundRouteSpec spec in kPlaygroundRouteList) {
      for (final bool isDark in const <bool>[true, false]) {
        final themeLabel = isDark ? 'dark' : 'light';
        testWidgets('${spec.route} ($themeLabel)', (WidgetTester tester) async {
          tester.view.physicalSize = const Size(960, 480);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            PanelsPlaygroundApp(
              initialRoute: spec.route,
              initialIsDark: isDark,
              embedded: true,
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 50));

          expect(
            tester.takeException(),
            isNull,
            reason:
                'Route ${spec.route} threw an exception in $themeLabel mode',
          );
          expect(find.byKey(ValueKey<String>(spec.route)), findsOneWidget);
        });
      }
    }
  });

  testWidgets('standalone fullscreen chrome switches routes and themes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bridge = PlaygroundBridge();
    addTearDown(bridge.dispose);

    await tester.pumpWidget(
      PanelsPlaygroundApp(
        initialRoute: '/',
        initialIsDark: true,
        embedded: false,
        bridge: bridge,
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    expect(bridge.readyNotificationCount, greaterThanOrEqualTo(1));

    // Toggle theme from Dark -> Light via the standalone header BuiToggle.
    final toggleFinder = find.byType(BuiToggle);
    expect(toggleFinder, findsOneWidget);
    expect(tester.widget<BuiToggle>(toggleFinder).value, isTrue);
    await tester.tap(toggleFinder);
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<BuiToggle>(toggleFinder).value, isFalse);
    expect(tester.takeException(), isNull);

    // Navigate via host bridge message
    bridge.simulateNavigate('/workspace/docked-ide');
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.byKey(const ValueKey<String>('/workspace/docked-ide')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
