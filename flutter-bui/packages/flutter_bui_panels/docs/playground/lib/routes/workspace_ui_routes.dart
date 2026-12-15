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
import 'package:flutter_bui_panels/flutter_bui_panels.dart';
import 'package:flutter_bui_panels/layout_ops.dart';

import 'playground_helpers.dart';

/// All interactive routes for Group 1: Workspace UI (13 widgets).
List<PlaygroundRouteSpec> buildWorkspaceUiRoutes() => <PlaygroundRouteSpec>[
  // 1. BuiPanelWorkspace
  PlaygroundRouteSpec(
    route: '/workspace/docked-ide',
    title: 'BuiPanelWorkspace — Docked IDE',
    group: 'Workspace UI',
    builder: (_) => const _DockedIdeDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/workspace/custom-chrome',
    title: 'BuiPanelWorkspace — Custom Slots & Chrome',
    group: 'Workspace UI',
    builder: (_) => const _CustomChromeDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/workspace/floating-and-tray',
    title: 'BuiPanelWorkspace — Floating, Tray & Undo',
    group: 'Workspace UI',
    builder: (_) => const _FloatingAndTrayDemo(),
  ),

  // 2. BuiDeclarativePanelWorkspace
  PlaygroundRouteSpec(
    route: '/declarative/ide-tree',
    title: 'BuiDeclarativePanelWorkspace — IDE Tree',
    group: 'Workspace UI',
    builder: (_) => const _DeclarativeIdeDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/declarative/floating-and-badges',
    title: 'BuiDeclarativePanelWorkspace — Floating & Badges',
    group: 'Workspace UI',
    builder: (_) => const _DeclarativeFloatingBadgesDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/declarative/controlled',
    title: 'BuiDeclarativePanelWorkspace — External Controller',
    group: 'Workspace UI',
    builder: (_) => const _DeclarativeControlledDemo(),
  ),

  // 3. BuiPanelWorkspaceScope
  PlaygroundRouteSpec(
    route: '/workspace-scope/descendant-actions',
    title: 'BuiPanelWorkspaceScope — Descendant Actions',
    group: 'Workspace UI',
    builder: (_) => const _WorkspaceScopeActionsDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/workspace-scope/maybe-of-fallback',
    title: 'BuiPanelWorkspaceScope — maybeOf Fallback',
    group: 'Workspace UI',
    builder: (_) => const _WorkspaceScopeMaybeOfDemo(),
  ),

  // 4. BuiPanelViewScope
  PlaygroundRouteSpec(
    route: '/view-scope/handle-controls',
    title: 'BuiPanelViewScope — Handle Controls',
    group: 'Workspace UI',
    builder: (_) => const _ViewScopeHandleDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/view-scope/overlay-metrics',
    title: 'BuiPanelViewScope — Overlay Metrics',
    group: 'Workspace UI',
    builder: (_) => const _ViewScopeOverlayMetricsDemo(),
  ),

  // 5. BuiPanelFrame
  PlaygroundRouteSpec(
    route: '/panel-frame/docked-and-floating',
    title: 'BuiPanelFrame — Docked & Floating States',
    group: 'Workspace UI',
    builder: (_) => const _PanelFrameStatesDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/panel-frame/scaling-and-compact',
    title: 'BuiPanelFrame — Scaling & Compact Collapse',
    group: 'Workspace UI',
    builder: (_) => const _PanelFrameScalingDemo(),
  ),

  // 6. BuiPanelTabBar
  PlaygroundRouteSpec(
    route: '/tab-bar/standard-and-badges',
    title: 'BuiPanelTabBar — Badges & Accessories',
    group: 'Workspace UI',
    builder: (_) => const _TabBarStandardDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/tab-bar/modes',
    title: 'BuiPanelTabBar — Presentation Modes',
    group: 'Workspace UI',
    builder: (_) => const _TabBarModesDemo(),
  ),

  // 7. BuiFloatingResizeHandles
  PlaygroundRouteSpec(
    route: '/floating-resize/interactive',
    title: 'BuiFloatingResizeHandles — Interactive Float',
    group: 'Workspace UI',
    builder: (_) => const _FloatingResizeInteractiveDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/floating-resize/standalone-overlay',
    title: 'BuiFloatingResizeHandles — Standalone Handles',
    group: 'Workspace UI',
    builder: (_) => const _FloatingResizeStandaloneDemo(),
  ),

  // 8. BuiPanelMenuOverlay
  PlaygroundRouteSpec(
    route: '/menu-overlay/cascading',
    title: 'BuiPanelMenuOverlay — Cascading Submenus',
    group: 'Workspace UI',
    builder: (_) => const _MenuOverlayCascadingDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/menu-overlay/customizer',
    title: 'BuiPanelMenuOverlay — Panel Menu Customizer',
    group: 'Workspace UI',
    builder: (_) => const _MenuOverlayCustomizerDemo(),
  ),

  // 9. BuiPanelDropPreviewOverlay
  PlaygroundRouteSpec(
    route: '/drop-preview/targets',
    title: 'BuiPanelDropPreviewOverlay — Target Variants',
    group: 'Workspace UI',
    builder: (_) => const _DropPreviewTargetsDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/drop-preview/live-drag',
    title: 'BuiPanelDropPreviewOverlay — Live Workspace Drag',
    group: 'Workspace UI',
    builder: (_) => const _DockedIdeDemo(),
  ),

  // 10. BuiPanelUndoToast
  PlaygroundRouteSpec(
    route: '/undo-toast/standalone',
    title: 'BuiPanelUndoToast — Standalone Toast',
    group: 'Workspace UI',
    builder: (_) => const _UndoToastStandaloneDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/undo-toast/live-close-undo',
    title: 'BuiPanelUndoToast — Live Close & Undo',
    group: 'Workspace UI',
    builder: (_) => const _UndoToastLiveDemo(),
  ),

  // 11. BuiHiddenPanelsTray
  PlaygroundRouteSpec(
    route: '/hidden-tray/restore-workflow',
    title: 'BuiHiddenPanelsTray — Restore Workflow',
    group: 'Workspace UI',
    builder: (_) => const _HiddenTrayWorkflowDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/hidden-tray/standalone',
    title: 'BuiHiddenPanelsTray — Standalone Tray',
    group: 'Workspace UI',
    builder: (_) => const _HiddenTrayStandaloneDemo(),
  ),

  // 12. BuiPanelShortcutsOverlay
  PlaygroundRouteSpec(
    route: '/shortcuts-overlay/docked',
    title: 'BuiPanelShortcutsOverlay — Docked Cheat-Sheet',
    group: 'Workspace UI',
    builder: (_) => const _ShortcutsOverlayDemo(freeMode: false),
  ),
  PlaygroundRouteSpec(
    route: '/shortcuts-overlay/free-camera',
    title: 'BuiPanelShortcutsOverlay — Free Camera Gestures',
    group: 'Workspace UI',
    builder: (_) => const _ShortcutsOverlayDemo(freeMode: true),
  ),

  // 13. BuiFreeNavGestureOverlay
  PlaygroundRouteSpec(
    route: '/free-nav-overlay/marquee-preview',
    title: 'BuiFreeNavGestureOverlay — Marquee Preview',
    group: 'Workspace UI',
    builder: (_) => const _FreeNavMarqueeDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/free-nav-overlay/live-free-canvas',
    title: 'BuiFreeNavGestureOverlay — Live Free Canvas',
    group: 'Workspace UI',
    builder: (_) => const _FreeNavLiveCanvasDemo(),
  ),
];

// ---------------------------------------------------------------------------
// 1. BuiPanelWorkspace demos
// ---------------------------------------------------------------------------

class _DockedIdeDemo extends StatefulWidget {
  const _DockedIdeDemo();

