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
import 'package:flutter_bui_media_docs_playground/main.dart';
import 'package:flutter_bui_media_docs_playground/routes/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Playground bridge launch config', () {
    test('normalizes route fragments and parses theme & embed flags', () {
      expect(normalizePlaygroundRoute(null), '/');
      expect(normalizePlaygroundRoute(''), '/');
      expect(normalizePlaygroundRoute('video/fallback'), '/video/fallback');
      expect(
        normalizePlaygroundRoute('#/dialogs/workbench'),
        '/dialogs/workbench',
      );

      final embeddedLight = PlaygroundLaunchConfig.fromUri(
        Uri.parse(
          'https://example.com/playground/?embed=1&theme=light#/file-types/presets',
        ),
      );
      expect(embeddedLight.embedded, isTrue);
      expect(embeddedLight.isDark, isFalse);
      expect(embeddedLight.route, '/file-types/presets');

      final standaloneDark = PlaygroundLaunchConfig.fromUri(
        Uri.parse('https://example.com/playground/'),
      );
      expect(standaloneDark.embedded, isFalse);
      expect(standaloneDark.isDark, isTrue);
      expect(standaloneDark.route, '/');
    });

    testWidgets('bridge ready, theme, and navigation messages update app', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 440);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final bridge = PlaygroundBridge(
        initialConfig: const PlaygroundLaunchConfig(
          route: '/video/fallback',
          isDark: true,
          embedded: true,
        ),
      );
      addTearDown(bridge.dispose);

      await tester.pumpWidget(MediaPlaygroundApp(bridge: bridge));
      await tester.pump(const Duration(milliseconds: 50));

      expect(bridge.isAttached, isTrue);
      expect(bridge.readyNotificationCount, 1);
      expect(find.text('isUsingFallback: true'), findsOneWidget);

      bridge.simulateNavigate('/file-types/custom');
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('[exr, hdr, cxr, tiff]'), findsOneWidget);

      bridge.simulateThemeChange(false);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });
  });

  group('All routes render cleanly in dark and light themes', () {
    final allPaths = <String>[
      '/',
      for (final spec in kMediaPlaygroundRoutes) spec.route,
    ];

    for (final path in allPaths) {
      for (final isDark in const <bool>[true, false]) {
        final themeLabel = isDark ? 'dark' : 'light';
        testWidgets('route "$path" renders cleanly in $themeLabel theme', (
          WidgetTester tester,
        ) async {
          tester.view.physicalSize = path == '/'
              ? const Size(1280, 720)
              : const Size(800, 440);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MediaPlaygroundApp(
              initialRoute: path,
              initialIsDark: isDark,
              isEmbedded: path != '/',
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));

          expect(tester.takeException(), isNull);
          expect(find.byType(BuiApp), findsOneWidget);
        });
      }
    }
  });

  group('Route interactions', () {
    testWidgets('video fallback switches turntable presets and fit mode', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 440);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          const MediaPlaygroundApp(
            initialRoute: '/video/fallback',
            initialIsDark: true,
            isEmbedded: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('isUsingFallback: true'), findsOneWidget);
        expect(find.text('1920×1080 · 60 fps'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('SH018 4K'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('3840×2160 · 60 fps'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('video transport toggles play, mute, and seek cleanly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 440);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          const MediaPlaygroundApp(
            initialRoute: '/video/transport',
            initialIsDark: true,
            isEmbedded: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Paused'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Audio On'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.bySemanticsLabel('Muted'), findsOneWidget);
        expect(find.text('isMuted: true'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('+2s'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('video sources validates invalid null-byte source safely', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          const MediaPlaygroundApp(
            initialRoute: '/video/sources',
            initialIsDark: true,
            isEmbedded: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        await tester.tap(find.bySemanticsLabel(r'Invalid (\x00)'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Invalid media resource'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('dialog workbench triggers simulated operations cleanly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(820, 460);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          const MediaPlaygroundApp(
            initialRoute: '/dialogs/workbench',
            initialIsDark: true,
            isEmbedded: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        await tester.tap(find.bySemanticsLabel('openFile'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.text('/studio/shots/sh042_layout_v05.blend'),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel('selectDirectory'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('/studio/renders/sh042_dailies/'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('file type presets and custom normalization render output', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800, 460);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          const MediaPlaygroundApp(
            initialRoute: '/file-types/presets',
            initialIsDark: false,
            isEmbedded: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text("'Blender Files'"), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('videos'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text("'Video Files'"), findsOneWidget);
        expect(find.text('.mp4'), findsOneWidget);

        await tester.pumpWidget(
          const MediaPlaygroundApp(
            initialRoute: '/file-types/custom',
            initialIsDark: true,
            isEmbedded: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('[exr, hdr, cxr, tiff]'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });
  });
}
