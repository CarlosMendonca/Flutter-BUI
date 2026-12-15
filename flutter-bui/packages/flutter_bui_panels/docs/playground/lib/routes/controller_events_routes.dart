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

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

import 'playground_helpers.dart';

/// All interactive routes for Group 2: Controller & Events.
List<PlaygroundRouteSpec> buildControllerEventsRoutes() =>
    <PlaygroundRouteSpec>[
      PlaygroundRouteSpec(
        route: '/controller/open-and-placement',
        title: 'Controller — Open Views & Placement',
        group: 'Controller & Events',
        builder: (_) => const _ControllerOpenPlacementDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/controller/dock-float-hide',
        title: 'Controller — Dock, Float, Hide & Split',
        group: 'Controller & Events',
        builder: (_) => const _ControllerMutationsDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/views-badges/dynamic-metadata',
        title: 'Views & Badges — Dynamic Handle Metadata',
        group: 'Controller & Events',
        builder: (_) => const _ViewsBadgesDynamicDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/views-badges/rules-and-menus',
        title: 'Views & Badges — Rules, Accessories & Menus',
        group: 'Controller & Events',
        builder: (_) => const _ViewsRulesMenusDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/events-guards/event-stream',
        title: 'Events — Live BuiWorkspaceEvent Stream',
        group: 'Controller & Events',
        builder: (_) => const _WorkspaceEventStreamDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/events-guards/close-guards',
        title: 'Close Guards — Dirty Tabs & Force Close',
        group: 'Controller & Events',
        builder: (_) => const _CloseGuardsDemo(),
      ),
    ];

// ---------------------------------------------------------------------------
// 1. Open Views & Placement
// ---------------------------------------------------------------------------

class _ControllerOpenPlacementDemo extends StatefulWidget {
  const _ControllerOpenPlacementDemo();

  @override
  State<_ControllerOpenPlacementDemo> createState() =>
      _ControllerOpenPlacementDemoState();
}

