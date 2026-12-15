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

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

class _StitchRecord {
  const _StitchRecord({
    required this.corners,
    required this.suppressBottomEmboss,
  });

  final int corners;
  final bool suppressBottomEmboss;
}

class _StitchProbe extends StatelessWidget {
  const _StitchProbe({super.key, required this.index, required this.records});

  final int index;
  final Map<int, _StitchRecord> records;

  @override
  Widget build(BuildContext context) {
    records[index] = _StitchRecord(
      corners: BuiStitchScope.cornersOf(context),
      suppressBottomEmboss: BuiStitchScope.suppressBottomEmbossOf(context),
    );
    return const SizedBox(width: double.infinity, height: 20.0);
  }
}

Future<void> _pumpBui(
  WidgetTester tester,
  Widget home, {
  bool animationsEnabled = false,
  BuiPointerLockDelegate? pointerLockDelegate,
  Size surfaceSize = const Size(800, 600),
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    BuiApp(
      animationsEnabled: animationsEnabled,
      pointerLockDelegate: pointerLockDelegate,
      home: Align(alignment: Alignment.topLeft, child: home),
    ),
  );
}

void main() {
  group('BuiRow weights, 1u sizing, spacers, and pixel snapping', () {
    testWidgets(
      'allocates exact 1:3 proportional widths and preserves weight: 0 natural width',
      (WidgetTester tester) async {
        const k1 = ValueKey<String>('w1');
        const k3 = ValueKey<String>('w3');
        const kFixed = ValueKey<String>('fixed');

        await _pumpBui(
          tester,
          const SizedBox(
            width: 400,
            child: BuiRow(
              align: true,
              children: <Widget>[
                BuiWeighted(weight: 1, child: SizedBox(key: k1, height: 20)),
                BuiWeighted(weight: 3, child: SizedBox(key: k3, height: 20)),
              ],
            ),
          ),
        );

        final r1 = tester.getRect(find.byKey(k1));
        final r3 = tester.getRect(find.byKey(k3));
        expect(r1.width, 100.0);
        expect(r3.width, 300.0);
        expect(r3.width / r1.width, 3.0);

        // Also verify unaligned row with weight: 0 fixed item + 1:3 weighted items:
        // Total = 408, two 4px gaps = 8px, fixed = 40px -> remaining = 360px -> 90px & 270px.
        await _pumpBui(
          tester,
          const SizedBox(
            width: 408,
            child: BuiRow(
              children: <Widget>[
                BuiWeighted(
                  weight: 0,
                  child: SizedBox(key: kFixed, width: 40, height: 20),
                ),
                BuiWeighted(weight: 1, child: SizedBox(key: k1, height: 20)),
                BuiWeighted(weight: 3, child: SizedBox(key: k3, height: 20)),
              ],
            ),
          ),
        );

        expect(tester.getSize(find.byKey(kFixed)).width, 40.0);
        final u1 = tester.getSize(find.byKey(k1)).width;
        final u3 = tester.getSize(find.byKey(k3)).width;
        expect(u1, 90.0);
        expect(u3, 270.0);
        expect(u3 / u1, 3.0);
      },
    );

    testWidgets(
      'sizes BuiIconButton and BuiDecorator as 1u squares automatically in BuiRow',
      (WidgetTester tester) async {
        const mainBtnKey = ValueKey<String>('main_btn');
        const iconBtnKey = ValueKey<String>('icon_btn');
        const decoratorKey = ValueKey<String>('decorator');

        await _pumpBui(
          tester,
          SizedBox(
            width: 248,
            child: BuiRow(
              children: <Widget>[
                BuiButton(key: mainBtnKey, text: 'Property', onPressed: () {}),
                BuiIconButton(
                  key: iconBtnKey,
                  icon: BuiIcons.add,
                  onPressed: () {},
                ),
                BuiDecorator(
                  key: decoratorKey,
                  value: false,
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        );

        final iconSize = tester.getSize(find.byKey(iconBtnKey));
        final decSize = tester.getSize(find.byKey(decoratorKey));
        final mainSize = tester.getSize(find.byKey(mainBtnKey));

        // 1u == 20px at 1.0x scale.
        expect(iconSize, const Size(20.0, 20.0));
        expect(decSize, const Size(20.0, 20.0));
        // Remaining width: 248 - 20 - 20 - (2 * 4px spaceX) = 200px.
        expect(mainSize.width, 200.0);
      },
    );

    testWidgets(
      'expands BuiSpacer in BuiRow and bounded BuiColumn, and safely shrinks in unbounded BuiScrollView',
      (WidgetTester tester) async {
        const leftKey = ValueKey<String>('left');
        const rightKey = ValueKey<String>('right');

        await _pumpBui(
          tester,
          SizedBox(
            width: 300,
            child: BuiRow(
              children: <Widget>[
                BuiIconButton(
                  key: leftKey,
                  icon: BuiIcons.remove,
                  onPressed: () {},
                ),
                const BuiSpacer(),
                BuiIconButton(
                  key: rightKey,
                  icon: BuiIcons.add,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        );

        expect(tester.getRect(find.byKey(leftKey)).left, 0.0);
        expect(tester.getRect(find.byKey(rightKey)).right, 300.0);

        // Bounded BuiColumn expansion.
        const topKey = ValueKey<String>('top_btn');
        const bottomKey = ValueKey<String>('bottom_btn');
        await _pumpBui(
          tester,
          SizedBox(
            width: 200,
            height: 180,
            child: BuiColumn(
              children: <Widget>[
                BuiButton(key: topKey, text: 'Top', onPressed: () {}),
                const BuiSpacer(),
                BuiButton(key: bottomKey, text: 'Bottom', onPressed: () {}),
              ],
            ),
          ),
        );

        expect(tester.getRect(find.byKey(topKey)).top, 0.0);
        expect(tester.getRect(find.byKey(bottomKey)).bottom, 180.0);

        // Unbounded vertical scroll view fallback: must never throw Flex unbounded error.
        await _pumpBui(
          tester,
          SizedBox(
            width: 200,
            child: BuiScrollView(
              height: 120,
              child: BuiColumn(
                children: <Widget>[
                  BuiButton(key: topKey, text: 'Scroll Top', onPressed: () {}),
                  const BuiSpacer(),
                  BuiButton(
                    key: bottomKey,
                    text: 'Scroll Bottom',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(topKey), findsOneWidget);
        expect(find.byKey(bottomKey), findsOneWidget);
      },
    );

    testWidgets(
      'snaps BuiRow(align: true) spans to cumulative integer pixels with zero seam and horizontal stitch masks',
      (WidgetTester tester) async {
        // Direct unit check on snapAlignedSpans with fractional 100 / 3 widths.
        final spans = BuiCorners.snapAlignedSpans(const <double>[
          100.0 / 3.0,
          100.0 / 3.0,
          100.0 / 3.0,
        ]);
        expect(spans, const <(double, double)>[
          (0.0, 33.0),
          (33.0, 34.0),
          (67.0, 33.0),
        ]);

        final records = <int, _StitchRecord>{};
        const c0 = ValueKey<String>('c0');
        const c1 = ValueKey<String>('c1');
        const c2 = ValueKey<String>('c2');

        await _pumpBui(
          tester,
          SizedBox(
            width: 100,
            child: BuiRow(
              align: true,
              children: <Widget>[
                _StitchProbe(key: c0, index: 0, records: records),
                _StitchProbe(key: c1, index: 1, records: records),
                _StitchProbe(key: c2, index: 2, records: records),
              ],
            ),
          ),
        );

        final r0 = tester.getRect(find.byKey(c0));
        final r1 = tester.getRect(find.byKey(c1));
        final r2 = tester.getRect(find.byKey(c2));

        expect(r0.width, 33.0);
        expect(r1.width, 34.0);
        expect(r2.width, 33.0);
        expect(r0.right, r1.left);
        expect(r1.right, r2.left);
        expect(r2.right, 100.0);

        expect(records[0]!.corners, BuiCorners.left);
        expect(records[1]!.corners, BuiCorners.none);
        expect(records[2]!.corners, BuiCorners.right);
      },
    );
  });

  group('BuiSplit proportional allocation and factor clamping', () {
    testWidgets(
      'allocates 40% left / 60% right minus columnSpace and clamps extreme factors to 0.05..0.95',
      (WidgetTester tester) async {
        const leftKey = ValueKey<String>('split_left');
        const rightKey = ValueKey<String>('split_right');

        // At 1.0x scale, columnSpace == 8.0. Width 308 -> available 300 -> 120 left / 180 right.
        await _pumpBui(
          tester,
          const SizedBox(
            width: 308,
            child: BuiSplit(
              factor: 0.4,
              left: SizedBox(key: leftKey, width: double.infinity, height: 20),
              right: SizedBox(
                key: rightKey,
                width: double.infinity,
                height: 20,
              ),
            ),
          ),
        );

        final leftRect = tester.getRect(find.byKey(leftKey));
        final rightRect = tester.getRect(find.byKey(rightKey));
        expect(leftRect.width, 120.0);
        expect(rightRect.width, 180.0);
        expect(rightRect.left - leftRect.right, 8.0);

        // Clamp low extreme (< 0.05 -> 0.05) inside width 208 (avail = 200 -> 10 / 190).
        await _pumpBui(
          tester,
          const SizedBox(
            width: 208,
            child: BuiSplit(
              factor: -2.0,
              left: SizedBox(key: leftKey, width: double.infinity, height: 20),
              right: SizedBox(
                key: rightKey,
                width: double.infinity,
                height: 20,
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byKey(leftKey)).width, 10.0);
        expect(tester.getSize(find.byKey(rightKey)).width, 190.0);

        // Clamp high extreme (> 0.95 -> 0.95) inside width 208 (avail = 200 -> 190 / 10).
        await _pumpBui(
          tester,
          const SizedBox(
            width: 208,
            child: BuiSplit(
              factor: 5.0,
              left: SizedBox(key: leftKey, width: double.infinity, height: 20),
              right: SizedBox(
                key: rightKey,
                width: double.infinity,
                height: 20,
              ),
            ),
          ),
        );
        expect(tester.getSize(find.byKey(leftKey)).width, 190.0);
        expect(tester.getSize(find.byKey(rightKey)).width, 10.0);
      },
    );
  });

  group('BuiColumn(align: true) and BuiGrid(columns: 2, align: true) stitching', () {
    testWidgets(
      'propagates vertical corner masks and suppressBottomEmboss in BuiColumn(align: true)',
      (WidgetTester tester) async {
        final records = <int, _StitchRecord>{};
        const k0 = ValueKey<String>('col_0');
        const k1 = ValueKey<String>('col_1');
        const k2 = ValueKey<String>('col_2');

        await _pumpBui(
          tester,
          SizedBox(
            width: 200,
            child: BuiColumn(
              align: true,
              children: <Widget>[
                _StitchProbe(key: k0, index: 0, records: records),
                _StitchProbe(key: k1, index: 1, records: records),
                _StitchProbe(key: k2, index: 2, records: records),
              ],
            ),
          ),
        );

        expect(records[0]!.corners, BuiCorners.top);
        expect(records[1]!.corners, BuiCorners.none);
        expect(records[2]!.corners, BuiCorners.bottom);

        expect(records[0]!.suppressBottomEmboss, isTrue);
        expect(records[1]!.suppressBottomEmboss, isTrue);
        expect(records[2]!.suppressBottomEmboss, isFalse);

        final r0 = tester.getRect(find.byKey(k0));
        final r1 = tester.getRect(find.byKey(k1));
        final r2 = tester.getRect(find.byKey(k2));
        expect(r1.top, r0.bottom);
        expect(r2.top, r1.bottom);
      },
    );

    testWidgets(
      'propagates 2D grid corner bitmasks and suppressBottomEmboss in BuiGrid(columns: 2, align: true)',
      (WidgetTester tester) async {
        final records2x2 = <int, _StitchRecord>{};
        const g0 = ValueKey<String>('g0');
        const g1 = ValueKey<String>('g1');
        const g2 = ValueKey<String>('g2');
        const g3 = ValueKey<String>('g3');

        await _pumpBui(
          tester,
          SizedBox(
            width: 201,
            child: BuiGrid(
              columns: 2,
              align: true,
              children: <Widget>[
                _StitchProbe(key: g0, index: 0, records: records2x2),
                _StitchProbe(key: g1, index: 1, records: records2x2),
                _StitchProbe(key: g2, index: 2, records: records2x2),
                _StitchProbe(key: g3, index: 3, records: records2x2),
              ],
            ),
          ),
        );

        expect(records2x2[0]!.corners, BuiCorners.topLeft);
        expect(records2x2[1]!.corners, BuiCorners.topRight);
        expect(records2x2[2]!.corners, BuiCorners.bottomLeft);
        expect(records2x2[3]!.corners, BuiCorners.bottomRight);

        expect(records2x2[0]!.suppressBottomEmboss, isTrue);
        expect(records2x2[1]!.suppressBottomEmboss, isTrue);
        expect(records2x2[2]!.suppressBottomEmboss, isFalse);
        expect(records2x2[3]!.suppressBottomEmboss, isFalse);

        // Verify odd width (201px) integer column snapping with zero horizontal/vertical seams.
        // 201 / 2 = 100.5 -> cumulative rounding snaps [0..101] (101px) and [101..201] (100px).
        final r0 = tester.getRect(find.byKey(g0));
        final r1 = tester.getRect(find.byKey(g1));
        final r2 = tester.getRect(find.byKey(g2));
        expect(r0.width, 101.0);
        expect(r1.width, 100.0);
        expect(r0.right, r1.left);
        expect(r2.top, r0.bottom);

        // Verify 3x2 grid interior row receives BuiCorners.none and suppressBottomEmboss: true.
        final records3x2 = <int, _StitchRecord>{};
        await _pumpBui(
          tester,
          SizedBox(
            width: 200,
            child: BuiGrid(
              columns: 2,
              align: true,
              children: List<Widget>.generate(
                6,
                (int i) => _StitchProbe(index: i, records: records3x2),
              ),
            ),
          ),
        );

        expect(records3x2[0]!.corners, BuiCorners.topLeft);
        expect(records3x2[1]!.corners, BuiCorners.topRight);
        expect(records3x2[2]!.corners, BuiCorners.none);
        expect(records3x2[3]!.corners, BuiCorners.none);
        expect(records3x2[4]!.corners, BuiCorners.bottomLeft);
        expect(records3x2[5]!.corners, BuiCorners.bottomRight);
        expect(records3x2[2]!.suppressBottomEmboss, isTrue);
        expect(records3x2[3]!.suppressBottomEmboss, isTrue);
        expect(records3x2[4]!.suppressBottomEmboss, isFalse);
        expect(records3x2[5]!.suppressBottomEmboss, isFalse);
      },
    );
  });

  group('BuiPanel, BuiPanelGroup, nested sub-panels, and BuiDisabledScope', () {
    testWidgets(
      'animates panel expand and collapse over 0.30s using BuiSqrtCurve',
      (WidgetTester tester) async {
        expect(const BuiSqrtCurve().transform(0.0), 0.0);
        expect(const BuiSqrtCurve().transform(0.25), closeTo(0.5, 1e-6));
        expect(const BuiSqrtCurve().transform(1.0), 1.0);

        const panelKey = ValueKey<String>('anim_panel');
        await _pumpBui(
          tester,
          const SizedBox(
            width: 260,
            child: BuiPanel(
              key: panelKey,
              title: 'Transform',
              defaultCollapsed: true,
              children: <Widget>[SizedBox(height: 100)],
            ),
          ),
          animationsEnabled: true,
        );

        final headerH = tester.getSize(find.byKey(panelKey)).height;
        expect(headerH, 25.0);

        // Tap panel header to expand (300ms forward animation with sqrt(t)).
        final headerClickPos =
            tester.getTopLeft(find.byKey(panelKey)) + const Offset(40, 12);
        await tester.tapAt(headerClickPos);
        await tester.pump();
        await tester.pump(
          const Duration(milliseconds: 75),
        ); // t = 0.25 -> sqrt(0.25) = 0.5

        final quarterTimeH = tester.getSize(find.byKey(panelKey)).height;
        await tester.pump(
          const Duration(milliseconds: 250),
        ); // Past 300ms total
        final fullH = tester.getSize(find.byKey(panelKey)).height;

        final bodyH = fullH - headerH;
        expect(bodyH, greaterThanOrEqualTo(100.0));
        final openFractionAtQuarter = (quarterTimeH - headerH) / bodyH;
        // Linear would be 0.25; BuiSqrtCurve is ~0.50!
        expect(openFractionAtQuarter, closeTo(0.5, 0.06));
        expect(openFractionAtQuarter, greaterThan(0.35));

        // Tap header again to collapse over 300ms.
        await tester.tapAt(headerClickPos);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        final midCollapseH = tester.getSize(find.byKey(panelKey)).height;
        expect(midCollapseH, greaterThan(headerH));
        expect(midCollapseH, lessThan(fullH));

        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.getSize(find.byKey(panelKey)).height, headerH);
      },
    );

    testWidgets(
      'Ctrl+Click solo-expands clicked panel inside BuiPanelGroup and collapses siblings',
      (WidgetTester tester) async {
        const p0Key = ValueKey<String>('p0');
        const p1Key = ValueKey<String>('p1');
        const p2Key = ValueKey<String>('p2');

        await _pumpBui(
          tester,
          const SizedBox(
            width: 260,
            child: BuiPanelGroup(
              children: <Widget>[
                BuiPanel(
                  key: p0Key,
                  title: 'Panel Zero',
                  children: <Widget>[SizedBox(height: 60)],
                ),
                BuiPanel(
                  key: p1Key,
                  title: 'Panel One',
                  children: <Widget>[SizedBox(height: 60)],
                ),
                BuiPanel(
                  key: p2Key,
                  title: 'Panel Two',
                  children: <Widget>[SizedBox(height: 60)],
                ),
              ],
            ),
          ),
        );

        expect(tester.getSize(find.byKey(p0Key)).height, greaterThan(70.0));
        expect(tester.getSize(find.byKey(p1Key)).height, greaterThan(70.0));
        expect(tester.getSize(find.byKey(p2Key)).height, greaterThan(70.0));

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        final p1HeaderPos =
            tester.getTopLeft(find.byKey(p1Key)) + const Offset(40, 12);
        await tester.tapAt(p1HeaderPos);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();

        expect(tester.getSize(find.byKey(p0Key)).height, 25.0);
        expect(tester.getSize(find.byKey(p1Key)).height, greaterThan(70.0));
        expect(tester.getSize(find.byKey(p2Key)).height, 25.0);
      },
    );

    testWidgets(
      'reorders panels when dragging the right-hand 2x4 grip in BuiPanelGroup',
      (WidgetTester tester) async {
        final order = <String>['First', 'Second', 'Third'];

        await _pumpBui(
          tester,
          SizedBox(
            width: 260,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiPanelGroup(
                  onReorder: (int oldIndex, int newIndex) {
                    setState(() {
                      final moved = order.removeAt(oldIndex);
                      order.insert(newIndex, moved);
                    });
                  },
                  children: <Widget>[
                    for (final String name in order)
                      BuiPanel(
                        key: ValueKey<String>(name),
                        title: name,
                        defaultCollapsed: true,
                        children: const <Widget>[SizedBox(height: 40)],
                      ),
                  ],
                );
              },
            ),
          ),
        );

        final firstRect = tester.getRect(
          find.byKey(const ValueKey<String>('First')),
        );
        final thirdRect = tester.getRect(
          find.byKey(const ValueKey<String>('Third')),
        );

        // Start pointer drag inside First panel's right-hand 2x4 grip zone.
        final gripStart = Offset(firstRect.right - 8.0, firstRect.center.dy);
        final gesture = await tester.startGesture(
          gripStart,
          kind: PointerDeviceKind.mouse,
        );
        await gesture.moveTo(Offset(gripStart.dx, thirdRect.bottom - 2.0));
        await tester.pump();
        await gesture.up();
        await tester.pump();

        expect(order, <String>['Second', 'Third', 'First']);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey<String>('Second'))).dy,
          lessThan(
            tester.getTopLeft(find.byKey(const ValueKey<String>('First'))).dy,
          ),
        );
      },
    );

    testWidgets(
      'renders nested sub-panels and enforces BuiDisabledScope dimming and pointer blocking',
      (WidgetTester tester) async {
        const outerKey = ValueKey<String>('outer_panel');
        const subKey = ValueKey<String>('sub_panel');
        const innerBtnKey = ValueKey<String>('inner_btn');
        var pressedCount = 0;

        await _pumpBui(
          tester,
          SizedBox(
            width: 260,
            child: BuiPanel(
              key: outerKey,
              title: 'Main Panel',
              children: <Widget>[
                BuiPanel(
                  key: subKey,
                  title: 'Sub Panel',
                  children: <Widget>[
                    BuiButton(
                      key: innerBtnKey,
                      text: 'Sub Action',
                      onPressed: () => pressedCount++,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        final outerRect = tester.getRect(find.byKey(outerKey));
        final subRect = tester.getRect(find.byKey(subKey));
        expect(subRect.left, greaterThan(outerRect.left));
        expect(subRect.right, lessThan(outerRect.right));

        await tester.tap(find.byKey(innerBtnKey));
        await tester.pump();
        expect(pressedCount, 1);

        // Collapsing sub-panel hides inner button height without collapsing outer panel.
        await tester.tapAt(subRect.topLeft + const Offset(40, 12));
        await tester.pump();
        expect(tester.getSize(find.byKey(subKey)).height, 25.0);
        expect(tester.getSize(find.byKey(outerKey)).height, greaterThan(50.0));

        // Now wrap in BuiDisabledScope.wrap(enabled: false) with a nested disabled BuiPanel & BuiRow:
        // verify BuiDisabledScope.isEnabled is false, single 0.5 Opacity (no double dimming),
        // and complete pointer blocking.
        const disabledBtnKey = ValueKey<String>('disabled_btn');
        const disabledPanelKey = ValueKey<String>('disabled_panel');
        var disabledClicks = 0;
        bool? observedInnerEnabled;

        await _pumpBui(
          tester,
          SizedBox(
            width: 260,
            child: Builder(
              builder: (BuildContext context) {
                return BuiDisabledScope.wrap(
                  context: context,
                  enabled: false,
                  child: BuiPanel(
                    key: disabledPanelKey,
                    title: 'Locked Panel',
                    enabled: false,
                    children: <Widget>[
                      BuiRow(
                        enabled: false,
                        children: <Widget>[
                          Builder(
                            builder: (BuildContext innerContext) {
                              observedInnerEnabled = BuiDisabledScope.isEnabled(
                                innerContext,
                              );
                              return BuiButton(
                                key: disabledBtnKey,
                                text: 'Cannot Click',
                                onPressed: () => disabledClicks++,
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        expect(observedInnerEnabled, isFalse);
        final opacities = tester
            .widgetList<Opacity>(
              find.ancestor(
                of: find.byKey(disabledBtnKey),
                matching: find.byType(Opacity),
              ),
            )
            .where((Opacity o) => o.opacity == 0.5)
            .toList();
        // Exactly one 0.5 Opacity wrapper despite three nested disabled scopes!
        expect(opacities.length, 1);

        final heightBefore = tester
            .getSize(find.byKey(disabledPanelKey))
            .height;
        await tester.tap(find.byKey(disabledBtnKey), warnIfMissed: false);
        await tester.tapAt(
          tester.getTopLeft(find.byKey(disabledPanelKey)) +
              const Offset(40, 12),
        );
        await tester.pump();

        expect(disabledClicks, 0);
        expect(
          tester.getSize(find.byKey(disabledPanelKey)).height,
          heightBefore,
        );
      },
    );
  });

  group('BuiTabs, BuiSideTabs, BuiSidebar, BuiScrollView, BuiSplitter, and BuiArea', () {
    testWidgets(
      'switches BuiTabs and BuiSideTabs (preserving null separator gaps)',
      (WidgetTester tester) async {
        var activeTab = 0;
        await _pumpBui(
          tester,
          SizedBox(
            width: 360,
            height: 200,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiTabs(
                  current: activeTab,
                  onChanged: (int idx) => setState(() => activeTab = idx),
                  tabs: const <BuiTab>[
                    BuiTab(label: 'Render', content: Text('Render Content')),
                    BuiTab(label: 'Output', content: Text('Output Content')),
                  ],
                );
              },
            ),
          ),
        );

        expect(find.text('Render Content'), findsOneWidget);
        expect(find.text('Output Content'), findsNothing);

        await tester.tap(find.bySemanticsLabel('Output'));
        await tester.pump();
        expect(activeTab, 1);
        expect(find.text('Output Content'), findsOneWidget);

        // BuiSideTabs with null group separator gap.
        var activeSideTab = 0;
        await _pumpBui(
          tester,
          SizedBox(
            width: 360,
            height: 240,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return BuiSideTabs(
                  current: activeSideTab,
                  onChanged: (int idx) => setState(() => activeSideTab = idx),
                  tabs: const <BuiSideTab?>[
                    BuiSideTab(
                      icon: BuiIcons.sceneData,
                      tooltip: 'Scene',
                      content: Text('Scene Properties'),
                    ),
                    null,
                    BuiSideTab(
                      icon: BuiIcons.modifier,
                      tooltip: 'Modifiers',
                      content: Text('Modifier Stack'),
                    ),
                  ],
                );
              },
            ),
          ),
        );

        expect(find.text('Scene Properties'), findsOneWidget);
        final sceneTabRect = tester.getRect(find.bySemanticsLabel('Scene'));
        final modTabRect = tester.getRect(find.bySemanticsLabel('Modifiers'));
        // Null separator adds a visible group gap (~8px at 1.0x) between Scene and Modifiers.
        expect(modTabRect.top - sceneTabRect.bottom, greaterThanOrEqualTo(8.0));

        await tester.tap(find.bySemanticsLabel('Modifiers'));
        await tester.pump();
        expect(activeSideTab, 2);
        expect(find.text('Modifier Stack'), findsOneWidget);
      },
    );

    testWidgets(
      'switches BuiSidebar categories and toggles N-panel drawer via active tab click and N key',
      (WidgetTester tester) async {
        const sidebarKey = ValueKey<String>('n_sidebar');

        await _pumpBui(
          tester,
          const SizedBox(
            height: 300,
            child: BuiSidebar(
              key: sidebarKey,
              drawerWidth: 220,
              tabs: <BuiSidebarTab>[
                BuiSidebarTab(label: 'Item', content: Text('Item Transform')),
                BuiSidebarTab(label: 'Tool', content: Text('Active Tool')),
                BuiSidebarTab(label: 'View', content: Text('Viewport Lens')),
              ],
            ),
          ),
        );

        expect(find.text('Item Transform'), findsOneWidget);
        final openWidth = tester.getSize(find.byKey(sidebarKey)).width;
        expect(openWidth, greaterThanOrEqualTo(220.0));

        // Switch to 'Tool' category tab.
        await tester.tap(find.bySemanticsLabel('Tool'));
        await tester.pump();
        expect(find.text('Active Tool'), findsOneWidget);

        // Clicking active 'Tool' tab collapses drawer while keeping vertical tab strip visible.
        await tester.tap(find.bySemanticsLabel('Tool'));
        await tester.pump();
        final closedWidth = tester.getSize(find.byKey(sidebarKey)).width;
        expect(closedWidth, lessThan(40.0));
        expect(closedWidth, greaterThan(10.0));
        expect(find.text('Active Tool'), findsNothing);

        // Hover over sidebar tab strip and press 'N' to toggle drawer back open, then closed.
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(
          location: tester.getCenter(find.byKey(sidebarKey)),
        );
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
        await tester.pump();
        expect(tester.getSize(find.byKey(sidebarKey)).width, openWidth);
        expect(find.text('Active Tool'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
        await tester.pump();
        expect(tester.getSize(find.byKey(sidebarKey)).width, closedWidth);
      },
    );

    testWidgets(
      'scrolls BuiScrollView vertically via wheel and View2D scrollbar thumb drag, and resizes BuiSplitter',
      (WidgetTester tester) async {
        final scrollController = ScrollController();
        addTearDown(scrollController.dispose);
        const scrollKey = ValueKey<String>('scroll_view');

        await _pumpBui(
          tester,
          SizedBox(
            width: 240,
            child: BuiScrollView(
              key: scrollKey,
              height: 120,
              controller: scrollController,
              child: BuiColumn(
                children: List<Widget>.generate(
                  20,
                  (int i) => BuiLabel(text: 'Row $i'),
                ),
              ),
            ),
          ),
        );

        expect(scrollController.offset, 0.0);

        // Pointer wheel scroll inside BuiScrollView.
        final scrollRect = tester.getRect(find.byKey(scrollKey));
        final pointer = TestPointer(1, PointerDeviceKind.mouse);
        await tester.sendEventToBinding(pointer.hover(scrollRect.center));
        await tester.sendEventToBinding(
          pointer.scroll(const Offset(0.0, 60.0)),
        );
        await tester.pump();
        expect(scrollController.offset, greaterThan(0.0));

        // Reset to 0 and drag the View2D scrollbar thumb near the right edge.
        scrollController.jumpTo(0.0);
        await tester.pump();
        final thumbStart = Offset(
          scrollRect.right - 5.0,
          scrollRect.top + 12.0,
        );
        final drag = await tester.startGesture(
          thumbStart,
          kind: PointerDeviceKind.mouse,
        );
        await drag.moveBy(const Offset(0.0, 50.0));
        await tester.pump();
        await drag.up();
        await tester.pump();
        expect(scrollController.offset, greaterThan(40.0));

        // BuiSplitter horizontal divider drag resizing.
        const firstPaneKey = ValueKey<String>('pane_first');
        const secondPaneKey = ValueKey<String>('pane_second');
        double? reportedRatio;

        await _pumpBui(
          tester,
          SizedBox(
            width: 400,
            height: 200,
            child: BuiSplitter(
              axis: Axis.horizontal,
              initialRatio: 0.5,
              onRatioChanged: (double r) => reportedRatio = r,
              first: const SizedBox.expand(key: firstPaneKey),
              second: const SizedBox.expand(key: secondPaneKey),
            ),
          ),
        );

        final initialFirstW = tester.getSize(find.byKey(firstPaneKey)).width;
        expect(initialFirstW, closeTo(199.0, 2.0));

        final dividerDrag = await tester.startGesture(
          const Offset(200.0, 100.0),
          kind: PointerDeviceKind.mouse,
        );
        await dividerDrag.moveBy(const Offset(80.0, 0.0));
        await tester.pump();
        await dividerDrag.up();
        await tester.pump();

        expect(
          tester.getSize(find.byKey(firstPaneKey)).width,
          closeTo(initialFirstW + 80.0, 2.0),
        );
        expect(
          tester.getSize(find.byKey(secondPaneKey)).width,
          closeTo(
            400.0 - tester.getSize(find.byKey(firstPaneKey)).width - 2.0,
            2.0,
          ),
        );
        expect(reportedRatio, isNotNull);
        expect(reportedRatio!, closeTo(0.7, 0.03));
      },
    );

    testWidgets(
      'supports all 23 BuiEditorType entries and switches editor via the 4-column Editor Type popover',
      (WidgetTester tester) async {
        expect(BuiEditorType.values.length, 23);
        expect(BuiEditorType.ofCategory(BuiEditorCategory.general).length, 9);
        expect(BuiEditorType.ofCategory(BuiEditorCategory.animation).length, 5);
        expect(BuiEditorType.ofCategory(BuiEditorCategory.scripting).length, 3);
        expect(BuiEditorType.ofCategory(BuiEditorCategory.data).length, 6);

        // Verify all 23 editor types resolve valid iconData and mount cleanly in BuiArea.
        for (final editorType in BuiEditorType.values) {
          expect(editorType.iconData.id, greaterThan(0));
          expect(editorType.iconData.name, isNotEmpty);
          await _pumpBui(
            tester,
            SizedBox(
              width: 640,
              height: 360,
              child: BuiArea(
                editor: editorType,
                body: Text('Body: ${editorType.label}'),
              ),
            ),
          );
          expect(find.text('Body: ${editorType.label}'), findsOneWidget);
        }

        // Open 4-column Editor Type popover and select 'Shader Editor'.
        var selectedEditor = BuiEditorType.view3d;
        late BuiScopeController scope;

        await _pumpBui(
          tester,
          SizedBox(
            width: 760,
            height: 460,
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                scope = BuiScope.read(context);
                return BuiArea(
                  editor: selectedEditor,
                  onEditorChanged: (BuiEditorType next) {
                    setState(() => selectedEditor = next);
                  },
                  body: Text('Active: ${selectedEditor.label}'),
                );
              },
            ),
          ),
        );

        expect(scope.hasOpenPopups, isFalse);
        final editorBtnPos =
            tester.getTopLeft(find.byType(BuiArea)) + const Offset(20.0, 13.0);
        await tester.tapAt(editorBtnPos);
        await tester.pump();
        expect(scope.hasOpenPopups, isTrue);
        expect(find.bySemanticsLabel('Editor Type Menu'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Shader Editor'));
        await tester.pump();
        expect(selectedEditor, BuiEditorType.shaderEditor);
        expect(scope.hasOpenPopups, isFalse);
        expect(find.text('Active: Shader Editor'), findsOneWidget);
      },
    );
  });
}
