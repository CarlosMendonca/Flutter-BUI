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
import 'package:flutter_test/flutter_test.dart';

Finder _bySemanticsLabel(String label) => find.byWidgetPredicate(
  (Widget widget) => widget is Semantics && widget.properties.label == label,
);

void main() {
  group('BuiColorPicker modes and painting', () {
    testWidgets(
      'paints every BuiColorPickerMode cleanly across dark and light themes',
      (WidgetTester tester) async {
        final themes = <(String, BuiThemeData)>[
          ('dark', BuiThemeData.dark()),
          ('light', BuiThemeData.light()),
        ];

        for (final mode in BuiColorPickerMode.values) {
          for (final (themeName, theme) in themes) {
            for (final alpha in const <bool>[true, false]) {
              await tester.pumpWidget(
                BuiApp(
                  key: ValueKey<String>('${mode.name}:$themeName:$alpha'),
                  theme: theme,
                  animationsEnabled: false,
                  home: Center(
                    child: BuiColorPicker(
                      color: const Color(0xCC4772B3),
                      mode: mode,
                      alpha: alpha,
                      onChanged: (_) {},
                    ),
                  ),
                ),
              );
              await tester.pump();

              expect(
                tester.takeException(),
                isNull,
                reason:
                    'BuiColorPicker($mode, theme=$themeName, alpha=$alpha) threw during paint',
              );

              if (mode == BuiColorPickerMode.circle) {
                expect(_bySemanticsLabel('Hue and Saturation wheel'), findsOne);
                expect(_bySemanticsLabel('Value luminance'), findsOne);
              } else if (mode == BuiColorPickerMode.square) {
                expect(
                  _bySemanticsLabel('Saturation and Value square'),
                  findsOne,
                );
                expect(_bySemanticsLabel('Hue strip'), findsOne);
              }
            }
          }
        }
      },
    );

    testWidgets(
      'BuiColorPickerMode.square hue strip and SV square drag update color cleanly',
      (WidgetTester tester) async {
        var activeColor = const Color(0xFFFF0000);
        final history = <Color>[];
        late BuiScopeController scope;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                theme: BuiThemeData.dark(),
                animationsEnabled: false,
                home: Builder(
                  builder: (BuildContext innerContext) {
                    scope = BuiScope.read(innerContext);
                    return Center(
                      child: BuiColorPicker(
                        color: activeColor,
                        mode: BuiColorPickerMode.square,
                        alpha: true,
                        onChanged: (Color next) {
                          history.add(next);
                          setState(() => activeColor = next);
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        // Drag across the Hue strip from red (0.0) -> green (~1/3) -> blue (~2/3).
        final hueStrip = _bySemanticsLabel('Hue strip');
        expect(hueStrip, findsOneWidget);
        final hueRect = tester.getRect(hueStrip);
        final midY = hueRect.center.dy;

        final gesture = await tester.startGesture(
          Offset(hueRect.left + hueRect.width * 0.02, midY),
        );
        await tester.pump();

        // Move to 1/3 across the strip (green hue).
        await gesture.moveTo(
          Offset(hueRect.left + hueRect.width * (1.0 / 3.0), midY),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final greenHsv = BuiColorMath.rgbToHsvCompat(
          activeColor.r,
          activeColor.g,
          activeColor.b,
        );
        expect(greenHsv.$1, closeTo(1.0 / 3.0, 0.05));
        expect(activeColor.g, greaterThan(0.9));
        expect(activeColor.r, lessThan(0.2));
        expect(activeColor.b, lessThan(0.2));

        // Move to 2/3 across the strip (blue hue).
        await gesture.moveTo(
          Offset(hueRect.left + hueRect.width * (2.0 / 3.0), midY),
        );
        await tester.pump();
        await gesture.up();
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(history, isNotEmpty);

        final blueHsv = BuiColorMath.rgbToHsvCompat(
          activeColor.r,
          activeColor.g,
          activeColor.b,
        );
        expect(blueHsv.$1, closeTo(2.0 / 3.0, 0.05));
        expect(activeColor.b, greaterThan(0.9));
        expect(activeColor.r, lessThan(0.2));
        expect(activeColor.g, lessThan(0.2));

        // Coalesced drag should be undoable back to the initial red color.
        expect(scope.undoStack.canUndo, isTrue);
        scope.undoStack.undo();
        await tester.pump();
        expect(activeColor.r, greaterThan(0.9));
        expect(activeColor.g, lessThan(0.1));
        expect(activeColor.b, lessThan(0.1));

        // Drag on the SV square toward top-left (low S, high V -> near white).
        final svSquare = _bySemanticsLabel('Saturation and Value square');
        expect(svSquare, findsOneWidget);
        final svRect = tester.getRect(svSquare);
        final svGesture = await tester.startGesture(svRect.center);
        await tester.pump();
        await svGesture.moveTo(
          Offset(
            svRect.left + svRect.width * 0.05,
            svRect.top + svRect.height * 0.05,
          ),
        );
        await tester.pump();
        await svGesture.up();
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(activeColor.r, greaterThan(0.85));
        expect(activeColor.g, greaterThan(0.85));
        expect(activeColor.b, greaterThan(0.85));
      },
    );
  });
}
