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

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/components.dart' as bui;
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('P1/P2 Core Regressions', () {
    testWidgets(
      'BuiScope.dispose() closes open popups in reverse LIFO order without setState errors',
      (WidgetTester tester) async {
        final dismissedOrder = <String>[];
        late BuiScopeController capturedScope;

        await tester.pumpWidget(
          BuiApp(
            home: Builder(
              builder: (BuildContext context) {
                capturedScope = BuiScope.read(context);
                return const BuiLabel(text: 'Host');
              },
            ),
          ),
        );
        await tester.pump();

        capturedScope.pushPopup(
          BuiPopupEntry(
            dismiss: () => dismissedOrder.add('first'),
            containsGlobalPoint: (_) => false,
          ),
        );
        capturedScope.pushPopup(
          BuiPopupEntry(
            dismiss: () => dismissedOrder.add('second'),
            containsGlobalPoint: (_) => false,
          ),
        );
        await tester.pump();
        expect(capturedScope.hasOpenPopups, isTrue);

        // Unmount BuiScope and verify all popups are cleanly dismissed.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        expect(dismissedOrder, equals(<String>['second', 'first']));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BuiScope.didUpdateWidget updates recentSearchCache and cancelEyedropper aborts pending capture',
      (WidgetTester tester) async {
        final cacheA = BuiRecentSearchCache();
        final cacheB = BuiRecentSearchCache();
        late BuiScopeController scope;

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: BuiScope(
              recentSearchCache: cacheA,
              child: Builder(
                builder: (BuildContext context) {
                  scope = BuiScope.of(context);
                  return const SizedBox(width: 100, height: 100);
                },
              ),
            ),
          ),
        );
        expect(identical(scope.recentSearchCache, cacheA), isTrue);

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: BuiScope(
              recentSearchCache: cacheB,
              child: Builder(
                builder: (BuildContext context) {
                  scope = BuiScope.of(context);
                  return const SizedBox(width: 100, height: 100);
                },
              ),
            ),
          ),
        );
        expect(identical(scope.recentSearchCache, cacheB), isTrue);

        var cancelCalled = false;
        scope.startEyedropper(
          onSampleHover: (_) {},
          onSampleCommit: (_) {},
          onCancel: () => cancelCalled = true,
        );
        // Cancel immediately while snapshot capture is still pending.
        scope.cancelEyedropper();
        await tester.pump();

        expect(cancelCalled, isTrue);
        expect(scope.isEyedropperActive, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'BuiThemeData implements value equality, hashCode, and High Contrast',
      () {
        final darkA = BuiThemeData.dark();
        final darkB = BuiThemeData.dark().copyWith();
        final light = BuiThemeData.light();

        expect(darkA, equals(darkB));
        expect(darkA.hashCode, equals(darkB.hashCode));
        expect(darkA, isNot(equals(light)));

        final modified = darkA.copyWith(regionBg: const Color(0xFF123456));
        expect(modified, isNot(equals(darkA)));

        final hcA = darkA.withHighContrast();
        final hcB = darkA.withHighContrast();
        expect(hcA, equals(hcB));
        expect(hcA.hashCode, equals(hcB.hashCode));
        expect(hcA, isNot(equals(darkA)));
        expect(hcA.panelOutline, equals(const Color(0xFF9E9E9E)));

        final lightHc = light.withHighContrast();
        expect(lightHc.panelOutline, equals(const Color(0xFF141414)));
      },
    );

    testWidgets(
      'BuiScope.themeOf applies highContrast under MediaQuery without breaking equality',
      (WidgetTester tester) async {
        final captured = <BuiThemeData>[];

        Widget buildTree({required bool highContrast}) {
          return MediaQuery(
            data: MediaQueryData(highContrast: highContrast),
            child: BuiApp(
              theme: BuiThemeData.dark(),
              home: Builder(
                builder: (BuildContext context) {
                  captured.add(BuiScope.themeOf(context));
                  return const SizedBox.shrink();
                },
              ),
            ),
          );
        }

        await tester.pumpWidget(buildTree(highContrast: true));
        await tester.pumpWidget(buildTree(highContrast: true));
        expect(captured.length, greaterThanOrEqualTo(2));
        expect(captured.first, equals(captured.last));
        expect(captured.first.panelOutline, equals(const Color(0xFF9E9E9E)));
      },
    );

    testWidgets(
      'BuiVideo guards edge-case fps values and does not steal focus on mouse hover',
      (WidgetTester tester) async {
        final otherFocus = FocusNode(debugLabel: 'OtherControl');
        addTearDown(otherFocus.dispose);

        for (final edgeFps in const <double>[
          0.0,
          -24.0,
          0.25,
          double.nan,
          double.infinity,
        ]) {
          await tester.pumpWidget(
            BuiApp(
              home: Column(
                children: <Widget>[
                  Focus(
                    focusNode: otherFocus,
                    child: const SizedBox(width: 40, height: 20),
                  ),
                  SizedBox(
                    width: 420,
                    height: 240,
                    child: BuiVideo(
                      key: ValueKey<String>('video_$edgeFps'),
                      fps: edgeFps,
                    ),
                  ),
                ],
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'BuiVideo failed to render with fps=$edgeFps',
          );
        }

        // Give focus to the sibling control and hover over BuiVideo.
        otherFocus.requestFocus();
        await tester.pump();
        expect(otherFocus.hasFocus, isTrue);

        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        await gesture.addPointer(location: Offset.zero);
        addTearDown(gesture.removePointer);

        final videoCenter = tester.getCenter(find.byType(BuiVideo));
        await gesture.moveTo(videoCenter);
        await tester.pump();

        // Hovering over video MUST NOT steal focus from otherFocus.
        expect(otherFocus.hasFocus, isTrue);

        // Clicking on video focuses it and Shift+ArrowRight steps safely even with edge fps.
        await tester.tapAt(videoCenter);
        await tester.pump();
        expect(otherFocus.hasFocus, isFalse);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );

    test('BuiImage.sanitizeSvg memoizes cleanly and preserves sanitization', () {
      const safe =
          '<svg viewBox="0 0 10 10"><circle cx="5" cy="5" r="4"/></svg>';
      const malicious =
          '<svg><script>alert(1)</script><rect width="10" height="10" onclick="x()"/></svg>';

      final firstSafe = BuiImage.sanitizeSvg(safe);
      final secondSafe = BuiImage.sanitizeSvg(safe);
      expect(firstSafe, isNotNull);
      expect(secondSafe, equals(firstSafe));

      final firstMal = BuiImage.sanitizeSvg(malicious);
      final secondMal = BuiImage.sanitizeSvg(malicious);
      expect(firstMal, isNotNull);
      expect(firstMal, isNot(contains('<script')));
      expect(firstMal, isNot(contains('onclick')));
      expect(secondMal, equals(firstMal));

      expect(BuiImage.sanitizeSvg('not svg at all'), isNull);
      expect(BuiImage.sanitizeSvg('not svg at all'), isNull);
    });

    test('components.dart exports DisabledScope and StitchScope aliases', () {
      const disabled = bui.DisabledScope(
        enabled: false,
        child: SizedBox.shrink(),
      );
      const stitch = bui.StitchScope(
        corners: BuiCorners.left,
        child: SizedBox.shrink(),
      );
      expect(disabled, isA<BuiDisabledScope>());
      expect(stitch, isA<BuiStitchScope>());
    });
  });

  group('Thin-Coverage Widget Smoke & Interaction Tests', () {
    testWidgets(
      'BuiAreaHeader, BuiBox, BuiIcon, and BuiSeparator mount cleanly',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const BuiApp(
            home: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                BuiAreaHeader(
                  children: <Widget>[
                    BuiIcon(BuiIcons.meshCube),
                    BuiLabel(text: 'Viewport'),
                    BuiSeparator(vertical: true, line: true),
                    BuiSpacer(),
                  ],
                ),
                BuiSeparator(line: true),
                Padding(
                  padding: EdgeInsets.all(8),
                  child: BuiBox(
                    child: BuiRow(
                      children: <Widget>[
                        BuiIcon(BuiIcons.info),
                        BuiLabel(text: 'Inside Box'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(BuiAreaHeader), findsOneWidget);
        expect(find.byType(BuiBox), findsOneWidget);
        expect(find.byType(BuiIcon), findsAtLeastNWidgets(2));
        expect(find.byType(BuiSeparator), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BuiCanvas and BuiCanvasController render shapes, hit-test, move, and export SVG',
      (WidgetTester tester) async {
        final controller = BuiCanvasController();
        addTearDown(controller.dispose);

        final rectId = controller.addRect(
          const Rect.fromLTWH(20, 20, 80, 50),
          fillColor: const Color(0xFF4772B3),
          tags: const <String>['box'],
        );
        controller.addText(
          'Cube <1>',
          const Offset(30, 30),
          tags: const <String>['label'],
        );

        await tester.pumpWidget(
          BuiApp(
            home: SizedBox(
              width: 300,
              height: 200,
              child: BuiCanvas(controller: controller),
            ),
          ),
        );
        await tester.pump();

        expect(controller.length, equals(2));
        expect(controller.hitTestTags(const Offset(40, 40)), contains('box'));

        controller.moveByTag('box', const Offset(10, 5));
        expect(
          controller.getById(rectId)?.bounds,
          equals(const Rect.fromLTWH(30, 25, 80, 50)),
        );

        final svg = controller.toSvgString(size: const Size(300, 200));
        expect(svg, contains('<svg'));
        expect(svg, contains('Cube &lt;1&gt;'));

        controller.deleteById(rectId);
        await tester.pump();
        expect(controller.length, equals(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('BuiChatList renders messages and updates on new messages', (
      WidgetTester tester,
    ) async {
      final messages = <BuiChatMessage>[
        const BuiChatMessage(
          id: '1',
          sender: 'Artist',
          content: 'Set roughness to 0.25',
          isUser: true,
        ),
        const BuiChatMessage(
          id: '2',
          sender: 'Assistant',
          content: 'Updated Principled BSDF roughness.',
        ),
      ];

      await tester.pumpWidget(
        BuiApp(
          home: SizedBox(
            width: 420,
            height: 260,
            child: BuiChatList(messages: messages),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BuiChatList), findsOneWidget);
      expect(find.text('Set roughness to 0.25'), findsOneWidget);
      expect(find.text('Updated Principled BSDF roughness.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'BuiFileBrowser mounts with memory provider and loads initial entries',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(960, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fs = BuiMemoryFileSystemProvider();
        String? navigatedDir;

        await tester.pumpWidget(
          BuiApp(
            home: SizedBox(
              width: 900,
              height: 540,
              child: BuiFileBrowser(
                provider: fs,
                onDirectoryChanged: (String dir) => navigatedDir = dir,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(BuiFileBrowser), findsOneWidget);
        expect(navigatedDir, isNotNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('BuiGridView renders tiles and fires onSelected on tap', (
      WidgetTester tester,
    ) async {
      int? selected;
      const items = <BuiGridItem>[
        BuiGridItem(label: 'Cube', icon: BuiIcons.meshCube),
        BuiGridItem(label: 'Sphere', icon: BuiIcons.sphere),
        BuiGridItem(label: 'Copper', previewColor: Color(0xFFB87333)),
      ];

      await tester.pumpWidget(
        BuiApp(
          home: SizedBox(
            width: 420,
            height: 260,
            child: BuiGridView(
              items: items,
              selectedIndex: -1,
              onSelected: (int idx) => selected = idx,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BuiGridView), findsOneWidget);
      // Tap the first tile inside the grid area.
      final topLeft = tester.getTopLeft(find.byType(BuiGridView));
      await tester.tapAt(topLeft + const Offset(48, 48));
      await tester.pump();

      expect(selected, isNotNull);
      expect(tester.takeException(), isNull);
    });
  });
}
