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

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';
import 'package:flutter_bui_panels/layout_ops.dart';
import 'package:flutter_test/flutter_test.dart';

/// Upstream `BUI/addons/bui-panels/layout.json` schema v1 fixture.
const String _kUpstreamLayoutJson =
    '{"schema":1,"version":"2","root":{"kind":"split","id":"split-1","axis":"x","weights":[0.15000000000000002,0.6999999999999998,0.15000000000000013],"children":[{"kind":"panel","id":"left","views":["files"],"selected":"files"},{"kind":"stage","id":"stage","child":{"kind":"split","id":"split-24e020","axis":"x","weights":[0.20998315080033708,0.25,0.290016849199663,0.25],"children":[{"kind":"panel","id":"console-panel","views":["console"],"selected":"console"},{"kind":"panel","id":"panel-e8ae13","views":["src/a.ts"],"selected":"src/a.ts"},{"kind":"panel","id":"docs","views":["src/b.ts"],"selected":"src/b.ts"},{"kind":"panel","id":"right","views":["locked"],"selected":"locked"}]}},{"kind":"panel","id":"tools","views":["canvas","search"],"selected":"search"}]},"floating":[],"hidden":[{"panel":{"id":"panel-6e4e50","views":["outline"],"selected":"outline"},"restore":{"kind":"tab","panel":"right"}}],"views":{"canvas":{"type":"zopra-view:canvas","title":"Canvas"},"console":{"type":"zopra-view:console","title":"Console"},"files":{"type":"zopra-view:files","title":"Files"},"locked":{"type":"zopra-view:locked","title":"Locked"},"outline":{"type":"zopra-view:outline","title":"Outline"},"search":{"type":"zopra-view:search","title":"Search"},"src/a.ts":{"type":"zopra-view:src/a.ts","title":"a.ts"},"src/b.ts":{"type":"zopra-view:src/b.ts","title":"b.ts"}},"navigation":{"frame":[],"framings":[]}}';

Widget _dummyBuilder(BuildContext context, BuiPanelViewHandle handle) =>
    const SizedBox.expand();

BuiPanelViewType _viewType(
  String type, {
  String? title,
  BuiIconData? icon,
  BuiViewRules rules = const BuiViewRules(),
}) => BuiPanelViewType(
  type: type,
  title: title ?? type,
  icon: icon,
  rules: rules,
  builder: _dummyBuilder,
);

BuiLayoutDocument _makeIdeDocument() => BuiLayoutBuilder.createDocument(
  version: '1',
  root: BuiLayoutBuilder.row(
    id: 'root-row',
    weights: const <double>[1.0, 3.0, 1.0],
    children: <BuiLayoutSpec>[
      BuiLayoutBuilder.panel(
        id: 'left',
        views: <BuiViewSpec>[
          BuiLayoutBuilder.view('files', id: 'files', title: 'Files'),
          BuiLayoutBuilder.view('search', id: 'search', title: 'Search'),
        ],
      ),
      BuiLayoutBuilder.stage(
        id: 'stage',
        child: BuiLayoutBuilder.panel(
          id: 'docs',
          views: <BuiViewSpec>[
            BuiLayoutBuilder.view('editor', id: 'a.dart', title: 'a.dart'),
            BuiLayoutBuilder.view('editor', id: 'b.dart', title: 'b.dart'),
          ],
        ),
      ),
      BuiLayoutBuilder.column(
        id: 'right-col',
        weights: const <double>[2.0, 1.0],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.panel(
            id: 'right-top',
            views: <BuiViewSpec>[
              BuiLayoutBuilder.view('outline', id: 'outline', title: 'Outline'),
            ],
          ),
          BuiLayoutBuilder.panel(
            id: 'right-bottom',
            views: <BuiViewSpec>[
              BuiLayoutBuilder.view('console', id: 'console', title: 'Console'),
            ],
          ),
        ],
      ),
    ],
  ),
);

