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
import 'package:flutter_bui_panels/flutter_bui_panels.dart';
import 'package:flutter_bui_panels/layout_ops.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrapWorkspace({
  required Widget child,
  BuiThemeData? theme,
  BuiFocusMode focusMode = BuiFocusMode.blenderClassic,
  bool animationsEnabled = false,
  Size size = const Size(1200, 800),
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: BuiScope(
      theme: theme ?? BuiThemeData.dark(),
      focusMode: focusMode,
      animationsEnabled: animationsEnabled,
      child: Center(
        child: SizedBox(width: size.width, height: size.height, child: child),
      ),
    ),
  );
}

BuiPanelWorkspaceController _createIdeController({
  BuiNavigationMode navigationMode = BuiNavigationMode.docked,
  bool animationsEnabled = false,
  VoidCallback? onCustomMenuAction,
  bool Function()? editorCanClose,
}) {
  final doc = BuiLayoutBuilder.createDocument(
    root: BuiLayoutBuilder.row(
      id: 'root-split',
      weights: const <double>[0.25, 0.5, 0.25],
      children: <BuiLayoutSpec>[
        BuiLayoutBuilder.panel(
          id: 'left-panel',
          views: <BuiViewSpec>[
            BuiLayoutBuilder.view('explorer', id: 'explorer-1'),
            BuiLayoutBuilder.view('outline', id: 'outline-1'),
          ],
        ),
        BuiLayoutBuilder.stage(
          id: 'main-stage',
          child: BuiLayoutBuilder.panel(
            id: 'editor-panel',
            views: <BuiViewSpec>[
              BuiLayoutBuilder.view(
                'editor',
                id: 'editor-1',
                title: 'main.dart',
              ),
              BuiLayoutBuilder.view(
                'editor',
                id: 'editor-2',
                title: 'theme.dart',
              ),
            ],
          ),
        ),
        BuiLayoutBuilder.panel(
          id: 'right-panel',
          views: <BuiViewSpec>[
            BuiLayoutBuilder.view('inspector', id: 'inspector-1'),
          ],
        ),
      ],
    ),
  );

  final controller = BuiPanelWorkspaceController(
    types: <String, BuiPanelViewType>{
      'explorer': BuiPanelViewType(
        type: 'explorer',
        title: 'Explorer',
        icon: BuiIcons.fileFolder,
        rules: const BuiViewRules(allow: BuiPanelAllow(stage: false)),
        builder: (BuildContext ctx, BuiPanelViewHandle h) =>
            Center(child: Text('Body:${h.viewId}')),
      ),
      'outline': BuiPanelViewType(
        type: 'outline',
        title: 'Outline',
        icon: BuiIcons.outliner,
        builder: (BuildContext ctx, BuiPanelViewHandle h) =>
            Center(child: Text('Body:${h.viewId}')),
      ),
      'editor': BuiPanelViewType(
        type: 'editor',
        title: 'Editor',
        icon: BuiIcons.fileText,
        menuBuilder: onCustomMenuAction == null
            ? null
            : (BuiPanelViewInfo info) => <BuiPanelMenuEntry>[
                BuiPanelMenuItem(
                  id: 'custom-format',
                  label: 'Format Document',
                  onSelected: onCustomMenuAction,
                ),
              ],
        builder: (BuildContext ctx, BuiPanelViewHandle h) =>
            Center(child: Text('Body:${h.viewId}')),
      ),
      'inspector': BuiPanelViewType(
        type: 'inspector',
        title: 'Inspector',
        icon: BuiIcons.properties,
        rules: const BuiViewRules(
          allow: BuiPanelAllow(float: false, split: false),
        ),
        builder: (BuildContext ctx, BuiPanelViewHandle h) =>
            Center(child: Text('Body:${h.viewId}')),
      ),
    },
    options: BuiWorkspaceOptions(
      navigationMode: navigationMode,
      reducedMotion: !animationsEnabled,
      initialDocument: doc,
      defaultLayout: doc,
      undoToastDuration: const Duration(seconds: 5),
    ),
  );

  if (editorCanClose != null) {
    controller.setPrimaryCloseGuard('editor-1', editorCanClose);
  }
  return controller;
}

