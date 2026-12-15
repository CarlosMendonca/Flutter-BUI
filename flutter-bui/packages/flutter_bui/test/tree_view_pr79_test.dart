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

import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/components.dart' as bui;
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

const List<BuiTreeItem> _sampleRoots = <BuiTreeItem>[
  BuiTreeItem(
    id: 'root_src',
    label: 'src',
    icon: BuiIcons.fileFolder,
    children: <BuiTreeItem>[
      BuiTreeItem(
        id: 'dir_views',
        label: 'views',
        icon: 'FILE_FOLDER',
        children: <BuiTreeItem>[
          BuiTreeItem(
            id: 'file_tree',
            label: 'bui_tree_view.dart',
            icon: BuiIcons.fileText,
          ),
        ],
      ),
      BuiTreeItem(
        id: 'file_main',
        label: 'flutter_bui.dart',
        icon: BuiIcons.fileBlank,
      ),
    ],
  ),
];

void main() {
  group('BuiTreeView PR #79 parity', () {
    testWidgets(
      'default rowHeight and indent preserve Blender metrics and TreeView alias',
      (WidgetTester tester) async {
        late BuiMetrics metrics;

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Builder(
              builder: (BuildContext context) {
                metrics = BuiScope.metricsOf(context);
                return const Align(
                  alignment: Alignment.topLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      SizedBox(
                        width: 320,
                        child: bui.TreeView(
                          roots: _sampleRoots,
                          rows: 6,
                          columns: <bui.TreeColumn>[bui.TreeColumn.hide],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        final pad = (0.15 * metrics.unit).roundToDouble();
        final treeRect = tester.getRect(find.byType(BuiTreeView));
        expect(
          treeRect.height,
          closeTo((6 * metrics.unitDouble).roundToDouble() + pad * 2.0, 0.01),
        );

        final rootRow = tester.getRect(
          find.byKey(const ValueKey<String>('sem_root_src')),
        );
        final childRow = tester.getRect(
          find.byKey(const ValueKey<String>('sem_dir_views')),
        );
        expect(rootRow.height, closeTo(metrics.unitDouble, 0.01));
        expect(childRow.top - rootRow.top, closeTo(metrics.unitDouble, 0.01));

        final rootChevron = tester.getRect(
          find.byKey(const ValueKey<String>('chevron_root_src')),
        );
        final childChevron = tester.getRect(
          find.byKey(const ValueKey<String>('chevron_dir_views')),
        );
        expect(rootChevron.width, closeTo(metrics.subPanelIndent, 0.01));
        expect(
          childChevron.left - rootChevron.left,
          closeTo(metrics.subPanelIndent, 0.01),
        );
      },
    );

    testWidgets(
      'custom rowHeight and indent control layout, hit-testing, sweep columns, and scroll',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();
        try {
          const customRowH = 34.0;
          const customIndent = 26.0;
          final selectedIds = <String>[];
          final toggleEvents = <(String, String, bool)>[];
          late BuiMetrics metrics;

          await tester.pumpWidget(
            BuiApp(
              animationsEnabled: false,
              home: Builder(
                builder: (BuildContext context) {
                  metrics = BuiScope.metricsOf(context);
                  return Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          SizedBox(
                            width: 360,
                            child: BuiTreeView(
                              roots: _sampleRoots,
                              rows: 4,
                              rowHeight: customRowH,
                              indent: customIndent,
                              columns: const <BuiTreeColumn>[
                                BuiTreeColumn.hide,
                                BuiTreeColumn.render,
                              ],
                              onSelected: (BuiTreeItem it) =>
                                  selectedIds.add(it.id),
                              onColumnToggle:
                                  (BuiTreeItem it, String key, bool value) {
                                    toggleEvents.add((it.id, key, value));
                                  },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          await tester.pump();

          final pad = (0.15 * metrics.unit).roundToDouble();
          final treeRect = tester.getRect(find.byType(BuiTreeView));
          expect(
            treeRect.height,
            closeTo((4 * customRowH).roundToDouble() + pad * 2.0, 0.01),
          );

          // Verify all 4 visible row rects step by customRowH.
          final r0 = tester.getRect(
            find.byKey(const ValueKey<String>('sem_root_src')),
          );
          final r1 = tester.getRect(
            find.byKey(const ValueKey<String>('sem_dir_views')),
          );
          final r2 = tester.getRect(
            find.byKey(const ValueKey<String>('sem_file_tree')),
          );
          final r3 = tester.getRect(
            find.byKey(const ValueKey<String>('sem_file_main')),
          );
          expect(r0.height, closeTo(customRowH, 0.01));
          expect(r1.top - r0.top, closeTo(customRowH, 0.01));
          expect(r2.top - r1.top, closeTo(customRowH, 0.01));
          expect(r3.top - r2.top, closeTo(customRowH, 0.01));

          // Verify custom indent on disclosure slots.
          final c0 = tester.getRect(
            find.byKey(const ValueKey<String>('chevron_root_src')),
          );
          final c1 = tester.getRect(
            find.byKey(const ValueKey<String>('chevron_dir_views')),
          );
          expect(c0.width, closeTo(customIndent, 0.01));
          expect(c0.height, closeTo(customRowH, 0.01));
          expect(c1.left - c0.left, closeTo(customIndent, 0.01));

          // Verify restriction column cells match customRowH.
          final hide0 = tester.getRect(
            find.byKey(const ValueKey<String>('col_root_src_hide')),
          );
          final hide3 = tester.getRect(
            find.byKey(const ValueKey<String>('col_file_main_hide')),
          );
          expect(hide0.height, closeTo(customRowH, 0.01));
          expect(hide3.top - hide0.top, closeTo(3 * customRowH, 0.01));

          // Hit-test row 2 (file_tree) at its custom Y center -> selects file_tree.
          await tester.tapAt(Offset(r2.left + 120, r2.center.dy));
          await tester.pump();
          expect(selectedIds.last, 'file_tree');

          // Hit-test custom-indented chevron for dir_views -> collapses file_tree.
          await tester.tapAt(c1.center);
          await tester.pump();
          expect(
            find.byKey(const ValueKey<String>('sem_file_tree')),
            findsNothing,
          );

          // Tap chevron again -> expands file_tree back.
          await tester.tapAt(c1.center);
          await tester.pump();
          expect(
            find.byKey(const ValueKey<String>('sem_file_tree')),
            findsOneWidget,
          );

          // Drag-sweep across hide column with custom rowHeight.
          final sweep = await tester.startGesture(
            hide0.center,
            kind: PointerDeviceKind.mouse,
          );
          await tester.pump();
          for (var step = 1; step <= 8; step++) {
            await sweep.moveTo(
              Offset.lerp(hide0.center, hide3.center, step / 8)!,
            );
            await tester.pump();
          }
          await sweep.up();
          await tester.pump();

          final hiddenIds = toggleEvents
              .where(((String, String, bool) e) => e.$2 == 'hide' && e.$3)
              .map(((String, String, bool) e) => e.$1)
              .toSet();
          expect(
            hiddenIds,
            containsAll(<String>[
              'root_src',
              'dir_views',
              'file_tree',
              'file_main',
            ]),
          );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'custom rowHeight scrolls accurately via mouse wheel and keyboard navigation',
      (WidgetTester tester) async {
        const customRowH = 30.0;
        final items = List<BuiTreeItem>.generate(
          12,
          (int i) => BuiTreeItem(id: 'item_$i', label: 'Row $i'),
        );
        String? selectedId;

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            focusMode: BuiFocusMode.fullAccessible,
            home: Align(
              alignment: Alignment.topLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 300,
                    child: BuiTreeView(
                      roots: items,
                      rows: 3,
                      rowHeight: customRowH,
                      columns: const <BuiTreeColumn>[],
                      onSelected: (BuiTreeItem item) => selectedId = item.id,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        // Initially row 0 is visible and row 11 is off-screen.
        expect(
          find.byKey(const ValueKey<String>('sem_item_0')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('sem_item_11')), findsNothing);

        // Click row 0 to focus and select it.
        await tester.tap(find.byKey(const ValueKey<String>('sem_item_0')));
        await tester.pump();
        expect(selectedId, 'item_0');

        // Press End -> jumps to row 11 and scrolls it into view using customRowH.
        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pump();
        expect(selectedId, 'item_11');
        expect(
          find.byKey(const ValueKey<String>('sem_item_11')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('sem_item_0')), findsNothing);

        // Press Home -> scrolls back to top.
        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pump();
        expect(selectedId, 'item_0');
        expect(
          find.byKey(const ValueKey<String>('sem_item_0')),
          findsOneWidget,
        );

        // Mouse-wheel scroll down by 6 custom rows (180px).
        final treeCenter = tester.getCenter(find.byType(BuiTreeView));
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: treeCenter,
            scrollDelta: const Offset(0, customRowH * 6),
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('sem_item_6')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('sem_item_0')), findsNothing);
      },
    );

    testWidgets(
      'hierarchy guide lines honor custom indent and showHierarchyLines toggle',
      (WidgetTester tester) async {
        const customRowH = 28.0;
        const customIndent = 24.0;
        final boundaryKey = GlobalKey();
        late BuiMetrics metrics;

        Future<ui.Image> captureTree({required bool showGuides}) async {
          await tester.pumpWidget(
            BuiApp(
              animationsEnabled: false,
              home: Builder(
                builder: (BuildContext context) {
                  metrics = BuiScope.metricsOf(context);
                  return Align(
                    alignment: Alignment.topLeft,
                    child: RepaintBoundary(
                      key: boundaryKey,
                      child: SizedBox(
                        width: 280,
                        child: BuiTreeView(
                          roots: _sampleRoots,
                          rows: 4,
                          rowHeight: customRowH,
                          indent: customIndent,
                          showZebraStripes: false,
                          showHierarchyLines: showGuides,
                          columns: const <BuiTreeColumn>[],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          await tester.pump();
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          return boundary.toImageSync(pixelRatio: 1.0);
        }

        final imgWithGuides = await captureTree(showGuides: true);
        final imgWithoutGuides = await captureTree(showGuides: false);
        addTearDown(() {
          imgWithGuides.dispose();
          imgWithoutGuides.dispose();
        });

        final withBytes = (await tester.runAsync(
          () => imgWithGuides.toByteData(format: ui.ImageByteFormat.rawRgba),
        ))!;
        final withoutBytes = (await tester.runAsync(
          () => imgWithoutGuides.toByteData(format: ui.ImageByteFormat.rawRgba),
        ))!;

        int pixelRgba(ByteData data, int width, int x, int y) {
          final offset = (y * width + x) * 4;
          return (data.getUint8(offset) << 24) |
              (data.getUint8(offset + 1) << 16) |
              (data.getUint8(offset + 2) << 8) |
              data.getUint8(offset + 3);
        }

        final pad = (0.15 * metrics.unit).roundToDouble();
        // Depth-2 row (`file_tree`, index 2) has guide lines at d=0 and d=1.
        final row2MidY = (pad + 2 * customRowH + customRowH * 0.5).floor();
        final guide0X = (pad + 0 * customIndent + customIndent * 0.5).round();
        final guide1X = (pad + 1 * customIndent + customIndent * 0.5).round();

        expect(
          pixelRgba(withBytes, imgWithGuides.width, guide0X, row2MidY),
          isNot(
            equals(
              pixelRgba(
                withoutBytes,
                imgWithoutGuides.width,
                guide0X,
                row2MidY,
              ),
            ),
          ),
        );
        expect(
          pixelRgba(withBytes, imgWithGuides.width, guide1X, row2MidY),
          isNot(
            equals(
              pixelRgba(
                withoutBytes,
                imgWithoutGuides.width,
                guide1X,
                row2MidY,
              ),
            ),
          ),
        );
      },
    );

    testWidgets(
      'custom disclosureBuilder, rowIconBuilder, and BuiTreeItem.iconWidget work with fallback',
      (WidgetTester tester) async {
        final disclosureContexts = <String, BuiTreeRowIconContext>{};
        final itemIconContexts = <String, BuiTreeRowIconContext>{};
        late BuiMetrics metrics;

        const roots = <BuiTreeItem>[
          BuiTreeItem(
            id: 'folder_a',
            label: 'Folder A',
            icon: BuiIcons.fileFolder,
            children: <BuiTreeItem>[
              BuiTreeItem(
                id: 'item_override',
                label: 'Custom Builder Item',
                icon: BuiIcons.fileText,
              ),
              BuiTreeItem(
                id: 'item_widget',
                label: 'Per-Item Widget',
                iconWidget: SizedBox(
                  key: ValueKey<String>('per_item_icon_widget'),
                  width: 10,
                  height: 10,
                ),
              ),
              BuiTreeItem(
                id: 'item_fallback',
                label: 'Fallback Vector Icon',
                icon: BuiIcons.meshCube,
              ),
            ],
          ),
        ];

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Builder(
              builder: (BuildContext context) {
                metrics = BuiScope.metricsOf(context);
                return Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 340,
                    child: BuiTreeView(
                      roots: roots,
                      selectedId: 'item_override',
                      rowHeight: 26,
                      indent: 20,
                      columns: const <BuiTreeColumn>[],
                      disclosureBuilder:
                          (
                            BuildContext context,
                            BuiTreeRowIconContext details,
                          ) {
                            disclosureContexts[details.item.id] = details;
                            return SizedBox(
                              key: ValueKey<String>(
                                'custom_disc_${details.item.id}_${details.expanded}',
                              ),
                              width: 8,
                              height: 8,
                            );
                          },
                      rowIconBuilder:
                          (
                            BuildContext context,
                            BuiTreeRowIconContext details,
                          ) {
                            itemIconContexts[details.item.id] = details;
                            if (details.item.id == 'item_override') {
                              return SizedBox(
                                key: const ValueKey<String>(
                                  'custom_builder_icon',
                                ),
                                width: details.size,
                                height: details.size,
                              );
                            }
                            // Return null to fall back to item.iconWidget or BuiIconPainter.
                            return null;
                          },
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        // Disclosure builder called only for parent rows with children.
        expect(disclosureContexts.keys, <String>['folder_a']);
        final disc = disclosureContexts['folder_a']!;
        expect(disc.part, BuiTreeRowMarkPart.disclosure);
        expect(disc.expanded, isTrue);
        expect(disc.icon, BuiIcons.disclosureTriDown);
        expect(disc.depth, 0);
        expect(disc.size, closeTo(metrics.iconSize, 0.01));
        expect(
          find.byKey(const ValueKey<String>('custom_disc_folder_a_true')),
          findsOneWidget,
        );

        // Clicking the custom disclosure slot toggles expanded state and updates icon metadata.
        final chevronCenter = tester.getCenter(
          find.byKey(const ValueKey<String>('chevron_folder_a')),
        );
        await tester.tapAt(chevronCenter);
        await tester.pump();
        expect(disclosureContexts['folder_a']!.expanded, isFalse);
        expect(
          disclosureContexts['folder_a']!.icon,
          BuiIcons.disclosureTriRight,
        );
        expect(
          find.byKey(const ValueKey<String>('custom_disc_folder_a_false')),
          findsOneWidget,
        );

        // Re-expand to inspect children's row icons.
        await tester.tapAt(chevronCenter);
        await tester.pump();

        // Custom builder icon rendered at expected slot left = pad + (depth + 1) * indent.
        final pad = (0.15 * metrics.unit).roundToDouble();
        final treeRect = tester.getRect(find.byType(BuiTreeView));
        final customIconSlot = tester.getRect(
          find.byKey(const ValueKey<String>('icon_item_override')),
        );
        expect(
          customIconSlot.left - treeRect.left,
          closeTo(pad + 2 * 20.0, 0.01),
        );
        expect(
          find.byKey(const ValueKey<String>('custom_builder_icon')),
          findsOneWidget,
        );
        expect(
          itemIconContexts['item_override']!.part,
          BuiTreeRowMarkPart.item,
        );
        expect(itemIconContexts['item_override']!.selected, isTrue);
        expect(itemIconContexts['item_override']!.icon, BuiIcons.fileText);
        expect(itemIconContexts['item_override']!.depth, 1);

        // Per-item iconWidget used when rowIconBuilder returns null.
        expect(
          find.byKey(const ValueKey<String>('per_item_icon_widget')),
          findsOneWidget,
        );

        // Fallback vector icon row has no overlay icon widget.
        expect(
          find.byKey(const ValueKey<String>('icon_item_fallback')),
          findsNothing,
        );
        expect(itemIconContexts['item_fallback']!.icon, BuiIcons.meshCube);

        // BuiTreeItem.copyWith preserves and updates iconWidget.
        const replacement = SizedBox(key: ValueKey<String>('replaced'));
        final copied = roots.first.children[1].copyWith(
          iconWidget: replacement,
        );
        expect(copied.iconWidget, same(replacement));
        expect(roots.first.children[1].copyWith().iconWidget, isNotNull);
      },
    );

    testWidgets(
      'Dark and Light themes propagate distinct row ink colors and Semantics',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();
        try {
          Color? captureInkForTheme(
            BuiThemeData theme, {
            required bool isDark,
          }) {
            return isDark ? theme.listItem.text : theme.listItem.textSelected;
          }

          Future<({Color regular, Color selected})> pumpWithTheme(
            BuiThemeData theme,
          ) async {
            Color? regular;
            Color? selected;

            await tester.pumpWidget(
              BuiApp(
                theme: theme,
                animationsEnabled: false,
                home: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 320,
                    child: BuiTreeView(
                      roots: _sampleRoots,
                      selectedId: 'dir_views',
                      rowHeight: 28,
                      indent: 22,
                      semanticLabel: 'Project Files',
                      onRename: (BuiTreeItem _, String _) {},
                      rowIconBuilder:
                          (
                            BuildContext context,
                            BuiTreeRowIconContext details,
                          ) {
                            if (details.item.id == 'root_src') {
                              regular = details.color;
                            } else if (details.item.id == 'dir_views') {
                              selected = details.color;
                            }
                            return SizedBox(
                              width: details.size,
                              height: details.size,
                            );
                          },
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(find.bySemanticsLabel('Project Files'), findsOneWidget);
            expect(find.bySemanticsLabel('src'), findsOneWidget);
            expect(find.bySemanticsLabel('views'), findsOneWidget);

            final selectedSem = tester.getSemantics(
              find.bySemanticsLabel('views'),
            );
            expect(selectedSem.flagsCollection.isSelected, ui.Tristate.isTrue);
            expect(selectedSem.flagsCollection.isExpanded, ui.Tristate.isTrue);

            return (regular: regular!, selected: selected!);
          }

          final darkTheme = BuiThemeData.dark();
          final lightTheme = BuiThemeData.light();
          final darkColors = await pumpWithTheme(darkTheme);
          final lightColors = await pumpWithTheme(lightTheme);

          expect(
            darkColors.regular,
            captureInkForTheme(darkTheme, isDark: true),
          );
          expect(
            darkColors.selected,
            captureInkForTheme(darkTheme, isDark: false),
          );
          expect(
            lightColors.regular,
            captureInkForTheme(lightTheme, isDark: true),
          );
          expect(
            lightColors.selected,
            captureInkForTheme(lightTheme, isDark: false),
          );
          expect(darkColors.regular, isNot(equals(lightColors.regular)));
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'indent 0 renders safely without errors and assertions reject invalid metrics',
      (WidgetTester tester) async {
        expect(
          () => BuiTreeView(roots: _sampleRoots, rowHeight: 0),
          throwsAssertionError,
        );
        expect(
          () => BuiTreeView(roots: _sampleRoots, rowHeight: -4),
          throwsAssertionError,
        );
        expect(
          () => BuiTreeView(roots: _sampleRoots, rowHeight: double.nan),
          throwsAssertionError,
        );
        expect(
          () => BuiTreeView(roots: _sampleRoots, rowHeight: double.infinity),
          throwsAssertionError,
        );
        expect(
          () => BuiTreeView(roots: _sampleRoots, indent: -1),
          throwsAssertionError,
        );
        expect(
          () => BuiTreeView(roots: _sampleRoots, indent: double.nan),
          throwsAssertionError,
        );
        expect(
          () => BuiTreeView(roots: _sampleRoots, indent: double.infinity),
          throwsAssertionError,
        );

        await tester.pumpWidget(
          const BuiApp(
            animationsEnabled: false,
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 300,
                child: BuiTreeView(
                  roots: _sampleRoots,
                  rowHeight: 24,
                  indent: 0,
                  columns: <BuiTreeColumn>[],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('chevron_root_src')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('sem_root_src')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