class _ControllerOpenPlacementDemoState
    extends State<_ControllerOpenPlacementDemo> {
  late final BuiPanelWorkspaceController _controller;
  int _counter = 1;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        weights: const <double>[1.0, 2.4],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.view('files', id: 'files'),
          BuiLayoutBuilder.stage(
            id: 'stage',
            child: BuiLayoutBuilder.view(
              'editor',
              id: 'main.dart',
              title: 'main.dart',
              params: const <String, Object?>{'file': 'main.dart'},
            ),
          ),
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
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: 'Open in Stage',
                icon: BuiIcons.fileText,
                onTap: () {
                  final n = _counter++;
                  _controller.openView(
                    'editor',
                    options: BuiOpenViewOptions(
                      title: 'doc_$n.dart',
                      params: <String, Object?>{'file': 'doc_$n.dart'},
                      placement: const BuiPanelPlacement.stage(),
                    ),
                  );
                },
              ),
              PgChip(
                label: 'Open Side',
                icon: BuiIcons.splitHorizontal,
                onTap: () => _controller.openView(
                  'console',
                  options: const BuiOpenViewOptions(
                    placement: BuiPanelPlacement.side(),
                  ),
                ),
              ),
              PgChip(
                label: 'Open Float (Singleton)',
                icon: BuiIcons.window,
                onTap: () => _controller.openView(
                  'inspector',
                  options: const BuiOpenViewOptions(
                    placement: BuiPanelPlacement.float(),
                    reuse: BuiViewReuse.auto,
                  ),
                ),
              ),
              PgChip(label: 'Reset', onTap: _controller.reset),
            ],
            trailing: PgStatusPill(text: '${_controller.views.length} views'),
          ),
          Expanded(child: BuiPanelWorkspace(controller: _controller)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Dock, Float, Hide, Split, Equalize
// ---------------------------------------------------------------------------

class _ControllerMutationsDemo extends StatefulWidget {
  const _ControllerMutationsDemo();

  @override
  State<_ControllerMutationsDemo> createState() =>
      _ControllerMutationsDemoState();
}

class _ControllerMutationsDemoState extends State<_ControllerMutationsDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument();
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
        final focusedView = _controller.focusedViewId;
        final focusedPanel = _controller.focusedPanelId;
        return Column(
          children: <Widget>[
            PgToolbar(
              items: <Widget>[
                PgChip(
                  label: 'Toggle Dock/Float',
                  icon: BuiIcons.window,
                  onTap: focusedPanel == null
                      ? null
                      : () => _controller.toggleDock(focusedPanel),
                ),
                PgChip(
                  label: 'Split Right',
                  icon: BuiIcons.splitHorizontal,
                  onTap: focusedView == null
                      ? null
                      : () => _controller.splitView(
                          focusedView,
                          edge: BuiPanelEdge.right,
                        ),
                ),
                PgChip(
                  label: 'Hide Panel',
                  icon: BuiIcons.hideOn,
                  onTap: focusedPanel == null
                      ? null
                      : () => _controller.hidePanel(focusedPanel),
                ),
                PgChip(
                  label: 'Equalize Root',
                  onTap: () => _controller.equalizeSplit('root-row'),
                ),
                PgChip(label: 'Reset', onTap: _controller.reset),
              ],
            ),
            Expanded(child: BuiPanelWorkspace(controller: _controller)),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Views, Badges & Dynamic Metadata
// ---------------------------------------------------------------------------

class _ViewsBadgesDynamicDemo extends StatefulWidget {
  const _ViewsBadgesDynamicDemo();

  @override
  State<_ViewsBadgesDynamicDemo> createState() =>
      _ViewsBadgesDynamicDemoState();
}

class _ViewsBadgesDynamicDemoState extends State<_ViewsBadgesDynamicDemo> {
  late final BuiPanelWorkspaceController _controller;
  int _errors = 4;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        weights: const <double>[1.3, 1.0],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.panel(
            id: 'main-tabs',
            views: <BuiViewSpec>[
              BuiLayoutBuilder.view(
                'diagnostics',
                id: 'problems',
                title: 'Problems',
              ),
              BuiLayoutBuilder.view(
                'editor',
                id: 'main.dart',
                title: 'main.dart',
              ),
            ],
          ),
          BuiLayoutBuilder.view('inspector', id: 'inspector'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        ...buildStandardPlaygroundTypes(),
        'diagnostics': BuiPanelViewType(
          type: 'diagnostics',
          title: 'Problems',
          icon: BuiIcons.error,
          builder: (_, BuiPanelViewHandle handle) => PgPanelContent(
            title: 'Dynamic Tab Metadata',
            subtitle:
                'Mutate title, icon, and BuiPanelBadge live via BuiPanelViewHandle.',
            icon: handle.icon ?? BuiIcons.error,
            footer: Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                PgChip(
                  label: 'Dot Badge',
                  onTap: () => handle.setBadge(const BuiPanelBadge.dot()),
                ),
                PgChip(
                  label: 'Count Badge (+1)',
                  onTap: () {
                    _errors += 1;
                    handle.setBadge(BuiPanelBadge.text('$_errors'));
                  },
                ),
                PgChip(
                  label: 'Clear Badge',
                  onTap: () => handle.setBadge(null),
                ),
                PgChip(
                  label: 'Swap Icon',
                  onTap: () => handle.setIcon(
                    handle.icon == BuiIcons.error
                        ? BuiIcons.checkmark
                        : BuiIcons.error,
                  ),
                ),
                PgChip(
                  label: 'Rename',
                  onTap: () => handle.setTitle(
                    handle.title == 'Problems' ? 'Diagnostics' : 'Problems',
                  ),
                ),
              ],
            ),
          ),
        ),
      },
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
    _controller.setBadge('problems', BuiPanelBadge.text('$_errors'));
    _controller.setBadge('main.dart', const BuiPanelBadge.dot());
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
// 4. Rules, Accessories & Custom Menus
// ---------------------------------------------------------------------------

class _ViewsRulesMenusDemo extends StatefulWidget {
  const _ViewsRulesMenusDemo();

  @override
  State<_ViewsRulesMenusDemo> createState() => _ViewsRulesMenusDemoState();
}

class _ViewsRulesMenusDemoState extends State<_ViewsRulesMenusDemo> {
  late final BuiPanelWorkspaceController _controller;
  String _menuNote = 'Try dragging or clicking ••• on the Locked Sidebar';

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        weights: const <double>[1.1, 1.9],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.view('locked', id: 'locked-nav'),
          BuiLayoutBuilder.stage(
            child: BuiLayoutBuilder.view(
              'editor',
              id: 'scene.dart',
              title: 'scene.dart',
            ),
          ),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        ...buildStandardPlaygroundTypes(),
        'locked': BuiPanelViewType(
          type: 'locked',
          title: 'Locked Sidebar',
          icon: BuiIcons.locked,
          rules: const BuiViewRules(
            singleton: true,
            closable: false,
            allow: BuiPanelAllow(
              stage: false,
              dock: true,
              float: false,
              split: true,
            ),
          ),
          accessoryBuilder: (_, BuiPanelViewHandle handle) => PgChip(
            label: 'Ping',
            onTap: () {
              handle.setBadge(const BuiPanelBadge.dot());
              setState(
                () =>
                    _menuNote = 'Accessory button clicked on ${handle.viewId}',
              );
            },
          ),
          menuBuilder: (BuiPanelViewInfo info) => <BuiPanelMenuEntry>[
            BuiPanelMenuItem(
              id: 'refresh-nav',
              label: 'Refresh ${info.title}',
              onSelected: () =>
                  setState(() => _menuNote = 'menuBuilder: Refresh ${info.id}'),
            ),
          ],
          builder: (_, _) => const PgPanelContent(
            title: 'BuiViewRules + Accessory + Menu',
            subtitle:
                'closable: false, singleton: true, allow(stage: false, float: false).',
            icon: BuiIcons.locked,
            lines: <String>[
              '• Close button hidden by closable: false',
              '• Float menu item omitted by allow.float: false',
              '• Trailing "Ping" chip rendered by accessoryBuilder',
            ],
          ),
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
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        PgToolbar(items: <Widget>[PgStatusPill(text: _menuNote)]),
        Expanded(child: BuiPanelWorkspace(controller: _controller)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Event Stream Inspector
// ---------------------------------------------------------------------------

class _WorkspaceEventStreamDemo extends StatefulWidget {
  const _WorkspaceEventStreamDemo();

  @override
  State<_WorkspaceEventStreamDemo> createState() =>
      _WorkspaceEventStreamDemoState();
}

class _WorkspaceEventStreamDemoState extends State<_WorkspaceEventStreamDemo> {
  late final BuiPanelWorkspaceController _controller;
  StreamSubscription<BuiWorkspaceEvent>? _sub;
  final List<String> _events = <String>['Listening to controller.events…'];
  int _docCount = 1;

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.row(
        weights: const <double>[1.6, 1.1],
        children: <BuiLayoutSpec>[
          BuiLayoutBuilder.stage(
            child: BuiLayoutBuilder.view(
              'editor',
              id: 'main.dart',
              title: 'main.dart',
            ),
          ),
          BuiLayoutBuilder.view('inspector', id: 'inspector'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
    _sub = _controller.events.listen((BuiWorkspaceEvent ev) {
      final label = switch (ev) {
        BuiWorkspaceOpenEvent(:final view) =>
          'OpenEvent(${view.id}, ${view.placement.name})',
        BuiWorkspaceCloseEvent(:final view) => 'CloseEvent(${view.id})',
        BuiWorkspaceFocusEvent(:final viewId) => 'FocusEvent($viewId)',
        BuiWorkspaceNavigateEvent(:final framedId) =>
          'NavigateEvent(${framedId ?? "overview"})',
        BuiWorkspaceChangeEvent(:final document) =>
          'ChangeEvent(${document.views.length} views)',
      };
      if (!mounted) return;
      setState(() {
        _events.insert(0, label);
        if (_events.length > 18) {
          _events.removeRange(18, _events.length);
        }
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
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
              label: 'Open Tab',
              icon: BuiIcons.add,
              onTap: () {
                final n = _docCount++;
                _controller.openView(
                  'editor',
                  options: BuiOpenViewOptions(
                    title: 'file_$n.dart',
                    placement: const BuiPanelPlacement.stage(),
                  ),
                );
              },
            ),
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
              label: 'Clear Log',
              onTap: () => setState(() => _events.clear()),
            ),
          ],
        ),
        Expanded(
          child: Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: BuiPanelWorkspace(controller: _controller),
              ),
              Container(width: 1.0, color: palette.border),
              Expanded(
                flex: 2,
                child: ColoredBox(
                  color: palette.panel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10.0,
                          vertical: 6.0,
                        ),
                        decoration: BoxDecoration(
                          color: palette.tabbar,
                          border: Border(
                            bottom: BorderSide(color: palette.border),
                          ),
                        ),
                        child: Text(
                          'BuiWorkspaceEvent Log',
                          style: TextStyle(
                            color: palette.textHi,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.all(8.0),
                          itemCount: _events.length,
                          itemBuilder: (_, int i) => Padding(
                            padding: const EdgeInsets.only(bottom: 4.0),
                            child: Text(
                              _events[i],
                              style: TextStyle(
                                color: i == 0
                                    ? palette.accent
                                    : palette.textMuted,
                                fontSize: 11.0,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Close Guards & Force Close
// ---------------------------------------------------------------------------

class _CloseGuardsDemo extends StatefulWidget {
  const _CloseGuardsDemo();

  @override
  State<_CloseGuardsDemo> createState() => _CloseGuardsDemoState();
}

class _CloseGuardsDemoState extends State<_CloseGuardsDemo> {
  late final BuiPanelWorkspaceController _controller;
  bool _dirty = true;
  String _status = 'main.dart is dirty — normal close is blocked';

  @override
  void initState() {
    super.initState();
    final doc = BuiLayoutBuilder.createDocument(
      root: BuiLayoutBuilder.panel(
        id: 'guard-docs',
        views: <BuiViewSpec>[
          BuiLayoutBuilder.view('guarded', id: 'main.dart', title: 'main.dart'),
          BuiLayoutBuilder.view('editor', id: 'notes.md', title: 'notes.md'),
        ],
      ),
    );
    _controller = BuiPanelWorkspaceController(
      types: <String, BuiPanelViewType>{
        ...buildStandardPlaygroundTypes(),
        'guarded': BuiPanelViewType(
          type: 'guarded',
          title: 'main.dart',
          icon: BuiIcons.fileText,
          builder: (_, BuiPanelViewHandle handle) => PgPanelContent(
            title: _dirty ? 'Unsaved Changes (Close Guarded)' : 'Saved',
            subtitle: _dirty
                ? 'Notice the amber dirty dot on the tab. Clicking × is blocked.'
                : 'Guard cleared — clicking × will close and trigger Undo Toast.',
            icon: BuiIcons.fileText,
            footer: Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: <Widget>[
                PgChip(
                  label: _dirty ? 'Save Document' : 'Modify (Dirty)',
                  active: _dirty,
                  onTap: () {
                    setState(() {
                      _dirty = !_dirty;
                      _status = _dirty
                          ? 'Guard active: closeView returns false'
                          : 'Saved: closeView allowed';
                    });
                    _controller.setBadge(
                      'main.dart',
                      _dirty ? const BuiPanelBadge.dot() : null,
                    );
                  },
                ),
                PgChip(
                  label: 'Try Normal Close',
                  onTap: () {
                    final ok = _controller.closeView('main.dart');
                    setState(
                      () => _status = ok
                          ? 'Closed normally'
                          : 'Blocked by BuiPanelCloseGuard!',
                    );
                  },
                ),
                PgChip(
                  label: 'Force Close (force: true)',
                  danger: true,
                  onTap: () {
                    _controller.closeView('main.dart', force: true);
                    setState(() => _status = 'Force-closed guarded tab');
                  },
                ),
              ],
            ),
          ),
        ),
      },
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
    _controller.setPrimaryCloseGuard('main.dart', () => !_dirty);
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
                label: 'Reset Demo',
                icon: BuiIcons.fileRefresh,
                onTap: () {
                  setState(() {
                    _dirty = true;
                    _status = 'Reset with active close guard';
                  });
                  _controller.reset();
                  _controller.setPrimaryCloseGuard('main.dart', () => !_dirty);
                  _controller.setBadge('main.dart', const BuiPanelBadge.dot());
                },
              ),
            ],
            trailing: PgStatusPill(text: _status, accent: _dirty),
          ),
          Expanded(child: BuiPanelWorkspace(controller: _controller)),
        ],
      ),
    );
  }
}