void main() {
  testWidgets('renders Blender Dark & Light themes with badges and icons', (
    WidgetTester tester,
  ) async {
    final controller = _createIdeController();
    addTearDown(controller.dispose);
    controller.setBadge('explorer-1', const BuiPanelBadge.text('3'));
    controller.setBadge('editor-1', const BuiPanelBadge.dot());

    await tester.pumpWidget(
      _wrapWorkspace(
        theme: BuiThemeData.dark(),
        child: BuiPanelWorkspace(controller: controller),
      ),
    );
    await tester.pump();

    expect(find.byKey(BuiPanelKeys.workspaceRoot), findsOneWidget);
    expect(find.text('Explorer'), findsOneWidget);
    expect(find.text('main.dart'), findsOneWidget);
    expect(find.text('Inspector'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.byKey(BuiPanelKeys.tabBadge('editor-1')), findsOneWidget);

    final darkBg = tester
        .widget<Container>(find.byKey(BuiPanelKeys.workspaceRoot))
        .color!;

    // Switch to Blender Light theme.
    await tester.pumpWidget(
      _wrapWorkspace(
        theme: BuiThemeData.light(),
        child: BuiPanelWorkspace(controller: controller),
      ),
    );
    await tester.pump();

    final lightBg = tester
        .widget<Container>(find.byKey(BuiPanelKeys.workspaceRoot))
        .color!;
    expect(lightBg, isNot(equals(darkBg)));
    expect(lightBg.computeLuminance(), greaterThan(darkBg.computeLuminance()));
  });

  testWidgets('switches tabs on click and reorders tabs via horizontal drag', (
    WidgetTester tester,
  ) async {
    final controller = _createIdeController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapWorkspace(child: BuiPanelWorkspace(controller: controller)),
    );
    await tester.pump();

    expect(find.text('Body:editor-1'), findsOneWidget);
    await tester.tap(find.byKey(BuiPanelKeys.tab('editor-2')));
    await tester.pump();

    expect(find.text('Body:editor-2'), findsOneWidget);
    expect(controller.focusedViewId, 'editor-2');

    // Wait past the double-click window before dragging the same tab.
    await tester.pump(const Duration(milliseconds: 400));

    // Drag editor-2 left across editor-1 inside the tab bar to reorder.
    final tab1Center = tester.getCenter(
      find.byKey(BuiPanelKeys.tab('editor-1')),
    );
    final tab2Center = tester.getCenter(
      find.byKey(BuiPanelKeys.tab('editor-2')),
    );
    final gesture = await tester.startGesture(tab2Center);
    await gesture.moveTo(Offset(tab1Center.dx - 15.0, tab2Center.dy));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    final editorPanel =
        findLayoutNode(controller.rawDocument.root, 'editor-panel')!
            as BuiPanelNode;
    expect(editorPanel.views, <String>['editor-2', 'editor-1']);
  });

  testWidgets(
    'split divider supports drag, Shift-snap, and double-click equalize',
    (WidgetTester tester) async {
      final controller = _createIdeController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWorkspace(child: BuiPanelWorkspace(controller: controller)),
      );
      await tester.pumpAndSettle();

      final dividerFinder = find.byKey(BuiPanelKeys.divider('root-split', 0));
      expect(dividerFinder, findsOneWidget);

      // 1. Plain drag moves divider right.
      final startCenter = tester.getCenter(dividerFinder);
      final drag1 = await tester.startGesture(startCenter);
      await drag1.moveBy(const Offset(120.0, 0.0));
      await tester.pump();
      await drag1.up();
      await tester.pump();

      var split = controller.rawDocument.root! as BuiSplitNode;
      expect(split.weights[0], greaterThan(0.32));

      // 2. Shift-snap drags to nearest quarter/third fraction (50%).
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      final afterFirst = tester.getCenter(dividerFinder);
      final workspaceRect = tester.getRect(
        find.byKey(BuiPanelKeys.workspaceRoot),
      );
      final dragSnap = await tester.startGesture(afterFirst);
      await dragSnap.moveTo(
        Offset(workspaceRect.left + workspaceRect.width * 0.49, afterFirst.dy),
      );
      await tester.pump();
      expect(find.text('50%'), findsOneWidget);
      await dragSnap.up();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      split = controller.rawDocument.root! as BuiSplitNode;
      expect(split.weights[0], closeTo(0.5, 0.02));

      // 3. Double-click divider equalizes all sibling weights.
      final eqPos = tester.getCenter(dividerFinder);
      await tester.tapAt(eqPos);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(eqPos);
      await tester.pump();

      split = controller.rawDocument.root! as BuiSplitNode;
      expect(split.weights[0], closeTo(1.0 / 3.0, 0.01));
      expect(split.weights[1], closeTo(1.0 / 3.0, 0.01));
      expect(split.weights[2], closeTo(1.0 / 3.0, 0.01));
    },
  );

  testWidgets(
    'tab drag-to-split shows preview overlay and splits target panel',
    (WidgetTester tester) async {
      final controller = _createIdeController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWorkspace(child: BuiPanelWorkspace(controller: controller)),
      );
      await tester.pumpAndSettle();

      final tab2Pos = tester.getCenter(
        find.byKey(BuiPanelKeys.tab('editor-2')),
      );
      final editorPanelRect = tester.getRect(
        find.byKey(BuiPanelKeys.panel('editor-panel')),
      );
      // Drag editor-2 to the bottom edge of editor-panel to split below.
      final dropPos = Offset(
        editorPanelRect.center.dx,
        editorPanelRect.bottom - 30.0,
      );

      final g = await tester.startGesture(tab2Pos);
      await g.moveTo(Offset(tab2Pos.dx, tab2Pos.dy + 60.0));
      await tester.pump();
      await g.moveTo(dropPos);
      await tester.pump();

      expect(find.byKey(BuiPanelKeys.dropSlot), findsOneWidget);
      expect(find.text('Split Bottom'), findsOneWidget);

      await g.up();
      await tester.pump();

      // editor-2 now occupies its own docked panel inside the stage split.
      expect(panelsOf(controller.rawDocument.root).length, 4);
      final panelOf2 = panelOfView(controller.rawDocument, 'editor-2');
      expect(panelOf2, isNotNull);
      expect(panelOf2!.id, isNot('editor-panel'));
    },
  );

  testWidgets('tab drag-to-float tears off panel and respects BuiPanelAllow', (
    WidgetTester tester,
  ) async {
    final controller = _createIdeController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapWorkspace(child: BuiPanelWorkspace(controller: controller)),
    );
    await tester.pumpAndSettle();

    // 1. Inspector has allow.float == false -> dragging outside must NOT float.
    final inspTab = tester.getCenter(
      find.byKey(BuiPanelKeys.tab('inspector-1')),
    );
    final blockedDrag = await tester.startGesture(inspTab);
    await blockedDrag.moveTo(const Offset(600.0, 400.0));
    await tester.pump();
    await blockedDrag.moveTo(const Offset(1350.0, 400.0));
    await tester.pump();
    await blockedDrag.up();
    await tester.pump();
    expect(controller.floatingPanels, isEmpty);

    // 2. Dragging editor-2 down into center of its own panel tears off to float.
    final tab2Pos = tester.getCenter(find.byKey(BuiPanelKeys.tab('editor-2')));
    final editorRect = tester.getRect(
      find.byKey(BuiPanelKeys.panel('editor-panel')),
    );
    final floatDrag = await tester.startGesture(tab2Pos);
    await floatDrag.moveTo(Offset(editorRect.center.dx, editorRect.center.dy));
    await tester.pump();
    expect(find.text('Float Panel'), findsOneWidget);
    await floatDrag.up();
    await tester.pump();

    expect(controller.floatingPanels.length, 1);
    expect(controller.floatingPanels.first.panel.selected, 'editor-2');
  });

  testWidgets(
    'floating panel supports move, 8-way resize, z-raise, and re-dock',
    (WidgetTester tester) async {
      final controller = _createIdeController();
      addTearDown(controller.dispose);

      controller.floatPanel(
        'editor-2',
        rect: const BuiPanelRect(x: 0.25, y: 0.20, w: 0.30, h: 0.30),
      );
      final floatId = controller.floatingPanels.first.panel.id;

      await tester.pumpWidget(
        _wrapWorkspace(child: BuiPanelWorkspace(controller: controller)),
      );
      await tester.pumpAndSettle();

      final initialRect = controller.floatingPanels.first.rect;

      // 1. Move floating panel by dragging its tab bar.
      final floatBar = tester.getCenter(
        find.byKey(BuiPanelKeys.tabBar(floatId)),
      );
      final moveGesture = await tester.startGesture(floatBar);
      await moveGesture.moveBy(const Offset(60.0, 40.0));
      await tester.pump();
      await moveGesture.up();
      await tester.pump();

      final movedRect = controller.floatingPanels.first.rect;
      expect(movedRect.x, greaterThan(initialRect.x));
      expect(movedRect.y, greaterThan(initialRect.y));

      // 2. Resize via SE corner handle.
      final beforeResize = controller.floatingPanels.first.rect;
      final seHandle = tester.getCenter(
        find.byKey(BuiPanelKeys.resizeHandle(floatId, 'se')),
      );
      final resizeGesture = await tester.startGesture(seHandle);
      await resizeGesture.moveBy(const Offset(80.0, 50.0));
      await tester.pump();
      await resizeGesture.up();
      await tester.pump();

      final afterResize = controller.floatingPanels.first.rect;
      expect(afterResize.w, greaterThan(beforeResize.w));
      expect(afterResize.h, greaterThan(beforeResize.h));

      // 3. Click-to-raise Z-order with a second floating panel.
      controller.floatPanel(
        'outline-1',
        rect: const BuiPanelRect(x: 0.05, y: 0.68, w: 0.28, h: 0.25),
      );
      await tester.pump();
      final secondFloatId = controller.floatingPanels.last.panel.id;
      expect(
        controller.floatingPanels.last.z,
        greaterThan(controller.floatingPanels.first.z),
      );
      // Tapping the first floating panel raises it above the second.
      await tester.tap(find.byKey(BuiPanelKeys.panelBody(floatId)));
      await tester.pump();
      final raisedFirst = controller.floatingPanels.firstWhere(
        (BuiFloatingPanel f) => f.panel.id == floatId,
      );
      final otherSecond = controller.floatingPanels.firstWhere(
        (BuiFloatingPanel f) => f.panel.id == secondFloatId,
      );
      expect(raisedFirst.z, greaterThan(otherSecond.z));
      // Re-dock second floating panel via quick dock button.
      await tester.tap(find.byKey(BuiPanelKeys.floatDockButton(secondFloatId)));
      await tester.pump();
      expect(controller.floatingPanels.length, 1);

      // 4. Drag floating panel title bar onto left-panel's tab bar to re-dock!
      final floatTabGrab =
          tester.getTopLeft(find.byKey(BuiPanelKeys.tab('editor-2'))) +
          const Offset(24.0, 14.0);
      final leftBarPos = tester.getCenter(
        find.byKey(BuiPanelKeys.tabBar('left-panel')),
      );
      final redock = await tester.startGesture(floatTabGrab);
      await redock.moveTo(leftBarPos);
      await tester.pump();
      expect(find.text('Add as Tab'), findsOneWidget);
      await redock.up();
      await tester.pump();

      expect(controller.floatingPanels, isEmpty);
      final leftPanel =
          findLayoutNode(controller.rawDocument.root, 'left-panel')!
              as BuiPanelNode;
      expect(leftPanel.views, contains('editor-2'));
    },
  );

  testWidgets(
    'overflow button and right-click open context menu with custom & built-in actions',
    (WidgetTester tester) async {
      var customActionRan = false;
      final controller = _createIdeController(
        onCustomMenuAction: () => customActionRan = true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWorkspace(child: BuiPanelWorkspace(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Open menu via `⋯` button on editor-panel.
      await tester.tap(find.byKey(BuiPanelKeys.menuButton('editor-panel')));
      await tester.pump();

      expect(find.text('Format Document'), findsOneWidget);
      expect(find.text('Maximize'), findsOneWidget);
      expect(find.text('Float'), findsOneWidget);
      expect(find.text('Hide'), findsOneWidget);

      // Trigger custom view menu entry.
      await tester.tap(find.text('Format Document'));
      await tester.pump();
      expect(customActionRan, isTrue);

      // Right-click left-panel tab bar to open menu and Hide it.
      final leftBar = tester.getCenter(
        find.byKey(BuiPanelKeys.tabBar('left-panel')),
      );
      final rightClick = await tester.startGesture(
        leftBar,
        buttons: kSecondaryMouseButton,
      );
      await rightClick.up();
      await tester.pump();

      expect(find.text('Hide'), findsOneWidget);
      await tester.tap(find.text('Hide'));
      await tester.pump();

      // Hidden panel appears in the Hidden Panels Tray and restores on click.
      expect(controller.hiddenPanels.length, 1);
      expect(find.byKey(BuiPanelKeys.hiddenTray), findsOneWidget);
      await tester.tap(find.byKey(BuiPanelKeys.hiddenRestore('left-panel')));
      await tester.pump();

      expect(controller.hiddenPanels, isEmpty);
      expect(
        findLayoutNode(controller.rawDocument.root, 'left-panel'),
        isNotNull,
      );
    },
  );

  testWidgets(
    'close guard shows dirty dot, blocks close, and undo toast restores closed tab',
    (WidgetTester tester) async {
      var allowClose = false;
      final controller = _createIdeController(editorCanClose: () => allowClose);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWorkspace(child: BuiPanelWorkspace(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Dirty indicator is visible for guarded editor-1.
      expect(find.byKey(BuiPanelKeys.tabDirty('editor-1')), findsOneWidget);

      // Attempt to close editor-1 -> blocked by guard.
      await tester.tap(find.byKey(BuiPanelKeys.tabClose('editor-1')));
      await tester.pump();
      expect(controller.rawDocument.views.containsKey('editor-1'), isTrue);
      expect(find.byKey(BuiPanelKeys.undoToast), findsNothing);

      // Allow close -> editor-1 closes and undo toast appears.
      allowClose = true;
      await tester.tap(find.byKey(BuiPanelKeys.tabClose('editor-1')));
      await tester.pump();
      expect(controller.rawDocument.views.containsKey('editor-1'), isFalse);
      expect(find.byKey(BuiPanelKeys.undoToast), findsOneWidget);
      expect(find.text('Closed "main.dart"'), findsOneWidget);

      // Click Undo -> restores editor-1 and dismisses toast (cancelling timer).
      await tester.tap(find.byKey(BuiPanelKeys.undoButton));
      await tester.pump();
      expect(controller.rawDocument.views.containsKey('editor-1'), isTrue);
      expect(find.byKey(BuiPanelKeys.undoToast), findsNothing);
    },
  );

  testWidgets(
    'supports Frame/Overview navigation and Free Camera pan & Ctrl+scroll zoom',
    (WidgetTester tester) async {
      final controller = _createIdeController(
        navigationMode: BuiNavigationMode.free,
        animationsEnabled: false,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWorkspace(
          animationsEnabled: false,
          child: BuiPanelWorkspace(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      // Double-click editor-panel tab bar to frame (maximize) it.
      final barPos = tester.getCenter(
        find.byKey(BuiPanelKeys.tabBar('editor-panel')),
      );
      await tester.tapAt(barPos);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(barPos);
      await tester.pump();

      expect(controller.framedNodeId, 'editor-panel');
      expect(controller.cameraRect.w, lessThan(0.9));

      // Overview returns camera to full unit rect; navigateBack restores frame.
      controller.overview();
      await tester.pump();
      expect(controller.framedNodeId, isNull);
      expect(controller.cameraRect.w, closeTo(1.0, 1e-4));

      controller.navigateBack();
      await tester.pump();
      expect(controller.framedNodeId, 'editor-panel');

      // Ctrl+scroll zooms camera in free mode.
      final beforeZoom = controller.cameraRect;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      final wsCenter = tester.getCenter(find.byKey(BuiPanelKeys.workspaceRoot));
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: wsCenter,
          scrollDelta: const Offset(0.0, -120.0),
        ),
      );
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(controller.cameraRect.w, lessThan(beforeZoom.w));

      // Middle-mouse drag pans camera in free mode.
      final beforePan = controller.cameraRect;
      final pan = await tester.startGesture(
        wsCenter,
        buttons: kMiddleMouseButton,
      );
      await pan.moveBy(const Offset(100.0, 0.0));
      await tester.pump();
      await pan.up();
      await tester.pump();
      expect(controller.cameraRect.x, isNot(closeTo(beforePan.x, 1e-4)));
    },
  );

  testWidgets(
    'declarative markup API builds rows, columns, stage, floating panels, and scopes',
    (WidgetTester tester) async {
      BuiPanelViewHandle? capturedHandle;

      await tester.pumpWidget(
        _wrapWorkspace(
          child: BuiPanelWorkspace.declarative(
            children: <BuiPanelLayoutElement>[
              BuiPanelRow(
                weights: const <double>[0.3, 0.7],
                children: <BuiPanelLayoutElement>[
                  BuiPanelPane(
                    id: 'nav',
                    views: const <BuiPanelView>[
                      BuiPanelView(
                        id: 'files',
                        title: 'Files',
                        icon: BuiIcons.fileFolder,
                        child: Center(child: Text('Files Body')),
                      ),
                    ],
                  ),
                  BuiPanelStage(
                    child: BuiPanelColumn(
                      children: <BuiPanelLayoutElement>[
                        BuiPanelPane(
                          id: 'code',
                          views: <BuiPanelView>[
                            BuiPanelView(
                              id: 'main',
                              title: 'main.dart',
                              badge: const BuiPanelBadge.text('NEW'),
                              builder:
                                  (BuildContext ctx, BuiPanelViewHandle h) {
                                    capturedHandle = BuiPanelViewScope.of(ctx);
                                    return Center(
                                      child: Text('Editor:${h.title}'),
                                    );
                                  },
                            ),
                          ],
                        ),
                        BuiPanelPane(
                          id: 'term',
                          views: const <BuiPanelView>[
                            BuiPanelView(
                              id: 'console',
                              title: 'Console',
                              child: Center(child: Text('Console Body')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            floating: <BuiPanelFloat>[
              BuiPanelFloat(
                rect: const BuiPanelRect(x: 0.62, y: 0.12, w: 0.30, h: 0.28),
                panel: BuiPanelPane(
                  id: 'notes-float',
                  views: const <BuiPanelView>[
                    BuiPanelView(
                      id: 'notes',
                      title: 'Notes',
                      child: Center(child: Text('Floating Notes')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Files Body'), findsOneWidget);
      expect(find.text('Editor:main.dart'), findsOneWidget);
      expect(find.text('Console Body'), findsOneWidget);
      expect(find.text('Floating Notes'), findsOneWidget);
      expect(find.text('NEW'), findsOneWidget);
      expect(capturedHandle, isNotNull);
      expect(capturedHandle!.viewId, 'main');
    },
  );

  testWidgets(
    'exposes rich Semantics and fullAccessible keyboard focus traversal',
    (WidgetTester tester) async {
      final semanticsHandle = tester.ensureSemantics();
      final controller = _createIdeController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapWorkspace(
          focusMode: BuiFocusMode.fullAccessible,
          child: BuiPanelWorkspace(controller: controller, autofocus: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Dockable panel workspace'), findsOneWidget);
      expect(find.bySemanticsLabel('Explorer tab'), findsOneWidget);
      expect(find.bySemanticsLabel('main.dart tab'), findsOneWidget);
      expect(find.bySemanticsLabel('Vertical split divider'), findsNWidgets(2));
      expect(find.bySemanticsLabel('Panel options menu'), findsNWidgets(3));

      // Keyboard shortcut F6 cycles panel focus.
      final initialFocused = controller.focusedPanelId;
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      expect(controller.focusedPanelId, isNot(equals(initialFocused)));

      semanticsHandle.dispose();
    },
  );

  testWidgets(
    'BuiDeclarativePanelWorkspace parent rebuilds update metadata and children without FlutterError',
    (WidgetTester tester) async {
      var counter = 0;
      late StateSetter rebuildParent;

      await tester.pumpWidget(
        _wrapWorkspace(
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              rebuildParent = setState;
              return BuiPanelWorkspace.declarative(
                children: <BuiPanelLayoutElement>[
                  BuiPanelRow(
                    weights: const <double>[1.0, 2.0],
                    children: <BuiPanelLayoutElement>[
                      BuiPanelPane(
                        id: 'left',
                        views: <BuiPanelView>[
                          BuiPanelView(
                            id: 'files',
                            title: 'Files ($counter)',
                            badge: counter == 0
                                ? null
                                : BuiPanelBadge.text('$counter'),
                            child: Center(child: Text('Body $counter')),
                          ),
                        ],
                      ),
                      BuiPanelStage(
                        child: BuiPanelPane(
                          id: 'docs',
                          views: <BuiPanelView>[
                            BuiPanelView(
                              id: 'main',
                              title: 'main.dart',
                              builder: (BuildContext _, BuiPanelViewHandle _) =>
                                  Center(child: Text('Builder $counter')),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Files (0)'), findsOneWidget);
      expect(find.text('Body 0'), findsOneWidget);
      expect(find.text('Builder 0'), findsOneWidget);

      // Rebuild parent multiple times with updated title, badge, and child.
      rebuildParent(() => counter = 1);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Files (1)'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Body 1'), findsOneWidget);
      expect(find.text('Builder 1'), findsOneWidget);

      rebuildParent(() => counter = 2);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Files (2)'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Body 2'), findsOneWidget);
    },
  );

  testWidgets(
    'BuiPanelWorkspace accepts custom keymap in initState and didUpdateWidget without FlutterError',
    (WidgetTester tester) async {
      final controller = _createIdeController();
      addTearDown(controller.dispose);

      var customKeymap = BuiPanelsKeymap.defaults().rebind(
        BuiPanelCommand.panelFloat,
        'Mod+Shift+F',
      );
      late StateSetter rebuildParent;

      await tester.pumpWidget(
        _wrapWorkspace(
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              rebuildParent = setState;
              return BuiPanelWorkspace(
                controller: controller,
                keymap: customKeymap,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        controller.keymap.bindingFor(BuiPanelCommand.panelFloat),
        'Mod+Shift+F',
      );

      // Update keymap via parent rebuild (didUpdateWidget).
      rebuildParent(() {
        customKeymap = customKeymap.rebind(
          BuiPanelCommand.panelHide,
          'Mod+Shift+H',
        );
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        controller.keymap.bindingFor(BuiPanelCommand.panelHide),
        'Mod+Shift+H',
      );
    },
  );

  testWidgets('BuiFreeNavGestureOverlay renders marquee and snap preview', (
    WidgetTester tester,
  ) async {
    final palette = BuiPanelPalette.fromTheme(BuiThemeData.dark());

    // Idle state collapses to SizedBox.shrink.
    await tester.pumpWidget(
      _wrapWorkspace(
        child: BuiFreeNavGestureOverlay(
          marquee: null,
          snapPreview: null,
          palette: palette,
        ),
      ),
    );
    expect(find.byKey(BuiPanelKeys.marquee), findsNothing);

    // Active marquee + snap preview renders marquee box cleanly.
    await tester.pumpWidget(
      _wrapWorkspace(
        child: BuiFreeNavGestureOverlay(
          marquee: const BuiPanelRect(x: 40, y: 50, w: 220, h: 140),
          snapPreview: const BuiPanelRect(x: 20, y: 20, w: 400, h: 300),
          palette: palette,
        ),
      ),
    );
    expect(find.byKey(BuiPanelKeys.marquee), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'BuiFloatingResizeHandles mounts all 8 handles and fires onResizeStart',
    (WidgetTester tester) async {
      final started = <(String, BuiResizeDirection)>[];

      await tester.pumpWidget(
        _wrapWorkspace(
          child: Center(
            child: SizedBox(
              width: 300,
              height: 200,
              child: BuiFloatingResizeHandles(
                panelId: 'float-1',
                onResizeStart:
                    (String id, BuiResizeDirection dir, PointerDownEvent _) {
                      started.add((id, dir));
                    },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final panelRect = tester.getRect(find.byType(BuiFloatingResizeHandles));
      for (final BuiResizeDirection dir in BuiResizeDirection.values) {
        final handleFinder = find.byKey(
          BuiPanelKeys.resizeHandle('float-1', dir.code),
        );
        expect(handleFinder, findsOneWidget);
        final center = tester.getCenter(handleFinder);
        final hitPoint = Offset(
          center.dx.clamp(panelRect.left + 1.0, panelRect.right - 1.0),
          center.dy.clamp(panelRect.top + 1.0, panelRect.bottom - 1.0),
        );
        final gesture = await tester.startGesture(
          hitPoint,
          kind: PointerDeviceKind.mouse,
          buttons: kPrimaryMouseButton,
        );
        await gesture.up();
      }

      expect(started.length, BuiResizeDirection.values.length);
      expect(
        started.map(((String, BuiResizeDirection) e) => e.$2).toSet(),
        BuiResizeDirection.values.toSet(),
      );
    },
  );

  testWidgets(
    'BuiPanelShortcutsOverlay renders bindings and dismisses on backdrop tap',
    (WidgetTester tester) async {
      final controller = _createIdeController(
        navigationMode: BuiNavigationMode.free,
      );
      addTearDown(controller.dispose);
      final palette = BuiPanelPalette.fromTheme(BuiThemeData.dark());
      var dismissed = false;

      await tester.pumpWidget(
        _wrapWorkspace(
          child: BuiPanelShortcutsOverlay(
            controller: controller,
            palette: palette,
            onDismiss: () => dismissed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(BuiPanelKeys.shortcutsOverlay), findsOneWidget);
      expect(find.text('Keyboard'), findsOneWidget);
      expect(find.text('Pointer & Camera'), findsOneWidget);
      expect(find.text('Pan camera'), findsOneWidget);

      // Tapping outside the modal card dismisses the overlay.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(dismissed, isTrue);
    },
  );

  testWidgets('BuiHiddenPanelsTray renders hidden panels and restores on tap', (
    WidgetTester tester,
  ) async {
    final controller = _createIdeController();
    addTearDown(controller.dispose);
    final palette = BuiPanelPalette.fromTheme(BuiThemeData.dark());

    await tester.pumpWidget(
      _wrapWorkspace(
        child: ListenableBuilder(
          listenable: controller,
          builder: (BuildContext _, Widget? _) =>
              BuiHiddenPanelsTray(controller: controller, palette: palette),
        ),
      ),
    );
    expect(find.byKey(BuiPanelKeys.hiddenTray), findsNothing);

    controller.hidePanel('left-panel');
    await tester.pumpAndSettle();
    expect(find.byKey(BuiPanelKeys.hiddenTray), findsOneWidget);
    expect(
      find.byKey(BuiPanelKeys.hiddenRestore('left-panel')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(BuiPanelKeys.hiddenRestore('left-panel')));
    await tester.pumpAndSettle();
    expect(controller.hiddenPanels, isEmpty);
    expect(find.byKey(BuiPanelKeys.hiddenTray), findsNothing);
  });

  testWidgets(
    'BuiPanelUndoToast displays closed view title and fires undo and dismiss',
    (WidgetTester tester) async {
      final palette = BuiPanelPalette.fromTheme(BuiThemeData.dark());
      var undone = false;
      var dismissed = false;

      await tester.pumpWidget(
        _wrapWorkspace(
          child: BuiPanelUndoToast(
            toast: const BuiUndoToastState(viewId: 'v1', title: 'shader.glsl'),
            palette: palette,
            shortcutHint: 'Ctrl+Shift+T',
            onUndo: () => undone = true,
            onDismiss: () => dismissed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(BuiPanelKeys.undoToast), findsOneWidget);
      expect(find.text('Closed "shader.glsl"'), findsOneWidget);
      expect(find.text('Ctrl+Shift+T'), findsOneWidget);

      await tester.tap(find.byKey(BuiPanelKeys.undoButton));
      await tester.pump();
      expect(undone, isTrue);

      await tester.tap(find.bySemanticsLabel('Dismiss undo notification'));
      await tester.pump();
      expect(dismissed, isTrue);
    },
  );
}
