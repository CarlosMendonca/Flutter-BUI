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

import 'playground_helpers.dart';

/// All interactive routes for Group 4: Navigation & Keymap.
List<PlaygroundRouteSpec> buildNavigationKeymapRoutes() =>
    <PlaygroundRouteSpec>[
      PlaygroundRouteSpec(
        route: '/navigation/free-camera',
        title: 'Navigation — Free Camera & Spring Physics',
        group: 'Navigation & Keymap',
        builder: (_) => const _FreeCameraDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/navigation/framings-and-directional',
        title: 'Navigation — Saved Framings & 2D Focus',
        group: 'Navigation & Keymap',
        builder: (_) => const _FramingsAndDirectionalDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/keymap/command-palette',
        title: 'Keymap — Command Palette & Formatting',
        group: 'Navigation & Keymap',
        builder: (_) => const _KeymapCommandPaletteDemo(),
      ),
      PlaygroundRouteSpec(
        route: '/keymap/rebind-and-gestures',
        title: 'Keymap — Live Rebind & Gesture Chords',
        group: 'Navigation & Keymap',
        builder: (_) => const _KeymapRebindDemo(),
      ),
    ];

// ---------------------------------------------------------------------------
// 1. Free Navigation Spring Camera
// ---------------------------------------------------------------------------

class _FreeCameraDemo extends StatefulWidget {
  const _FreeCameraDemo();

  @override
  State<_FreeCameraDemo> createState() => _FreeCameraDemoState();
}