  @override
  State<_DockedIdeDemo> createState() => _DockedIdeDemoState();
}

class _DockedIdeDemoState extends State<_DockedIdeDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument();
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
    _controller.setBadge('main.dart', const BuiPanelBadge.dot());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Equalize',
                icon: BuiIcons.splitHorizontal,
                onTap: () => _controller.equalizeSplit('root-row'),
              ),
              PgChip(
                label: 'Float Inspector',
                icon: BuiIcons.window,
                onTap: () => _controller.toggleDock('right-pane'),
              ),
              PgChip(
                label: 'Reset',
                icon: BuiIcons.fileRefresh,
                onTap: _controller.reset,
              ),
            ],
            trailing: PgStatusPill(
              text: 'Focused: ${_controller.focusedViewId ?? "none"}',
            ),
          ),
          Expanded(child: BuiPanelWorkspace(controller: _controller)),
        ],
      ),
    );
  }
}

class _CustomChromeDemo extends StatefulWidget {
  const _CustomChromeDemo();

  @override
  State<_CustomChromeDemo> createState() => _CustomChromeDemoState();
}

class _CustomChromeDemoState extends State<_CustomChromeDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        weights: const <double>[1.0, 2.2],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.view('files', id: 'files'),
          BuiLayoutBuilder.stage(id: 'stage'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Open Editor in Stage',
                icon: BuiIcons.fileText,
                onTap: () => _controller.openView(
                  'editor',
                  options: const BuiOpenViewOptions(
                    id: 'scene.dart',
                    title: 'scene.dart',
                    placement: BuiPanelPlacement.stage(),
                  ),
                ),
              ),
              PgChip(
                label: 'Clear All',
                danger: true,
                onTap: () => _controller.setDocument(BuiLayoutDocument.empty()),
              ),
              PgChip(
                label: 'Reset',
                icon: BuiIcons.fileRefresh,
                onTap: _controller.reset,
              ),
            ],
          ),
          Expanded(
            child: BuiPanelWorkspace(
              controller: _controller,
              backdrop: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      palette.background,
                      palette.stage.withValues(alpha: 0.9),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              stageEmpty: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    BuiIcon(
                      BuiIcons.fileText,
                      size: 24.0,
                      color: palette.accent,
                    ),
                    const SizedBox(height: 6.0),
                    Text(
                      'stageEmpty slot',
                      style: TextStyle(
                        color: palette.textHi,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      'Click a file in Files or "Open Editor in Stage".',
                      style: TextStyle(color: palette.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              empty: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'empty slot (no docked or floating panels)',
                      style: TextStyle(
                        color: palette.textHi,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    PgChip(
                      label: 'Restore Default Layout',
                      active: true,
                      onTap: _controller.reset,
                    ),
                  ],
                ),
              ),
              chrome: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: PgStatusPill(
                    text: 'HUD chrome • ${_controller.views.length} views',
                    accent: true,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingAndTrayDemo extends StatefulWidget {
  const _FloatingAndTrayDemo();

  @override
  State<_FloatingAndTrayDemo> createState() => _FloatingAndTrayDemoState();
}

class _FloatingAndTrayDemoState extends State<_FloatingAndTrayDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument(includeFloat: true);
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
    _controller.hidePanel('bottom-pane');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Close Focused Tab',
                icon: BuiIcons.x,
                onTap: _controller.focusedViewId == null
                    ? null
                    : () => _controller.closeView(_controller.focusedViewId!),
              ),
              PgChip(
                label: 'Undo Close',
                icon: BuiIcons.undo,
                onTap: _controller.canUndoClose ? _controller.undoClose : null,
              ),
              PgChip(
                label: 'Reset',
                icon: BuiIcons.fileRefresh,
                onTap: () {
                  _controller.reset();
                  _controller.hidePanel('bottom-pane');
                },
              ),
            ],
            trailing: PgStatusPill(
              text:
                  '${_controller.floatingPanels.length} float • ${_controller.hiddenPanels.length} hidden',
            ),
          ),
          Expanded(
            child: BuiPanelWorkspace(
              controller: _controller,
              showHiddenPanelsTray: true,
              showUndoToast: true,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. BuiDeclarativePanelWorkspace demos
// ---------------------------------------------------------------------------

class _DeclarativeIdeDemo extends StatelessWidget {
  const _DeclarativeIdeDemo();

  @override
  Widget build(BuildContext context) {
    return BuiPanelWorkspace.declarative(
      children: <BuiPanelLayoutElement>[
        BuiPanelRow(
          weights: const <double>[1.0, 2.3, 1.1],
          children: <BuiPanelLayoutElement>[
            BuiPanelPane(
              id: 'decl-left',
              views: <BuiPanelView>[
                const BuiPanelView(
                  id: 'decl-files',
                  title: 'Files',
                  icon: BuiIcons.fileFolder,
                  child: PgPanelContent(
                    title: 'BuiPanelPane',
                    subtitle: 'Declared inline inside BuiPanelRow.',
                    icon: BuiIcons.fileFolder,
                    lines: <String>['lib/main.dart', 'lib/theme.dart'],
                  ),
                ),
              ],
            ),
            BuiPanelStage(
              child: BuiPanelPane(
                id: 'decl-docs',
                views: <BuiPanelView>[
                  const BuiPanelView(
                    id: 'decl-scene',
                    title: 'scene.dart',
                    icon: BuiIcons.fileText,
                    child: PgPanelContent(
                      title: 'BuiPanelStage',
                      subtitle: 'Persistent central document area.',
                      icon: BuiIcons.fileText,
                      lines: <String>[
                        'BuiPanelWorkspace.declarative(',
                        '  children: [BuiPanelRow(...)],',
                        ')',
                      ],
                    ),
                  ),
                ],
              ),
            ),
            BuiPanelPane(
              id: 'decl-right',
              views: <BuiPanelView>[
                const BuiPanelView(
                  id: 'decl-props',
                  title: 'Properties',
                  icon: BuiIcons.properties,
                  child: PgPanelContent(
                    title: 'Inspector',
                    subtitle: 'Zero controller boilerplate required.',
                    icon: BuiIcons.properties,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _DeclarativeFloatingBadgesDemo extends StatefulWidget {
  const _DeclarativeFloatingBadgesDemo();

  @override
  State<_DeclarativeFloatingBadgesDemo> createState() =>
      _DeclarativeFloatingBadgesDemoState();
}

class _DeclarativeFloatingBadgesDemoState
    extends State<_DeclarativeFloatingBadgesDemo> {
  bool _dirty = true;
  int _notifications = 3;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: _dirty ? 'Mark Saved' : 'Mark Dirty (Guard Close)',
              active: _dirty,
              onTap: () => setState(() => _dirty = !_dirty),
            ),
            PgChip(
              label: 'Badge +1',
              onTap: () => setState(() => _notifications += 1),
            ),
          ],
        ),
        Expanded(
          child: BuiDeclarativePanelWorkspace(
            children: <BuiPanelLayoutElement>[
              BuiPanelPane(
                id: 'decl-main',
                views: <BuiPanelView>[
                  BuiPanelView(
                    id: 'decl-draft',
                    title: _dirty ? 'draft.md *' : 'draft.md',
                    icon: BuiIcons.fileText,
                    badge: _dirty ? const BuiPanelBadge.dot() : null,
                    canClose: () => !_dirty,
                    child: PgPanelContent(
                      title: 'Declarative Close Guard',
                      subtitle: _dirty
                          ? 'Tab close is currently blocked by canClose: () => !isDirty.'
                          : 'Document saved — tab can now be closed.',
                      icon: BuiIcons.fileText,
                    ),
                  ),
                ],
              ),
            ],
            floating: <BuiPanelFloat>[
              BuiPanelFloat(
                rect: const BuiPanelRect(x: 0.54, y: 0.14, w: 0.4, h: 0.56),
                panel: BuiPanelPane(
                  id: 'decl-float',
                  views: <BuiPanelView>[
                    BuiPanelView(
                      id: 'decl-tools',
                      title: 'Tool Shelf',
                      icon: BuiIcons.toolSettings,
                      badge: BuiPanelBadge.text('$_notifications'),
                      child: const PgPanelContent(
                        title: 'BuiPanelFloat',
                        subtitle:
                            'Declarative overlay window with dynamic text badge.',
                        icon: BuiIcons.toolSettings,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeclarativeControlledDemo extends StatefulWidget {
  const _DeclarativeControlledDemo();

  @override
  State<_DeclarativeControlledDemo> createState() =>
      _DeclarativeControlledDemoState();
}

class _DeclarativeControlledDemoState
    extends State<_DeclarativeControlledDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BuiPanelWorkspaceController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _ControlledToolbar(controller: _controller),
        Expanded(
          child: BuiDeclarativePanelWorkspace(
            controller: _controller,
            children: <BuiPanelLayoutElement>[
              BuiPanelRow(
                weights: const <double>[1.0, 2.0],
                children: <BuiPanelLayoutElement>[
                  BuiPanelPane(
                    id: 'ctrl-left',
                    views: <BuiPanelView>[
                      const BuiPanelView(
                        id: 'ctrl-assets',
                        title: 'Assets',
                        icon: BuiIcons.assetManager,
                        child: PgPanelContent(
                          title: 'Assets Browser',
                          subtitle:
                              'Driven declaratively with an external controller.',
                          icon: BuiIcons.assetManager,
                        ),
                      ),
                    ],
                  ),
                  BuiPanelStage(
                    child: BuiPanelPane(
                      id: 'ctrl-viewport',
                      views: <BuiPanelView>[
                        const BuiPanelView(
                          id: 'ctrl-scene',
                          title: 'Viewport',
                          icon: BuiIcons.view3d,
                          child: PgPanelContent(
                            title: '3D Stage Viewport',
                            subtitle:
                                'Click "Maximize Viewport" in the toolbar above.',
                            icon: BuiIcons.view3d,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ControlledToolbar extends StatefulWidget {
  const _ControlledToolbar({required this.controller});

  final BuiPanelWorkspaceController controller;

  @override
  State<_ControlledToolbar> createState() => _ControlledToolbarState();
}

class _ControlledToolbarState extends State<_ControlledToolbar> {
  bool _pendingRebuild = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (_pendingRebuild || !mounted) return;
    _pendingRebuild = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingRebuild = false;
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return PgToolbar(
      items: <Widget>[
        PgChip(
          label: 'Maximize Viewport',
          icon: BuiIcons.fullscreenEnter,
          active: c.framedNodeId != null,
          onTap: () => c.toggleMaximize('ctrl-viewport'),
        ),
        PgChip(
          label: 'Float Assets',
          icon: BuiIcons.window,
          onTap: () => c.toggleDock('ctrl-left'),
        ),
      ],
      trailing: PgStatusPill(text: 'Framed: ${c.framedNodeId ?? "overview"}'),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. BuiPanelWorkspaceScope demos
// ---------------------------------------------------------------------------

class _WorkspaceScopeActionsDemo extends StatefulWidget {
  const _WorkspaceScopeActionsDemo();

  @override
  State<_WorkspaceScopeActionsDemo> createState() =>
      _WorkspaceScopeActionsDemoState();
}

class _WorkspaceScopeActionsDemoState
    extends State<_WorkspaceScopeActionsDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        weights: const <double>[1.2, 1.8],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.view('launcher', id: 'launcher'),
          BuiLayoutBuilder.stage(
            child: BuiLayoutBuilder.view(
              'editor',
              id: 'main.dart',
              title: 'main.dart',
            ),
          ),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        ...buildStandardPlaygroundTypes(getController: () => _controller),
        'launcher': BuiPanelViewType(
          type: 'launcher',
          title: 'Launcher',
          icon: BuiIcons.play,
          builder: (_, _) => const _ScopeLauncherChild(),
        ),
      },
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BuiPanelWorkspace(controller: _controller);
}

class _ScopeLauncherChild extends StatelessWidget {
  const _ScopeLauncherChild();

  @override
  Widget build(BuildContext context) {
    final workspace = BuiPanelWorkspaceScope.of(context);
    return PgPanelContent(
      title: 'BuiPanelWorkspaceScope.of(context)',
      subtitle: 'Focused view: ${workspace.focusedViewId ?? "none"}',
      icon: BuiIcons.play,
      footer: Wrap(
        spacing: 6.0,
        runSpacing: 6.0,
        children: <Widget>[
          PgChip(
            label: 'Open Float Inspector',
            icon: BuiIcons.window,
            onTap: () => workspace.openView(
              'inspector',
              options: const BuiOpenViewOptions(
                placement: BuiPanelPlacement.float(),
              ),
            ),
          ),
          PgChip(
            label: 'Frame Stage',
            icon: BuiIcons.fullscreenEnter,
            onTap: workspace.frameStage,
          ),
          PgChip(
            label: 'Overview',
            icon: BuiIcons.zoomAll,
            onTap: workspace.overview,
          ),
        ],
      ),
    );
  }
}

class _WorkspaceScopeMaybeOfDemo extends StatefulWidget {
  const _WorkspaceScopeMaybeOfDemo();

  @override
  State<_WorkspaceScopeMaybeOfDemo> createState() =>
      _WorkspaceScopeMaybeOfDemoState();
}

class _WorkspaceScopeMaybeOfDemoState
    extends State<_WorkspaceScopeMaybeOfDemo> {
  bool _wrapInScope = true;
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(),
      options: BuiWorkspaceOptions(initialDocument: buildStandardIdeDocument()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final probe = Builder(
      builder: (BuildContext ctx) {
        final ws = BuiPanelWorkspaceScope.maybeOf(ctx);
        return Container(
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: palette.panel,
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(
              color: ws != null ? palette.accent : palette.border,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                ws != null
                    ? 'Connected to BuiPanelWorkspaceScope'
                    : 'Standalone Fallback (maybeOf == null)',
                style: TextStyle(
                  color: palette.textHi,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                ws != null
                    ? 'Resolved ${ws.views.length} live views from enclosing controller.'
                    : 'No workspace ancestor found — safely rendering standalone state.',
                style: TextStyle(color: palette.textMuted, fontSize: 12.0),
              ),
            ],
          ),
        );
      },
    );

    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: _wrapInScope
                  ? 'Inside BuiPanelWorkspaceScope'
                  : 'Standalone (No Scope)',
              active: _wrapInScope,
              onTap: () => setState(() => _wrapInScope = !_wrapInScope),
            ),
          ],
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Center(
              child: _wrapInScope
                  ? BuiPanelWorkspaceScope(
                      controller: _controller,
                      child: probe,
                    )
                  : probe,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. BuiPanelViewScope demos
// ---------------------------------------------------------------------------

class _ViewScopeHandleDemo extends StatefulWidget {
  const _ViewScopeHandleDemo();

  @override
  State<_ViewScopeHandleDemo> createState() => _ViewScopeHandleDemoState();
}

class _ViewScopeHandleDemoState extends State<_ViewScopeHandleDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.view('self', id: 'self-1', title: 'Mutable View'),
          BuiLayoutBuilder.view('console', id: 'console'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        ...buildStandardPlaygroundTypes(),
        'self': BuiPanelViewType(
          type: 'self',
          title: 'Mutable View',
          icon: BuiIcons.modifier,
          builder: (_, _) => const _ViewScopeMutatorChild(),
        ),
      },
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BuiPanelWorkspace(controller: _controller);
}

class _ViewScopeMutatorChild extends StatefulWidget {
  const _ViewScopeMutatorChild();

  @override
  State<_ViewScopeMutatorChild> createState() => _ViewScopeMutatorChildState();
}

class _ViewScopeMutatorChildState extends State<_ViewScopeMutatorChild> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    final handle = BuiPanelViewScope.of(context);
    return PgPanelContent(
      title: 'BuiPanelViewScope.of(context)',
      subtitle: 'viewId: ${handle.viewId} • title: "${handle.title}"',
      icon: handle.icon ?? BuiIcons.modifier,
      footer: Wrap(
        spacing: 6.0,
        runSpacing: 6.0,
        children: <Widget>[
          PgChip(
            label: 'Rename Tab',
            onTap: () {
              setState(() => _count += 1);
              handle.setTitle('Updated #$_count');
            },
          ),
          PgChip(
            label: 'Dot Badge',
            onTap: () => handle.setBadge(const BuiPanelBadge.dot()),
          ),
          PgChip(
            label: 'Text Badge',
            onTap: () => handle.setBadge(BuiPanelBadge.text('${_count + 1}')),
          ),
          PgChip(label: 'Clear Badge', onTap: () => handle.setBadge(null)),
          PgChip(label: 'Hide Panel', onTap: handle.hide),
        ],
      ),
    );
  }
}

class _ViewScopeOverlayMetricsDemo extends StatefulWidget {
  const _ViewScopeOverlayMetricsDemo();

  @override
  State<_ViewScopeOverlayMetricsDemo> createState() =>
      _ViewScopeOverlayMetricsDemoState();
}

class _ViewScopeOverlayMetricsDemoState
    extends State<_ViewScopeOverlayMetricsDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        weights: const <double>[1.5, 1.0],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.view('overlayView', id: 'overlay-1'),
          BuiLayoutBuilder.view('inspector', id: 'inspector'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        ...buildStandardPlaygroundTypes(),
        'overlayView': BuiPanelViewType(
          type: 'overlayView',
          title: 'Overlay Canvas',
          icon: BuiIcons.view3d,
          rules: const BuiViewRules(
            tabbar: BuiTabbarMode.overlay,
            minSize: (340.0, 200.0),
          ),
          builder: (BuildContext context, _) {
            final handle = BuiPanelViewScope.of(context);
            final tb = handle.titlebar;
            return PgPanelContent(
              title: 'Overlay Titlebar Metrics',
              subtitle: 'Drag the split divider to observe handle.scale.',
              icon: BuiIcons.view3d,
              lines: <String>[
                'titlebar.height: ${tb.height.toStringAsFixed(1)} px',
                'titlebar.insetEnd: ${tb.insetEnd.toStringAsFixed(1)} px',
                'handle.scale: ${handle.scale.toStringAsFixed(3)}x',
              ],
            );
          },
        ),
      },
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BuiPanelWorkspace(controller: _controller);
}

// ---------------------------------------------------------------------------
// 5. BuiPanelFrame demos
// ---------------------------------------------------------------------------

class _PanelFrameStatesDemo extends StatefulWidget {
  const _PanelFrameStatesDemo();

  @override
  State<_PanelFrameStatesDemo> createState() => _PanelFrameStatesDemoState();
}

class _PanelFrameStatesDemoState extends State<_PanelFrameStatesDemo> {
  late final BuiPanelWorkspaceController _controller;
  final Map<String, GlobalKey> _tabKeys = <String, GlobalKey>{};
  bool _isFocused = true;
  bool _isFloating = false;
  bool _isLifted = false;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.panel(
        id: 'demo-frame',
        views: <BuiViewSpec>[
          BuiLayoutBuilder.view('editor', id: 'main.dart', title: 'main.dart'),
          BuiLayoutBuilder.view('inspector', id: 'inspector'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(),
      options: BuiWorkspaceOptions(initialDocument: doc),
    );
    _controller.setBadge('main.dart', const BuiPanelBadge.dot());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final panel = _controller.rawDocument.root! as BuiPanelNode;
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'isFocused',
                active: _isFocused,
                onTap: () => setState(() => _isFocused = !_isFocused),
              ),
              PgChip(
                label: 'isFloating',
                active: _isFloating,
                onTap: () => setState(() => _isFloating = !_isFloating),
              ),
              PgChip(
                label: 'isLifted',
                active: _isLifted,
                onTap: () => setState(() => _isLifted = !_isLifted),
              ),
            ],
          ),
          Expanded(
            child: ColoredBox(
              color: palette.background,
              child: Center(
                child: SizedBox(
                  width: 360.0,
                  height: 230.0,
                  child: BuiPanelFrame(
                    panel: panel,
                    rect: const BuiPanelRect(x: 0, y: 0, w: 360, h: 230),
                    controller: _controller,
                    palette: palette,
                    isFocused: _isFocused,
                    isFloating: _isFloating,
                    isLifted: _isLifted,
                    tabKeys: _tabKeys,
                    dragSession: null,
                    onPanelPointerDown: (_) =>
                        setState(() => _isFocused = true),
                    onTabPointerDown: (BuiPanelNode p, String? viewId, _) {
                      if (viewId != null) _controller.selectView(viewId);
                    },
                    onOpenMenu: (_, _, {event}) {},
                    onCloseView: (_, {event}) {},
                    onToggleDock: ({event}) =>
                        setState(() => _isFloating = !_isFloating),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelFrameScalingDemo extends StatefulWidget {
  const _PanelFrameScalingDemo();

  @override
  State<_PanelFrameScalingDemo> createState() => _PanelFrameScalingDemoState();
}

class _PanelFrameScalingDemoState extends State<_PanelFrameScalingDemo> {
  late final BuiPanelWorkspaceController _controller;
  final Map<String, GlobalKey> _tabKeys = <String, GlobalKey>{};
  double _width = 320.0;
  double _height = 200.0;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.panel(
        id: 'scale-frame',
        views: <BuiViewSpec>[
          BuiLayoutBuilder.view('scalable', id: 'scalable-1'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        'scalable': BuiPanelViewType(
          type: 'scalable',
          title: 'Scalable Inspector',
          icon: BuiIcons.properties,
          rules: const BuiViewRules(
            minSize: (340.0, 200.0),
            scaling: BuiPanelScaling.interactive,
          ),
          builder: (_, BuiPanelViewHandle handle) => PgPanelContent(
            title: 'minSize: (340, 200)',
            subtitle: 'Current scale: ${handle.scale.toStringAsFixed(2)}x',
            icon: BuiIcons.properties,
            lines: const <String>[
              'Width < 112px collapses to compact tile',
              'Height < 52px collapses to compact tile',
            ],
          ),
        ),
      },
      options: BuiWorkspaceOptions(initialDocument: doc),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final panel = _controller.rawDocument.root! as BuiPanelNode;
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: 'Normal (340×210)',
              active: _width >= 300,
              onTap: () => setState(() {
                _width = 340.0;
                _height = 210.0;
              }),
            ),
            PgChip(
              label: 'Scaled (200×150)',
              active: _width >= 150 && _width < 300,
              onTap: () => setState(() {
                _width = 200.0;
                _height = 150.0;
              }),
            ),
            PgChip(
              label: 'Compact Tile (84×84)',
              active: _width < 112,
              onTap: () => setState(() {
                _width = 84.0;
                _height = 84.0;
              }),
            ),
          ],
          trailing: PgStatusPill(
            text: '${_width.toInt()} × ${_height.toInt()} px',
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Center(
              child: SizedBox(
                width: _width,
                height: _height,
                child: BuiPanelFrame(
                  panel: panel,
                  rect: BuiPanelRect(x: 0, y: 0, w: _width, h: _height),
                  controller: _controller,
                  palette: palette,
                  isFocused: true,
                  isFloating: false,
                  isLifted: false,
                  tabKeys: _tabKeys,
                  dragSession: null,
                  onPanelPointerDown: (_) {},
                  onTabPointerDown: (_, _, _) {},
                  onOpenMenu: (_, _, {event}) {},
                  onCloseView: (_, {event}) {},
                  onToggleDock: ({event}) {},
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. BuiPanelTabBar demos
// ---------------------------------------------------------------------------

class _TabBarStandardDemo extends StatefulWidget {
  const _TabBarStandardDemo();

  @override
  State<_TabBarStandardDemo> createState() => _TabBarStandardDemoState();
}

class _TabBarStandardDemoState extends State<_TabBarStandardDemo> {
  late final BuiPanelWorkspaceController _controller;
  final Map<String, GlobalKey> _tabKeys = <String, GlobalKey>{};
  bool _isFloating = false;
  bool _compact = false;
  String _lastAction = 'Click tabs, accessory, or close icon';

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.panel(
        id: 'tabbar-demo',
        views: <BuiViewSpec>[
          BuiLayoutBuilder.view('doc', id: 'main.dart', title: 'main.dart'),
          BuiLayoutBuilder.view('log', id: 'problems', title: 'Problems'),
          BuiLayoutBuilder.view('doc', id: 'dirty.dart', title: 'dirty.dart'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        'doc': BuiPanelViewType(
          type: 'doc',
          title: 'Document',
          icon: BuiIcons.fileText,
          accessoryBuilder: (_, _) => const PgStatusPill(text: 'UTF-8'),
          builder: (_, _) => const SizedBox.shrink(),
        ),
        'log': BuiPanelViewType(
          type: 'log',
          title: 'Problems',
          icon: BuiIcons.error,
          builder: (_, _) => const SizedBox.shrink(),
        ),
      },
      options: BuiWorkspaceOptions(initialDocument: doc),
    );
    _controller.setBadge('main.dart', const BuiPanelBadge.dot());
    _controller.setBadge('problems', const BuiPanelBadge.text('12'));
    _controller.setPrimaryCloseGuard('dirty.dart', () => false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final panel = _controller.rawDocument.root! as BuiPanelNode;
        return Column(
          children: <Widget>[
            PgToolbar(
              items: <Widget>[
                PgChip(
                  label: 'isFloating (dock btn)',
                  active: _isFloating,
                  onTap: () => setState(() => _isFloating = !_isFloating),
                ),
                PgChip(
                  label: 'compact',
                  active: _compact,
                  onTap: () => setState(() => _compact = !_compact),
                ),
              ],
            ),
            Expanded(
              child: ColoredBox(
                color: palette.background,
                child: Center(
                  child: Container(
                    width: 480.0,
                    decoration: BoxDecoration(
                      color: palette.panel,
                      borderRadius: BorderRadius.circular(palette.panelRadius),
                      border: Border.all(color: palette.borderFocused),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SizedBox(
                          height: 34.0,
                          child: BuiPanelTabBar(
                            panel: panel,
                            controller: _controller,
                            palette: palette,
                            isFocused: true,
                            isFloating: _isFloating,
                            isOverlay: false,
                            compact: _compact,
                            tabKeys: _tabKeys,
                            dragSession: null,
                            onTabPointerDown: (BuiPanelNode p, String? id, _) {
                              if (id != null) {
                                _controller.selectView(id);
                                setState(() => _lastAction = 'Selected "$id"');
                              }
                            },
                            onOpenMenu: (_, _, {event}) => setState(
                              () => _lastAction = 'Opened panel menu',
                            ),
                            onCloseView: (String id, {event}) {
                              final allowed = _controller.canCloseView(id);
                              setState(
                                () => _lastAction = allowed
                                    ? 'Close requested for "$id"'
                                    : 'Blocked by close guard on "$id"',
                              );
                            },
                            onToggleDock: ({event}) => setState(
                              () => _lastAction = 'Dock toggle clicked',
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            _lastAction,
                            style: TextStyle(
                              color: palette.textMuted,
                              fontSize: 12.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TabBarModesDemo extends StatefulWidget {
  const _TabBarModesDemo();

  @override
  State<_TabBarModesDemo> createState() => _TabBarModesDemoState();
}

class _TabBarModesDemoState extends State<_TabBarModesDemo> {
  BuiTabbarMode _mode = BuiTabbarMode.always;
  bool _twoTabs = false;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.panel(
        id: 'mode-panel',
        views: <BuiViewSpec>[
          BuiLayoutBuilder.view('demo', id: 'v1', title: 'Viewport'),
          if (_twoTabs)
            BuiLayoutBuilder.view('demo', id: 'v2', title: 'Shader Graph'),
        ],
      ),
    );
    final ctrl = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        'demo': BuiPanelViewType(
          type: 'demo',
          title: 'Viewport',
          icon: BuiIcons.view3d,
          rules: BuiViewRules(tabbar: _mode),
          builder: (_, _) => PgPanelContent(
            title: 'BuiTabbarMode.${_mode.name}',
            subtitle: _twoTabs
                ? 'Two tabs open — auto/overlay upgrade to normal tab strip.'
                : 'Single tab — effective mode depends directly on BuiTabbarMode.',
            icon: BuiIcons.view3d,
          ),
        ),
      },
      options: BuiWorkspaceOptions(initialDocument: doc),
    );
    final panel = ctrl.rawDocument.root! as BuiPanelNode;
    final effective = computeEffectiveBarMode(
      panel: panel,
      controller: ctrl,
      isLifted: false,
    );

    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            for (final BuiTabbarMode m in BuiTabbarMode.values)
              PgChip(
                label: m.name,
                active: _mode == m,
                onTap: () => setState(() => _mode = m),
              ),
            PgChip(
              label: _twoTabs ? '2 Tabs' : '1 Tab',
              active: _twoTabs,
              onTap: () => setState(() => _twoTabs = !_twoTabs),
            ),
          ],
          trailing: PgStatusPill(
            text: 'Effective: ${effective.name}',
            accent: true,
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Center(
              child: SizedBox(
                width: 380.0,
                height: 210.0,
                child: BuiPanelFrame(
                  panel: panel,
                  rect: const BuiPanelRect(x: 0, y: 0, w: 380, h: 210),
                  controller: ctrl,
                  palette: palette,
                  isFocused: true,
                  isFloating: false,
                  isLifted: false,
                  tabKeys: <String, GlobalKey>{},
                  dragSession: null,
                  onPanelPointerDown: (_) {},
                  onTabPointerDown: (_, _, _) {},
                  onOpenMenu: (_, _, {event}) {},
                  onCloseView: (_, {event}) {},
                  onToggleDock: ({event}) {},
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 7. BuiFloatingResizeHandles demos
// ---------------------------------------------------------------------------

class _FloatingResizeInteractiveDemo extends StatefulWidget {
  const _FloatingResizeInteractiveDemo();

  @override
  State<_FloatingResizeInteractiveDemo> createState() =>
      _FloatingResizeInteractiveDemoState();
}

class _FloatingResizeInteractiveDemoState
    extends State<_FloatingResizeInteractiveDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.stage(
        child: BuiLayoutBuilder.view(
          'editor',
          id: 'main.dart',
          title: 'main.dart',
        ),
      ),
      floating: <BuiFloatSpec>[
        BuiLayoutBuilder.float(
          rect: const BuiPanelRect(x: 0.42, y: 0.14, w: 0.48, h: 0.62),
          panel: BuiLayoutBuilder.panel(
            id: 'float-inspector',
            views: <BuiViewSpec>[
              BuiLayoutBuilder.view('inspector', id: 'inspector'),
            ],
          ),
        ),
      ],
    );
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final rect = _controller.floatingPanels.isEmpty
            ? null
            : _controller.floatingPanels.first.rect;
        return Column(
          children: <Widget>[
            PgToolbar(
              items: <Widget>[
                PgChip(
                  label: 'Reset Float Rect',
                  icon: BuiIcons.fileRefresh,
                  onTap: _controller.reset,
                ),
              ],
              trailing: PgStatusPill(
                text: rect == null
                    ? 'Docked'
                    : 'rect: (${rect.x.toStringAsFixed(2)}, ${rect.y.toStringAsFixed(2)}, ${rect.w.toStringAsFixed(2)}×${rect.h.toStringAsFixed(2)})',
              ),
            ),
            Expanded(child: BuiPanelWorkspace(controller: _controller)),
          ],
        );
      },
    );
  }
}

class _FloatingResizeStandaloneDemo extends StatefulWidget {
  const _FloatingResizeStandaloneDemo();

  @override
  State<_FloatingResizeStandaloneDemo> createState() =>
      _FloatingResizeStandaloneDemoState();
}

class _FloatingResizeStandaloneDemoState
    extends State<_FloatingResizeStandaloneDemo> {
  Rect _rect = const Rect.fromLTWH(80, 48, 280, 170);
  BuiResizeDirection? _activeDir;
  Offset? _lastGlobal;

  void _onPointerMove(PointerMoveEvent event) {
    final dir = _activeDir;
    final prev = _lastGlobal;
    if (dir == null || prev == null) return;
    final dx = event.position.dx - prev.dx;
    final dy = event.position.dy - prev.dy;
    _lastGlobal = event.position;

    var left = _rect.left;
    var top = _rect.top;
    var right = _rect.right;
    var bottom = _rect.bottom;
    if (dir.west) left = (left + dx).clamp(8.0, right - 140.0);
    if (dir.east) right = (right + dx).clamp(left + 140.0, 620.0);
    if (dir.north) top = (top + dy).clamp(8.0, bottom - 90.0);
    if (dir.south) bottom = (bottom + dy).clamp(top + 90.0, 270.0);

    setState(() {
      _rect = Rect.fromLTRB(left, top, right, bottom);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Listener(
      onPointerMove: _onPointerMove,
      onPointerUp: (_) => setState(() {
        _activeDir = null;
        _lastGlobal = null;
      }),
      onPointerCancel: (_) => setState(() {
        _activeDir = null;
        _lastGlobal = null;
      }),
      child: Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgStatusPill(
                text: _activeDir == null
                    ? 'Hover or drag any edge/corner handle'
                    : 'Resizing: ${_activeDir!.code.toUpperCase()} (${_activeDir!.semanticLabel})',
                accent: _activeDir != null,
              ),
            ],
            trailing: PgStatusPill(
              text: '${_rect.width.toInt()} × ${_rect.height.toInt()} px',
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: palette.background,
              child: Stack(
                children: <Widget>[
                  Positioned.fromRect(
                    rect: _rect,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned.fill(
                          child: Container(
                            padding: const EdgeInsets.all(12.0),
                            decoration: BoxDecoration(
                              color: palette.panel,
                              borderRadius: BorderRadius.circular(
                                palette.panelRadius,
                              ),
                              border: Border.all(
                                color: _activeDir != null
                                    ? palette.accent
                                    : palette.borderFocused,
                                width: 1.5,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: palette.shadow,
                                  blurRadius: 16.0,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                'Drag N / S / E / W / NE / NW / SE / SW',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 12.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: BuiFloatingResizeHandles(
                            panelId: 'standalone-card',
                            onResizeStart:
                                (
                                  String _,
                                  BuiResizeDirection dir,
                                  PointerDownEvent ev,
                                ) {
                                  setState(() {
                                    _activeDir = dir;
                                    _lastGlobal = ev.position;
                                  });
                                },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 8. BuiPanelMenuOverlay demos
// ---------------------------------------------------------------------------

class _MenuOverlayCascadingDemo extends StatefulWidget {
  const _MenuOverlayCascadingDemo();

  @override
  State<_MenuOverlayCascadingDemo> createState() =>
      _MenuOverlayCascadingDemoState();
}

class _MenuOverlayCascadingDemoState extends State<_MenuOverlayCascadingDemo> {
  BuiPanelMenuPopupState? _popup;
  bool _wordWrap = true;
  String _lastSelected = 'Select any menu item or submenu';

  @override
  void initState() {
    super.initState();
    _popup = _createPopup();
  }

  BuiPanelMenuPopupState _createPopup() {
    return BuiPanelMenuPopupState(
      panelId: 'demo-panel',
      anchor: const Offset(28.0, 20.0),
      entries: <BuiPanelMenuEntry>[
        BuiPanelMenuItem(
          id: BuiBuiltinMenuIds.maximize,
          label: 'Maximize',
          shortcut: 'Ctrl+Shift+Enter',
          onSelected: () => setState(() => _lastSelected = 'Maximize'),
        ),
        BuiPanelMenuItem(
          id: 'word-wrap',
          label: 'Word Wrap',
          checked: _wordWrap,
          onSelected: () => setState(() {
            _wordWrap = !_wordWrap;
            _lastSelected = 'Word Wrap -> $_wordWrap';
          }),
        ),
        BuiPanelMenuItem(
          id: BuiBuiltinMenuIds.move,
          label: 'Move main.dart to',
          submenu: <BuiPanelMenuEntry>[
            BuiPanelMenuItem(
              id: BuiBuiltinMenuIds.splitRight,
              label: 'New split right',
              onSelected: () =>
                  setState(() => _lastSelected = 'New split right'),
            ),
            BuiPanelMenuItem(
              id: BuiBuiltinMenuIds.splitBelow,
              label: 'New split below',
              onSelected: () =>
                  setState(() => _lastSelected = 'New split below'),
            ),
          ],
        ),
        const BuiPanelMenuSeparator(),
        BuiPanelMenuItem(
          id: BuiBuiltinMenuIds.close,
          label: 'Close main.dart',
          shortcut: 'Ctrl+W',
          danger: true,
          onSelected: () => setState(() => _lastSelected = 'Close main.dart'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: 'Open Menu Popup',
              icon: BuiIcons.threeDots,
              active: _popup != null,
              onTap: () => setState(() => _popup = _createPopup()),
            ),
          ],
          trailing: PgStatusPill(text: _lastSelected),
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) =>
                  Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Center(
                        child: Text(
                          'Last action: $_lastSelected',
                          style: TextStyle(color: palette.textMuted),
                        ),
                      ),
                      if (_popup != null)
                        BuiPanelMenuOverlay(
                          popup: _popup!,
                          viewport: constraints.biggest,
                          palette: palette,
                          onDismiss: () => setState(() => _popup = null),
                        ),
                    ],
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuOverlayCustomizerDemo extends StatefulWidget {
  const _MenuOverlayCustomizerDemo();

  @override
  State<_MenuOverlayCustomizerDemo> createState() =>
      _MenuOverlayCustomizerDemoState();
}

class _MenuOverlayCustomizerDemoState
    extends State<_MenuOverlayCustomizerDemo> {
  late final BuiPanelWorkspaceController _controller;
  String _status = 'Click ••• or right-click any tab bar';

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument();
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(
        defaultLayout: doc,
        initialDocument: doc,
        panelMenuCustomizer:
            (
              List<BuiPanelMenuEntry> entries,
              BuiPanelMenuContext ctx,
            ) => <BuiPanelMenuEntry>[
              BuiPanelMenuItem(
                id: 'custom-region',
                label: 'Inspect (${ctx.region.name})',
                onSelected: () => setState(
                  () => _status =
                      'Custom item on ${ctx.view.title} in ${ctx.region.name}',
                ),
              ),
              const BuiPanelMenuSeparator(),
              ...entries,
            ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        PgToolbar(items: <Widget>[PgStatusPill(text: _status)]),
        Expanded(child: BuiPanelWorkspace(controller: _controller)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 9. BuiPanelDropPreviewOverlay demos
// ---------------------------------------------------------------------------

class _DropPreviewTargetsDemo extends StatefulWidget {
  const _DropPreviewTargetsDemo();

  @override
  State<_DropPreviewTargetsDemo> createState() =>
      _DropPreviewTargetsDemoState();
}

class _DropPreviewTargetsDemoState extends State<_DropPreviewTargetsDemo> {
  late final BuiPanelWorkspaceController _controller;
  String _kind = 'dock-right';

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.panel(
        id: 'source-panel',
        views: <BuiViewSpec>[
          BuiLayoutBuilder.view('editor', id: 'main.dart', title: 'main.dart'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(),
      options: BuiWorkspaceOptions(initialDocument: doc),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  BuiPanelDragSession _buildSession(Size viewport) {
    final panel = _controller.rawDocument.root! as BuiPanelNode;
    final w = viewport.width;
    final h = viewport.height;
    final session = BuiPanelDragSession(
      pointerId: 1,
      sourcePanel: panel,
      movingViewId: 'main.dart',
      fromFloatingLayer: null,
      startLocal: Offset(w * 0.25, 24.0),
      sourceScreenRect: BuiPanelRect(x: 12, y: 12, w: w * 0.4, h: h - 24),
      tabBarRect: BuiPanelRect(x: 12, y: 12, w: w * 0.4, h: 34),
      tabRects: const <String, BuiPanelRect>{},
    )..active = true;

    switch (_kind) {
      case 'dock-left':
        session.currentLocal = Offset(w * 0.22, h * 0.48);
        session.target = BuiDropTargetDock(
          spec: const BuiDockTargetSpec(
            id: 'source-panel',
            edge: BuiPanelEdge.left,
          ),
          previewRect: BuiPanelRect(x: 10, y: 10, w: w * 0.45, h: h - 20),
          label: 'Split Left',
        );
      case 'tab':
        session.currentLocal = Offset(w * 0.5, 42);
        session.target = BuiDropTargetTab(
          panelId: 'source-panel',
          previewRect: BuiPanelRect(x: 24, y: 18, w: w - 48, h: h - 36),
        );
      case 'stage':
        session.currentLocal = Offset(w * 0.5, h * 0.5);
        session.target = BuiDropTargetStage(
          stageId: 'stage',
          previewRect: BuiPanelRect(x: 40, y: 24, w: w - 80, h: h - 48),
        );
      case 'float':
        session.currentLocal = Offset(w * 0.56, h * 0.34);
        session.target = BuiDropTargetFloat(
          previewRect: BuiPanelRect(
            x: w * 0.36,
            y: h * 0.24,
            w: w * 0.42,
            h: h * 0.52,
          ),
        );
      default:
        session.currentLocal = Offset(w * 0.74, h * 0.5);
        session.target = BuiDropTargetDock(
          spec: const BuiDockTargetSpec(
            id: 'source-panel',
            edge: BuiPanelEdge.right,
          ),
          previewRect: BuiPanelRect(x: w * 0.52, y: 10, w: w * 0.46, h: h - 20),
          label: 'Split Right',
        );
    }
    return session;
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: 'Split Right',
              active: _kind == 'dock-right',
              onTap: () => setState(() => _kind = 'dock-right'),
            ),
            PgChip(
              label: 'Split Left',
              active: _kind == 'dock-left',
              onTap: () => setState(() => _kind = 'dock-left'),
            ),
            PgChip(
              label: 'Add as Tab',
              active: _kind == 'tab',
              onTap: () => setState(() => _kind = 'tab'),
            ),
            PgChip(
              label: 'Dock in Stage',
              active: _kind == 'stage',
              onTap: () => setState(() => _kind = 'stage'),
            ),
            PgChip(
              label: 'Float Panel',
              active: _kind == 'float',
              onTap: () => setState(() => _kind = 'float'),
            ),
          ],
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) =>
                  BuiPanelDropPreviewOverlay(
                    session: _buildSession(constraints.biggest),
                    controller: _controller,
                    palette: palette,
                    viewport: constraints.biggest,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 10. BuiPanelUndoToast demos
// ---------------------------------------------------------------------------

class _UndoToastStandaloneDemo extends StatefulWidget {
  const _UndoToastStandaloneDemo();

  @override
  State<_UndoToastStandaloneDemo> createState() =>
      _UndoToastStandaloneDemoState();
}

class _UndoToastStandaloneDemoState extends State<_UndoToastStandaloneDemo> {
  bool _visible = true;
  bool _isMac = false;
  String _status = 'Toast visible';

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final hint = BuiPanelsKeymap.defaults().formatBinding(
      BuiPanelCommand.viewReopen,
      isMac: _isMac,
    );
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: 'Show Toast',
              active: _visible,
              onTap: () => setState(() {
                _visible = true;
                _status = 'Toast shown';
              }),
            ),
            PgChip(
              label: _isMac ? 'macOS (⇧⌘T)' : 'Win/Linux (Ctrl+Shift+T)',
              onTap: () => setState(() => _isMac = !_isMac),
            ),
          ],
          trailing: PgStatusPill(text: _status),
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Center(
                  child: Text(
                    _status,
                    style: TextStyle(color: palette.textMuted),
                  ),
                ),
                if (_visible)
                  BuiPanelUndoToast(
                    toast: const BuiUndoToastState(
                      viewId: 'shader.glsl',
                      title: 'shader.glsl',
                    ),
                    palette: palette,
                    shortcutHint: hint,
                    onUndo: () => setState(() {
                      _visible = false;
                      _status = 'Restored "shader.glsl" via Undo';
                    }),
                    onDismiss: () => setState(() {
                      _visible = false;
                      _status = 'Dismissed toast';
                    }),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _UndoToastLiveDemo extends StatefulWidget {
  const _UndoToastLiveDemo();

  @override
  State<_UndoToastLiveDemo> createState() => _UndoToastLiveDemoState();
}

class _UndoToastLiveDemoState extends State<_UndoToastLiveDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument();
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(
        defaultLayout: doc,
        initialDocument: doc,
        undoToastDuration: const Duration(seconds: 8),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Close Focused Tab',
                icon: BuiIcons.x,
                onTap: _controller.focusedViewId == null
                    ? null
                    : () => _controller.closeView(_controller.focusedViewId!),
              ),
              PgChip(
                label: 'Reopen Closed (${_controller.closedTabs.length})',
                icon: BuiIcons.undo,
                onTap: _controller.canUndoClose ? _controller.undoClose : null,
              ),
              PgChip(label: 'Reset', onTap: _controller.reset),
            ],
          ),
          Expanded(
            child: BuiPanelWorkspace(
              controller: _controller,
              showUndoToast: true,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 11. BuiHiddenPanelsTray demos
// ---------------------------------------------------------------------------

class _HiddenTrayWorkflowDemo extends StatefulWidget {
  const _HiddenTrayWorkflowDemo();

  @override
  State<_HiddenTrayWorkflowDemo> createState() =>
      _HiddenTrayWorkflowDemoState();
}

class _HiddenTrayWorkflowDemoState extends State<_HiddenTrayWorkflowDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument();
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
    _controller.hidePanel('bottom-pane');
    _controller.hidePanel('right-pane');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Hide Focused Panel',
                icon: BuiIcons.hideOn,
                onTap: _controller.focusedPanelId == null
                    ? null
                    : () => _controller.hidePanel(_controller.focusedPanelId!),
              ),
              PgChip(
                label: 'Reset',
                onTap: () {
                  _controller.reset();
                  _controller.hidePanel('bottom-pane');
                },
              ),
            ],
            trailing: PgStatusPill(
              text: '${_controller.hiddenPanels.length} hidden',
            ),
          ),
          Expanded(
            child: BuiPanelWorkspace(
              controller: _controller,
              showHiddenPanelsTray: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _HiddenTrayStandaloneDemo extends StatefulWidget {
  const _HiddenTrayStandaloneDemo();

  @override
  State<_HiddenTrayStandaloneDemo> createState() =>
      _HiddenTrayStandaloneDemoState();
}

class _HiddenTrayStandaloneDemoState extends State<_HiddenTrayStandaloneDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument(includeFloat: true);
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
    _controller.hidePanel('bottom-pane');
    _controller.hidePanel('float-viewport');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Hide Inspector',
                icon: BuiIcons.hideOn,
                onTap: () => _controller.hidePanel('right-pane'),
              ),
              PgChip(
                label: 'Hide Console',
                icon: BuiIcons.hideOn,
                onTap: () => _controller.hidePanel('bottom-pane'),
              ),
              PgChip(
                label: 'Reset Hidden',
                onTap: () {
                  _controller.reset();
                  _controller.hidePanel('bottom-pane');
                  _controller.hidePanel('float-viewport');
                },
              ),
            ],
          ),
          Expanded(
            child: ColoredBox(
              color: palette.background,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Center(
                    child: Text(
                      _controller.hiddenPanels.isEmpty
                          ? 'All panels restored! Click Hide buttons above.'
                          : 'Click any chip in the bottom-left tray to restore.',
                      style: TextStyle(color: palette.textMuted),
                    ),
                  ),
                  BuiHiddenPanelsTray(
                    controller: _controller,
                    palette: palette,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 12. BuiPanelShortcutsOverlay demos
// ---------------------------------------------------------------------------

class _ShortcutsOverlayDemo extends StatefulWidget {
  const _ShortcutsOverlayDemo({required this.freeMode});

  final bool freeMode;

  @override
  State<_ShortcutsOverlayDemo> createState() => _ShortcutsOverlayDemoState();
}

class _ShortcutsOverlayDemoState extends State<_ShortcutsOverlayDemo> {
  late BuiPanelWorkspaceController _controller;
  bool _isMac = false;
  bool _open = true;

  @override
  void initState() {
    super.initState();
    _controller = _makeController();
  }

  BuiPanelWorkspaceController _makeController() {
    return BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(),
      options: BuiWorkspaceOptions(
        navigationMode: widget.freeMode
            ? BuiNavigationMode.free
            : BuiNavigationMode.docked,
        isMac: _isMac,
      ),
    );
  }

  void _toggleMac() {
    final old = _controller;
    setState(() {
      _isMac = !_isMac;
      _controller = _makeController();
    });
    old.dispose();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: _open ? 'Hide Cheat-Sheet' : 'Show Cheat-Sheet',
              active: _open,
              onTap: () => setState(() => _open = !_open),
            ),
            PgChip(
              label: _isMac ? 'macOS Glyphs (⌘)' : 'Windows/Linux (Ctrl)',
              onTap: _toggleMac,
            ),
          ],
          trailing: PgStatusPill(
            text: widget.freeMode ? 'Mode: free' : 'Mode: docked',
            accent: true,
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Center(
                  child: PgChip(
                    label: 'Open BuiPanelShortcutsOverlay',
                    active: true,
                    onTap: () => setState(() => _open = true),
                  ),
                ),
                if (_open)
                  BuiPanelShortcutsOverlay(
                    controller: _controller,
                    palette: palette,
                    onDismiss: () => setState(() => _open = false),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 13. BuiFreeNavGestureOverlay demos
// ---------------------------------------------------------------------------

class _FreeNavMarqueeDemo extends StatefulWidget {
  const _FreeNavMarqueeDemo();

  @override
  State<_FreeNavMarqueeDemo> createState() => _FreeNavMarqueeDemoState();
}

class _FreeNavMarqueeDemoState extends State<_FreeNavMarqueeDemo> {
  Offset? _dragStart;
  Offset? _dragCurrent;
  BuiPanelRect _marquee = const BuiPanelRect(x: 68, y: 42, w: 180, h: 120);
  BuiPanelRect _snapPreview = const BuiPanelRect(x: 16, y: 16, w: 260, h: 220);

  void _updateFromDrag(Size size) {
    final a = _dragStart;
    final b = _dragCurrent;
    if (a == null || b == null) return;
    final left = a.dx < b.dx ? a.dx : b.dx;
    final top = a.dy < b.dy ? a.dy : b.dy;
    final w = (a.dx - b.dx).abs();
    final h = (a.dy - b.dy).abs();
    final cx = left + w * 0.5;
    final halfW = size.width * 0.5;
    setState(() {
      _marquee = BuiPanelRect(x: left, y: top, w: w, h: h);
      _snapPreview = cx < halfW
          ? BuiPanelRect(x: 10, y: 10, w: halfW - 15, h: size.height - 20)
          : BuiPanelRect(
              x: halfW + 5,
              y: 10,
              w: halfW - 15,
              h: size.height - 20,
            );
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Column(
      children: <Widget>[
        const PgToolbar(
          items: <Widget>[
            PgStatusPill(
              text: 'Drag anywhere below to draw a marquee & snap preview',
              accent: true,
            ),
          ],
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final size = constraints.biggest;
                return Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (PointerDownEvent ev) {
                    _dragStart = ev.localPosition;
                    _dragCurrent = ev.localPosition;
                  },
                  onPointerMove: (PointerMoveEvent ev) {
                    _dragCurrent = ev.localPosition;
                    _updateFromDrag(size);
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Container(
                              margin: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: palette.panel,
                                borderRadius: BorderRadius.circular(
                                  palette.panelRadius,
                                ),
                                border: Border.all(color: palette.border),
                              ),
                              child: Center(
                                child: Text(
                                  'Left Split Candidate',
                                  style: TextStyle(color: palette.textMuted),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              margin: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: palette.panel,
                                borderRadius: BorderRadius.circular(
                                  palette.panelRadius,
                                ),
                                border: Border.all(color: palette.border),
                              ),
                              child: Center(
                                child: Text(
                                  'Right Split Candidate',
                                  style: TextStyle(color: palette.textMuted),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      BuiFreeNavGestureOverlay(
                        marquee: _marquee,
                        snapPreview: _snapPreview,
                        palette: palette,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FreeNavLiveCanvasDemo extends StatefulWidget {
  const _FreeNavLiveCanvasDemo();

  @override
  State<_FreeNavLiveCanvasDemo> createState() => _FreeNavLiveCanvasDemoState();
}

class _FreeNavLiveCanvasDemoState extends State<_FreeNavLiveCanvasDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument();
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(
        navigationMode: BuiNavigationMode.free,
        defaultLayout: doc,
        initialDocument: doc,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Frame Stage',
                icon: BuiIcons.fullscreenEnter,
                onTap: _controller.frameStage,
              ),
              PgChip(
                label: 'Overview',
                icon: BuiIcons.zoomAll,
                onTap: _controller.overview,
              ),
              PgChip(
                label: 'Zoom In',
                icon: BuiIcons.zoomIn,
                onTap: () => _controller.zoomCamera(0.8, 300, 180),
              ),
              PgChip(
                label: 'Snap Finish',
                onTap: _controller.finishCameraGesture,
              ),
            ],
            trailing: PgStatusPill(
              text: 'Framed: ${_controller.framedNodeId ?? "overview"}',
            ),
          ),
          Expanded(child: BuiPanelWorkspace(controller: _controller)),
        ],
      ),
    );
  }
}
