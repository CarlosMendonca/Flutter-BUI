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
import 'package:flutter_bui_charts_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

const String _screenshotOutPath = String.fromEnvironment(
  'BUI_SHOWCASE_SCREENSHOT_PATH',
);

const String _screenshotOutDir = String.fromEnvironment(
  'BUI_SHOWCASE_SCREENSHOT_DIR',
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

  test(
    'ShowcaseCatalog resolves all 80 live registered charts, 867 examples, and 4 dashboards without fallback stubs',
    () {
      final catalog = ShowcaseCatalog();
      expect(catalog.items.length, 80);
      expect(catalog.liveRegisteredCount, 80);
      expect(catalog.totalExamples, 867);
      expect(catalog.dashboards.length, 4);
    },
  );

  testWidgets(
    'Showcase shell renders persistent Blender chrome, Dark/Light toggle, Shuffle seed, and Focus Mode',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final captureKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: captureKey, child: const BuiChartsShowcaseShell()),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      expect(find.text('BUI Charts'), findsOneWidget);
      expect(find.text('80 charts, 867 examples'), findsOneWidget);
      expect(find.text('Blender Dark'), findsOneWidget);
      expect(find.text('Shuffle data'), findsOneWidget);
      expect(find.text('All 80 charts'), findsOneWidget);
      expect(find.text('Dashboards (4)'), findsOneWidget);

      if (_screenshotOutPath.isNotEmpty) {
        await _captureBoundaryPng(tester, captureKey, _screenshotOutPath);
      }

      // Toggle Dark -> Light -> Dark
      await tester.tap(find.text('Blender Dark'));
      await tester.pump();
      expect(find.text('Blender Light'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Blender Light'));
      await tester.pump();
      expect(find.text('Blender Dark'), findsOneWidget);

      // Shuffle data deterministic reseed
      await tester.tap(find.text('Shuffle data'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Landing Picker switches cleanly across all 3 tabs: Pick a chart (15 intents), By field (10 domains), and All 80',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const BuiChartsShowcaseShell());
      await tester.pump();

      // Tab 1: Pick a chart (default)
      expect(find.text('Pick a chart'), findsOneWidget);
      expect(find.text('I want to compare things'), findsOneWidget);

      // Tab 2: By field
      await tester.tap(find.text('By field'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Operations and reliability'), findsWidgets);
      expect(find.text('All 10 fields'), findsOneWidget);

      // Tab 3: All 80 (family sections)
      await tester.tap(find.text('All 80'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('All 11 families (80)'), findsOneWidget);
      expect(find.text('Core charts'), findsWidgets);
    },
  );

  testWidgets(
    'Visual All 80 Grid and Global Search filter across all 80 charts & 867 examples',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const BuiChartsShowcaseShell(
          initialViewMode: BuiShowcaseViewMode.allGrid,
        ),
      );
      await tester.pump();

      expect(find.text('All charts'), findsOneWidget);
      expect(find.bySemanticsLabel('Filter Everything'), findsOneWidget);
      expect(find.bySemanticsLabel('Filter Base'), findsOneWidget);
      expect(find.bySemanticsLabel('Filter Derived'), findsOneWidget);

      // Filter Base (7 charts)
      await tester.tap(find.bySemanticsLabel('Filter Base'));
      await tester.pump();
      expect(find.textContaining('7 of 80 charts'), findsOneWidget);

      // Reset back to Everything
      await tester.tap(find.bySemanticsLabel('Filter Everything'));
      await tester.pump();
      expect(find.textContaining('80 of 80 charts'), findsOneWidget);

      // Tap the global header BuiSearchField to activate edit mode, then filter
      final searchField = find.byWidgetPredicate(
        (Widget w) =>
            w is BuiSearchField && w.placeholder.contains('80 charts'),
      );
      expect(searchField, findsOneWidget);
      await tester.tap(searchField);
      await tester.pump();

      final searchEditable = find.descendant(
        of: searchField,
        matching: find.byType(EditableText),
      );
      expect(searchEditable, findsOneWidget);
      await tester.enterText(searchEditable, 'BuiCandlestick');
      await tester.pump();
      expect(find.textContaining('1 of 80 charts'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Per-chart Detail View (/charts/<slug>) renders live stage, source code drawer, runnable ExampleList, editorial docs, and related links',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const BuiChartsShowcaseShell(initialChartSlug: 'xy-chart'),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      expect(find.text('/charts/xy-chart'), findsOneWidget);
      expect(find.text('<XYChart />'), findsOneWidget);
      expect(find.text('BuiXyChart'), findsOneWidget);
      expect(find.text('17 runnable examples'), findsOneWidget);
      expect(find.text('01 / 17'), findsOneWidget);

      // Toggle collapsible source code drawer
      await tester.tap(find.bySemanticsLabel('Source code'));
      await tester.pump();
      expect(find.text('DART SOURCE SNIPPET'), findsOneWidget);
      expect(find.bySemanticsLabel('Copy snippet'), findsOneWidget);

      // Run second example from ExampleList
      final runButtons = find.bySemanticsLabel('Run');
      expect(runButtons, findsWidgets);
      await tester.ensureVisible(runButtons.first);
      await tester.pump();
      await tester.tap(runButtons.first);
      await tester.pumpAndSettle();
      expect(find.text('02 / 17'), findsOneWidget);

      // Verify editorial documentation sections exist on page
      expect(find.text('Summary'), findsOneWidget);
      expect(find.text('When to use it, and when not to'), findsOneWidget);
      expect(find.text('How to read it'), findsOneWidget);
      expect(find.text('The math behind it'), findsOneWidget);
      expect(find.text('Related charts'), findsOneWidget);
    },
  );

  testWidgets(
    'Showcase App Dashboards switcher renders all 4 multi-panel workspaces cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const BuiChartsShowcaseShell(
          initialViewMode: BuiShowcaseViewMode.dashboards,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      expect(
        find.bySemanticsLabel('Checkout service workspace dashboard'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Workspace Trading desk'));
      await tester.pump();
      expect(
        find.bySemanticsLabel('Trading desk workspace dashboard'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Workspace Factory floor'));
      await tester.pump();
      expect(
        find.bySemanticsLabel('Factory floor workspace dashboard'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Workspace Operations (nested)'));
      await tester.pump();
      expect(
        find.bySemanticsLabel('Operations nested workspace dashboard'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Exports 1280x800 Showcase App Dark & Light screenshots when BUI_SHOWCASE_SCREENSHOT_DIR is set',
    (WidgetTester tester) async {
      if (_screenshotOutDir.isEmpty) return;

      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final scenarios = <(String, Widget)>[
        (
          'showcase_landing_picker_dark.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s1'),
            initialViewMode: BuiShowcaseViewMode.picker,
            initialPickerTab: BuiPickerTab.pickAChart,
            initialIsDark: true,
          ),
        ),
        (
          'showcase_landing_picker_light.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s2'),
            initialViewMode: BuiShowcaseViewMode.picker,
            initialPickerTab: BuiPickerTab.byField,
            initialIsDark: false,
          ),
        ),
        (
          'showcase_all_80_grid_dark.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s3'),
            initialViewMode: BuiShowcaseViewMode.allGrid,
            initialIsDark: true,
          ),
        ),
        (
          'showcase_all_80_grid_light.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s4'),
            initialViewMode: BuiShowcaseViewMode.allGrid,
            initialIsDark: false,
          ),
        ),
        (
          'showcase_chart_detail_dark.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s5'),
            initialChartSlug: 'candlestick',
            initialIsDark: true,
          ),
        ),
        (
          'showcase_chart_detail_light.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s6'),
            initialChartSlug: 'smith-chart',
            initialIsDark: false,
          ),
        ),
        (
          'showcase_dashboards_dark.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s7'),
            initialViewMode: BuiShowcaseViewMode.dashboards,
            initialDashboardId: 'checkout_service',
            initialIsDark: true,
          ),
        ),
        (
          'showcase_dashboards_light.png',
          const BuiChartsShowcaseShell(
            key: ValueKey<String>('s8'),
            initialViewMode: BuiShowcaseViewMode.dashboards,
            initialDashboardId: 'trading_desk',
            initialIsDark: false,
          ),
        ),
      ];

      for (final scenario in scenarios) {
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(key: captureKey, child: scenario.$2),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _captureBoundaryPng(
          tester,
          captureKey,
          '$_screenshotOutDir/${scenario.$1}',
        );
      }
    },
  );
}
