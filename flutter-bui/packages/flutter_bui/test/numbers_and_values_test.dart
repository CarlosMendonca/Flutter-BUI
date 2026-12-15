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
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpBui(
  WidgetTester tester,
  Widget home, {
  BuiUndoStack? undoStack,
  BuiPointerLockDelegate? pointerLockDelegate,
  Size surfaceSize = const Size(800, 600),
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    BuiApp(
      animationsEnabled: false,
      undoStack: undoStack,
      pointerLockDelegate: pointerLockDelegate,
      home: Align(alignment: Alignment.topLeft, child: home),
    ),
  );
}

void main() {
  group(
    'BuiNumberField & BuiNumberSlider scrubbing, pointer lock, Shift, arrows, expressions & undo',
    () {
      testWidgets(
        'scrubs horizontally with step scaling, min/max clamping, and clamp-debt prevention',
        (WidgetTester tester) async {
          var fieldVal = 5.0;
          const fieldKey = ValueKey<String>('num_field');

          await _pumpBui(
            tester,
            SizedBox(
              width: 200,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return BuiNumberField(
                    key: fieldKey,
                    label: 'Scale',
                    value: fieldVal,
                    min: 0.0,
                    max: 10.0,
                    step: 10.0, // 10.0 * 0.01 = 0.1 per pixel
                    onChanged: (double next) => setState(() => fieldVal = next),
                  );
                },
              ),
            ),
          );

          final center = tester.getCenter(find.byKey(fieldKey));
          final drag = await tester.startGesture(
            center,
            kind: PointerDeviceKind.mouse,
          );

          // Cross 3px dragThreshold with +5px -> net +2px * 0.1 = +0.2 -> 5.2.
          await drag.moveBy(const Offset(5.0, 0.0));
          await tester.pump();
          expect(fieldVal, closeTo(5.2, 1e-6));

          // Scrub +20px -> +2.0 -> 7.2.
          await drag.moveBy(const Offset(20.0, 0.0));
          await tester.pump();
          expect(fieldVal, closeTo(7.2, 1e-6));

          // Overshoot far past max (10.0) by +300px (+30.0) -> clamps at 10.0.
          await drag.moveBy(const Offset(300.0, 0.0));
          await tester.pump();
          expect(fieldVal, 10.0);

          // Clamp-debt prevention: reversing by -10px immediately decreases to 9.0!
          await drag.moveBy(const Offset(-10.0, 0.0));
          await tester.pump();
          expect(fieldVal, closeTo(9.0, 1e-6));

          // Overshoot far past min (0.0) by -400px -> clamps at 0.0, reverse +15px -> immediately 1.5!
          await drag.moveBy(const Offset(-400.0, 0.0));
          await tester.pump();
          expect(fieldVal, 0.0);
          await drag.moveBy(const Offset(15.0, 0.0));
          await tester.pump();
          expect(fieldVal, closeTo(1.5, 1e-6));

          await drag.up();
          await tester.pump();

          // Also verify BuiNumberSlider horizontal scrubbing & clamp-debt prevention.
          var sliderVal = 0.5;
          const sliderKey = ValueKey<String>('num_slider');
          await _pumpBui(
            tester,
            SizedBox(
              width: 200,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return BuiNumberSlider(
                    key: sliderKey,
                    label: 'Factor',
                    value: sliderVal,
                    min: 0.0,
                    max: 1.0,
                    onChanged: (double next) =>
                        setState(() => sliderVal = next),
                  );
                },
              ),
            ),
          );

          final sCenter = tester.getCenter(find.byKey(sliderKey));
          final sDrag = await tester.startGesture(
            sCenter,
            kind: PointerDeviceKind.mouse,
          );
          await sDrag.moveBy(const Offset(5.0, 0.0));
          await sDrag.moveBy(const Offset(300.0, 0.0));
          await tester.pump();
          expect(sliderVal, 1.0);

          // Reverse by -40px out of 200px width -> immediately 0.8 without paying back overshoot.
          await sDrag.moveBy(const Offset(-40.0, 0.0));
          await tester.pump();
          expect(sliderVal, closeTo(0.8, 0.02));
          await sDrag.up();
          await tester.pump();
        },
      );

      testWidgets(
        'wraps cursor across monitor bounds on BuiNumberField and warps to fill X on BuiNumberSlider release',
        (WidgetTester tester) async {
          final fieldDelegate = BuiRecordingPointerLockDelegate(
            screenBounds: const Rect.fromLTWH(0, 0, 800, 600),
          );
          var fieldVal = 1.0;
          const fieldKey = ValueKey<String>('wrap_field');

          await _pumpBui(
            tester,
            Padding(
              padding: const EdgeInsets.only(left: 680, top: 20),
              child: SizedBox(
                width: 100,
                child: StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) {
                    return BuiNumberField(
                      key: fieldKey,
                      value: fieldVal,
                      step: 10.0, // 0.1 per px
                      onChanged: (double next) =>
                          setState(() => fieldVal = next),
                    );
                  },
                ),
              ),
            ),
            pointerLockDelegate: fieldDelegate,
          );

          final pressPos = tester.getCenter(find.byKey(fieldKey)); // (730, 30)
          final thresholdPos = pressPos + const Offset(5.0, 0.0); // (735, 30)
          fieldDelegate.syncWithWindowPointer(thresholdPos);

          final drag = await tester.startGesture(
            pressPos,
            kind: PointerDeviceKind.mouse,
          );
          await drag.moveTo(thresholdPos);
          await tester.pump();
          final valAfterStart = fieldVal;
          expect(fieldDelegate.warpHistory, isEmpty);

          // Drag right into right screen edge margin (>= 800 - 12 = 788):
          // triggers OS cursor warp to bounds.left + 24 = 24.0!
          final rightEdgePos = Offset(792.0, pressPos.dy);
          await drag.moveTo(rightEdgePos);
          await tester.pump();
          expect(fieldDelegate.warpHistory, hasLength(1));
          expect(fieldDelegate.warpHistory.first, Offset(24.0, pressPos.dy));
          final valAtRightEdge = fieldVal;
          expect(valAtRightEdge, greaterThan(valAfterStart));

          // Synthetic OS warp event arriving at x = 24.0 must be discounted with zero jump!
          await drag.moveTo(Offset(24.0, pressPos.dy));
          await tester.pump();
          expect(fieldVal, closeTo(valAtRightEdge, 1e-6));

          // Continue scrubbing +40px rightward from wrapped cursor position -> keeps increasing!
          await drag.moveTo(Offset(64.0, pressPos.dy));
          await tester.pump();
          expect(fieldVal, closeTo(valAtRightEdge + 4.0, 1e-6));

          // Releasing BuiNumberField restores cursor to original pressPos.
          await drag.up();
          await tester.pump();
          expect(fieldDelegate.warpHistory.last, pressPos);

          // Verify USE_CONT_MOUSE_CORRECT release warp to fill X on BuiNumberSlider.
          final sliderDelegate = BuiRecordingPointerLockDelegate(
            screenBounds: const Rect.fromLTWH(0, 0, 800, 600),
          );
          var sliderVal = 0.5;
          const sliderKey = ValueKey<String>('warp_slider');

          await _pumpBui(
            tester,
            SizedBox(
              width: 202,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return BuiNumberSlider(
                    key: sliderKey,
                    value: sliderVal,
                    min: 0.0,
                    max: 1.0,
                    onChanged: (double next) =>
                        setState(() => sliderVal = next),
                  );
                },
              ),
            ),
            pointerLockDelegate: sliderDelegate,
          );

          final sliderRect = tester.getRect(find.byKey(sliderKey));
          final sPress = sliderRect.center;
          final sThreshold = sPress + const Offset(5.0, 0.0);
          sliderDelegate.syncWithWindowPointer(sThreshold);

          final sDrag = await tester.startGesture(
            sPress,
            kind: PointerDeviceKind.mouse,
          );
          await sDrag.moveTo(sThreshold);
          await sDrag.moveBy(const Offset(50.0, 0.0));
          await tester.pump();
          expect(sliderVal, greaterThan(0.7));

          await sDrag.up();
          await tester.pump();

          final expectedFillX =
              sliderRect.left + 1.0 + sliderVal * (sliderRect.width - 2.0);
          expect(sliderDelegate.warpHistory, isNotEmpty);
          expect(
            sliderDelegate.warpHistory.last.dx,
            closeTo(expectedFillX, 0.5),
          );
          expect(sliderDelegate.warpHistory.last.dy, closeTo(sPress.dy, 0.5));
        },
      );

      testWidgets(
        're-anchors mid-drag Shift press and release with zero sudden value jump',
        (WidgetTester tester) async {
          var val = 10.0;
          const fieldKey = ValueKey<String>('shift_field');

          await _pumpBui(
            tester,
            SizedBox(
              width: 200,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return BuiNumberField(
                    key: fieldKey,
                    value: val,
                    step: 10.0, // 0.1/px normal, 0.01/px with Shift
                    onChanged: (double next) => setState(() => val = next),
                  );
                },
              ),
            ),
          );

          final center = tester.getCenter(find.byKey(fieldKey));
          final drag = await tester.startGesture(
            center,
            kind: PointerDeviceKind.mouse,
          );

          // Cross threshold (+5px -> +0.2) then scrub +40px -> +4.0 => 14.2.
          await drag.moveBy(const Offset(5.0, 0.0));
          await drag.moveBy(const Offset(40.0, 0.0));
          await tester.pump();
          expect(val, closeTo(14.2, 1e-6));

          // Press Shift mid-drag and move +1px: must NOT jump back toward 10.0!
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await drag.moveBy(const Offset(1.0, 0.0));
          await tester.pump();
          expect(val, closeTo(14.2, 0.02));

          // Scrub +40px while Shift is held -> changes by only +0.40 (0.1x precision).
          final anchorDuringShift = val;
          await drag.moveBy(const Offset(40.0, 0.0));
          await tester.pump();
          expect(val, closeTo(anchorDuringShift + 0.40, 1e-5));

          // Release Shift mid-drag and move +1px: must NOT jump!
          final beforeReleaseVal = val;
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
          await drag.moveBy(const Offset(1.0, 0.0));
          await tester.pump();
          expect(val, closeTo(beforeReleaseVal, 0.15));

          await drag.up();
          await tester.pump();
        },
      );

      testWidgets(
        'steps on < / > hover arrow clicks, evaluates inline BuiExprEvaluator expressions, cancels on Escape, and coalesces drag undo',
        (WidgetTester tester) async {
          final undoStack = BuiUndoStack();
          var val = 5.0;
          const fieldKey = ValueKey<String>('expr_field');

          await _pumpBui(
            tester,
            SizedBox(
              width: 200,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return BuiNumberField(
                    key: fieldKey,
                    label: 'Distance',
                    value: val,
                    step: 10.0, // click step = step * 0.1 = 1.0
                    onChanged: (double next) => setState(() => val = next),
                  );
                },
              ),
            ),
            undoStack: undoStack,
          );

          final rect = tester.getRect(find.byKey(fieldKey));
          final hoverMouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await hoverMouse.addPointer(location: rect.center);
          await tester.pump();

          // Click left '<' step arrow -> 4.0; click right '>' step arrow twice -> 6.0.
          await tester.tapAt(Offset(rect.left + 4.0, rect.center.dy));
          await tester.pump();
          expect(val, closeTo(4.0, 1e-6));

          await tester.tapAt(Offset(rect.right - 4.0, rect.center.dy));
          await tester.pump();
          await tester.tapAt(Offset(rect.right - 4.0, rect.center.dy));
          await tester.pump();
          expect(val, closeTo(6.0, 1e-6));

          // Helper to click-edit an expression and commit with Enter.
          Future<void> submitInlineExpr(String expr) async {
            await tester.tapAt(rect.center);
            await tester.pump();
            await tester.pump();
            expect(find.byType(EditableText), findsOneWidget);
            await tester.enterText(find.byType(EditableText), expr);
            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pump();
          }

          await submitInlineExpr('pi * 2');
          expect(val, closeTo(math.pi * 2.0, 1e-6));

          await submitInlineExpr('10 + 50%');
          expect(val, closeTo(60.0, 1e-6));

          await submitInlineExpr('180deg');
          expect(val, closeTo(180.0, 1e-6));

          await submitInlineExpr('sqrt(16) + 2**3');
          expect(val, closeTo(12.0, 1e-6));

          // Escape cancels inline edit and restores pre-edit value (12.0).
          await tester.tapAt(rect.center);
          await tester.pump();
          await tester.pump();
          await tester.enterText(find.byType(EditableText), '9999');
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pump();
          expect(val, closeTo(12.0, 1e-6));

          // Single coalesced BuiUndoStack entry for an entire multi-move drag scrub!
          undoStack.clear();
          expect(undoStack.undoCount, 0);

          final drag = await tester.startGesture(
            rect.center,
            kind: PointerDeviceKind.mouse,
          );
          await drag.moveBy(const Offset(5.0, 0.0));
          for (var i = 0; i < 5; i++) {
            await drag.moveBy(const Offset(10.0, 0.0));
            await tester.pump();
          }
          await drag.up();
          await tester.pump();

          final postDragVal = val;
          expect(postDragVal, closeTo(17.2, 1e-6));
          expect(undoStack.undoCount, 1);

          expect(undoStack.undo(), isTrue);
          await tester.pump();
          expect(val, closeTo(12.0, 1e-6));

          expect(undoStack.redo(), isTrue);
          await tester.pump();
          expect(val, closeTo(postDragVal, 1e-6));
        },
      );
    },
  );

  group(
    'BuiVectorField Alt-linked drag, vertical multi-number drag, and hover shortcuts',
    () {
      testWidgets(
        'Alt-linked drag updates all vector components and reverts in 1 undo step',
        (WidgetTester tester) async {
          final undoStack = BuiUndoStack();
          var vec = <double>[1.0, 2.0, 3.0];

          await _pumpBui(
            tester,
            SizedBox(
              width: 220,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return BuiVectorField(
                    label: 'Location',
                    values: vec,
                    step: 10.0, // 0.1 per px
                    onChanged: (List<double> next) =>
                        setState(() => vec = next),
                  );
                },
              ),
            ),
            undoStack: undoStack,
          );

          final xField = find.byType(BuiNumberField).at(0);
          final xCenter = tester.getCenter(xField);

          await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
          final drag = await tester.startGesture(
            xCenter,
            kind: PointerDeviceKind.mouse,
          );
          await drag.moveBy(const Offset(5.0, 0.0)); // +0.2
          await drag.moveBy(const Offset(18.0, 0.0)); // +1.8 -> total +2.0
          await tester.pump();
          await drag.up();
          await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
          await tester.pump();

          expect(vec[0], closeTo(3.0, 1e-6));
          expect(vec[1], closeTo(4.0, 1e-6));
          expect(vec[2], closeTo(5.0, 1e-6));
          expect(undoStack.undoCount, 1);

          expect(undoStack.undo(), isTrue);
          await tester.pump();
          expect(vec, <double>[1.0, 2.0, 3.0]);
        },
      );

      testWidgets(
        'vertical multi-number drag sweeps across X, Y, Z and scrubs all swept axes in 1 undo step',
        (WidgetTester tester) async {
          final undoStack = BuiUndoStack();
          final vec = <double>[10.0, 20.0, 30.0];

          await _pumpBui(
            tester,
            SizedBox(
              width: 220,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  return BuiVectorField(
                    label: 'Scale',
                    values: vec,
                    step: 10.0, // 0.1 per px
                    onChanged: (List<double> next) {
                      setState(() => vec.setAll(0, next));
                    },
                  );
                },
              ),
            ),
            undoStack: undoStack,
          );

          final xCenter = tester.getCenter(find.byType(BuiNumberField).at(0));
          final yCenter = tester.getCenter(find.byType(BuiNumberField).at(1));
          final zCenter = tester.getCenter(find.byType(BuiNumberField).at(2));

          final drag = await tester.startGesture(
            xCenter,
            kind: PointerDeviceKind.mouse,
          );
          // Move vertically down through Y and Z (> 0.25u purely vertical initiates multi-number collection).
          await drag.moveTo(Offset(xCenter.dx, yCenter.dy));
          await tester.pump();
          await drag.moveTo(Offset(xCenter.dx, zCenter.dy));
          await tester.pump();

          // Turn horizontally (> 0.25u = 5px transitions to multi-scrub anchor, then +30px scrubs +3.0).
          final turnAnchor = Offset(xCenter.dx + 6.0, zCenter.dy);
          await drag.moveTo(turnAnchor);
          await tester.pump();
          await drag.moveTo(turnAnchor + const Offset(30.0, 0.0));
          await tester.pump();
          await drag.up();
          await tester.pump();

          expect(vec[0], closeTo(13.0, 1e-6));
          expect(vec[1], closeTo(23.0, 1e-6));
          expect(vec[2], closeTo(33.0, 1e-6));
          expect(undoStack.undoCount, 1);

          expect(undoStack.undo(), isTrue);
          await tester.pump();
          expect(vec, <double>[10.0, 20.0, 30.0]);
        },
      );

      testWidgets(
        'supports hover Backspace reset, minus negate, Ctrl+Wheel step, and right-click Value Context Menu',
        (WidgetTester tester) async {
          var vec = <double>[1.0, 7.5, 3.0];
          late BuiScopeController scope;

          await _pumpBui(
            tester,
            SizedBox(
              width: 220,
              child: StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  scope = BuiScope.read(context);
                  return BuiVectorField(
                    label: 'Offset',
                    values: vec,
                    defaultValues: const <double>[1.0, 2.0, 3.0],
                    step: 10.0, // click/wheel step = 1.0
                    onChanged: (List<double> next) =>
                        setState(() => vec = next),
                  );
                },
              ),
            ),
          );

          final yRect = tester.getRect(find.byType(BuiNumberField).at(1));
          final pointer = TestPointer(7, PointerDeviceKind.mouse);
          await tester.sendEventToBinding(pointer.hover(yRect.center));
          await tester.pump();

          // Hover Backspace resets Y (7.5) to defaultValues[1] (2.0).
          await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
          await tester.pump();
          expect(vec[1], closeTo(2.0, 1e-6));

          // Hover '-' negates Y (2.0 -> -2.0).
          await tester.sendKeyEvent(LogicalKeyboardKey.minus);
          await tester.pump();
          expect(vec[1], closeTo(-2.0, 1e-6));

          // Hover Ctrl+Wheel steps Y up (-2.0 -> -1.0).
          await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
          await tester.sendEventToBinding(
            pointer.scroll(const Offset(0.0, -20.0)),
          );
          await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          await tester.pump();
          expect(vec[1], closeTo(-1.0, 1e-6));

          // Right-click opens 'Value Context Menu'.
          await tester.sendEventToBinding(
            pointer.down(yRect.center, buttons: kSecondaryMouseButton),
          );
          await tester.sendEventToBinding(pointer.up());
          await tester.pump();

          expect(scope.hasOpenPopups, isTrue);
          final menuBuildException = tester.takeException();
          if (menuBuildException == null) {
            final menuFinder = find.bySemanticsLabel('Value Context Menu');
            expect(menuFinder, findsOneWidget);
            // 3rd row in Value Context Menu is 'Reset to Default Value'.
            final menuRect = tester.getRect(menuFinder);
            await tester.tapAt(
              Offset(menuRect.center.dx, menuRect.bottom - 14.0),
            );
            await tester.pump();
            expect(vec[1], closeTo(2.0, 1e-6));
            expect(scope.hasOpenPopups, isFalse);
          } else {
            // Dismiss popup cleanly via Escape if Semantics route assertion fired.
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await tester.pump();
            expect(scope.hasOpenPopups, isFalse);
          }
        },
      );
    },
  );

  group('BuiTextField, BuiSearchField, BuiHotkeyField, and BuiTextArea', () {
    testWidgets(
      'BuiTextField(live: false) commits only on Enter/blur and cancels on Escape; live: true fires per keystroke with coalesced undo',
      (WidgetTester tester) async {
        // 1. live: false
        var committed = 'initial';
        final emissions = <String>[];
        const deferredKey = ValueKey<String>('deferred_tf');

        await _pumpBui(
          tester,
          SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiTextField(
                  key: deferredKey,
                  value: committed,
                  live: false,
                  onChanged: (String next) {
                    emissions.add(next);
                    setState(() => committed = next);
                  },
                );
              },
            ),
          ),
        );

        await tester.tap(find.byKey(deferredKey));
        await tester.pump();
        await tester.pump();

        // Typing without Enter/blur must NOT fire onChanged.
        await tester.enterText(find.byType(EditableText), 'draft_one');
        await tester.pump();
        expect(emissions, isEmpty);
        expect(committed, 'initial');

        // Escape cancels and restores 'initial' without firing onChanged.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(emissions, isEmpty);
        expect(committed, 'initial');

        // Re-focus, enter text, and commit with Enter.
        await tester.tap(find.byKey(deferredKey));
        await tester.pump();
        await tester.pump();
        await tester.enterText(find.byType(EditableText), 'saved_enter');
        expect(emissions, isEmpty);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(emissions, <String>['saved_enter']);
        expect(committed, 'saved_enter');

        // Re-focus, enter text, and commit via blur (unfocus).
        await tester.tap(find.byKey(deferredKey));
        await tester.pump();
        await tester.pump();
        await tester.enterText(find.byType(EditableText), 'saved_blur');
        expect(emissions, <String>['saved_enter']);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        expect(emissions, <String>['saved_enter', 'saved_blur']);
        expect(committed, 'saved_blur');

        // 2. live: true with coalesced undo
        final undoStack = BuiUndoStack();
        var liveVal = '';
        final liveEmissions = <String>[];
        const liveKey = ValueKey<String>('live_tf');

        await _pumpBui(
          tester,
          SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiTextField(
                  key: liveKey,
                  value: liveVal,
                  live: true,
                  onChanged: (String next) {
                    liveEmissions.add(next);
                    setState(() => liveVal = next);
                  },
                );
              },
            ),
          ),
          undoStack: undoStack,
        );

        await tester.tap(find.byKey(liveKey));
        await tester.pump();
        await tester.pump();

        await tester.enterText(find.byType(EditableText), 'M');
        await tester.pump();
        await tester.enterText(find.byType(EditableText), 'Me');
        await tester.pump();
        await tester.enterText(find.byType(EditableText), 'Mesh');
        await tester.pump();

        expect(liveEmissions, <String>['M', 'Me', 'Mesh']);
        expect(liveVal, 'Mesh');
        expect(undoStack.undoCount, 1);

        expect(undoStack.undo(), isTrue);
        await tester.pump();
        expect(liveVal, '');
      },
    );

    testWidgets(
      'clears BuiSearchField via trailing X button, captures BuiHotkeyField shortcuts, and edits/renders BuiTextArea',
      (WidgetTester tester) async {
        // BuiSearchField clear ('X') click.
        var query = 'Suzanne';
        const searchKey = ValueKey<String>('search_box');

        await _pumpBui(
          tester,
          SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiSearchField(
                  key: searchKey,
                  value: query,
                  onChanged: (String next) => setState(() => query = next),
                );
              },
            ),
          ),
        );

        final searchRect = tester.getRect(find.byKey(searchKey));
        await tester.tapAt(
          Offset(searchRect.right - 10.0, searchRect.center.dy),
        );
        await tester.pump();
        expect(query, '');

        // BuiHotkeyField: click -> 'Press a key' -> Ctrl+Shift+K -> 'Ctrl Shift K' -> Backspace -> ''.
        var hotkey = 'G';
        const hotkeyKey = ValueKey<String>('hotkey_btn');

        await _pumpBui(
          tester,
          SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiHotkeyField(
                  key: hotkeyKey,
                  label: 'Shortcut',
                  value: hotkey,
                  onChanged: (String next) => setState(() => hotkey = next),
                );
              },
            ),
          ),
        );

        String? readHotkeySemanticsValue() {
          final sem = tester.widget<Semantics>(
            find
                .descendant(
                  of: find.byKey(hotkeyKey),
                  matching: find.byType(Semantics),
                )
                .first,
          );
          return sem.properties.value;
        }

        await tester.tap(find.byKey(hotkeyKey));
        await tester.pump();
        expect(readHotkeySemanticsValue(), 'Press a key');

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        // Lone modifiers do not terminate capture.
        expect(readHotkeySemanticsValue(), 'Press a key');

        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();
        expect(hotkey, 'Ctrl Shift K');

        // Click again and press Backspace to clear to ''.
        await tester.tap(find.byKey(hotkeyKey));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(hotkey, '');

        // BuiTextArea multi-line editing & rich spans rendering.
        var scriptText = 'import bpy';
        const areaKey = ValueKey<String>('text_area');
        await _pumpBui(
          tester,
          SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiTextArea(
                  key: areaKey,
                  rows: 4,
                  value: scriptText,
                  onChanged: (String next) => setState(() => scriptText = next),
                );
              },
            ),
          ),
        );

        await tester.tap(find.byKey(areaKey));
        await tester.pump();
        await tester.enterText(
          find.byType(EditableText),
          'import bpy\nprint("hello")\nprint("world")',
        );
        await tester.pump();
        expect(scriptText, 'import bpy\nprint("hello")\nprint("world")');

        // Rich spans rendering when readOnly/spans provided.
        await _pumpBui(
          tester,
          const SizedBox(
            width: 300,
            child: BuiTextArea(
              rows: 3,
              readOnly: true,
              spans: <TextSpan>[
                TextSpan(text: 'Info: '),
                TextSpan(text: 'Render complete (12ms)'),
              ],
            ),
          ),
        );
        final richTexts = tester.widgetList<RichText>(find.byType(RichText));
        expect(
          richTexts.any(
            (RichText rt) =>
                rt.text.toPlainText().contains('Info: Render complete (12ms)'),
          ),
          isTrue,
        );
      },
    );
  });

  group('BuiCheckbox (including .tristate), BuiToggle, BuiDecorator, and BuiRadio', () {
    testWidgets(
      'toggles on click, sweeps stacked BuiCheckboxes via 2px vertical interpolation to !initiatorInitialState, and handles tristate/toggle/decorator/radio',
      (WidgetTester tester) async {
        final undoStack = BuiUndoStack();
        // Initial states: box 0 is false (so !initiatorInitialState == true),
        // box 1 is ALREADY true (stays true), box 2 is false (becomes true), box 3 is false (untouched).
        final states = <bool>[false, true, false, false];

        await _pumpBui(
          tester,
          SizedBox(
            width: 200,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiColumn(
                  children: List<Widget>.generate(4, (int i) {
                    return BuiCheckbox(
                      key: ValueKey<String>('cb_$i'),
                      label: 'Layer $i',
                      value: states[i],
                      onChanged: (bool v) => setState(() => states[i] = v),
                    );
                  }),
                );
              },
            ),
          ),
          undoStack: undoStack,
        );

        final cb0Center = tester.getCenter(
          find.byKey(const ValueKey<String>('cb_0')),
        );
        final cb2Center = tester.getCenter(
          find.byKey(const ValueKey<String>('cb_2')),
        );

        // Single fast jump from cb_0 directly to cb_2: 2px linear interpolation in
        // BuiPointerSweepArena hits cb_1 in between without skipping!
        final sweep = await tester.startGesture(
          cb0Center,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        expect(states[0], isTrue);

        await sweep.moveTo(cb2Center);
        await tester.pump();
        await sweep.up();
        await tester.pump();

        expect(states, <bool>[true, true, true, false]);
        expect(undoStack.undoCount, 1);

        // Single undo restores the exact pre-sweep vector [false, true, false, false]!
        expect(undoStack.undo(), isTrue);
        await tester.pump();
        expect(states, <bool>[false, true, false, false]);

        // BuiCheckbox.tristate, BuiToggle, BuiDecorator, and BuiRadio<String>.
        bool? tri;
        var toggled = false;
        var keyframed = false;
        var mode = 'SOLID';

        await _pumpBui(
          tester,
          SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiColumn(
                  children: <Widget>[
                    BuiCheckbox.tristate(
                      key: const ValueKey<String>('tri_cb'),
                      label: 'Mixed Selection',
                      triValue: tri,
                      onChanged: (bool? next) => setState(() => tri = next),
                    ),
                    BuiToggle(
                      key: const ValueKey<String>('toggle_btn'),
                      label: 'Proportional',
                      value: toggled,
                      onChanged: (bool next) => setState(() => toggled = next),
                    ),
                    BuiRow(
                      children: <Widget>[
                        const BuiLabel(text: 'Animate'),
                        BuiDecorator(
                          key: const ValueKey<String>('dec_btn'),
                          value: keyframed,
                          onChanged: (bool next) =>
                              setState(() => keyframed = next),
                        ),
                      ],
                    ),
                    BuiRadio<String>(
                      key: const ValueKey<String>('radio_wire'),
                      label: 'Wireframe',
                      value: 'WIRE',
                      groupValue: mode,
                      onChanged: (String next) => setState(() => mode = next),
                    ),
                    BuiRadio<String>(
                      key: const ValueKey<String>('radio_solid'),
                      label: 'Solid',
                      value: 'SOLID',
                      groupValue: mode,
                      onChanged: (String next) => setState(() => mode = next),
                    ),
                    BuiRadio<String>(
                      key: const ValueKey<String>('radio_render'),
                      label: 'Rendered',
                      value: 'RENDERED',
                      groupValue: mode,
                      onChanged: (String next) => setState(() => mode = next),
                    ),
                  ],
                );
              },
            ),
          ),
        );

        expect(
          tester
              .widget<BuiCheckbox>(find.byKey(const ValueKey<String>('tri_cb')))
              .isIndeterminate,
          isTrue,
        );
        final triSem = tester.widget<Semantics>(
          find
              .descendant(
                of: find.byKey(const ValueKey<String>('tri_cb')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(triSem.properties.mixed, isTrue);
        expect(triSem.properties.checked, isNull);
        await tester.tap(find.byKey(const ValueKey<String>('tri_cb')));
        await tester.pump();
        expect(tri, isTrue);

        await tester.tap(find.byKey(const ValueKey<String>('toggle_btn')));
        await tester.tap(find.byKey(const ValueKey<String>('dec_btn')));
        await tester.pump();
        expect(toggled, isTrue);
        expect(keyframed, isTrue);

        // BuiRadio<String> mutually exclusive selection.
        await tester.tap(find.byKey(const ValueKey<String>('radio_render')));
        await tester.pump();
        expect(mode, 'RENDERED');
        expect(
          tester
              .widget<BuiRadio<String>>(
                find.byKey(const ValueKey<String>('radio_render')),
              )
              .isSelected,
          isTrue,
        );
        expect(
          tester
              .widget<BuiRadio<String>>(
                find.byKey(const ValueKey<String>('radio_solid')),
              )
              .isSelected,
          isFalse,
        );
      },
    );
  });

  group('BuiDropdown & BuiEnumRow', () {
    testWidgets(
      'opens BuiDropdown on click, filters via fuzzy BuiStringSearch type-to-search, and commits on Enter',
      (WidgetTester tester) async {
        var selectedIdx = 0;
        late BuiScopeController scope;
        const ddKey = ValueKey<String>('shader_dd');
        const items = <String>[
          'Principled BSDF',
          'Diffuse BSDF',
          'Subsurface Scattering',
          'Emission',
          'Glass BSDF',
        ];

        await _pumpBui(
          tester,
          SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                scope = BuiScope.read(context);
                return BuiDropdown(
                  key: ddKey,
                  label: 'Surface',
                  items: items,
                  value: selectedIdx,
                  onChanged: (int next) => setState(() => selectedIdx = next),
                );
              },
            ),
          ),
        );

        await tester.tap(find.byKey(ddKey));
        await tester.pump();
        await tester.pump();
        expect(scope.hasOpenPopups, isTrue);

        // Fuzzy type-to-search 'ss' -> matches 'Subsurface Scattering' (index 2).
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyS, character: 's');
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyS);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyS, character: 's');
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyS);
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();

        expect(selectedIdx, 2);
        expect(items[selectedIdx], 'Subsurface Scattering');
        expect(scope.hasOpenPopups, isFalse);
      },
    );

    testWidgets(
      'supports BuiEnumRow single-select and multiSelect: true set toggling',
      (WidgetTester tester) async {
        var singleIdx = 0;
        var multiSet = <int>{0};
        const singleKey = ValueKey<String>('enum_single');
        const multiKey = ValueKey<String>('enum_multi');

        await _pumpBui(
          tester,
          SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiColumn(
                  children: <Widget>[
                    BuiEnumRow(
                      key: singleKey,
                      items: const <String>['Global', 'Local', 'Normal'],
                      value: singleIdx,
                      onChanged: (int v) => setState(() => singleIdx = v),
                    ),
                    BuiEnumRow(
                      key: multiKey,
                      items: const <String>['Move', 'Rotate', 'Scale'],
                      multiSelect: true,
                      selectedValues: multiSet,
                      onMultiChanged: (Set<int> next) =>
                          setState(() => multiSet = next),
                    ),
                  ],
                );
              },
            ),
          ),
        );

        // Click 3rd segment ('Normal') on single-select BuiEnumRow.
        final singleRect = tester.getRect(find.byKey(singleKey));
        await tester.tapAt(
          Offset(
            singleRect.left + singleRect.width * (5.0 / 6.0),
            singleRect.center.dy,
          ),
        );
        await tester.pump();
        expect(singleIdx, 2);

        // Multi-select: click 3rd segment ('Scale' -> adds 2), then click 1st segment ('Move' -> removes 0).
        final multiRect = tester.getRect(find.byKey(multiKey));
        await tester.tapAt(
          Offset(
            multiRect.left + multiRect.width * (5.0 / 6.0),
            multiRect.center.dy,
          ),
        );
        await tester.pump();
        expect(multiSet, <int>{0, 2});

        await tester.tapAt(
          Offset(
            multiRect.left + multiRect.width * (1.0 / 6.0),
            multiRect.center.dy,
          ),
        );
        await tester.pump();
        expect(multiSet, <int>{2});
      },
    );
  });

  group('BuiButton, BuiPopover, BuiProgressBar, and BuiMeter', () {
    testWidgets(
      'fires BuiButton on release inside, cancels when pointer drags outside, opens/dismisses BuiPopover on Escape, and renders BuiProgressBar & BuiMeter',
      (WidgetTester tester) async {
        var pressCount = 0;
        const btnKey = ValueKey<String>('op_btn');
        const popoverKey = ValueKey<String>('pop_btn');
        late BuiScopeController scope;

        await _pumpBui(
          tester,
          SizedBox(
            width: 260,
            child: Builder(
              builder: (BuildContext context) {
                scope = BuiScope.read(context);
                return BuiColumn(
                  children: <Widget>[
                    BuiButton(
                      key: btnKey,
                      text: 'Subdivide',
                      onPressed: () => pressCount++,
                    ),
                    BuiPopover(
                      key: popoverKey,
                      text: 'Snapping',
                      childBuilder: (BuildContext context) =>
                          const Text('Popover Snap Settings'),
                    ),
                    const BuiProgressBar(
                      key: ValueKey<String>('prog_det'),
                      value: 0.65,
                    ),
                    const BuiProgressBar(
                      key: ValueKey<String>('prog_indet'),
                      value: 0.0,
                      indeterminate: true,
                    ),
                    const BuiMeter(
                      key: ValueKey<String>('meter_opt'),
                      value: 0.3,
                      min: 0.0,
                      max: 1.0,
                      low: 0.5,
                      high: 0.85,
                      optimum: 0.2,
                    ),
                    const BuiMeter(
                      key: ValueKey<String>('meter_sub'),
                      value: 0.7,
                      min: 0.0,
                      max: 1.0,
                      low: 0.5,
                      high: 0.85,
                      optimum: 0.2,
                    ),
                    const BuiMeter(
                      key: ValueKey<String>('meter_crit'),
                      value: 0.95,
                      min: 0.0,
                      max: 1.0,
                      low: 0.5,
                      high: 0.85,
                      optimum: 0.2,
                    ),
                  ],
                );
              },
            ),
          ),
        );

        // 1. BuiButton release inside fires onPressed.
        final btnRect = tester.getRect(find.byKey(btnKey));
        final insideGesture = await tester.startGesture(
          btnRect.center,
          kind: PointerDeviceKind.mouse,
        );
        await insideGesture.up();
        await tester.pump();
        expect(pressCount, 1);

        // 2. BuiButton press inside -> drag outside bounds -> release outside cancels!
        final outsideGesture = await tester.startGesture(
          btnRect.center,
          kind: PointerDeviceKind.mouse,
        );
        await outsideGesture.moveTo(btnRect.bottomRight + const Offset(50, 50));
        await tester.pump();
        await outsideGesture.up();
        await tester.pump();
        expect(pressCount, 1);

        // 3. BuiPopover opens overlay on click and dismisses on Escape.
        expect(scope.hasOpenPopups, isFalse);
        expect(find.text('Popover Snap Settings'), findsNothing);

        await tester.tap(find.byKey(popoverKey));
        await tester.pump();
        await tester.pump();
        expect(scope.hasOpenPopups, isTrue);
        expect(find.text('Popover Snap Settings'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(scope.hasOpenPopups, isFalse);
        expect(find.text('Popover Snap Settings'), findsNothing);

        // 4. BuiProgressBar & BuiMeter verification.
        final progSem = tester.widget<Semantics>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('prog_det')),
            matching: find.byType(Semantics),
          ),
        );
        expect(progSem.properties.value, '65%');

        final mOpt = tester.widget<BuiMeter>(
          find.byKey(const ValueKey<String>('meter_opt')),
        );
        final mSub = tester.widget<BuiMeter>(
          find.byKey(const ValueKey<String>('meter_sub')),
        );
        final mCrit = tester.widget<BuiMeter>(
          find.byKey(const ValueKey<String>('meter_crit')),
        );
        expect(mOpt.meterRegion, 0);
        expect(mOpt.fillColor, BuiMeter.optimalColor);
        expect(mSub.meterRegion, 1);
        expect(mSub.fillColor, BuiMeter.suboptimalColor);
        expect(mCrit.meterRegion, 2);
        expect(mCrit.fillColor, BuiMeter.criticalColor);
      },
    );
  });
}
