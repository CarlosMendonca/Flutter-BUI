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
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

import 'src/json_layout_modal.dart';
import 'src/showcase_presets.dart';
import 'src/showcase_views.dart';

export 'src/showcase_presets.dart';
export 'src/showcase_views.dart';

void main() {
  final themeParam = Uri.base.queryParameters['theme']?.toLowerCase();
  final initialIsDark = themeParam != 'light';
  runApp(BuiPanelsShowcaseShell(initialIsDark: initialIsDark));
}

enum _ToolbarDropdown { openView, hiddenPanels }

/// Full interactive BUI Panels Showcase Application recreating upstream
/// `basic.rs`, `ide.rs`, and the `https://bui.preetham.top/panels` playground
/// inside native Blender 5.x desktop & web chrome.
class BuiPanelsShowcaseShell extends StatefulWidget {
  const BuiPanelsShowcaseShell({
    super.key,
    this.initialPreset = BuiPanelsPreset.ide,
    this.initialNavigationMode,
    this.initialIsDark = true,
    this.initialScale = 1.0,
    this.initialFocusMode = BuiFocusMode.blenderClassic,
    this.initialIncludeFloatingInIde = true,
    this.animationsEnabled = true,
  });

  final BuiPanelsPreset initialPreset;
  final BuiNavigationMode? initialNavigationMode;
  final bool initialIsDark;
  final double initialScale;
  final BuiFocusMode initialFocusMode;
  final bool initialIncludeFloatingInIde;
  final bool animationsEnabled;

  @override
  State<BuiPanelsShowcaseShell> createState() => _BuiPanelsShowcaseShellState();
}

class _BuiPanelsShowcaseShellState extends State<BuiPanelsShowcaseShell> {
  late BuiPanelsPreset _preset;
  late bool _isDark;
  late double _scale;
  late BuiFocusMode _focusMode;
  late final ShowcaseAppState _appState;
  late BuiPanelWorkspaceController _controller;
  StreamSubscription<BuiWorkspaceEvent>? _eventSub;

  _ToolbarDropdown? _activeDropdown;
  bool _jsonModalOpen = false;

  @override
  void initState() {
    super.initState();
    _preset = widget.initialPreset;
    _isDark = widget.initialIsDark;
    _scale = widget.initialScale.clamp(0.85, 1.50);
    _focusMode = widget.initialFocusMode;
    _appState = ShowcaseAppState(initialMainDirty: true);
    _controller = _createController(
      preset: _preset,
      navigationOverride: widget.initialNavigationMode,
      includeFloatingInIde: widget.initialIncludeFloatingInIde,
    );
    _attachEventLogger();
  }

  BuiPanelWorkspaceController _createController({
    required BuiPanelsPreset preset,
    BuiNavigationMode? navigationOverride,
    bool includeFloatingInIde = true,
  }) {
    late BuiPanelWorkspaceController ctrl;
    final doc = buildPresetDocument(
      preset,
      includeFloatingPalette: includeFloatingInIde,
    );
    final navMode = navigationOverride ?? preset.defaultNavigationMode;
    ctrl = BuiPanelWorkspaceController(
      types: buildShowcaseViewTypes(
        appState: _appState,
        getController: () => ctrl,
      ),
      options: BuiWorkspaceOptions(
        navigationMode: navMode,
        reducedMotion: !widget.animationsEnabled,
        defaultLayout: doc,
        initialDocument: doc,
        floatingLayer: BuiFloatingLayer.overlay,
        undoToastDuration: const Duration(seconds: 5),
      ),
    );
    if (preset == BuiPanelsPreset.ide && _appState.isDirty('lib/main.dart')) {
      ctrl.setBadge('lib/main.dart', const BuiPanelBadge.dot());
    }
    return ctrl;
  }

