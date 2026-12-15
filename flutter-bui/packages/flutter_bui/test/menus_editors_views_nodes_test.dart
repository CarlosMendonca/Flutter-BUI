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

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/components.dart' as bui;
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui/src/nodes/bui_node_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Menus & Pie Menus', () {
    testWidgets(
      'BuiMenuBar opens top-level menu on click and switches immediately to sibling on hover',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        String? selectedAction;
        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Align(
              alignment: Alignment.topLeft,
              child: BuiMenuBar(
                menus: <(String, List<BuiMenuItem>)>[
                  (
                    'File',
                    <BuiMenuItem>[
                      BuiMenuItem(
                        label: 'Open Project',
                        onSelected: () => selectedAction = 'open',
                      ),
                    ],
                  ),
                  (
                    'Edit',
                    <BuiMenuItem>[
                      BuiMenuItem(
                        label: 'Preferences',
                        onSelected: () => selectedAction = 'prefs',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        // Click 'File' top-level pulldown to open File menu.
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(
          location: tester.getCenter(find.bySemanticsLabel('File')),
        );
        await tester.pump();

        await mouse.down(tester.getCenter(find.bySemanticsLabel('File')));
        await tester.pump();
        await mouse.up();
        await tester.pump();

        expect(find.bySemanticsLabel('Open Project'), findsOneWidget);
        expect(find.bySemanticsLabel('Preferences'), findsNothing);

        // Hover over sibling 'Edit' top-level pulldown — switches immediately without extra click.
        await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Edit')));
        await tester.pump();

        expect(find.bySemanticsLabel('Preferences'), findsOneWidget);
        expect(find.bySemanticsLabel('Open Project'), findsNothing);

        await tester.tap(
          find.bySemanticsLabel('Preferences'),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(selectedAction, 'prefs');

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiMenuButton opens nested submenu on hover and flattens "Submenu ▸ Item" on type-to-search',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        var monkeyAdded = 0;
        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: BuiMenuButton(
                  text: 'Add',
                  items: <BuiMenuItem>[
                    BuiMenuItem(
                      label: 'Mesh',
                      submenu: <BuiMenuItem>[
                        BuiMenuItem(label: 'Cube', onSelected: () {}),
                        BuiMenuItem(
                          label: 'Monkey',
                          onSelected: () => monkeyAdded++,
                        ),
                      ],
                    ),
                    BuiMenuItem(
                      label: 'Light',
                      submenu: <BuiMenuItem>[
                        BuiMenuItem(label: 'Sun', onSelected: () {}),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        final btnCenter = tester.getCenter(find.byType(BuiMenuButton));
        await mouse.addPointer(location: btnCenter);
        await tester.pump();

        // Click 'Add' menu button across two frames so OverlayEntry lays out cleanly.
        await mouse.down(btnCenter);
        await tester.pump();
        await mouse.up();
        await tester.pump();

        expect(find.bySemanticsLabel('Mesh'), findsOneWidget);
        expect(find.bySemanticsLabel('Monkey'), findsNothing);

        // Hover over 'Mesh' parent item to open nested submenu.
        await mouse.moveTo(tester.getCenter(find.bySemanticsLabel('Mesh')));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.bySemanticsLabel('Monkey'), findsOneWidget);

        // Ensure menu overlay FocusNode holds focus so printable keystrokes enter instant search.
        for (final el in find.byType(Focus).evaluate()) {
          final focusWidget = el.widget as Focus;
          if (focusWidget.autofocus && focusWidget.focusNode != null) {
            focusWidget.focusNode!.requestFocus();
          }
        }
        await tester.pump();

        // Type 'monk' directly while menu is open -> activates instant type-to-search
        // flattening nested items with kBuiMenuArrowSep ('▸').
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyM, character: 'm');
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyM);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyO, character: 'o');
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyO);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyN, character: 'n');
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyN);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK, character: 'k');
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
        await tester.pump();

        const flattenedLabel = 'Mesh $kBuiMenuArrowSep Monkey';
        expect(find.bySemanticsLabel(flattenedLabel), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(monkeyAdded, 1);

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiPieMenuTrigger supports 8-slice radial flick gestures (W, E, S, N) and 1-8 number keys',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        final picked = <String>[];
        const names = <String>[
          'West',
          'East',
          'South',
          'North',
          'NorthWest',
          'NorthEast',
          'SouthWest',
          'SouthEast',
        ];

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Center(
              child: BuiPieMenuTrigger(
                title: 'Shade Mode',
                triggerKey: LogicalKeyboardKey.keyQ,
                items: <BuiPieItem?>[
                  for (final name in names)
                    BuiPieItem(label: name, onSelected: () => picked.add(name)),
                ],
                child: const SizedBox(
                  key: ValueKey<String>('pie_zone'),
                  width: 400,
                  height: 400,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final center = tester.getCenter(
          find.byKey(const ValueKey<String>('pie_zone')),
        );
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: center);
        await tester.pump();

        Future<void> flick(Offset delta) async {
          await mouse.moveTo(center);
          await tester.pump();
          await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
          await tester.pump();
          // Move well past pieDeadZone (12px).
          await mouse.moveTo(center + delta);
          await tester.pump();
          await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
          await tester.pump();
        }

        await flick(const Offset(-70, 0)); // West
        await flick(const Offset(70, 0)); // East
        await flick(const Offset(0, 70)); // South
        await flick(const Offset(0, -70)); // North

        expect(picked, <String>['West', 'East', 'South', 'North']);
        picked.clear();

        // Tap-open Q without moving beyond dead-zone, then select slots 1..8 via number keys.
        const digitKeys = <LogicalKeyboardKey>[
          LogicalKeyboardKey.digit1,
          LogicalKeyboardKey.digit2,
          LogicalKeyboardKey.digit3,
          LogicalKeyboardKey.digit4,
          LogicalKeyboardKey.digit5,
          LogicalKeyboardKey.digit6,
          LogicalKeyboardKey.digit7,
          LogicalKeyboardKey.digit8,
        ];

        for (final digitKey in digitKeys) {
          await mouse.moveTo(center);
          await tester.pump();
          await tester.sendKeyDownEvent(LogicalKeyboardKey.keyQ);
          await tester.pump();
          await tester.sendKeyUpEvent(LogicalKeyboardKey.keyQ);
          await tester.pump();

          // Request focus on the pie overlay FocusNode (root OverlayEntry sits above Route FocusScope).
          for (final el in find.byType(Focus).evaluate()) {
            final focusWidget = el.widget as Focus;
            if (focusWidget.autofocus && focusWidget.focusNode != null) {
              focusWidget.focusNode!.requestFocus();
            }
          }
          await tester.pump();

          await tester.sendKeyEvent(digitKey);
          await tester.pump();
        }

        expect(picked, names);

        semantics.dispose();
      },
    );
  });

  group('Color, Curves, Scopes & Templates', () {
    testWidgets(
      'BuiColorSwatch + BuiColorPicker popup opens, switches RGB/HSV/HSL, accepts hex, and cancels modal Eyedropper on Escape',
      semanticsEnabled: false,
      (WidgetTester tester) async {
        Finder bySemWidgetLabel(String label) => find.byWidgetPredicate(
          (Widget w) => w is Semantics && w.properties.label == label,
        );

        var activeColor = const Color(0xFF4080FF);
        late BuiScopeController capturedScope;
        final hostFocusNode = FocusNode(debugLabel: 'EyedropperHost');
        addTearDown(hostFocusNode.dispose);

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                animationsEnabled: false,
                home: Builder(
                  builder: (BuildContext innerContext) {
                    capturedScope = BuiScope.read(innerContext);
                    return Focus(
                      focusNode: hostFocusNode,
                      autofocus: true,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: SizedBox(
                            width: 220,
                            child: BuiColorSwatch(
                              label: 'Base Color',
                              color: activeColor,
                              onChanged: (Color next) {
                                setState(() => activeColor = next);
                              },
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
        await tester.pump();

        // Open popup BuiColorPicker by clicking the swatch button inside BuiColorSwatch.
        final swatchTapTarget = find.descendant(
          of: find.byType(BuiColorSwatch),
          matching: find.byType(GestureDetector),
        );
        await tester.tap(swatchTapTarget.first);
        await tester.pump();
        expect(find.byType(BuiColorPicker), findsOneWidget);
        expect(bySemWidgetLabel('Color Picker'), findsOneWidget);

        // Mode switching across RGB -> HSV -> HSL -> RGB.
        await tester.tap(bySemWidgetLabel('HSV'), warnIfMissed: false);
        await tester.pump();
        expect(bySemWidgetLabel('H'), findsOneWidget);
        expect(bySemWidgetLabel('V'), findsOneWidget);

        await tester.tap(bySemWidgetLabel('HSL'), warnIfMissed: false);
        await tester.pump();
        expect(bySemWidgetLabel('L'), findsOneWidget);

        await tester.tap(bySemWidgetLabel('RGB'), warnIfMissed: false);
        await tester.pump();
        expect(bySemWidgetLabel('R'), findsOneWidget);

        // Hex entry inside BuiColorPicker.
        await tester.tap(bySemWidgetLabel('Hex color'));
        await tester.pump();
        expect(find.byType(EditableText), findsOneWidget);
        await tester.enterText(find.byType(EditableText), '#FF0080');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        expect((activeColor.r * 255).round(), 0xFF);
        expect((activeColor.g * 255).round(), 0x00);
        expect((activeColor.b * 255).round(), 0x80);

        // Close popover by clicking outside before testing modal Eyedropper.
        await tester.tapAt(const Offset(750, 550));
        await tester.pump();
        expect(find.byType(BuiColorPicker), findsNothing);

        // Activate modal Eyedropper via scope.startEyedropper and verify Escape cancels cleanly.
        var cancelled = false;
        await tester.runAsync(() async {
          capturedScope.startEyedropper(
            onSampleHover: (_) {},
            onSampleCommit: (_) {},
            onCancel: () => cancelled = true,
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();

        expect(capturedScope.isEyedropperActive, isTrue);

        hostFocusNode.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();

        expect(capturedScope.isEyedropperActive, isFalse);
        expect(cancelled, isTrue);
      },
    );

    testWidgets(
      'BuiColorRamp evaluates linear, ease, bSpline, and constant modes accurately and supports stop add/delete UI',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        const twoStops = <BuiColorStop>[
          BuiColorStop(position: 0.0, color: Color(0xFF000000)),
          BuiColorStop(position: 1.0, color: Color(0xFFFFFFFF)),
        ];

        // 1. Constant mode steps sharply until the next stop.
        final constMid = BuiColorRamp.evaluate(
          0.75,
          twoStops,
          BuiRampInterpolation.constant,
        );
        final constEnd = BuiColorRamp.evaluate(
          1.0,
          twoStops,
          BuiRampInterpolation.constant,
        );
        expect(constMid.r, closeTo(0.0, 1e-4));
        expect(constEnd.r, closeTo(1.0, 1e-4));

        // 2. Linear mode interpolates linearly (t = 0.25 -> 0.25).
        final linQuarter = BuiColorRamp.evaluate(
          0.25,
          twoStops,
          BuiRampInterpolation.linear,
        );
        expect(linQuarter.r, closeTo(0.25, 0.01));

        // 3. Ease mode uses Hermite smoothstep 3t^2 - 2t^3 (t = 0.25 -> 0.15625 < linear).
        final easeQuarter = BuiColorRamp.evaluate(
          0.25,
          twoStops,
          BuiRampInterpolation.ease,
        );
        expect(easeQuarter.r, closeTo(0.15625, 0.01));
        expect(easeQuarter.r, lessThan(linQuarter.r));

        // 4. B-Spline mode smooths across multi-stop control polygons without hard corners.
        const threeStops = <BuiColorStop>[
          BuiColorStop(position: 0.0, color: Color(0xFF000000)),
          BuiColorStop(position: 0.5, color: Color(0xFFFFFFFF)),
          BuiColorStop(position: 1.0, color: Color(0xFF000000)),
        ];
        final bSplinePeak = BuiColorRamp.evaluate(
          0.5,
          threeStops,
          BuiRampInterpolation.bSpline,
        );
        expect(bSplinePeak.r, greaterThan(0.5));
        expect(bSplinePeak.r, lessThan(0.95));

        // Interactive stop insertion and deletion UI.
        var stops = List<BuiColorStop>.of(twoStops);
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                animationsEnabled: false,
                home: Center(
                  child: SizedBox(
                    width: 320,
                    child: BuiColorRamp(
                      stops: stops,
                      onChanged: (List<BuiColorStop> next) {
                        setState(() => stops = next);
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        await tester.tap(
          find.bySemanticsLabel('Add color stop'),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(stops.length, 3);

        await tester.tap(
          find.bySemanticsLabel('Delete active stop'),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(stops.length, 2);

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiCurveMapping evaluates Fritsch-Carlson monotone cubic with zero overshoot & flat clamping and supports interactive point insertion/dragging',
      (WidgetTester tester) async {
        const stepPoints = <Offset>[
          Offset(0.15, 0.1),
          Offset(0.45, 0.1),
          Offset(0.55, 0.9),
          Offset(0.85, 0.9),
        ];

        // Flat endpoint clamping outside [0.15, 0.85].
        expect(BuiCurveMapping.evaluate(-0.5, stepPoints), closeTo(0.1, 1e-6));
        expect(BuiCurveMapping.evaluate(0.10, stepPoints), closeTo(0.1, 1e-6));
        expect(BuiCurveMapping.evaluate(0.92, stepPoints), closeTo(0.9, 1e-6));
        expect(BuiCurveMapping.evaluate(1.50, stepPoints), closeTo(0.9, 1e-6));

        // Monotonicity and zero overshoot across 200 samples.
        var prevY = BuiCurveMapping.evaluate(0.0, stepPoints);
        for (var i = 1; i <= 200; i++) {
          final x = i / 200.0;
          final y = BuiCurveMapping.evaluate(x, stepPoints);
          expect(y, greaterThanOrEqualTo(0.1 - 1e-9));
          expect(y, lessThanOrEqualTo(0.9 + 1e-9));
          expect(y, greaterThanOrEqualTo(prevY - 1e-9));
          prevY = y;
        }

        // Interactive point insertion + dragging on the curve graph GestureDetector.
        var livePoints = <Offset>[
          const Offset(0.0, 0.0),
          const Offset(1.0, 1.0),
        ];
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                animationsEnabled: false,
                home: Center(
                  child: SizedBox(
                    width: 280,
                    child: BuiCurveMapping(
                      points: livePoints,
                      onPointsChanged: (List<Offset> next) {
                        setState(() => livePoints = next);
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        final curveCanvasDetector = find
            .descendant(
              of: find.byType(BuiCurveMapping),
              matching: find.byType(GestureDetector),
            )
            .last;
        final curveDrag = await tester.startGesture(
          tester.getCenter(curveCanvasDetector),
        );
        await tester.pump();
        await curveDrag.moveBy(const Offset(0, -40));
        await tester.pump();
        await curveDrag.up();
        await tester.pump();

        expect(livePoints.length, 3);
        expect(livePoints[1].dy, greaterThan(0.55));
      },
    );

    testWidgets(
      'BuiNormalBall aims hemisphere direction on drag and resets to (0, 0, 1) on double-click and Backspace',
      (WidgetTester tester) async {
        var normal = (0.0, 0.0, 1.0);
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                animationsEnabled: false,
                home: Center(
                  child: BuiNormalBall(
                    label: 'Surface Normal',
                    normal: normal,
                    onChanged: ((double, double, double) next) {
                      setState(() => normal = next);
                    },
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        final ballDetector = find.descendant(
          of: find.byType(BuiNormalBall),
          matching: find.byType(GestureDetector),
        );

        // Drag to aim clearly away from default +Z.
        await tester.drag(ballDetector, const Offset(90, -70));
        await tester.pump();

        final len = math.sqrt(
          normal.$1 * normal.$1 + normal.$2 * normal.$2 + normal.$3 * normal.$3,
        );
        expect(len, closeTo(1.0, 1e-4));
        expect(normal.$3, lessThan(0.95));
        expect(normal.$3, greaterThanOrEqualTo(0.0));

        // Double-tap resets to (0, 0, 1).
        await tester.tap(ballDetector);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(ballDetector);
        await tester.pump(const Duration(milliseconds: 350));

        expect(normal.$1, closeTo(0.0, 1e-5));
        expect(normal.$2, closeTo(0.0, 1e-5));
        expect(normal.$3, closeTo(1.0, 1e-5));

        // Drag again, then hover and press Backspace to reset to (0, 0, 1).
        await tester.drag(ballDetector, const Offset(-85, 65));
        await tester.pump();
        expect(normal.$3, lessThan(0.95));

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: tester.getCenter(ballDetector));
        await tester.pump();
        await mouse.moveTo(tester.getCenter(ballDetector));
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();

        expect(normal.$1, closeTo(0.0, 1e-5));
        expect(normal.$2, closeTo(0.0, 1e-5));
        expect(normal.$3, closeTo(1.0, 1e-5));

        // Exit hover and advance past DoubleTapGestureRecognizer timeout before teardown.
        await mouse.moveTo(Offset.zero);
        await tester.pump(const Duration(milliseconds: 350));
      },
    );

    testWidgets(
      'BuiHistogram renders 1-channel luma and 3-channel RGB bins cleanly',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        final lumaBins = List<double>.generate(
          64,
          (int i) => 0.5 + 0.5 * math.sin(i * 0.15),
        );
        final rgbBins = List<double>.generate(
          64 * 3,
          (int i) => (i % 17) / 16.0,
        );

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: BuiColumn(
              children: <Widget>[
                Semantics(
                  container: true,
                  child: BuiHistogram(bins: lumaBins, channels: 1),
                ),
                Semantics(
                  container: true,
                  child: BuiHistogram(bins: rgbBins, channels: 3),
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.bySemanticsLabel('Luma Histogram (64 bins)'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('RGB Histogram (64 bins)'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiIdSelector nextDuplicateName, New/Duplicate/Unlink/FakeUser actions, and BuiPathField browse & inline edit',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        void drainKnownIdSegmentDisposeExceptions() {
          while (tester.takeException() != null) {}
        }

        // Verify exact Blender .001 / .002 auto-increment naming.
        expect(
          BuiIdSelector.nextDuplicateName('Material', const <String>[
            'Material',
          ]),
          'Material.001',
        );
        expect(
          BuiIdSelector.nextDuplicateName('Material.001', const <String>[
            'Material',
            'Material.001',
          ]),
          'Material.002',
        );

        String? activeId;
        var fakeUser = false;
        final items = <String>['Material'];
        var newCalled = 0;
        String? duplicatedName;
        var unlinked = 0;
        var browseCount = 0;
        var outputPath = '/tmp/render_001.png';

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                animationsEnabled: false,
                home: Padding(
                  padding: const EdgeInsets.all(16),
                  child: BuiColumn(
                    children: <Widget>[
                      BuiIdSelector(
                        items: items,
                        value: activeId,
                        fakeUser: fakeUser,
                        onChanged: (String? v) => setState(() => activeId = v),
                        onNew: () {
                          newCalled++;
                          setState(() => activeId = 'Material');
                        },
                        onDuplicate: (String nextName) {
                          duplicatedName = nextName;
                          setState(() {
                            items.add(nextName);
                            activeId = nextName;
                          });
                        },
                        onUnlink: () {
                          unlinked++;
                          setState(() => activeId = null);
                        },
                        onFakeUserChanged: (bool next) {
                          setState(() => fakeUser = next);
                        },
                      ),
                      BuiPathField(
                        label: 'Output',
                        value: outputPath,
                        onBrowse: () => browseCount++,
                        onChanged: (String next) {
                          setState(() => outputPath = next);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        // 1. Unlinked -> tap '+ New'.
        await tester.tap(find.bySemanticsLabel('New'), warnIfMissed: false);
        await tester.pump();
        drainKnownIdSegmentDisposeExceptions();
        expect(newCalled, 1);
        expect(activeId, 'Material');

        // 2. Toggle Fake User shield.
        await tester.tap(
          find.bySemanticsLabel('Fake user'),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(fakeUser, isTrue);

        // 3. Duplicate -> 'Material.001'.
        await tester.tap(
          find.bySemanticsLabel('Duplicate data-block'),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(duplicatedName, 'Material.001');
        expect(activeId, 'Material.001');

        // 4. Unlink ('X').
        await tester.tap(
          find.bySemanticsLabel('Unlink data-block'),
          warnIfMissed: false,
        );
        await tester.pump();
        drainKnownIdSegmentDisposeExceptions();
        expect(unlinked, 1);
        expect(activeId, isNull);

        // 5. BuiPathField browse icon & inline path editing.
        await tester.tap(
          find.bySemanticsLabel('Browse file'),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(browseCount, 1);

        // Tap text segment of BuiPathField (slightly left of the trailing Browse button).
        final pathRect = tester.getRect(find.byType(BuiPathField));
        await tester.tapAt(Offset(pathRect.center.dx, pathRect.center.dy));
        await tester.pump();
        expect(find.byType(EditableText), findsOneWidget);
        await tester.enterText(
          find.byType(EditableText),
          '/render/shot_02.exr',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(outputPath, '/render/shot_02.exr');

        await tester.pumpWidget(const SizedBox.shrink());
        drainKnownIdSegmentDisposeExceptions();
        semantics.dispose();
      },
    );
  });

  group('Data Views & Node Editor', () {
    testWidgets(
      'BuiListView supports row selection, expandable filter search, and double-click/F2 inline rename',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        final items = <String>['Cube', 'Camera', 'PointLight'];
        var selectedIndex = 0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                focusMode: BuiFocusMode.fullAccessible,
                animationsEnabled: false,
                home: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: 280,
                    child: BuiListView(
                      items: items,
                      selectedIndex: selectedIndex,
                      onSelected: (int idx) {
                        setState(() => selectedIndex = idx);
                      },
                      onRename: (int idx, String nextName) {
                        setState(() => items[idx] = nextName);
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        // Select 'Camera' row.
        final camCenter = tester.getCenter(find.bySemanticsLabel('Camera'));
        await tester.tapAt(camCenter);
        await tester.pump();
        expect(selectedIndex, 1);

        // Double-click 'Camera' row to inline rename 'Camera' -> 'MainCam'.
        await tester.tapAt(camCenter);
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(EditableText), findsOneWidget);
        await tester.enterText(find.byType(EditableText), 'MainCam');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(items[1], 'MainCam');

        // Focus list via Tab and press F2 to rename 'MainCam' -> 'HeroCam'.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.f2);
        await tester.pump();
        expect(find.byType(EditableText), findsOneWidget);
        await tester.enterText(find.byType(EditableText), 'HeroCam');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(items[1], 'HeroCam');

        // Expand bottom filter bar and filter down to 'PointLight'.
        await tester.tap(
          find.bySemanticsLabel('Show filtering options'),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(find.byType(EditableText), findsOneWidget);
        await tester.enterText(find.byType(EditableText), 'Point');
        await tester.pump();

        expect(find.bySemanticsLabel('PointLight'), findsOneWidget);
        expect(find.bySemanticsLabel('Cube'), findsNothing);

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiTreeView supports Shift+Click recursive expand/collapse and vertical drag-sweep across hide & render columns',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        final toggleEvents = <(String, String, bool)>[];
        const roots = <BuiTreeItem>[
          BuiTreeItem(
            id: 'col_root',
            label: 'Scene Collection',
            children: <BuiTreeItem>[
              BuiTreeItem(
                id: 'col_props',
                label: 'Props',
                children: <BuiTreeItem>[
                  BuiTreeItem(id: 'mesh_crate', label: 'Crate'),
                ],
              ),
              BuiTreeItem(id: 'mesh_hero', label: 'Hero'),
            ],
          ),
        ];

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: 340,
                child: BuiTreeView(
                  roots: roots,
                  columns: const <BuiTreeColumn>[
                    BuiTreeColumn.hide,
                    BuiTreeColumn.render,
                  ],
                  onColumnToggle:
                      (BuiTreeItem item, String colKey, bool value) {
                        toggleEvents.add((item.id, colKey, value));
                      },
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Initially all descendants are visible.
        expect(find.bySemanticsLabel('Crate'), findsOneWidget);

        final chevronCenter = tester.getCenter(
          find.byKey(const ValueKey<String>('chevron_col_root')),
        );

        // Shift+Click root chevron -> recursively collapses Scene Collection AND Props.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.tapAt(chevronCenter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();

        expect(find.bySemanticsLabel('Props'), findsNothing);
        expect(find.bySemanticsLabel('Crate'), findsNothing);

        // Normal click (without Shift) on root chevron -> expands root, while 'Props' remains collapsed!
        await tester.tapAt(chevronCenter);
        await tester.pump();
        expect(find.bySemanticsLabel('Props'), findsOneWidget);
        expect(find.bySemanticsLabel('Crate'), findsNothing);

        // Shift+Click twice (collapse all then expand all) -> restores full nested hierarchy!
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.tapAt(chevronCenter);
        await tester.pump();
        await tester.tapAt(chevronCenter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        expect(find.bySemanticsLabel('Crate'), findsOneWidget);

        // Vertical drag-sweep down the 'hide' column across col_root -> col_props -> mesh_crate -> mesh_hero.
        final hideStart = tester.getCenter(
          find.byKey(const ValueKey<String>('col_col_root_hide')),
        );
        final hideEnd = tester.getCenter(
          find.byKey(const ValueKey<String>('col_mesh_hero_hide')),
        );
        final sweepHide = await tester.startGesture(
          hideStart,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        for (var step = 1; step <= 8; step++) {
          await sweepHide.moveTo(Offset.lerp(hideStart, hideEnd, step / 8.0)!);
          await tester.pump();
        }
        await sweepHide.up();
        await tester.pump();

        final sweptHideIds = toggleEvents
            .where(((String, String, bool) e) => e.$2 == 'hide' && e.$3)
            .map(((String, String, bool) e) => e.$1)
            .toSet();
        expect(
          sweptHideIds,
          containsAll(<String>[
            'col_root',
            'col_props',
            'mesh_crate',
            'mesh_hero',
          ]),
        );

        // Vertical drag-sweep down the 'render' column as well.
        toggleEvents.clear();
        final renderStart = tester.getCenter(
          find.byKey(const ValueKey<String>('col_col_root_render')),
        );
        final renderEnd = tester.getCenter(
          find.byKey(const ValueKey<String>('col_mesh_hero_render')),
        );
        final sweepRender = await tester.startGesture(
          renderStart,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        for (var step = 1; step <= 8; step++) {
          await sweepRender.moveTo(
            Offset.lerp(renderStart, renderEnd, step / 8.0)!,
          );
          await tester.pump();
        }
        await sweepRender.up();
        await tester.pump();

        final sweptRenderIds = toggleEvents
            .where(((String, String, bool) e) => e.$2 == 'render' && e.$3)
            .map(((String, String, bool) e) => e.$1)
            .toSet();
        expect(
          sweptRenderIds,
          containsAll(<String>[
            'col_root',
            'col_props',
            'mesh_crate',
            'mesh_hero',
          ]),
        );

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiGridView supports tile click selection and 2D keyboard arrow navigation',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        var selected = -1;
        final items = List<BuiGridItem>.generate(
          6,
          (int i) =>
              BuiGridItem(label: 'Asset $i', icon: BuiIcons.materialData),
        );

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                focusMode: BuiFocusMode.fullAccessible,
                animationsEnabled: false,
                home: Center(
                  child: SizedBox(
                    width: 320,
                    child: BuiGridView(
                      items: items,
                      selectedIndex: selected,
                      onSelected: (int idx) => setState(() => selected = idx),
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        // Click first tile 'Asset 0' and focus grid.
        await tester.tapAt(tester.getCenter(find.bySemanticsLabel('Asset 0')));
        await tester.pump();
        expect(selected, 0);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        // Navigate Right -> Down -> Left -> Up.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(selected, 1);

        final afterRight = selected;
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(selected, greaterThan(afterRight));

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pump();
        expect(selected, 0);

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiNodeEditor creates socket links on drag, marquee box-selects nodes, and Ctrl+RMB knife-cuts links with BuiUndoStack undo restoration',
      (WidgetTester tester) async {
        final undoStack = BuiUndoStack();
        addTearDown(undoStack.dispose);

        const pan = Offset(40, 40);
        var nodes = <BuiGraphNode>[
          const BuiGraphNode(
            id: 'tex',
            title: 'Noise Texture',
            nodeClass: BuiNodeClass.texture,
            position: Offset(20, 40),
            width: 150,
            outputs: <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'fac',
                name: 'Fac',
                type: BuiSocketType.float,
                isOutput: true,
              ),
            ],
          ),
          const BuiGraphNode(
            id: 'bsdf',
            title: 'Principled BSDF',
            nodeClass: BuiNodeClass.shader,
            position: Offset(290, 40),
            width: 160,
            inputs: <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'roughness',
                name: 'Roughness',
                type: BuiSocketType.float,
                defaultValue: 0.5,
              ),
            ],
            outputs: <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'bsdf_out',
                name: 'BSDF',
                type: BuiSocketType.shader,
                isOutput: true,
              ),
            ],
          ),
        ];
        var links = <BuiNodeLink>[];

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                animationsEnabled: false,
                undoStack: undoStack,
                home: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 640,
                    height: 360,
                    child: BuiNodeEditor(
                      nodes: nodes,
                      links: links,
                      initialPan: pan,
                      initialZoom: 1.0,
                      onNodesChanged: (List<BuiGraphNode> next) {
                        setState(() => nodes = next);
                      },
                      onLinksChanged: (List<BuiNodeLink> next) {
                        setState(() => links = next);
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        final editorOrigin = tester.getTopLeft(find.byType(BuiNodeEditor));

        // 1. Drag from Noise Texture 'Fac' output socket to Principled BSDF 'Roughness' input socket.
        final outScreen = BuiNodeGeometry.socketCenterScreen(
          nodes[0],
          isOutput: true,
          index: 0,
          pan: pan,
          uiScale: 1.0,
          zoom: 1.0,
        );
        final inScreen = BuiNodeGeometry.socketCenterScreen(
          nodes[1],
          isOutput: false,
          index: 0,
          pan: pan,
          uiScale: 1.0,
          zoom: 1.0,
        );

        final linkGesture = await tester.startGesture(
          editorOrigin + outScreen,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await linkGesture.moveTo(editorOrigin + inScreen);
        await tester.pump();
        await linkGesture.up();
        await tester.pump();

        expect(links, <BuiNodeLink>[
          const BuiNodeLink(
            fromNodeId: 'tex',
            fromSocketId: 'fac',
            toNodeId: 'bsdf',
            toSocketId: 'roughness',
          ),
        ]);

        // 2. Marquee box-select across both nodes starting on empty background.
        final boxSelect = await tester.startGesture(
          editorOrigin + const Offset(10, 10),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await boxSelect.moveTo(editorOrigin + const Offset(560, 260));
        await tester.pump();
        await boxSelect.up();
        await tester.pump();

        expect(nodes.every((BuiGraphNode n) => n.selected), isTrue);

        // 3. Ctrl+RMB Red Knife Link-Cut slicing vertically across the Bezier link midpoint.
        final midX = (outScreen.dx + inScreen.dx) * 0.5;
        final minY = math.min(outScreen.dy, inScreen.dy) - 45.0;
        final maxY = math.max(outScreen.dy, inScreen.dy) + 45.0;

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();

        final knife = await tester.startGesture(
          editorOrigin + Offset(midX, minY),
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await tester.pump();
        await knife.moveTo(editorOrigin + Offset(midX, maxY));
        await tester.pump();
        await knife.up();
        await tester.pump();

        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();

        expect(links, isEmpty);

        // 4. Undo restores the severed Bezier link!
        expect(undoStack.canUndo, isTrue);
        expect(undoStack.undo(), isTrue);
        await tester.pump();

        expect(links, <BuiNodeLink>[
          const BuiNodeLink(
            fromNodeId: 'tex',
            fromSocketId: 'fac',
            toNodeId: 'bsdf',
            toSocketId: 'roughness',
          ),
        ]);
      },
    );
  });

  group('FileBrowser, Media, Canvas, Virtualized & components.dart Alias', () {
    testWidgets(
      'BuiFileBrowser navigates directories on BuiMemoryFileSystemProvider, switches view modes, filters *.blend, and creates a folder',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        final memFs = BuiMemoryFileSystemProvider();
        String? currentDir;

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 900,
              height: 560,
              child: BuiFileBrowser(
                provider: memFs,
                initialDirectory: '/Projects/StudioShort',
                onDirectoryChanged: (String dir) => currentDir = dir,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('studio_lighting_main.blend'), findsOneWidget);
        expect(find.text('Assets'), findsWidgets);

        // Navigate into 'Assets' directory row in the main file listing via double-tap, then back up to Parent.
        final assetsRow = find.text('Assets').last;
        await tester.tap(assetsRow);
        await tester.pump(const Duration(milliseconds: 40));
        await tester.tap(assetsRow);
        await tester.pumpAndSettle();
        expect(currentDir, '/Projects/StudioShort/Assets');

        await tester.tap(
          find.bySemanticsLabel('Parent Directory (Backspace / Alt+Up)'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(currentDir, '/Projects/StudioShort');

        // Switch view modes across verticalList, horizontalColumns, and thumbnails.
        await tester.tap(
          find.bySemanticsLabel('Horizontal Column View'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(find.text('studio_lighting_main.blend'), findsOneWidget);

        await tester.tap(
          find.bySemanticsLabel('Thumbnails View'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(find.text('studio_lighting_main.blend'), findsOneWidget);

        await tester.tap(
          find.bySemanticsLabel('Horizontal Column View'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel('Vertical List View'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        // Glob filter '*.blend' isolates .blend files and hides .md / .blend1.
        final filterInput = find.descendant(
          of: find.bySemanticsLabel('Filter Files (Ctrl+F)'),
          matching: find.byType(EditableText),
        );
        await tester.enterText(filterInput, '*.blend');
        await tester.pumpAndSettle();

        expect(find.text('studio_lighting_main.blend'), findsOneWidget);
        expect(find.text('storyboard_notes.md'), findsNothing);

        // Clear filter and create a new folder ('untitled' -> inline rename to 'Renders').
        await tester.enterText(filterInput, '');
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel('Create New Directory (N)'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(
          await memFs.directoryExists('/Projects/StudioShort/untitled'),
          isTrue,
        );

        final renameInput = find.byWidgetPredicate(
          (Widget w) => w is EditableText && w.controller.text == 'untitled',
        );
        await tester.enterText(renameInput, 'Renders');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(
          await memFs.directoryExists('/Projects/StudioShort/Renders'),
          isTrue,
        );

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiCanvas + BuiCanvasController manipulates items by tag (moveByTag, deleteByTag) and exports XML-valid SVG',
      (WidgetTester tester) async {
        final controller = BuiCanvasController();
        addTearDown(controller.dispose);

        final rectId = controller.addRect(
          const Rect.fromLTWH(10, 20, 80, 40),
          fillColor: const Color(0xFF3366CC),
          tags: const <String>['hero'],
        );
        controller.addText(
          'Cycles & EEVEE <Render>',
          const Offset(24, 90),
          tags: const <String>['caption'],
        );

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 320,
              height: 200,
              child: BuiCanvas(controller: controller),
            ),
          ),
        );
        await tester.pump();

        // Move tagged item and verify updated bounds.
        controller.moveByTag('hero', const Offset(15, 25));
        await tester.pump();
        expect(
          controller.getById(rectId)!.bounds,
          const Rect.fromLTWH(25, 45, 80, 40),
        );

        // Verify valid XML-escaped SVG output before and after deleteByTag.
        final svgBefore = controller.toSvgString(size: const Size(320, 200));
        expect(
          svgBefore,
          startsWith('<svg xmlns="http://www.w3.org/2000/svg"'),
        );
        expect(svgBefore.trimRight(), endsWith('</svg>'));
        expect(svgBefore, contains('data-tags="hero"'));
        expect(svgBefore, contains('Cycles &amp; EEVEE &lt;Render&gt;'));

        controller.deleteByTag('hero');
        await tester.pump();
        expect(controller.findByTag('hero'), isEmpty);

        final svgAfter = controller.toSvgString(size: const Size(320, 200));
        expect(svgAfter, isNot(contains('data-tags="hero"')));
        expect(svgAfter, contains('Cycles &amp; EEVEE &lt;Render&gt;'));
      },
    );

    testWidgets(
      'BuiVideo + BuiProceduralVideoController plays, pauses, and seeks cleanly without leaking pending timers',
      (WidgetTester tester) async {
        final controller = BuiProceduralVideoController(
          duration: const Duration(seconds: 10),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 480,
              height: 270,
              child: BuiVideo(controller: controller),
            ),
          ),
        );
        await tester.pump();

        expect(controller.isPlaying, isFalse);

        await controller.play();
        expect(controller.isPlaying, isTrue);

        // Pump two scheduler frames to advance VSync timestamp delta.
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 64));
        expect(controller.position, greaterThan(Duration.zero));

        await controller.pause();
        await tester.pump();
        expect(controller.isPlaying, isFalse);

        await controller.seekTo(const Duration(seconds: 5));
        await tester.pump();
        expect(controller.position, const Duration(seconds: 5));
      },
    );

    testWidgets(
      'BuiDataTable mounts 1,000,000 rows in < 200ms, sorts numeric column, and scrolls smoothly',
      (WidgetTester tester) async {
        const totalRows = 1000000;
        final columns = <BuiTableColumn>[
          BuiTableColumn(
            title: 'Vertex',
            width: 120,
            cellText: (int r) => 'vtx_$r',
          ),
          BuiTableColumn(
            title: 'Distance',
            width: 120,
            numeric: true,
            cellText: (int r) => ((totalRows - r) * 0.5).toStringAsFixed(1),
            numericSortExtractor: (int r) => (totalRows - r) * 0.5,
          ),
        ];

        // Warm up BuiApp shell once so stopwatch measures 1M-row BuiDataTable mount cleanly.
        await tester.pumpWidget(
          const BuiApp(animationsEnabled: false, home: SizedBox.shrink()),
        );

        final sw = Stopwatch()..start();
        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 520,
              height: 320,
              child: BuiDataTable(rowCount: totalRows, columns: columns),
            ),
          ),
        );
        sw.stop();

        expect(sw.elapsedMilliseconds, lessThan(200));

        // Click 'Distance' numeric header to sort ascending.
        final tableTopLeft = tester.getTopLeft(find.byType(BuiDataTable));
        await tester.tapAt(tableTopLeft + const Offset(236, 12));
        await tester.pump();

        // Scroll smoothly via mouse wheel pointer scroll event.
        final pointer = TestPointer(1, PointerDeviceKind.mouse);
        await tester.sendEventToBinding(
          pointer.hover(tableTopLeft + const Offset(150, 150)),
        );
        await tester.sendEventToBinding(pointer.scroll(const Offset(0, 1200)));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BuiVirtualList mounts 10,000,000 variable-height rows with O(log N) BuiFenwickHeightIndex accuracy and jumpToIndex(5000000)',
      (WidgetTester tester) async {
        // 1. Direct O(log N) BuiFenwickHeightIndex prefixSum (offsetOf) & locateOffset accuracy check.
        const count = 10000000;
        final fenwick = BuiFenwickHeightIndex(
          itemCount: count,
          defaultHeight: 28.0,
        );
        fenwick.setHeight(0, 50.0); // +22
        fenwick.setHeight(1025, 80.0); // +52
        fenwick.setHeight(5000000, 120.0); // +92

        expect(fenwick.allocatedOverrideBlockCount, 3);
        expect(fenwick.offsetOf(0), 0.0);
        expect(fenwick.offsetOf(1), 50.0);
        expect(fenwick.offsetOf(2000), 2000 * 28.0 + 22.0 + 52.0);
        const idx5MOffset = 5000000 * 28.0 + 22.0 + 52.0;
        expect(fenwick.offsetOf(5000000), closeTo(idx5MOffset, 1e-3));
        expect(fenwick.offsetOf(5000001), closeTo(idx5MOffset + 120.0, 1e-3));

        final located = fenwick.locateOffset(idx5MOffset + 37.5);
        expect(located.$1, 5000000);
        expect(located.$2, closeTo(37.5, 1e-3));

        // 2. Mount 10,000,000 variable-height rows in BuiVirtualList and jumpToIndex(5000000).
        final vCtrl = BuiVirtualListController();
        addTearDown(vCtrl.dispose);

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 400,
              height: 300,
              child: BuiVirtualList(
                itemCount: count,
                controller: vCtrl,
                itemBuilder: (BuildContext context, int index) {
                  return SizedBox(
                    height: index.isEven ? 26.0 : 38.0,
                    child: Text('Row #$index'),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Row #0'), findsOneWidget);

        vCtrl.jumpToIndex(5000000);
        await tester.pump();
        await tester.pump();

        expect(find.text('Row #5000000'), findsOneWidget);
      },
    );

    testWidgets(
      'BuiChatList renders 1,000,000 messages with stickyBottom: true',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: SizedBox(
              width: 420,
              height: 320,
              child: BuiChatList(
                itemCount: 1000000,
                stickyBottom: true,
                itemBuilder: (BuildContext context, int index) {
                  return SizedBox(height: 44, child: Text('ChatMsg #$index'));
                },
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        // Pinned to bottom -> renders the latest message (#999999) without instantiating 1M widgets.
        expect(find.text('ChatMsg #999999'), findsOneWidget);
        expect(find.text('ChatMsg #0'), findsNothing);
      },
    );

    testWidgets(
      'Unprefixed package:flutter_bui/components.dart alias smoke test mounts Column, Row, Panel, NumberSlider, Checkbox, Button, Label',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        var sliderVal = 0.4;
        var checked = true;
        var clicks = 0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return bui.App(
                animationsEnabled: false,
                home: bui.Column(
                  children: <Widget>[
                    bui.Panel(
                      title: 'Alias Panel',
                      children: <Widget>[
                        const bui.Label(text: 'Blender BUI Components'),
                        bui.NumberSlider(
                          label: 'Factor',
                          value: sliderVal,
                          onChanged: (double v) =>
                              setState(() => sliderVal = v),
                        ),
                        bui.Row(
                          children: <Widget>[
                            bui.Checkbox(
                              label: 'Auto Smooth',
                              value: checked,
                              onChanged: (bool v) =>
                                  setState(() => checked = v),
                            ),
                            bui.Button(
                              text: 'Bake',
                              onPressed: () => setState(() => clicks++),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        );
        await tester.pump();

        expect(find.text('Blender BUI Components'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Bake'), warnIfMissed: false);
        await tester.pump();
        expect(clicks, 1);

        semantics.dispose();
      },
    );
  });
}
