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
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';
import 'package:flutter_bui_panels_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

const String _screenshotOutDir = String.fromEnvironment(
  'BUI_PANELS_SCREENSHOT_DIR',
);

Future<void> _loadBuiFontsAndIconsIfPresent() async {
  final fontFile = File('../../flutter_bui/assets/fonts/InterVariable.ttf');
  if (fontFile.existsSync()) {
    final fontBytes = fontFile.readAsBytesSync();
    final pkgFontLoader = FontLoader('packages/flutter_bui/InterVariable')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(fontBytes)));
    await pkgFontLoader.load();

    final localFontLoader = FontLoader('InterVariable')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(fontBytes)));
    await localFontLoader.load();
  }

  final iconFile = File('../../flutter_bui/assets/icons/bui_icons.bin');
  if (iconFile.existsSync()) {
    final iconBytes = iconFile.readAsBytesSync();
    BuiIconCache.instance.injectPackBytes(iconBytes);
    await BuiIconCache.instance.ensureLoaded();
  }
}

Future<void> _captureBoundaryPng(
  WidgetTester tester,
  GlobalKey captureKey,
  String targetPath,
) async {
  final boundary =
      captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final pngBytes = await tester.runAsync<Uint8List?>(() async {
    final image = await boundary.toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return byteData?.buffer.asUint8List();
  });
  expect(pngBytes, isNotNull);
  final outFile = File(targetPath);
  outFile.parent.createSync(recursive: true);
  outFile.writeAsBytesSync(pngBytes!);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadBuiFontsAndIconsIfPresent();
  });

  testWidgets(
    'Showcase renders IDE Workbench, dirty close-guard toggle, and Dark/Light theme switch',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const BuiPanelsShowcaseShell(animationsEnabled: false),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('BUI Panels'), findsOneWidget);
      expect(find.byKey(BuiPanelKeys.workspaceRoot), findsOneWidget);
      expect(find.text('main.dart'), findsWidgets);
      expect(find.text('Unsaved · Close Guard On'), findsOneWidget);
      expect(find.text('Command & Notes'), findsOneWidget);

      // Closing dirty main.dart is blocked by close guard
      await tester.tap(find.byKey(BuiPanelKeys.tabClose('lib/main.dart')));
      await tester.pump();
      expect(find.byKey(BuiPanelKeys.tab('lib/main.dart')), findsOneWidget);

      // Save buffer -> allows close -> Undo toast appears
      await tester.tap(find.text('Save Buffer'));
      await tester.pump();
      expect(find.text('Saved'), findsOneWidget);

      await tester.tap(find.byKey(BuiPanelKeys.tabClose('lib/main.dart')));
      await tester.pump();
      expect(find.byKey(BuiPanelKeys.tab('lib/main.dart')), findsNothing);
      expect(find.byKey(BuiPanelKeys.undoToast), findsOneWidget);

      // Undo restores main.dart
      await tester.tap(find.byKey(BuiPanelKeys.undoButton));
      await tester.pump();
      expect(find.byKey(BuiPanelKeys.tab('lib/main.dart')), findsOneWidget);

      // Toggle Dark -> Light -> Dark
      await tester.tap(find.text('Dark'));
      await tester.pump();
      expect(find.text('Light'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Light'));
      await tester.pump();
      expect(find.text('Dark'), findsOneWidget);
    },
  );

  testWidgets(
    'Preset switcher transitions cleanly across IDE, Basic Splits, Studio 3D, and Free Nav',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const BuiPanelsShowcaseShell(animationsEnabled: false),
      );
      await tester.pumpAndSettle();

      // Basic Splits (basic.rs)
      await tester.tap(find.text('Basic'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('a.ts'), findsOneWidget);
      expect(find.text('3 symbols'), findsOneWidget);

      // Studio 3D Layout
      await tester.tap(find.text('Studio 3D'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('3D Viewport'), findsOneWidget);
      expect(find.text('Shader Nodes'), findsOneWidget);
      expect(find.text('Quick Properties'), findsOneWidget);

      // Free Navigation Canvas
      await tester.tap(find.text('Free Nav'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Camera Controls'), findsOneWidget);
      expect(find.text('Spatial Stage'), findsOneWidget);
      expect(find.text('World Minimap'), findsOneWidget);
    },
  );

  testWidgets(
    'Toolbar supports Open View, Hidden Panels restore, Frame/Overview/Back, and JSON Layout modal',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const BuiPanelsShowcaseShell(animationsEnabled: false),
      );
      await tester.pumpAndSettle();

      // Open View dropdown -> spawn src/c.ts
      await tester.tap(find.text('Open View'));
      await tester.pump();
      expect(find.text('Open src/c.ts (Stage)'), findsOneWidget);
      await tester.tap(find.text('Open src/c.ts (Stage)'));
      await tester.pump();
      expect(find.text('c.ts'), findsWidgets);

      // Hidden Panels dropdown -> hide focused panel -> restore it
      await tester.tap(find.text('Hidden').first);
      await tester.pump();
      await tester.tap(find.textContaining('Hide Focused Panel'));
      await tester.pump();
      expect(find.text('Hidden (1)'), findsOneWidget);

      await tester.tap(find.text('Hidden (1)'));
      await tester.pump();
      await tester.tap(find.textContaining('Restore '));
      await tester.pump();
      expect(find.text('Hidden (1)'), findsNothing);

      // Frame -> Overview -> Back
      await tester.tap(find.text('Frame').first);
      await tester.pump();
      await tester.tap(find.text('Overview').first);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Navigate Back'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      // JSON Layout modal: open, import current JSON, reset preset, close
      await tester.tap(find.text('JSON'));
      await tester.pump();
      expect(
        find.text('Layout Document JSON (layout.json · schema v1)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Import JSON'));
      await tester.pump();
      expect(find.textContaining('Imported layout'), findsOneWidget);

      await tester.tap(find.text('Reset Preset'));
      await tester.pump();
      expect(find.text('Reset layout to preset default'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(
        find.text('Layout Document JSON (layout.json · schema v1)'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Exports 4 1280x800 Showcase screenshots when BUI_PANELS_SCREENSHOT_DIR is set',
    (WidgetTester tester) async {
      if (_screenshotOutDir.isEmpty) return;

      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. IDE Workbench in Blender Dark
      final key1 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key1,
          child: const BuiPanelsShowcaseShell(
            key: ValueKey<String>('shot-ide-dark'),
            initialPreset: BuiPanelsPreset.ide,
            initialIsDark: true,
            initialIncludeFloatingInIde: false,
            animationsEnabled: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _captureBoundaryPng(
        tester,
        key1,
        '$_screenshotOutDir/panels_ide_dark.png',
      );

      // 2. IDE Workbench in Blender Light
      final key2 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key2,
          child: const BuiPanelsShowcaseShell(
            key: ValueKey<String>('shot-ide-light'),
            initialPreset: BuiPanelsPreset.ide,
            initialIsDark: false,
            initialIncludeFloatingInIde: false,
            animationsEnabled: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _captureBoundaryPng(
        tester,
        key2,
        '$_screenshotOutDir/panels_ide_light.png',
      );

      // 3. Floating panels, split dividers, and open panel menu in Dark
      final key3 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key3,
          child: const BuiPanelsShowcaseShell(
            key: ValueKey<String>('shot-floating-split-dark'),
            initialPreset: BuiPanelsPreset.studio,
            initialIsDark: true,
            animationsEnabled: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Open the context menu on the viewport panel so the cascading panel menu is also visible
      await tester.tap(find.byKey(BuiPanelKeys.menuButton('viewport-panel')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _captureBoundaryPng(
        tester,
        key3,
        '$_screenshotOutDir/panels_floating_split_dark.png',
      );

      // 4. Free Navigation overview camera mode in Dark theme
      final key4 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key4,
          child: const BuiPanelsShowcaseShell(
            key: ValueKey<String>('shot-overview-free-nav-dark'),
            initialPreset: BuiPanelsPreset.freeNav,
            initialNavigationMode: BuiNavigationMode.free,
            initialIsDark: true,
            animationsEnabled: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _captureBoundaryPng(
        tester,
        key4,
        '$_screenshotOutDir/panels_overview_free_nav_dark.png',
      );
    },
  );
}