  void _attachEventLogger() {
    _eventSub?.cancel();
    _eventSub = _controller.events.listen((BuiWorkspaceEvent event) {
      switch (event) {
        case BuiWorkspaceOpenEvent(:final view):
          _appState.log('open ${view.id} (${view.type})');
        case BuiWorkspaceCloseEvent(:final view):
          _appState.log('close ${view.id}');
        case BuiWorkspaceFocusEvent(:final viewId):
          if (viewId != null) {
            _appState.log('focus $viewId');
          }
        case BuiWorkspaceNavigateEvent(:final framedId):
          _appState.log('navigate ${framedId ?? "overview"}');
        case BuiWorkspaceChangeEvent():
          break;
      }
    });
  }

  void _switchPreset(BuiPanelsPreset next) {
    if (_preset == next) return;
    final old = _controller;
    setState(() {
      _preset = next;
      _activeDropdown = null;
      _jsonModalOpen = false;
      _controller = _createController(
        preset: next,
        includeFloatingInIde: widget.initialIncludeFloatingInIde,
      );
      _attachEventLogger();
    });
    old.dispose();
    _appState.log('preset -> ${next.label}');
  }

  void _resetCurrentPreset() {
    final fresh = buildPresetDocument(
      _preset,
      includeFloatingPalette: widget.initialIncludeFloatingInIde,
    );
    _controller.setDocument(fresh);
    _controller.setNavigationMode(_preset.defaultNavigationMode);
    if (_preset == BuiPanelsPreset.ide && _appState.isDirty('lib/main.dart')) {
      _controller.setBadge('lib/main.dart', const BuiPanelBadge.dot());
    }
    _appState.log('reset ${_preset.label} to default layout');
  }

  void _toggleDropdown(_ToolbarDropdown dropdown) {
    setState(() {
      _activeDropdown = _activeDropdown == dropdown ? null : dropdown;
      _jsonModalOpen = false;
    });
  }

  void _toggleFrameFocused() {
    final focused = _controller.focusedPanelId;
    if (_controller.framedNodeId != null) {
      _controller.overview();
    } else if (focused != null) {
      _controller.toggleMaximize(focused);
    } else {
      _controller.frameStage();
    }
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    _controller.dispose();
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BuiApp(
      title: 'BUI Panels Showcase',
      theme: _isDark ? BuiThemeData.dark() : BuiThemeData.light(),
      scale: _scale,
      focusMode: _focusMode,
      animationsEnabled: widget.animationsEnabled,
      home: Builder(builder: _buildShell),
    );
  }