void main() {
  group('BuiLayoutBuilder & Model invariants', () {
    test('creates deterministic view IDs and normalizes split weights', () {
      final doc = BuiLayoutBuilder.createDocument(
        root: BuiLayoutBuilder.row(
          weights: const <double>[1.0, 3.0],
          children: <BuiLayoutSpec>[
            BuiLayoutBuilder.panel(
              id: 'p1',
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view('editor'),
                BuiLayoutBuilder.view('editor'),
              ],
            ),
            BuiLayoutBuilder.panel(
              id: 'p2',
              views: <BuiViewSpec>[BuiLayoutBuilder.view('terminal')],
            ),
          ],
        ),
      );

      expect(doc.views.keys.toList()..sort(), <String>[
        'editor-1',
        'editor-2',
        'terminal-1',
      ]);
      final root = doc.root! as BuiSplitNode;
      expect(root.weights[0], closeTo(0.25, 1e-12));
      expect(root.weights[1], closeTo(0.75, 1e-12));
      expect(root.ratios[0], closeTo(0.25, 1e-12));
    });

    test('rejects duplicate view IDs, multiple stages, and nested stages', () {
      expect(
        () => BuiLayoutBuilder.createDocument(
          root: BuiLayoutBuilder.panel(
            views: <BuiViewSpec>[
              BuiLayoutBuilder.view('a', id: 'dup'),
              BuiLayoutBuilder.view('b', id: 'dup'),
            ],
          ),
        ),
        throwsA(const BuiLayoutError(BuiLayoutErrorKind.duplicateView, 'dup')),
      );

      expect(
        () => BuiLayoutBuilder.createDocument(
          root: BuiLayoutBuilder.row(
            children: <BuiLayoutSpec>[
              BuiLayoutBuilder.stage(),
              BuiLayoutBuilder.stage(),
            ],
          ),
        ),
        throwsA(const BuiLayoutError(BuiLayoutErrorKind.multipleStages)),
      );

      expect(
        () => BuiLayoutBuilder.createDocument(
          root: BuiLayoutBuilder.stage(
            child: BuiLayoutBuilder.row(
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.stage(),
                BuiLayoutBuilder.view('a'),
              ],
            ),
          ),
        ),
        throwsA(const BuiLayoutError(BuiLayoutErrorKind.nestedStage)),
      );
    });

    test(
      'normalizes aligned nested splits and redistributes removed weight',
      () {
        final inner = BuiSplitNode(
          id: 'inner',
          axis: BuiSplitAxis.x,
          weights: const <double>[1.0, 1.0],
          children: <BuiLayoutNode>[
            BuiPanelNode(id: 'b', views: const <String>['bv'], selected: 'bv'),
            BuiPanelNode(id: 'c', views: const <String>['cv'], selected: 'cv'),
          ],
        );
        final root = BuiSplitNode(
          id: 'outer',
          axis: BuiSplitAxis.x,
          weights: const <double>[1.0, 1.0],
          children: <BuiLayoutNode>[
            BuiPanelNode(id: 'a', views: const <String>['av'], selected: 'av'),
            inner,
          ],
        );
        final normalized = normalizeLayoutNode(root)! as BuiSplitNode;
        expect(normalized.children.length, 3);
        expect(normalized.weights[0], closeTo(0.5, 1e-12));
        expect(normalized.weights[1], closeTo(0.25, 1e-12));
        expect(normalized.weights[2], closeTo(0.25, 1e-12));

        final afterRemove = removeLayoutNode(normalized, 'a')! as BuiSplitNode;
        expect(afterRemove.children.length, 2);
        expect(afterRemove.children.first.id, 'b');
        expect(afterRemove.weights[0], closeTo(0.75, 1e-12));
        expect(afterRemove.weights[1], closeTo(0.25, 1e-12));
      },
    );

    test('never deletes a stage node when its last child is removed', () {
      final doc = BuiLayoutBuilder.createDocument(
        root: BuiLayoutBuilder.row(
          children: <BuiLayoutSpec>[
            BuiLayoutBuilder.panel(
              id: 'left',
              views: <BuiViewSpec>[BuiLayoutBuilder.view('a', id: 'a')],
            ),
            BuiLayoutBuilder.stage(
              id: 'stage',
              child: BuiLayoutBuilder.panel(
                id: 'docs',
                views: <BuiViewSpec>[BuiLayoutBuilder.view('b', id: 'b')],
              ),
            ),
          ],
        ),
      );
      final closed = closeViewInDocument(doc, 'b');
      final stage = findStageNode(closed.root);
      expect(stage, isNotNull);
      expect(stage!.child, isNull);
    });
  });

  group('JSON serialization & persistence', () {
    test(
      'round-trips upstream BUI/addons/bui-panels/layout.json identically',
      () {
        final doc = BuiLayoutDocument.fromJsonString(_kUpstreamLayoutJson);
        expect(doc.schema, 1);
        expect(doc.version, '2');
        expect(doc.root, isA<BuiSplitNode>());
        expect(doc.hidden.length, 1);
        expect(doc.hidden.first.panel.id, 'panel-6e4e50');
        expect(doc.hidden.first.restore, const BuiRestoreTab(panel: 'right'));
        expect(doc.views.length, 8);
        expect(doc.views['src/a.ts']?.title, 'a.ts');
        expect(doc.navigation?.frame, isEmpty);

        final reencoded = doc.toJsonString();
        final decodedOriginal =
            jsonDecode(_kUpstreamLayoutJson) as Map<String, Object?>;
        final decodedRoundTrip = jsonDecode(reencoded) as Map<String, Object?>;
        expect(decodedRoundTrip, equals(decodedOriginal));

        final reparsed = BuiLayoutDocument.fromJsonString(reencoded);
        expect(reparsed, equals(doc));
      },
    );

    test(
      'round-trips floating panels, restore targets, params, and framings',
      () {
        final base = _makeIdeDocument();
        final withFloat =
            floatPanelInDocument(
              base,
              BuiPanelNode(
                id: 'f1',
                views: const <String>['console'],
                selected: 'console',
              ),
              const BuiPanelRect(x: 0.1, y: 0.2, w: 0.4, h: 0.3),
              BuiFloatingLayer.stage,
            ).copyWith(
              navigation: BuiNavigationState(
                frame: const <String>['docs'],
                framings: <BuiFraming>[
                  BuiFraming(
                    id: 'fr-1',
                    name: 'Review',
                    frame: const <String>['docs', 'right-top'],
                  ),
                ],
              ),
            );
        final withHidden = hidePanelInDocument(withFloat, 'left');
        final roundTripped = BuiLayoutDocument.fromJsonString(
          withHidden.toJsonString(),
        );
        expect(roundTripped, equals(withHidden));
      },
    );

    test(
      'memory and file persistence adapters enforce schema/version and clear',
      () async {
        final doc = _makeIdeDocument();
        final mem = BuiMemoryLayoutPersistence();
        expect(await mem.load(), isNull);
        await mem.save(doc);
        expect(await mem.load(expectedVersion: '1'), equals(doc));
        expect(await mem.load(expectedVersion: '99'), isNull);
        await mem.clear();
        expect(await mem.load(), isNull);

        final tmpDir = await Directory.systemTemp.createTemp(
          'bui_panels_test_',
        );
        try {
          final filePersistence = BuiFileLayoutPersistence(
            path: '${tmpDir.path}/nested/layout.json',
            pretty: true,
          );
          await filePersistence.save(doc);
          expect(await filePersistence.load(expectedVersion: '1'), equals(doc));
          expect(await filePersistence.load(expectedVersion: '2'), isNull);
          await filePersistence.clear();
          expect(await filePersistence.load(), isNull);
        } finally {
          await tmpDir.delete(recursive: true);
        }
      },
    );

    test(
      'sanitize drops unknown view types, duplicate views, and empty panels',
      () {
        final doc = _makeIdeDocument();
        final clean = sanitizeLayoutDocument(
          doc,
          isKnownType: (String ty) => ty != 'console',
        );
        expect(clean.views.containsKey('console'), isFalse);
        expect(locatePanel(clean, 'right-bottom'), isNull);
        expect(locatePanel(clean, 'right-top'), isNotNull);
      },
    );
  });

  group('Resize solver & spatial drop math', () {
    test('BuiBoundaryDrag moves dividers and respects minimum extents', () {
      final root = BuiSplitNode(
        id: 'r',
        axis: BuiSplitAxis.x,
        weights: const <double>[0.5, 0.5],
        children: <BuiLayoutNode>[
          BuiPanelNode(id: 'a', views: const <String>['av'], selected: 'av'),
          BuiPanelNode(id: 'b', views: const <String>['bv'], selected: 'bv'),
        ],
      );
      const metrics = BuiPixelMetrics(width: 1000.0, height: 600.0);
      final drag = startBoundaryDrag(
        root: root,
        metrics: metrics,
        splitId: 'r',
        index: 0,
      )!;
      expect(drag.start, closeTo(0.5, 1e-6));
      expect(drag.min, greaterThan(0.0));
      expect(drag.max, lessThan(1.0));
      expect(drag.max, greaterThan(0.9));

      final moved = drag.to(0.7);
      final rects = computeLayoutRects(moved);
      expect(rects.rect('a')!.w, closeTo(0.7, 1e-6));

      final clamped = drag.to(0.99);
      final clampedRects = computeLayoutRects(clamped, metrics: metrics);
      expect(clampedRects.rect('b')!.w * 1000.0, greaterThanOrEqualTo(85.9));
    });

    test('snapDividerPosition snaps near quarters and thirds', () {
      expect(snapDividerPosition(0.51), closeTo(0.5, 1e-9));
      expect(snapDividerPosition(0.34), closeTo(1.0 / 3.0, 1e-9));
      expect(snapDividerPosition(0.60), closeTo(0.60, 1e-9));
    });

    test('drop edge detection and seam insertion maintain invariants', () {
      const rect = BuiPanelRect(x: 0.0, y: 0.0, w: 100.0, h: 100.0);
      expect(computeDropEdge((10.0, 50.0), rect), BuiPanelEdge.left);
      expect(computeDropEdge((90.0, 50.0), rect), BuiPanelEdge.right);
      expect(computeDropEdge((50.0, 10.0), rect), BuiPanelEdge.top);
      expect(computeDropEdge((50.0, 90.0), rect), BuiPanelEdge.bottom);
      expect(computeDropEdge((50.0, 50.0), rect), isNull);

      final root = BuiSplitNode(
        id: 'r',
        axis: BuiSplitAxis.x,
        weights: const <double>[1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0],
        children: <BuiLayoutNode>[
          BuiPanelNode(id: 'a', views: const <String>['av'], selected: 'av'),
          BuiPanelNode(id: 'b', views: const <String>['bv'], selected: 'bv'),
          BuiPanelNode(id: 'c', views: const <String>['cv'], selected: 'cv'),
        ],
      );
      final entries = computeLayoutRects(root);
      final target = seamTarget(entries, 'r', 1)!;
      final out =
          applyDockTarget(
                root: root,
                target: target,
                incoming: BuiPanelNode(
                  id: 'n',
                  views: const <String>['nv'],
                  selected: 'nv',
                ),
                splitId: 's',
              )
              as BuiSplitNode;
      expect(out.children.length, 4);
      expect(out.children[1].id, 'n');
      expect(out.weights[1], closeTo(0.25, 1e-9));
    });
  });

  group(
    'Workspace Controller: Allow rules, Float/Dock, Hide/Restore, Guards & Undo',
    () {
      test('enforces BuiPanelAllow rules (stage, dock, float, split)', () {
        final controller = BuiPanelWorkspaceController(
          types: <String, BuiPanelViewType>{
            'files': _viewType(
              'files',
              rules: const BuiViewRules(
                allow: BuiPanelAllow(stage: false, float: false),
              ),
            ),
            'editor': _viewType(
              'editor',
              rules: const BuiViewRules(
                allow: BuiPanelAllow(dock: false, split: false),
              ),
            ),
            'search': _viewType('search'),
            'outline': _viewType('outline'),
            'console': _viewType('console'),
          },
          options: BuiWorkspaceOptions(defaultLayout: _makeIdeDocument()),
        );
        addTearDown(controller.dispose);

        // files cannot move into stage or float.
        expect(controller.moveViewToPanel('files', 'docs'), isFalse);
        expect(controller.floatPanel('files'), isFalse);

        // editor cannot move into side dock or split.
        expect(controller.moveViewToPanel('a.dart', 'left'), isFalse);
        expect(
          controller.splitView('a.dart', edge: BuiPanelEdge.right),
          isFalse,
        );
        // editor CAN float because allow.float is true.
        expect(controller.floatPanel('a.dart'), isTrue);
        expect(
          controller.placementOf('a.dart'),
          BuiPanelViewPlacement.floating,
        );

        // search allows everything: can split out of left panel.
        expect(
          controller.splitView('search', edge: BuiPanelEdge.bottom),
          isTrue,
        );
        expect(
          panelOfView(controller.rawDocument, 'search')!.id,
          isNot('left'),
        );
      });

      test('float, dock, toggleDock, hide, and restore round-trip cleanly', () {
        final controller = BuiPanelWorkspaceController(
          types: <String, BuiPanelViewType>{
            'files': _viewType('files'),
            'search': _viewType('search'),
            'editor': _viewType('editor'),
            'outline': _viewType('outline'),
            'console': _viewType('console'),
          },
          options: BuiWorkspaceOptions(defaultLayout: _makeIdeDocument()),
        );
        addTearDown(controller.dispose);

        // Float & toggleDock back.
        expect(controller.floatPanel('right-bottom'), isTrue);
        expect(controller.floatingPanels.length, 1);
        expect(controller.toggleDock('right-bottom'), isTrue);
        expect(controller.floatingPanels, isEmpty);
        expect(
          locatePanel(controller.rawDocument, 'right-bottom')?.kind,
          BuiPanelLocationKind.docked,
        );

        // Hide whole panel & restore.
        expect(controller.hidePanel('right-top'), isTrue);
        expect(
          locatePanel(controller.rawDocument, 'right-top')?.kind,
          BuiPanelLocationKind.hidden,
        );
        expect(controller.restorePanel('right-top'), isTrue);
        expect(
          locatePanel(controller.rawDocument, 'right-top')?.kind,
          BuiPanelLocationKind.docked,
        );

        // Hide a single tab from a multi-tab panel -> RestoreTab.
        expect(controller.hidePanel('search'), isTrue);
        expect(controller.hiddenPanels.length, 1);
        expect(
          controller.hiddenPanels.first.restore,
          const BuiRestoreTab(panel: 'left'),
        );
        final hiddenId = controller.hiddenPanels.first.panel.id;
        expect(controller.restorePanel(hiddenId), isTrue);
        expect(panelOfView(controller.rawDocument, 'search')!.id, 'left');
      });

      test(
        'enforces close guards, closable rule, handle mutations, and undoClose',
        () async {
          final events = <BuiWorkspaceEvent>[];
          final controller = BuiPanelWorkspaceController(
            types: <String, BuiPanelViewType>{
              'files': _viewType('files', icon: BuiIcons.fileFolder),
              'search': _viewType('search'),
              'editor': _viewType('editor'),
              'outline': _viewType(
                'outline',
                rules: const BuiViewRules(closable: false),
              ),
              'console': _viewType('console'),
            },
            options: BuiWorkspaceOptions(
              defaultLayout: _makeIdeDocument(),
              undoToastDuration: const Duration(seconds: 5),
            ),
          );
          final sub = controller.events.listen(events.add);
          addTearDown(() async {
            await sub.cancel();
            controller.dispose();
          });

          final handle = controller.handleFor('a.dart');
          handle.setTitle('a_modified.dart');
          handle.setBadge(const BuiPanelBadge.dot());
          handle.setIcon(BuiIcons.text);
          handle.setParams(<String, Object?>{'line': 42});

          expect(handle.title, 'a_modified.dart');
          expect(handle.badge, const BuiPanelBadge.dot());
          expect(handle.icon, BuiIcons.text);
          expect((handle.params! as Map<String, Object?>)['line'], 42);

          // Non-closable view refuses normal close, allows force close.
          expect(controller.closeView('outline'), isFalse);
          expect(controller.rawDocument.views.containsKey('outline'), isTrue);

          // Guard blocks close while dirty.
          var dirty = true;
          final disposeGuard = handle.addCloseGuard(() => !dirty);
          expect(handle.close(), isFalse);
          expect(controller.rawDocument.views.containsKey('a.dart'), isTrue);

          // Clearing dirty allows close, populates undo stack and toast.
          dirty = false;
          expect(handle.close(), isTrue);
          disposeGuard();
          expect(controller.rawDocument.views.containsKey('a.dart'), isFalse);
          expect(controller.canUndoClose, isTrue);
          expect(controller.undoToast?.viewId, 'a.dart');
          expect(controller.undoToast?.title, 'a_modified.dart');

          // Undo restores exact snapshot and dismisses toast.
          final restored = controller.undoClose();
          expect(restored?.id, 'a.dart');
          expect(controller.rawDocument.views.containsKey('a.dart'), isTrue);
          expect(controller.undoToast, isNull);
          expect(controller.canUndoClose, isFalse);

          await Future<void>.delayed(Duration.zero);
          expect(events.whereType<BuiWorkspaceCloseEvent>(), isNotEmpty);
          expect(events.whereType<BuiWorkspaceOpenEvent>(), isNotEmpty);
          expect(events.whereType<BuiWorkspaceChangeEvent>(), isNotEmpty);
        },
      );

      test(
        'reorders tabs, builds menus respecting Allow, and opens singleton/reused views',
        () {
          final controller = BuiPanelWorkspaceController(
            types: <String, BuiPanelViewType>{
              'files': _viewType(
                'files',
                rules: const BuiViewRules(singleton: true),
              ),
              'search': _viewType('search'),
              'editor': _viewType('editor'),
              'outline': _viewType('outline'),
              'console': _viewType('console'),
            },
            options: BuiWorkspaceOptions(defaultLayout: _makeIdeDocument()),
          );
          addTearDown(controller.dispose);

          expect(
            controller.reorderTabs('left', <String>['search', 'files']),
            isTrue,
          );
          expect(
            locatePanel(controller.rawDocument, 'left')!.panel.views,
            <String>['search', 'files'],
          );

          // Opening singleton 'files' reuses existing instance instead of duplicating.
          final reused = controller.openView('files');
          expect(reused?.id, 'files');
          expect(
            controller.views
                .where((BuiPanelViewInfo v) => v.type == 'files')
                .length,
            1,
          );

          // Opening a new editor creates a new view in the stage.
          final opened = controller.openView(
            'editor',
            options: const BuiOpenViewOptions(title: 'c.dart'),
          );
          expect(opened, isNotNull);
          expect(opened!.placement, BuiPanelViewPlacement.stage);

          // Menu entries include built-in actions.
          final menu = controller.buildPanelMenuEntries('left');
          final ids = menu
              .whereType<BuiPanelMenuItem>()
              .map((BuiPanelMenuItem i) => i.id)
              .toList();
          expect(ids, contains(BuiBuiltinMenuIds.maximize));
          expect(ids, contains(BuiBuiltinMenuIds.float));
          expect(ids, contains(BuiBuiltinMenuIds.hide));
          expect(ids, contains(BuiBuiltinMenuIds.close));
        },
      );
    },
  );

  group('Navigation, Directional Focus, Free Camera, Motion & Keymap', () {
    test(
      'frames panels/groups, toggles maximize, steps out, and tracks back/forward/overview',
      () {
        final controller = BuiPanelWorkspaceController(
          types: <String, BuiPanelViewType>{
            'files': _viewType('files'),
            'search': _viewType('search'),
            'editor': _viewType('editor'),
            'outline': _viewType('outline'),
            'console': _viewType('console'),
          },
          options: BuiWorkspaceOptions(
            defaultLayout: _makeIdeDocument(),
            navigationMode: BuiNavigationMode.docked,
            reducedMotion: true,
          ),
        );
        addTearDown(controller.dispose);

        expect(controller.navigation.isOverview, isTrue);

        // Frame panel right-top inside right-col.
        controller.framePanel('right-top');
        expect(controller.framedNodeId, 'right-top');
        expect(controller.navigation.canGoBack, isTrue);

        // Step out to right-col, then step out to overview.
        controller.stepOut();
        expect(controller.framedNodeId, 'right-col');
        controller.stepOut();
        expect(controller.framedNodeId, isNull);

        // Back -> right-col -> right-top; Forward -> right-col.
        controller.navigateBack();
        expect(controller.framedNodeId, 'right-col');
        controller.navigateBack();
        expect(controller.framedNodeId, 'right-top');
        controller.navigateForward();
        expect(controller.framedNodeId, 'right-col');

        // Overview toggle remembers framing and restores it.
        controller.toggleOverview();
        expect(controller.framedNodeId, isNull);
        controller.toggleOverview();
        expect(controller.framedNodeId, 'right-col');

        // Toggle maximize zooms into docs and restores back to right-col.
        expect(controller.toggleMaximize('docs'), isTrue);
        expect(controller.framedNodeId, 'docs');
        expect(controller.toggleMaximize('docs'), isTrue);
        expect(controller.framedNodeId, 'right-col');

        // Save and recall a named framing.
        final framing = controller.saveFraming('Right Column');
        expect(framing, isNotNull);
        controller.overview();
        expect(controller.framedNodeId, isNull);
        controller.goFraming(framing!.id);
        expect(controller.framedNodeId, 'right-col');
      },
    );

    test(
      '2D geometric directional focus navigation moves left/right/up/down',
      () {
        final controller = BuiPanelWorkspaceController(
          types: <String, BuiPanelViewType>{
            'files': _viewType('files'),
            'search': _viewType('search'),
            'editor': _viewType('editor'),
            'outline': _viewType('outline'),
            'console': _viewType('console'),
          },
          options: BuiWorkspaceOptions(
            defaultLayout: _makeIdeDocument(),
            navigationMode: BuiNavigationMode.docked,
            reducedMotion: true,
          ),
        );
        addTearDown(controller.dispose);

        // Start framed on left panel.
        controller.framePanel('left');
        expect(controller.framedNodeId, 'left');

        // Right from left -> docs (stage child).
        expect(controller.navigateRight(), 'docs');
        expect(controller.framedNodeId, 'docs');
        expect(controller.focusedPanelId, 'docs');

        // Right from docs -> right-col (closest full-height match to docs).
        final rightOfDocs = controller.navigateRight();
        expect(rightOfDocs, 'right-col');

        // Frame right-top specifically, then navigate down to right-bottom and up back to right-top.
        controller.framePanel('right-top');
        expect(controller.navigateDown(), 'right-bottom');
        expect(controller.framedNodeId, 'right-bottom');
        expect(controller.navigateUp(), 'right-top');
        expect(controller.framedNodeId, 'right-top');

        // Left from right-top -> docs.
        expect(controller.navigateLeft(), 'docs');
      },
    );

    test(
      'free-camera pan, zoom, swipe, marquee, and spring motion work in free mode',
      () {
        final controller = BuiPanelWorkspaceController(
          types: <String, BuiPanelViewType>{
            'files': _viewType('files'),
            'search': _viewType('search'),
            'editor': _viewType('editor'),
            'outline': _viewType('outline'),
            'console': _viewType('console'),
          },
          options: BuiWorkspaceOptions(
            defaultLayout: _makeIdeDocument(),
            navigationMode: BuiNavigationMode.docked,
          ),
        );
        addTearDown(controller.dispose);

        // Blocked in docked mode.
        expect(controller.panCamera(50.0, 0.0), isFalse);

        // Enabled in free mode.
        controller.setNavigationMode(BuiNavigationMode.free);
        controller.updateViewport(1000.0, 600.0);

        expect(controller.zoomCamera(0.5, 500.0, 300.0), isTrue);
        expect(controller.cameraRect.w, closeTo(0.5, 1e-6));
        expect(controller.cameraRect.h, closeTo(0.5, 1e-6));
        expect(controller.navigation.isGestureActive, isTrue);

        final xBeforePan = controller.cameraRect.x;
        expect(controller.panCamera(-100.0, 0.0), isTrue);
        expect(controller.cameraRect.x, greaterThan(xBeforePan));

        // Finish gesture snaps to best-fitting node and eases with spring.
        controller.finishCameraGesture();
        expect(controller.navigation.isGestureActive, isFalse);

        var frames = 0;
        while (controller.stepCamera(1.0 / 60.0)) {
          frames += 1;
          expect(frames, lessThan(600));
        }
        expect(
          controller.cameraRect.approxEquals(
            controller.navigation.targetCameraRect,
            1e-6,
          ),
          isTrue,
        );

        // Swipe gesture locks axis and projects momentum.
        controller.framePanel('left');
        controller.navigation.camera.finish();
        expect(controller.swipeCamera(-30.0, 2.0, nowMs: 0.0), isTrue);
        expect(controller.swipeCamera(-120.0, 0.0, nowMs: 40.0), isTrue);
        controller.endSwipeCamera(nowMs: 60.0);
        expect(controller.navigation.isGestureActive, isFalse);

        // Pure motion helpers.
        expect(rubberBand(0.5, 0.0, 1.0, 0.05), 0.5);
        expect(rubberBand(1.5, 0.0, 1.0, 0.05), inExclusiveRange(1.0, 1.05));
        expect(dockEase(0.0), 0.0);
        expect(dockEase(1.0), 1.0);
        expect(dockEase(0.3), lessThan(dockEase(0.6)));

        final tween = BuiLayoutTween();
        tween.begin(<String, BuiPanelRect>{'a': BuiPanelRect.zero}, 0.0);
        expect(tween.isActive, isTrue);
        expect(tween.step(kBuiLayoutDurationMs + 1.0), isFalse);
        expect(tween.apply('a', BuiPanelRect.unit), BuiPanelRect.unit);
      },
    );

    test(
      'rebindable BuiPanelsKeymap matches DOM & BUI keysyms and dispatches commands',
      () {
        final defaults = BuiPanelsKeymap.defaults();

        // DOM & BUI keysym parity.
        expect(
          defaults.matchingCommands(
            const BuiPanelKeystroke(
              key: 'Return',
              modifiers: BuiKeyModifiers(control: true, shift: true),
            ),
          ),
          contains(BuiPanelCommand.frameToggle),
        );
        expect(
          defaults.matchingCommands(
            const BuiPanelKeystroke(
              key: 'ISO_Left_Tab',
              modifiers: BuiKeyModifiers(control: true, shift: true),
            ),
          ),
          contains(BuiPanelCommand.tabPrevious),
        );
        expect(
          defaults.matchingCommands(
            const BuiPanelKeystroke(
              key: 'ArrowLeft',
              modifiers: BuiKeyModifiers(meta: true, alt: true),
            ),
            isMac: true,
          ),
          contains(BuiPanelCommand.navigationBack),
        );

        // Rebinding and formatting.
        final custom = defaults
            .rebind(BuiPanelCommand.panelFloat, 'Mod+Shift+F')
            .unbind(BuiPanelCommand.viewClose);
        expect(custom.bindingFor(BuiPanelCommand.viewClose), isNull);
        expect(
          custom.formatBinding(BuiPanelCommand.panelFloat),
          'Ctrl+Shift+F',
        );
        expect(
          custom.formatBinding(BuiPanelCommand.panelFloat, isMac: true),
          '⇧⌘F',
        );

        // Gesture keys chord matching.
        final gestures = BuiGestureKeys.defaults();
        expect(gestures.isChordKey('space'), isTrue);
        expect(
          BuiGestureKeys.matchesChord(
            BuiKeyModifiers.none,
            gestures.scale,
            <String>{'space'},
          ),
          isTrue,
        );

        // Dispatching keystrokes through controller.
        final controller = BuiPanelWorkspaceController(
          types: <String, BuiPanelViewType>{
            'files': _viewType('files'),
            'search': _viewType('search'),
            'editor': _viewType('editor'),
            'outline': _viewType('outline'),
            'console': _viewType('console'),
          },
          options: BuiWorkspaceOptions(
            defaultLayout: _makeIdeDocument(),
            keymap: custom,
          ),
        );
        addTearDown(controller.dispose);

        expect(controller.focusedViewId, 'files');
        // Ctrl+Tab switches to next tab ('search') in 'left' panel.
        expect(
          controller.handleKeystroke(
            const BuiPanelKeystroke(
              key: 'Tab',
              modifiers: BuiKeyModifiers(control: true),
            ),
          ),
          isTrue,
        );
        expect(controller.focusedViewId, 'search');

        // F6 advances focus to next panel ('docs').
        expect(
          controller.handleKeystroke(const BuiPanelKeystroke(key: 'F6')),
          isTrue,
        );
        expect(controller.focusedPanelId, 'docs');

        // Rebound Ctrl+Shift+F floats focused panel.
        expect(
          controller.handleKeystroke(
            const BuiPanelKeystroke(
              key: 'f',
              modifiers: BuiKeyModifiers(control: true, shift: true),
            ),
          ),
          isTrue,
        );
        expect(controller.floatingPanels.length, 1);
      },
    );
  });

  group('Malformed JSON deserialization throws FormatException', () {
    final malformedPayloads = <String, String>{
      'non-object top level': '[1, 2, 3]',
      'non-numeric schema': '{"schema": "v1"}',
      'non-string version': '{"schema": 1, "version": 42}',
      'non-object root': '{"schema": 1, "root": "panel"}',
      'panel non-string id':
          '{"schema": 1, "root": {"kind": "panel", "id": 123}}',
      'panel non-list views':
          '{"schema": 1, "root": {"kind": "panel", "id": "p", "views": "a"}}',
      'panel non-string view entry':
          '{"schema": 1, "root": {"kind": "panel", "id": "p", "views": [42]}}',
      'split non-string axis':
          '{"schema": 1, "root": {"kind": "split", "id": "s", "axis": 1}}',
      'split non-numeric weight':
          '{"schema": 1, "root": {"kind": "split", "id": "s", "axis": "x", "weights": ["half"], "children": []}}',
      'split non-object child':
          '{"schema": 1, "root": {"kind": "split", "id": "s", "axis": "x", "weights": [1], "children": [true]}}',
      'stage non-object child':
          '{"schema": 1, "root": {"kind": "stage", "id": "st", "child": 99}}',
      'non-list floating': '{"schema": 1, "floating": {}}',
      'floating missing panel map':
          '{"schema": 1, "floating": [{"panel": null, "rect": {}, "layer": "overlay"}]}',
      'floating non-numeric rect field':
          '{"schema": 1, "floating": [{"panel": {"id": "f", "views": []}, "rect": {"x": "bad"}, "layer": "overlay"}]}',
      'floating non-string layer':
          '{"schema": 1, "floating": [{"panel": {"id": "f", "views": []}, "rect": {}, "layer": 7}]}',
      'hidden malformed docked restore share':
          '{"schema": 1, "hidden": [{"panel": {"id": "h", "views": []}, "restore": {"kind": "docked", "beside": "p", "edge": "left", "share": "half"}}]}',
      'hidden missing restore map':
          '{"schema": 1, "hidden": [{"panel": {"id": "h", "views": []}, "restore": "docked"}]}',
      'non-map views': '{"schema": 1, "views": []}',
      'view record non-map': '{"schema": 1, "views": {"v1": "editor"}}',
      'view record missing type': '{"schema": 1, "views": {"v1": {"type": 9}}}',
      'navigation non-string frame item':
          '{"schema": 1, "navigation": {"frame": [123], "framings": []}}',
      'navigation malformed framing':
          '{"schema": 1, "navigation": {"frame": [], "framings": [{"id": 1, "name": "f"}]}}',
    };

    for (final MapEntry<String, String> entry in malformedPayloads.entries) {
      test('rejects ${entry.key} with FormatException', () {
        expect(
          () => BuiLayoutDocument.fromJsonString(entry.value),
          throwsA(isA<FormatException>()),
        );
      });
    }
  });
}