class _FreeCameraDemoState extends State<_FreeCameraDemo> {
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
      builder: (BuildContext context, _) {
        final cam = _controller.cameraRect;
        final nav = _controller.navigation;
        return Column(
          children: <Widget>[
            PgToolbar(
              items: <Widget>[
                PgChip(
                  label: 'Frame Stage',
                  icon: BuiIcons.fullscreenEnter,
                  active: _controller.framedNodeId == 'stage',
                  onTap: _controller.frameStage,
                ),
                PgChip(
                  label: 'Frame Files',
                  active: _controller.framedNodeId == 'left-pane',
                  onTap: () => _controller.framePanel('left-pane'),
                ),
                PgChip(
                  label: 'Step Out',
                  onTap: _controller.framedNodeId != null
                      ? _controller.stepOut
                      : null,
                ),
                PgChip(
                  label: 'Overview',
                  icon: BuiIcons.zoomAll,
                  active: nav.isOverview,
                  onTap: _controller.toggleOverview,
                ),
                PgChip(
                  label: 'Back',
                  icon: BuiIcons.back,
                  onTap: nav.canGoBack ? _controller.navigateBack : null,
                ),
                PgChip(
                  label: 'Fwd',
                  icon: BuiIcons.forward,
                  onTap: nav.canGoForward ? _controller.navigateForward : null,
                ),
                PgChip(
                  label: 'Zoom In',
                  icon: BuiIcons.zoomIn,
                  onTap: () => _controller.zoomCamera(0.82, 320, 180),
                ),
                PgChip(label: 'Snap', onTap: _controller.finishCameraGesture),
              ],
              trailing: PgStatusPill(
                text:
                    'cam: (${cam.x.toStringAsFixed(2)}, ${cam.y.toStringAsFixed(2)}, ${cam.w.toStringAsFixed(2)}×${cam.h.toStringAsFixed(2)})',
              ),
            ),
            Expanded(child: BuiPanelWorkspace(controller: _controller)),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Saved Framings & 2D Directional Navigation
// ---------------------------------------------------------------------------

class _FramingsAndDirectionalDemo extends StatefulWidget {
  const _FramingsAndDirectionalDemo();

  @override
  State<_FramingsAndDirectionalDemo> createState() =>
      _FramingsAndDirectionalDemoState();
}

class _FramingsAndDirectionalDemoState
    extends State<_FramingsAndDirectionalDemo> {
  late final BuiPanelWorkspaceController _controller;
  int _presetCounter = 1;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument();
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(
        navigationMode: BuiNavigationMode.docked,
        defaultLayout: doc,
        initialDocument: doc,
      ),
    );
    _controller.frameStage();
    _controller.saveFraming('Stage Focus');
    _controller.overview();
    _controller.saveFraming('Full Overview');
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
        final framings = _controller.navigation.framings;
        return Column(
          children: <Widget>[
            PgToolbar(
              items: <Widget>[
                PgChip(label: '←', onTap: _controller.navigateLeft),
                PgChip(label: '→', onTap: _controller.navigateRight),
                PgChip(label: '↑', onTap: _controller.navigateUp),
                PgChip(label: '↓', onTap: _controller.navigateDown),
                PgChip(
                  label: 'Save Framing',
                  icon: BuiIcons.bookmarks,
                  onTap: () =>
                      _controller.saveFraming('View ${_presetCounter++}'),
                ),
                for (final BuiFraming f in framings)
                  PgChip(
                    label: f.name,
                    onTap: () => _controller.goFraming(f.id),
                  ),
              ],
              trailing: PgStatusPill(
                text: 'Focused: ${_controller.focusedViewId ?? "none"}',
              ),
            ),
            Expanded(child: BuiPanelWorkspace(controller: _controller)),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Keymap Command Palette
// ---------------------------------------------------------------------------

class _KeymapCommandPaletteDemo extends StatefulWidget {
  const _KeymapCommandPaletteDemo();

  @override
  State<_KeymapCommandPaletteDemo> createState() =>
      _KeymapCommandPaletteDemoState();
}

class _KeymapCommandPaletteDemoState extends State<_KeymapCommandPaletteDemo> {
  late final BuiPanelWorkspaceController _controller;
  bool _isMac = false;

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
    final palette = BuiPanelPalette.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) => Column(
        children: <Widget>[
          PgToolbar(
            items: <Widget>[
              PgChip(
                label: _isMac
                    ? 'Format: macOS (⌘)'
                    : 'Format: Win/Linux (Ctrl)',
                active: _isMac,
                onTap: () => setState(() => _isMac = !_isMac),
              ),
              PgChip(
                label: 'Toggle Shortcuts Overlay',
                onTap: () =>
                    _controller.executeCommand(BuiPanelCommand.shortcutsToggle),
              ),
              PgChip(label: 'Reset', onTap: _controller.reset),
            ],
            trailing: PgStatusPill(
              text: 'Focused: ${_controller.focusedViewId ?? "none"}',
            ),
          ),
          Expanded(
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 245.0,
                  child: ColoredBox(
                    color: palette.panel,
                    child: ListView(
                      padding: const EdgeInsets.all(6.0),
                      children: <Widget>[
                        for (final BuiPanelCommand cmd
                            in BuiPanelCommand.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4.0),
                            child: GestureDetector(
                              onTap: () => _controller.executeCommand(cmd),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8.0,
                                  vertical: 5.0,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.tabbar,
                                  borderRadius: BorderRadius.circular(5.0),
                                  border: Border.all(color: palette.border),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        cmd.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: palette.text,
                                          fontSize: 11.0,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _controller.keymap.formatBinding(
                                            cmd,
                                            isMac: _isMac,
                                          ) ??
                                          '—',
                                      style: TextStyle(
                                        color: palette.accent,
                                        fontSize: 10.0,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Container(width: 1.0, color: palette.border),
                Expanded(child: BuiPanelWorkspace(controller: _controller)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Live Rebind & Gesture Chords
// ---------------------------------------------------------------------------

class _KeymapRebindDemo extends StatefulWidget {
  const _KeymapRebindDemo();

  @override
  State<_KeymapRebindDemo> createState() => _KeymapRebindDemoState();
}

class _KeymapRebindDemoState extends State<_KeymapRebindDemo> {
  BuiPanelsKeymap _keymap = BuiPanelsKeymap.defaults();
  final BuiGestureKeys _gestures = BuiGestureKeys.defaults();
  String _matchProbe = 'Press a button to rebind or test keystroke matching';

  void _applyStudioBindings() {
    setState(() {
      _keymap = BuiPanelsKeymap.defaults()
          .mergedWith(const <BuiPanelCommand, String?>{
            BuiPanelCommand.panelFloat: 'Mod+Alt+F',
            BuiPanelCommand.panelHide: 'Mod+Alt+H',
            BuiPanelCommand.viewClose: 'Mod+Shift+W',
          });
      _matchProbe = 'Applied custom bindings via mergedWith(...)';
    });
  }

  void _unbindClose() {
    setState(() {
      _keymap = _keymap.unbind(BuiPanelCommand.viewClose);
      _matchProbe = 'Unbound BuiPanelCommand.viewClose';
    });
  }

  void _testMatch() {
    final matches = _keymap.matchingCommands(
      const BuiPanelKeystroke(
        key: 'f',
        modifiers: BuiKeyModifiers(control: true, alt: true),
      ),
    );
    setState(() {
      _matchProbe = matches.isEmpty
          ? 'Ctrl+Alt+F matched nothing (apply custom bindings first)'
          : 'Ctrl+Alt+F matched: ${matches.map((BuiPanelCommand c) => c.name).join(', ')}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: 'Apply Custom Bindings',
              active: _keymap.bindingFor(BuiPanelCommand.panelFloat) != null,
              onTap: _applyStudioBindings,
            ),
            PgChip(label: 'Unbind Close', onTap: _unbindClose),
            PgChip(label: 'Test Ctrl+Alt+F', onTap: _testMatch),
            PgChip(
              label: 'Defaults',
              onTap: () => setState(() {
                _keymap = BuiPanelsKeymap.defaults();
                _matchProbe = 'Restored BuiPanelsKeymap.defaults()';
              }),
            ),
          ],
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10.0),
                      decoration: BoxDecoration(
                        color: palette.panel,
                        borderRadius: BorderRadius.circular(6.0),
                        border: Border.all(color: palette.border),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Keymap Bindings',
                              style: TextStyle(
                                color: palette.textHi,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.0,
                              ),
                            ),
                            const SizedBox(height: 6.0),
                            for (final BuiPanelCommand cmd
                                in const <BuiPanelCommand>[
                                  BuiPanelCommand.frameToggle,
                                  BuiPanelCommand.viewClose,
                                  BuiPanelCommand.viewReopen,
                                  BuiPanelCommand.panelFloat,
                                  BuiPanelCommand.panelHide,
                                  BuiPanelCommand.navigationOverview,
                                ])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4.0),
                                child: Text(
                                  '${cmd.name}: ${_keymap.bindingFor(cmd) ?? "(unbound)"}',
                                  style: TextStyle(
                                    color: palette.text,
                                    fontSize: 11.0,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8.0),
                            Text(
                              _matchProbe,
                              style: TextStyle(
                                color: palette.accent,
                                fontSize: 11.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10.0),
                      decoration: BoxDecoration(
                        color: palette.panel,
                        borderRadius: BorderRadius.circular(6.0),
                        border: Border.all(color: palette.border),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'BuiGestureKeys.defaults()',
                              style: TextStyle(
                                color: palette.textHi,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.0,
                              ),
                            ),
                            const SizedBox(height: 6.0),
                            Text(
                              'pan: ${_gestures.pan}\n'
                              'scale: ${_gestures.scale}\n'
                              'rect: ${_gestures.rect}\n'
                              'step: ${_gestures.step}\n'
                              'touchScale: ${_gestures.touchScale}',
                              style: TextStyle(
                                color: palette.textMuted,
                                fontSize: 11.0,
                                fontFamily: 'monospace',
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