  Widget _buildShell(BuildContext context) {
    final buiTheme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final palette = BuiPanelPalette.of(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        return ColoredBox(
          color: palette.background,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildTopToolbar(context, buiTheme, metrics, palette),
              Container(height: metrics.px, color: buiTheme.panelOutline),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    BuiPanelWorkspace(
                      key: ValueKey<String>('workspace-${_preset.id}'),
                      controller: _controller,
                      stageEmpty: _buildEmptyHint(
                        palette,
                        metrics,
                        title: 'Stage is empty',
                        subtitle:
                            'Use "Open View" in the toolbar or click a file in Files to open a document.',
                      ),
                      empty: _buildEmptyHint(
                        palette,
                        metrics,
                        title: 'No open panels',
                        subtitle:
                            'Open a view or click "JSON" -> "Reset Preset" to restore the layout.',
                      ),
                    ),
                    if (_activeDropdown != null)
                      _buildDropdownOverlay(palette, metrics),
                    if (_jsonModalOpen)
                      JsonLayoutModal(
                        controller: _controller,
                        onResetPreset: _resetCurrentPreset,
                        onClose: () => setState(() => _jsonModalOpen = false),
                      ),
                  ],
                ),
              ),
              Container(height: metrics.px, color: buiTheme.panelOutline),
              _buildStatusStrip(buiTheme, metrics, palette),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopToolbar(
    BuildContext context,
    BuiThemeData buiTheme,
    BuiMetrics metrics,
    BuiPanelPalette palette,
  ) {
    final scale = metrics.scale;
    final barHeight = (36.0 * scale).roundToDouble();
    final navMode = _controller.navigationMode;
    final isFramed = _controller.framedNodeId != null;
    final hiddenCount = _controller.hiddenPanels.length;

    return ColoredBox(
      color: buiTheme.headerBg,
      child: SizedBox(
        height: barHeight,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 8.0 * scale),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: math.max(
                0.0,
                MediaQuery.sizeOf(context).width - 16.0 * scale,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                // Left + Center cluster: Brand, Presets, Navigation, Actions
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    BuiIcon(BuiIcons.blender, size: metrics.iconSize * 1.1),
                    SizedBox(width: 5.0 * scale),
                    Text(
                      'BUI Panels',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: buiTheme.isDark
                            ? buiTheme.textHi
                            : buiTheme.text,
                        bold: true,
                      ),
                    ),
                    SizedBox(width: 8.0 * scale),
                    // Preset switcher
                    for (final BuiPanelsPreset p
                        in BuiPanelsPreset.values) ...<Widget>[
                      _ToolbarChip(
                        label: p.shortLabel,
                        selected: _preset == p,
                        palette: palette,
                        metrics: metrics,
                        tooltip: '${p.label}: ${p.subtitle}',
                        onTap: () => _switchPreset(p),
                      ),
                      SizedBox(width: 3.0 * scale),
                    ],
                    _ToolbarDivider(palette: palette, metrics: metrics),
                    // Navigation mode (Docked / Free)
                    SizedBox(
                      width: 108.0 * scale,
                      child: BuiEnumRow(
                        items: const <String>['Docked', 'Free'],
                        value: navMode == BuiNavigationMode.free ? 1 : 0,
                        tooltip:
                            'Switch between Docked and Free Camera navigation',
                        onChanged: (int idx) {
                          _controller.setNavigationMode(
                            idx == 0
                                ? BuiNavigationMode.docked
                                : BuiNavigationMode.free,
                          );
                        },
                      ),
                    ),
                    SizedBox(width: 5.0 * scale),
                    _ToolbarChip(
                      label: 'Frame',
                      icon: BuiIcons.fullscreenEnter,
                      selected: isFramed,
                      palette: palette,
                      metrics: metrics,
                      tooltip: 'Frame (maximize) focused panel or restore',
                      onTap: _toggleFrameFocused,
                    ),
                    SizedBox(width: 3.0 * scale),
                    _ToolbarChip(
                      label: 'Overview',
                      icon: BuiIcons.zoomAll,
                      selected: !isFramed && navMode == BuiNavigationMode.free,
                      palette: palette,
                      metrics: metrics,
                      tooltip: 'Show full workspace overview (Ctrl+Shift+O)',
                      onTap: _controller.toggleOverview,
                    ),
                    SizedBox(width: 3.0 * scale),
                    _ToolbarIconChip(
                      icon: BuiIcons.back,
                      semanticLabel: 'Navigate Back',
                      enabled: _controller.navigation.canGoBack,
                      palette: palette,
                      metrics: metrics,
                      onTap: _controller.navigateBack,
                    ),
                    SizedBox(width: 2.0 * scale),
                    _ToolbarIconChip(
                      icon: BuiIcons.forward,
                      semanticLabel: 'Navigate Forward',
                      enabled: _controller.navigation.canGoForward,
                      palette: palette,
                      metrics: metrics,
                      onTap: _controller.navigateForward,
                    ),
                    _ToolbarDivider(palette: palette, metrics: metrics),
                    _ToolbarChip(
                      label: 'Open View',
                      icon: BuiIcons.add,
                      selected: _activeDropdown == _ToolbarDropdown.openView,
                      palette: palette,
                      metrics: metrics,
                      tooltip: 'Open a registered view into the workspace',
                      onTap: () => _toggleDropdown(_ToolbarDropdown.openView),
                    ),
                    SizedBox(width: 3.0 * scale),
                    _ToolbarChip(
                      label: hiddenCount > 0
                          ? 'Hidden ($hiddenCount)'
                          : 'Hidden',
                      icon: hiddenCount > 0
                          ? BuiIcons.hideOff
                          : BuiIcons.hideOn,
                      selected:
                          _activeDropdown == _ToolbarDropdown.hiddenPanels,
                      palette: palette,
                      metrics: metrics,
                      tooltip: 'Restore hidden panels or hide focused panel',
                      onTap: () =>
                          _toggleDropdown(_ToolbarDropdown.hiddenPanels),
                    ),
                    SizedBox(width: 3.0 * scale),
                    _ToolbarChip(
                      label: 'JSON',
                      icon: BuiIcons.fileScript,
                      selected: _jsonModalOpen,
                      palette: palette,
                      metrics: metrics,
                      tooltip: 'Inspect, copy, import, or reset layout.json',
                      onTap: () {
                        setState(() {
                          _activeDropdown = null;
                          _jsonModalOpen = !_jsonModalOpen;
                        });
                      },
                    ),
                  ],
                ),
                SizedBox(width: 10.0 * scale),
                // Right cluster: Theme + UI Scale + Focus Mode
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _ToolbarChip(
                      label: _isDark ? 'Dark' : 'Light',
                      icon: _isDark
                          ? BuiIcons.shadingRendered
                          : BuiIcons.lightSun,
                      selected: false,
                      palette: palette,
                      metrics: metrics,
                      tooltip: 'Toggle Blender Dark / Blender Light theme',
                      onTap: () => setState(() => _isDark = !_isDark),
                    ),
                    SizedBox(width: 5.0 * scale),
                    SizedBox(
                      width: 104.0 * scale,
                      child: BuiNumberSlider(
                        label: 'Scale',
                        value: _scale,
                        min: 0.85,
                        max: 1.50,
                        softMin: 0.85,
                        softMax: 1.50,
                        step: 5.0,
                        precision: 2,
                        suffix: 'x',
                        defaultValue: 1.0,
                        tooltip: 'UI Scale (0.85x – 1.50x)',
                        onChanged: (double v) =>
                            setState(() => _scale = v.clamp(0.85, 1.50)),
                      ),
                    ),
                    SizedBox(width: 5.0 * scale),
                    SizedBox(
                      width: 132.0 * scale,
                      child: BuiEnumRow(
                        items: const <String>['Desktop', 'Accessible'],
                        value: _focusMode == BuiFocusMode.blenderClassic
                            ? 0
                            : 1,
                        tooltip:
                            'Toggle Desktop vs Accessible keyboard focus mode',
                        onChanged: (int idx) {
                          setState(() {
                            _focusMode = idx == 0
                                ? BuiFocusMode.blenderClassic
                                : BuiFocusMode.fullAccessible;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownOverlay(BuiPanelPalette palette, BuiMetrics metrics) {
    final scale = metrics.scale;
    final isOpenView = _activeDropdown == _ToolbarDropdown.openView;
    final leftOffset = isOpenView ? 560.0 * scale : 645.0 * scale;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _activeDropdown = null),
          child: const SizedBox.expand(),
        ),
        Positioned(
          left: leftOffset.clamp(12.0, 920.0),
          top: 6.0 * scale,
          child: Container(
            width: 248.0 * scale,
            padding: EdgeInsets.symmetric(vertical: 6.0 * scale),
            decoration: BoxDecoration(
              color: palette.menuBack,
              borderRadius: BorderRadius.circular(6.0 * scale),
              border: Border.all(color: palette.menuBorder, width: metrics.px),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 16.0,
                  offset: const Offset(0.0, 8.0),
                ),
              ],
            ),
            child: isOpenView
                ? _buildOpenViewMenu(palette, metrics)
                : _buildHiddenPanelsMenu(palette, metrics),
          ),
        ),
      ],
    );
  }

  Widget _buildOpenViewMenu(BuiPanelPalette palette, BuiMetrics metrics) {
    final specs = openableViewsForPreset(_preset);
    final scale = metrics.scale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            10.0 * scale,
            2.0 * scale,
            10.0 * scale,
            6.0 * scale,
          ),
          child: Text(
            'OPEN VIEW · ${_preset.label.toUpperCase()}',
            style: BuiTypography.style(
              metrics: metrics,
              color: palette.textMuted,
              bold: true,
              fontSizeOverride: 9.5 * scale,
            ),
          ),
        ),
        for (final OpenableViewSpec spec in specs)
          _DropdownMenuItem(
            label: spec.label,
            icon: spec.icon,
            palette: palette,
            metrics: metrics,
            onTap: () {
              _controller.openView(
                spec.type,
                options: BuiOpenViewOptions(
                  title: spec.title,
                  params: spec.params,
                  placement: spec.placement,
                  reuse: BuiViewReuse.auto,
                ),
              );
              setState(() => _activeDropdown = null);
            },
          ),
      ],
    );
  }

  Widget _buildHiddenPanelsMenu(BuiPanelPalette palette, BuiMetrics metrics) {
    final hidden = _controller.hiddenPanels;
    final focusedPanel = _controller.focusedPanelId;
    final scale = metrics.scale;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(
            10.0 * scale,
            2.0 * scale,
            10.0 * scale,
            6.0 * scale,
          ),
          child: Text(
            'HIDDEN PANELS (${hidden.length})',
            style: BuiTypography.style(
              metrics: metrics,
              color: palette.textMuted,
              bold: true,
              fontSizeOverride: 9.5 * scale,
            ),
          ),
        ),
        if (hidden.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * scale,
              vertical: 6.0 * scale,
            ),
            child: Text(
              'No hidden panels yet. Hide any panel via its ⋯ menu or below.',
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.textMuted,
                fontSizeOverride: 10.0 * scale,
              ),
            ),
          )
        else
          for (final BuiHiddenPanel h in hidden)
            _DropdownMenuItem(
              label:
                  'Restore ${_controller.titleOf(h.panel.selected)} (${h.panel.views.length})',
              icon: BuiIcons.hideOff,
              palette: palette,
              metrics: metrics,
              onTap: () {
                _controller.restorePanel(h.panel.id);
                setState(() => _activeDropdown = null);
              },
            ),
        if (focusedPanel != null) ...<Widget>[
          Container(
            height: metrics.px,
            margin: EdgeInsets.symmetric(vertical: 4.0 * scale),
            color: palette.border,
          ),
          _DropdownMenuItem(
            label: 'Hide Focused Panel ($focusedPanel)',
            icon: BuiIcons.hideOn,
            palette: palette,
            metrics: metrics,
            onTap: () {
              _controller.hidePanel(focusedPanel);
              setState(() => _activeDropdown = null);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyHint(
    BuiPanelPalette palette,
    BuiMetrics metrics, {
    required String title,
    required String subtitle,
  }) {
    final scale = metrics.scale;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            style: BuiTypography.style(
              metrics: metrics,
              color: palette.textHi,
              bold: true,
              fontSizeOverride: 13.0 * scale,
            ),
          ),
          SizedBox(height: 4.0 * scale),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: BuiTypography.style(
              metrics: metrics,
              color: palette.textMuted,
              fontSizeOverride: 11.0 * scale,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusStrip(
    BuiThemeData buiTheme,
    BuiMetrics metrics,
    BuiPanelPalette palette,
  ) {
    final scale = metrics.scale;
    final cam = _controller.cameraRect;
    final zoomPct = (100.0 / math.max(0.05, cam.w)).round();
    final focused = _controller.focusedViewId ?? 'none';

    return ColoredBox(
      color: buiTheme.headerBg,
      child: SizedBox(
        height: (22.0 * scale).roundToDouble(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.0 * scale),
          child: Row(
            children: <Widget>[
              Text(
                '${_preset.label} · ${_controller.navigationMode.name.toUpperCase()}',
                style: BuiTypography.style(
                  metrics: metrics,
                  color: palette.isDark ? palette.textHi : palette.text,
                  bold: true,
                  fontSizeOverride: 9.5 * scale,
                ),
              ),
              SizedBox(width: 12.0 * scale),
              Expanded(
                child: Text(
                  'Focus: $focused · Views: ${_controller.views.length} · '
                  'Floating: ${_controller.floatingPanels.length} · '
                  'Hidden: ${_controller.hiddenPanels.length} · Zoom: $zoomPct%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: palette.textMuted,
                    fontSizeOverride: 9.5 * scale,
                  ),
                ),
              ),
              Text(
                'Drag tabs to split/float · Shift+Drag divider to snap · Ctrl+Shift+/ shortcuts',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: palette.textMuted,
                  fontSizeOverride: 9.5 * scale,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider({required this.palette, required this.metrics});

  final BuiPanelPalette palette;
  final BuiMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: metrics.px,
      height: 16.0 * metrics.scale,
      margin: EdgeInsets.symmetric(horizontal: 5.0 * metrics.scale),
      color: palette.border,
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  const _ToolbarChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.metrics,
    required this.onTap,
    this.icon,
    this.tooltip,
  });

  final String label;
  final bool selected;
  final BuiPanelPalette palette;
  final BuiMetrics metrics;
  final VoidCallback onTap;
  final BuiIconData? icon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scale = metrics.scale;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      hint: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 7.0 * scale,
              vertical: 3.5 * scale,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? palette.accent.withValues(
                      alpha: palette.isDark ? 0.26 : 0.18,
                    )
                  : palette.panel,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: selected ? palette.accent : palette.border,
                width: metrics.px,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  BuiIcon(
                    icon!,
                    size: metrics.iconSize * 0.84,
                    color: selected ? palette.textHi : palette.textMuted,
                  ),
                  SizedBox(width: 4.0 * scale),
                ],
                Text(
                  label,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: selected
                        ? (palette.isDark ? palette.textHi : palette.text)
                        : palette.text,
                    bold: selected,
                    fontSizeOverride: 10.5 * scale,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarIconChip extends StatelessWidget {
  const _ToolbarIconChip({
    required this.icon,
    required this.semanticLabel,
    required this.enabled,
    required this.palette,
    required this.metrics,
    required this.onTap,
  });

  final BuiIconData icon;
  final String semanticLabel;
  final bool enabled;
  final BuiPanelPalette palette;
  final BuiMetrics metrics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = metrics.scale;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: Container(
            padding: EdgeInsets.all(4.5 * scale),
            decoration: BoxDecoration(
              color: palette.panel,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(color: palette.border, width: metrics.px),
            ),
            child: BuiIcon(
              icon,
              size: metrics.iconSize * 0.84,
              color: enabled
                  ? (palette.isDark ? palette.textHi : palette.text)
                  : palette.textMuted.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownMenuItem extends StatelessWidget {
  const _DropdownMenuItem({
    required this.label,
    required this.icon,
    required this.palette,
    required this.metrics,
    required this.onTap,
  });

  final String label;
  final BuiIconData icon;
  final BuiPanelPalette palette;
  final BuiMetrics metrics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scale = metrics.scale;
    return Semantics(
      button: true,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * scale,
              vertical: 6.0 * scale,
            ),
            child: Row(
              children: <Widget>[
                BuiIcon(icon, size: 13.0 * scale, color: palette.accent),
                SizedBox(width: 8.0 * scale),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: palette.menuText,
                      fontSizeOverride: 10.5 * scale,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
