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

import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

import 'showcase_presets.dart';

/// Shared state holder for interactive showcase views across presets.
class ShowcaseAppState extends ChangeNotifier {
  ShowcaseAppState({bool initialMainDirty = true}) {
    if (initialMainDirty) {
      dirtyViews.add('lib/main.dart');
    }
  }

  final Set<String> dirtyViews = <String>{};
  final List<String> eventLog = <String>[
    'workspace ready · Shift+drag divider to snap, double-click to equalize',
  ];

  // Studio 3D interactive controls
  int shadingMode = 1; // 0 = Wireframe, 1 = Solid, 2 = Rendered
  double cubeRotationDeg = 32.0;
  double roughness = 0.35;
  double metallic = 0.65;
  double timelineFrame = 42.0;
  bool showGrid = true;
  bool showGizmo = true;
  String selectedSceneObject = 'BevelCube';

  bool isDirty(String viewId) => dirtyViews.contains(viewId);

  void setDirty(String viewId, bool dirty) {
    final changed = dirty ? dirtyViews.add(viewId) : dirtyViews.remove(viewId);
    if (changed) {
      log(
        dirty
            ? 'guard_close($viewId): marked dirty (close blocked)'
            : 'guard_close($viewId): saved (close allowed)',
      );
      notifyListeners();
    }
  }

  void log(String entry) {
    eventLog.insert(0, entry);
    if (eventLog.length > 40) {
      eventLog.removeRange(40, eventLog.length);
    }
    notifyListeners();
  }

  void updateStudio({
    int? shadingMode,
    double? cubeRotationDeg,
    double? roughness,
    double? metallic,
    double? timelineFrame,
    bool? showGrid,
    bool? showGizmo,
    String? selectedSceneObject,
  }) {
    if (shadingMode != null) this.shadingMode = shadingMode;
    if (cubeRotationDeg != null) this.cubeRotationDeg = cubeRotationDeg;
    if (roughness != null) this.roughness = roughness;
    if (metallic != null) this.metallic = metallic;
    if (timelineFrame != null) this.timelineFrame = timelineFrame;
    if (showGrid != null) this.showGrid = showGrid;
    if (showGizmo != null) this.showGizmo = showGizmo;
    if (selectedSceneObject != null) {
      this.selectedSceneObject = selectedSceneObject;
    }
    notifyListeners();
  }
}

/// Builds the full [BuiPanelViewType] registry used across all 4 showcase presets.
Map<String, BuiPanelViewType> buildShowcaseViewTypes({
  required ShowcaseAppState appState,
  required BuiPanelWorkspaceController Function() getController,
}) {
  return <String, BuiPanelViewType>{
    'files': BuiPanelViewType(
      type: 'files',
      title: 'Files',
      icon: BuiIcons.fileFolder,
      rules: const BuiViewRules(allow: BuiPanelAllow(stage: false)),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _IdeFilesView(controller: getController(), appState: appState),
    ),
    'search': BuiPanelViewType(
      type: 'search',
      title: 'Search',
      icon: BuiIcons.viewzoom,
      rules: const BuiViewRules(allow: BuiPanelAllow(stage: false)),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _IdeSearchView(controller: getController()),
    ),
    'editor': BuiPanelViewType(
      type: 'editor',
      title: 'Editor',
      icon: BuiIcons.fileText,
      titleBuilder: (Object? params) {
        if (params is Map<Object?, Object?> && params['name'] is String) {
          return params['name']! as String;
        }
        return 'untitled.dart';
      },
      rules: const BuiViewRules(
        placement: BuiPlacementStage(),
        allow: BuiPanelAllow(dock: false),
      ),
      menuBuilder: (BuiPanelViewInfo info) => <BuiPanelMenuEntry>[
        BuiPanelMenuItem(
          id: 'toggle-dirty',
          label: appState.isDirty(info.id)
              ? 'Save (Allow Close)'
              : 'Mark Dirty (Guard Close)',
          onSelected: () {
            final next = !appState.isDirty(info.id);
            appState.setDirty(info.id, next);
            getController().setBadge(
              info.id,
              next ? const BuiPanelBadge.dot() : null,
            );
          },
        ),
        BuiPanelMenuItem(
          id: 'open-c-ts',
          label: 'Open src/c.ts in Stage',
          onSelected: () {
            getController().openView(
              'editor',
              options: const BuiOpenViewOptions(
                id: 'src/c.ts',
                title: 'c.ts',
                params: <String, Object?>{'path': 'src/c.ts', 'name': 'c.ts'},
                placement: BuiPlacementStage(),
                reuse: BuiViewReuse.params,
              ),
            );
          },
        ),
      ],
      builder: (BuildContext ctx, BuiPanelViewHandle handle) => _IdeEditorView(
        handle: handle,
        controller: getController(),
        appState: appState,
      ),
    ),
    'outline': BuiPanelViewType(
      type: 'outline',
      title: 'Outline',
      icon: BuiIcons.outliner,
      rules: const BuiViewRules(singleton: true),
      accessoryBuilder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          const _AccessoryBadge(text: '7 symbols'),
      menuBuilder: (BuiPanelViewInfo info) => <BuiPanelMenuEntry>[
        BuiPanelMenuItem(
          id: 'refresh-outline',
          label: 'Refresh Symbols',
          onSelected: () => appState.log('outline: refreshed 7 symbols'),
        ),
      ],
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _IdeOutlineView(controller: getController()),
    ),
    'locked': BuiPanelViewType(
      type: 'locked',
      title: 'Locked',
      icon: BuiIcons.locked,
      rules: const BuiViewRules(closable: false),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          const _RuleBadgeInfoView(
            title: 'Non-Closable Panel',
            subtitle: 'BuiViewRules(closable: false)',
            description:
                'This view cannot be closed from the tab bar, middle-click, or Ctrl+W. '
                'You can still drag, split, hide, or float it.',
            badges: <String>['closable: false', 'stage: true', 'float: true'],
          ),
    ),
    'terminal': BuiPanelViewType(
      type: 'terminal',
      title: 'Terminal',
      icon: BuiIcons.console,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _IdeTerminalView(controller: getController(), appState: appState),
    ),
    'problems': BuiPanelViewType(
      type: 'problems',
      title: 'Diagnostics',
      icon: BuiIcons.info,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          const _DiagnosticsView(),
    ),
    'inspector': BuiPanelViewType(
      type: 'inspector',
      title: 'Inspector',
      icon: BuiIcons.properties,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _WorkspaceInspectorView(
            controller: getController(),
            appState: appState,
          ),
    ),
    'shortcuts': BuiPanelViewType(
      type: 'shortcuts',
      title: 'Keymap',
      icon: BuiIcons.preferences,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _KeymapReferenceView(controller: getController()),
    ),
    'notes': BuiPanelViewType(
      type: 'notes',
      title: 'Command & Notes',
      icon: BuiIcons.window,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _FloatingCommandNotesView(
            controller: getController(),
            appState: appState,
          ),
    ),
    // --- Basic Splits (basic.rs) views ---
    'basic-editor': BuiPanelViewType(
      type: 'basic-editor',
      title: 'Editor',
      icon: BuiIcons.fileText,
      titleBuilder: (Object? params) {
        if (params is Map<Object?, Object?> && params['name'] is String) {
          return params['name']! as String;
        }
        return 'Editor';
      },
      rules: const BuiViewRules(
        placement: BuiPlacementStage(),
        allow: BuiPanelAllow(dock: false),
      ),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) => _BasicRuleDemoView(
        handle: handle,
        controller: getController(),
        summary:
            'Stage-only editor view matching BUI/addons/bui-panels/examples/basic.rs.',
        rules: const <String>[
          'placement: Stage',
          'allow.dock: false',
          'allow.stage: true',
          'allow.float: true',
        ],
      ),
    ),
    'basic-outline': BuiPanelViewType(
      type: 'basic-outline',
      title: 'Outline',
      icon: BuiIcons.outliner,
      rules: const BuiViewRules(singleton: true),
      accessoryBuilder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          const _AccessoryBadge(text: '3 symbols'),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _BasicRuleDemoView(
            handle: handle,
            controller: getController(),
            summary:
                'Singleton Outline view with a trailing tab-bar accessory badge.',
            rules: const <String>[
              'singleton: true',
              'accessory: "3 symbols"',
              'closable: true',
            ],
          ),
    ),
    'map': BuiPanelViewType(
      type: 'map',
      title: 'Map',
      icon: BuiIcons.grid,
      rules: const BuiViewRules(
        gestures: BuiGestureOwner.exclusive,
        minSize: (480.0, 320.0),
        scaling: BuiPanelScaling.inert,
      ),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) => _BasicRuleDemoView(
        handle: handle,
        controller: getController(),
        summary:
            'Exclusive-gesture Map view with inert camera scaling & 480x320 min size.',
        rules: const <String>[
          'gestures: Exclusive',
          'scaling: Inert',
          'minSize: 480x320',
        ],
      ),
    ),
    'canvas': BuiPanelViewType(
      type: 'canvas',
      title: 'Canvas',
      icon: BuiIcons.imageData,
      rules: const BuiViewRules(tabbar: BuiTabbarMode.overlay),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) => _BasicRuleDemoView(
        handle: handle,
        controller: getController(),
        summary:
            'Overlay tab-bar Canvas view (tab chrome floats unobtrusively when solo).',
        rules: const <String>[
          'tabbar: Overlay',
          'allow.float: true',
          'allow.split: true',
        ],
      ),
    ),
    // --- Studio 3D views ---
    'viewport3d': BuiPanelViewType(
      type: 'viewport3d',
      title: '3D Viewport',
      icon: BuiIcons.view3d,
      rules: const BuiViewRules(placement: BuiPlacementStage()),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _StudioViewport3DView(appState: appState),
    ),
    'uv-editor': BuiPanelViewType(
      type: 'uv-editor',
      title: 'UV Editor',
      icon: BuiIcons.imageData,
      rules: const BuiViewRules(placement: BuiPlacementStage()),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          const _StudioUvGridView(),
    ),
    'shader-nodes': BuiPanelViewType(
      type: 'shader-nodes',
      title: 'Shader Nodes',
      icon: BuiIcons.nodetree,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _StudioShaderNodesView(appState: appState),
    ),
    'outliner': BuiPanelViewType(
      type: 'outliner',
      title: 'Outliner',
      icon: BuiIcons.outliner,
      rules: const BuiViewRules(allow: BuiPanelAllow(stage: false)),
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _StudioOutlinerView(appState: appState),
    ),
    'assets': BuiPanelViewType(
      type: 'assets',
      title: 'Assets',
      icon: BuiIcons.assetManager,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          const _StudioAssetsView(),
    ),
    'render-log': BuiPanelViewType(
      type: 'render-log',
      title: 'Render Log',
      icon: BuiIcons.shadingRendered,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          const _StudioRenderLogView(),
    ),
    'timeline': BuiPanelViewType(
      type: 'timeline',
      title: 'Timeline',
      icon: BuiIcons.time,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _StudioTimelineView(appState: appState),
    ),
    'studio-properties': BuiPanelViewType(
      type: 'studio-properties',
      title: 'Properties',
      icon: BuiIcons.properties,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _StudioPropertiesView(appState: appState),
    ),
    'quick-tools': BuiPanelViewType(
      type: 'quick-tools',
      title: 'Quick Properties',
      icon: BuiIcons.shaderfx,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _StudioQuickToolsFloatView(
            appState: appState,
            controller: getController(),
          ),
    ),
    // --- Free Navigation Canvas views ---
    'camera-hub': BuiPanelViewType(
      type: 'camera-hub',
      title: 'Camera Controls',
      icon: BuiIcons.cameraData,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _FreeNavCameraHubView(controller: getController()),
    ),
    'fractal-stage': BuiPanelViewType(
      type: 'fractal-stage',
      title: 'Spatial Stage',
      icon: BuiIcons.viewPan,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _FreeNavFractalStageView(controller: getController()),
    ),
    'zone-card': BuiPanelViewType(
      type: 'zone-card',
      title: 'Spatial Zone',
      icon: BuiIcons.workspace,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _FreeNavZoneCardView(handle: handle, controller: getController()),
    ),
    'minimap': BuiPanelViewType(
      type: 'minimap',
      title: 'World Minimap',
      icon: BuiIcons.grid,
      builder: (BuildContext ctx, BuiPanelViewHandle handle) =>
          _FreeNavMinimapView(controller: getController()),
    ),
  };
}

Color _fg(BuiPanelPalette palette) =>
    palette.isDark ? palette.textHi : palette.text;

class _AccessoryBadge extends StatelessWidget {
  const _AccessoryBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 6.0 * metrics.scale,
        vertical: 1.5 * metrics.scale,
      ),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: palette.isDark ? 0.18 : 0.14),
        borderRadius: BorderRadius.circular(999.0),
      ),
      child: Text(
        text,
        style: BuiTypography.style(
          metrics: metrics,
          color: palette.textMuted,
          fontSizeOverride: 10.0 * metrics.scale,
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onTap;
  final BuiIconData? icon;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final tint = palette.accent;
    return Semantics(
      button: true,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 8.0 * scale,
              vertical: 4.0 * scale,
            ),
            decoration: BoxDecoration(
              color: highlighted
                  ? tint.withValues(alpha: palette.isDark ? 0.28 : 0.18)
                  : palette.tabbar,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: highlighted ? tint : palette.border,
                width: metrics.px,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  BuiIcon(
                    icon!,
                    size: 12.0 * scale,
                    color: highlighted ? _fg(palette) : palette.textMuted,
                  ),
                  SizedBox(width: 4.0 * scale),
                ],
                Text(
                  label,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: highlighted ? _fg(palette) : palette.text,
                    bold: highlighted,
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

class _IdeFilesView extends StatelessWidget {
  const _IdeFilesView({required this.controller, required this.appState});

  final BuiPanelWorkspaceController controller;
  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[controller, appState]),
      builder: (BuildContext context, _) {
        final focusedId = controller.focusedViewId;
        return ListView(
          padding: EdgeInsets.all(8.0 * scale),
          children: <Widget>[
            Text(
              'FLUTTER_BUI_PANELS',
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.textMuted,
                bold: true,
                fontSizeOverride: 9.5 * scale,
              ),
            ),
            SizedBox(height: 6.0 * scale),
            for (final ShowcaseSourceFile file in kShowcaseSourceFiles)
              _FileTreeRow(
                file: file,
                selected: focusedId == file.path,
                dirty: appState.isDirty(file.path),
                onTap: () {
                  controller.openView(
                    'editor',
                    options: BuiOpenViewOptions(
                      id: file.path,
                      title: file.name,
                      params: <String, Object?>{
                        'path': file.path,
                        'name': file.name,
                      },
                      placement: const BuiPlacementStage(),
                      reuse: BuiViewReuse.params,
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _FileTreeRow extends StatelessWidget {
  const _FileTreeRow({
    required this.file,
    required this.selected,
    required this.dirty,
    required this.onTap,
  });

  final ShowcaseSourceFile file;
  final bool selected;
  final bool dirty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: EdgeInsets.only(bottom: 2.0 * scale),
          padding: EdgeInsets.symmetric(
            horizontal: 6.0 * scale,
            vertical: 4.5 * scale,
          ),
          decoration: BoxDecoration(
            color: selected
                ? palette.accent.withValues(alpha: palette.isDark ? 0.22 : 0.14)
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(4.0 * scale),
          ),
          child: Row(
            children: <Widget>[
              BuiIcon(
                file.language == 'Dart'
                    ? BuiIcons.fileScript
                    : BuiIcons.fileText,
                size: 13.0 * scale,
                color: selected ? palette.accent : palette.textMuted,
              ),
              SizedBox(width: 6.0 * scale),
              Expanded(
                child: Text(
                  file.path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: selected ? _fg(palette) : palette.text,
                    bold: selected,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
              ),
              if (dirty)
                Container(
                  width: 6.0 * scale,
                  height: 6.0 * scale,
                  decoration: BoxDecoration(
                    color: palette.dirtyIndicator,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IdeSearchView extends StatefulWidget {
  const _IdeSearchView({required this.controller});

  final BuiPanelWorkspaceController controller;

  @override
  State<_IdeSearchView> createState() => _IdeSearchViewState();
}

class _IdeSearchViewState extends State<_IdeSearchView> {
  String _query = 'Bui';

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final needle = _query.trim().toLowerCase();
    final matches = <(ShowcaseSourceFile, int, String)>[];
    for (final ShowcaseSourceFile file in kShowcaseSourceFiles) {
      for (var i = 0; i < file.lines.length; i++) {
        final line = file.lines[i];
        if (needle.isEmpty || line.toLowerCase().contains(needle)) {
          matches.add((file, i + 1, line.trim()));
          if (matches.length >= 16) break;
        }
      }
      if (matches.length >= 16) break;
    }

    return Padding(
      padding: EdgeInsets.all(8.0 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiSearchField(
            value: _query,
            placeholder: 'Search workspace files…',
            onChanged: (String v) => setState(() => _query = v),
          ),
          SizedBox(height: 6.0 * scale),
          Text(
            '${matches.length} matches',
            style: BuiTypography.style(
              metrics: metrics,
              color: palette.textMuted,
              fontSizeOverride: 10.0 * scale,
            ),
          ),
          SizedBox(height: 4.0 * scale),
          Expanded(
            child: ListView.builder(
              itemCount: matches.length,
              itemBuilder: (BuildContext context, int index) {
                final (file, lineNo, snippet) = matches[index];
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    widget.controller.openView(
                      'editor',
                      options: BuiOpenViewOptions(
                        id: file.path,
                        title: file.name,
                        params: <String, Object?>{
                          'path': file.path,
                          'name': file.name,
                        },
                        placement: const BuiPlacementStage(),
                        reuse: BuiViewReuse.params,
                      ),
                    );
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 3.0 * scale),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${file.name}:$lineNo',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: palette.accent,
                            bold: true,
                            fontSizeOverride: 10.0 * scale,
                          ),
                        ),
                        Text(
                          snippet,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: palette.text,
                            fontSizeOverride: 10.0 * scale,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _IdeEditorView extends StatefulWidget {
  const _IdeEditorView({
    required this.handle,
    required this.controller,
    required this.appState,
  });

  final BuiPanelViewHandle handle;
  final BuiPanelWorkspaceController controller;
  final ShowcaseAppState appState;

  @override
  State<_IdeEditorView> createState() => _IdeEditorViewState();
}

class _IdeEditorViewState extends State<_IdeEditorView> {
  @override
  void initState() {
    super.initState();
    _syncGuard();
  }

  @override
  void didUpdateWidget(_IdeEditorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.handle.viewId != widget.handle.viewId) {
      _syncGuard();
    }
  }

  void _syncGuard() {
    final id = widget.handle.viewId;
    widget.handle.guardClose(() => !widget.appState.isDirty(id));
  }

  ShowcaseSourceFile _resolveFile() {
    final params = widget.handle.params;
    final path = params is Map<Object?, Object?> && params['path'] is String
        ? params['path']! as String
        : widget.handle.viewId;
    for (final ShowcaseSourceFile f in kShowcaseSourceFiles) {
      if (f.path == path || f.name == widget.handle.title) {
        return f;
      }
    }
    return ShowcaseSourceFile(
      path: path,
      name: widget.handle.title,
      language: 'Dart',
      lines: <String>[
        '// Buffer: $path',
        'void main() {',
        "  print('Hello from BUI Panels!');",
        '}',
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final file = _resolveFile();

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (BuildContext context, _) {
        final dirty = widget.appState.isDirty(widget.handle.viewId);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 10.0 * scale,
                vertical: 6.0 * scale,
              ),
              decoration: BoxDecoration(
                color: palette.tabbar.withValues(alpha: 0.65),
                border: Border(
                  bottom: BorderSide(color: palette.border, width: metrics.px),
                ),
              ),
              child: Wrap(
                spacing: 6.0 * scale,
                runSpacing: 4.0 * scale,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      BuiIcon(
                        BuiIcons.fileScript,
                        size: 13.0 * scale,
                        color: palette.accent,
                      ),
                      SizedBox(width: 6.0 * scale),
                      Text(
                        file.path,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: _fg(palette),
                          bold: true,
                          fontSizeOverride: 11.0 * scale,
                        ),
                      ),
                      SizedBox(width: 8.0 * scale),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.0 * scale,
                          vertical: 1.5 * scale,
                        ),
                        decoration: BoxDecoration(
                          color: dirty
                              ? palette.dirtyIndicator.withValues(alpha: 0.22)
                              : palette.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999.0),
                        ),
                        child: Text(
                          dirty ? 'Unsaved · Close Guard On' : 'Saved',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: dirty
                                ? palette.dirtyIndicator
                                : palette.textMuted,
                            bold: dirty,
                            fontSizeOverride: 9.5 * scale,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 5.0 * scale,
                    runSpacing: 4.0 * scale,
                    children: <Widget>[
                      _PillButton(
                        label: dirty ? 'Save Buffer' : 'Mark Dirty',
                        highlighted: dirty,
                        onTap: () {
                          final next = !dirty;
                          widget.appState.setDirty(widget.handle.viewId, next);
                          widget.handle.setBadge(
                            next ? const BuiPanelBadge.dot() : null,
                          );
                        },
                      ),
                      _PillButton(
                        label: 'Split Right',
                        onTap: () {
                          widget.controller.splitView(
                            widget.handle.viewId,
                            edge: BuiPanelEdge.right,
                          );
                        },
                      ),
                      _PillButton(
                        label: 'Float',
                        onTap: () {
                          widget.controller.floatPanel(widget.handle.viewId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                color: palette.isDark
                    ? const Color(0xFF1D1E22)
                    : const Color(0xFFFAFBFD),
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.0 * scale,
                    vertical: 8.0 * scale,
                  ),
                  itemCount: file.lines.length,
                  itemBuilder: (BuildContext context, int index) {
                    final line = file.lines[index];
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 1.5 * scale),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            width: 28.0 * scale,
                            child: Text(
                              '${index + 1}',
                              textAlign: TextAlign.right,
                              style: BuiTypography.style(
                                metrics: metrics,
                                color: palette.textMuted.withValues(alpha: 0.6),
                                fontSizeOverride: 10.5 * scale,
                              ),
                            ),
                          ),
                          SizedBox(width: 12.0 * scale),
                          Expanded(
                            child: Text(
                              line.isEmpty ? ' ' : line,
                              style: _codeLineStyle(
                                line: line,
                                palette: palette,
                                metrics: metrics,
                              ),
                            ),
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
      },
    );
  }

  TextStyle _codeLineStyle({
    required String line,
    required BuiPanelPalette palette,
    required BuiMetrics metrics,
  }) {
    final trimmed = line.trimLeft();
    Color color = palette.text;
    if (trimmed.startsWith('//')) {
      color = palette.isDark
          ? const Color(0xFF7D8B99)
          : const Color(0xFF5D6B7A);
    } else if (trimmed.startsWith('import ') ||
        trimmed.startsWith('export ') ||
        trimmed.startsWith('class ') ||
        trimmed.startsWith('void ') ||
        trimmed.startsWith('const ') ||
        trimmed.startsWith('final ')) {
      color = palette.isDark
          ? const Color(0xFF8AB4F8)
          : const Color(0xFF1A56B0);
    } else if (trimmed.contains("'")) {
      color = palette.isDark
          ? const Color(0xFFA6D98A)
          : const Color(0xFF286E2E);
    }
    return BuiTypography.style(
      metrics: metrics,
      color: color,
      fontSizeOverride: 11.0 * metrics.scale,
    );
  }
}

class _IdeOutlineView extends StatelessWidget {
  const _IdeOutlineView({required this.controller});

  final BuiPanelWorkspaceController controller;

  static const List<(String, String, String)> _symbols =
      <(String, String, String)>[
        ('BuiPanelWorkspace', 'Widget', 'lib/main.dart'),
        ('BuiLayoutDocument', 'Model', 'lib/workspace.dart'),
        ('BuiPanelNavigationEngine', 'Camera', 'lib/camera.dart'),
        ('BuiPanelDragSession', 'DnD', 'lib/workspace.dart'),
        ('BuiRectSpring', 'Motion', 'lib/camera.dart'),
        ('BuiPanelsKeymap', 'Input', 'lib/theme.dart'),
        ('BuiPanelPalette', 'Theme', 'lib/theme.dart'),
      ];

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return ListView.builder(
      padding: EdgeInsets.all(8.0 * scale),
      itemCount: _symbols.length,
      itemBuilder: (BuildContext context, int index) {
        final (name, kind, targetPath) = _symbols[index];
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              final fileName = targetPath.split('/').last;
              controller.openView(
                'editor',
                options: BuiOpenViewOptions(
                  id: targetPath,
                  title: fileName,
                  params: <String, Object?>{
                    'path': targetPath,
                    'name': fileName,
                  },
                  placement: const BuiPlacementStage(),
                  reuse: BuiViewReuse.params,
                ),
              );
            },
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 3.5 * scale),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 5.0 * scale,
                      vertical: 1.5 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(3.0 * scale),
                    ),
                    child: Text(
                      kind,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: palette.accent,
                        bold: true,
                        fontSizeOverride: 9.0 * scale,
                      ),
                    ),
                  ),
                  SizedBox(width: 6.0 * scale),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: palette.text,
                        fontSizeOverride: 10.5 * scale,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _IdeTerminalView extends StatelessWidget {
  const _IdeTerminalView({required this.controller, required this.appState});

  final BuiPanelWorkspaceController controller;
  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[controller, appState]),
      builder: (BuildContext context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                8.0 * scale,
                6.0 * scale,
                8.0 * scale,
                4.0 * scale,
              ),
              child: Wrap(
                spacing: 5.0 * scale,
                runSpacing: 4.0 * scale,
                children: <Widget>[
                  _PillButton(
                    label: 'Open c.ts',
                    icon: BuiIcons.add,
                    onTap: () {
                      controller.openView(
                        'editor',
                        options: const BuiOpenViewOptions(
                          id: 'src/c.ts',
                          title: 'c.ts',
                          params: <String, Object?>{
                            'path': 'src/c.ts',
                            'name': 'c.ts',
                          },
                          placement: BuiPlacementStage(),
                          reuse: BuiViewReuse.params,
                        ),
                      );
                    },
                  ),
                  _PillButton(
                    label: 'Reopen Tab',
                    icon: BuiIcons.loopBack,
                    highlighted: controller.canUndoClose,
                    onTap: () => controller.undoClose(),
                  ),
                  _PillButton(
                    label: 'Hide Outline',
                    icon: BuiIcons.hideOn,
                    onTap: () => controller.hidePanel('outline'),
                  ),
                  _PillButton(
                    label: 'Save Framing',
                    icon: BuiIcons.cameraData,
                    onTap: () {
                      final f = controller.saveFraming('review');
                      if (f != null) {
                        appState.log('saved framing "${f.name}"');
                      }
                    },
                  ),
                  _PillButton(
                    label: 'Shortcuts',
                    icon: BuiIcons.help,
                    onTap: () => controller.executeCommand(
                      BuiPanelCommand.shortcutsToggle,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                margin: EdgeInsets.fromLTRB(
                  8.0 * scale,
                  0.0,
                  8.0 * scale,
                  8.0 * scale,
                ),
                padding: EdgeInsets.all(8.0 * scale),
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? const Color(0xFF141518)
                      : const Color(0xFFF0F2F5),
                  borderRadius: BorderRadius.circular(4.0 * scale),
                  border: Border.all(color: palette.border, width: metrics.px),
                ),
                child: ListView.builder(
                  itemCount: appState.eventLog.length,
                  itemBuilder: (BuildContext context, int index) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 1.5 * scale),
                      child: Text(
                        '\$ ${appState.eventLog[index]}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: index == 0 ? _fg(palette) : palette.textMuted,
                          fontSizeOverride: 10.5 * scale,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DiagnosticsView extends StatelessWidget {
  const _DiagnosticsView();

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    const rows = <(String, String)>[
      ('0 errors', 'flutter analyze · flutter_bui_panels'),
      ('0 warnings', 'flutter pub publish --dry-run'),
      ('100% pure Dart', 'Zero libbui C/C++ FFI runtime dependencies'),
      ('Schema v1', 'Bidirectional upstream layout.json compatibility'),
    ];
    return ListView(
      padding: EdgeInsets.all(10.0 * scale),
      children: <Widget>[
        for (final (badge, detail) in rows)
          Padding(
            padding: EdgeInsets.only(bottom: 6.0 * scale),
            child: Row(
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 6.0 * scale,
                    vertical: 2.0 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(3.0 * scale),
                  ),
                  child: Text(
                    badge,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: _fg(palette),
                      bold: true,
                      fontSizeOverride: 9.5 * scale,
                    ),
                  ),
                ),
                SizedBox(width: 8.0 * scale),
                Expanded(
                  child: Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: palette.text,
                      fontSizeOverride: 10.5 * scale,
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

class _WorkspaceInspectorView extends StatelessWidget {
  const _WorkspaceInspectorView({
    required this.controller,
    required this.appState,
  });

  final BuiPanelWorkspaceController controller;
  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[controller, appState]),
      builder: (BuildContext context, _) {
        final cam = controller.cameraRect;
        final focusedView = controller.focusedViewId ?? 'none';
        final focusedPanel = controller.focusedPanelId ?? 'none';
        final rules = controller.focusedViewId != null
            ? controller.rulesOf(controller.focusedViewId!)
            : const BuiViewRules();
        final zoomPct = (100.0 / math.max(0.05, cam.w)).round();

        return ListView(
          padding: EdgeInsets.all(10.0 * scale),
          children: <Widget>[
            const _InspectorSectionHeader(title: 'ACTIVE SELECTION'),
            _InspectorKeyValue(label: 'View', value: focusedView),
            _InspectorKeyValue(label: 'Panel', value: focusedPanel),
            _InspectorKeyValue(
              label: 'Framed',
              value: controller.framedNodeId ?? 'Overview (All)',
            ),
            SizedBox(height: 8.0 * scale),
            const _InspectorSectionHeader(title: 'WORKSPACE COUNTS'),
            _InspectorKeyValue(
              label: 'Open Views',
              value: '${controller.views.length}',
            ),
            _InspectorKeyValue(
              label: 'Floating',
              value: '${controller.floatingPanels.length}',
            ),
            _InspectorKeyValue(
              label: 'Hidden',
              value: '${controller.hiddenPanels.length}',
            ),
            _InspectorKeyValue(
              label: 'Undo Stack',
              value: '${controller.closedTabs.length}',
            ),
            SizedBox(height: 8.0 * scale),
            const _InspectorSectionHeader(title: 'CAMERA & NAVIGATION'),
            _InspectorKeyValue(
              label: 'Mode',
              value: controller.navigationMode.name,
            ),
            _InspectorKeyValue(label: 'Zoom', value: '$zoomPct%'),
            _InspectorKeyValue(
              label: 'Rect',
              value:
                  '(${cam.x.toStringAsFixed(2)}, ${cam.y.toStringAsFixed(2)}, '
                  '${cam.w.toStringAsFixed(2)}×${cam.h.toStringAsFixed(2)})',
            ),
            SizedBox(height: 8.0 * scale),
            const _InspectorSectionHeader(title: 'ALLOW CONSTRAINTS'),
            Wrap(
              spacing: 4.0 * scale,
              runSpacing: 4.0 * scale,
              children: <Widget>[
                _ConstraintChip(label: 'stage', allowed: rules.allow.stage),
                _ConstraintChip(label: 'dock', allowed: rules.allow.dock),
                _ConstraintChip(label: 'float', allowed: rules.allow.float),
                _ConstraintChip(label: 'split', allowed: rules.allow.split),
                _ConstraintChip(label: 'closable', allowed: rules.isClosable),
              ],
            ),
            if (controller.focusedPanelId != null) ...<Widget>[
              SizedBox(height: 10.0 * scale),
              Wrap(
                spacing: 5.0 * scale,
                runSpacing: 5.0 * scale,
                children: <Widget>[
                  _PillButton(
                    label: 'Maximize',
                    icon: BuiIcons.fullscreenEnter,
                    onTap: () =>
                        controller.toggleMaximize(controller.focusedPanelId!),
                  ),
                  _PillButton(
                    label: 'Float/Dock',
                    icon: BuiIcons.window,
                    onTap: () =>
                        controller.toggleDock(controller.focusedPanelId!),
                  ),
                ],
              ),
            ],
            SizedBox(height: 6.0 * scale),
            Text(
              'Right-click any tab bar or open the panel menu for cascading actions.',
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.textMuted,
                fontSizeOverride: 10.0 * scale,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InspectorSectionHeader extends StatelessWidget {
  const _InspectorSectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: 4.0 * metrics.scale),
      child: Text(
        title,
        style: BuiTypography.style(
          metrics: metrics,
          color: palette.textMuted,
          bold: true,
          fontSizeOverride: 9.5 * metrics.scale,
        ),
      ),
    );
  }
}

class _InspectorKeyValue extends StatelessWidget {
  const _InspectorKeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.0 * metrics.scale),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 72.0 * metrics.scale,
            child: Text(
              label,
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.textMuted,
                fontSizeOverride: 10.5 * metrics.scale,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BuiTypography.style(
                metrics: metrics,
                color: _fg(palette),
                fontSizeOverride: 10.5 * metrics.scale,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConstraintChip extends StatelessWidget {
  const _ConstraintChip({required this.label, required this.allowed});

  final String label;
  final bool allowed;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 6.0 * scale,
        vertical: 2.0 * scale,
      ),
      decoration: BoxDecoration(
        color: allowed
            ? palette.accent.withValues(alpha: 0.16)
            : palette.danger.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(3.0 * scale),
        border: Border.all(
          color: allowed
              ? palette.accent.withValues(alpha: 0.45)
              : palette.danger.withValues(alpha: 0.45),
          width: metrics.px,
        ),
      ),
      child: Text(
        '$label: ${allowed ? 'on' : 'off'}',
        style: BuiTypography.style(
          metrics: metrics,
          color: allowed ? _fg(palette) : palette.danger,
          fontSizeOverride: 9.5 * scale,
        ),
      ),
    );
  }
}

class _KeymapReferenceView extends StatelessWidget {
  const _KeymapReferenceView({required this.controller});

  final BuiPanelWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    const items = <(String, String)>[
      ('Ctrl+Shift+Enter', 'Maximize / Restore panel'),
      ('Ctrl+Shift+O', 'Toggle Overview'),
      ('Ctrl+W', 'Close focused tab'),
      ('Ctrl+Shift+T', 'Reopen closed tab'),
      ('Alt+Left / Right', 'Back / Forward framing'),
      ('Ctrl+Shift+/', 'Toggle shortcuts overlay'),
      ('Shift+Drag divider', 'Snap to 25/33/50/67/75%'),
      ('Double-click divider', 'Equalize split weights'),
    ];
    return ListView(
      padding: EdgeInsets.all(10.0 * scale),
      children: <Widget>[
        for (final (shortcut, desc) in items)
          Padding(
            padding: EdgeInsets.only(bottom: 5.0 * scale),
            child: Row(
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 5.0 * scale,
                    vertical: 2.0 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: palette.tabbar,
                    borderRadius: BorderRadius.circular(3.0 * scale),
                    border: Border.all(
                      color: palette.border,
                      width: metrics.px,
                    ),
                  ),
                  child: Text(
                    shortcut,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: _fg(palette),
                      bold: true,
                      fontSizeOverride: 9.5 * scale,
                    ),
                  ),
                ),
                SizedBox(width: 6.0 * scale),
                Expanded(
                  child: Text(
                    desc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: palette.textMuted,
                      fontSizeOverride: 10.0 * scale,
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

class _FloatingCommandNotesView extends StatelessWidget {
  const _FloatingCommandNotesView({
    required this.controller,
    required this.appState,
  });

  final BuiPanelWorkspaceController controller;
  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return ListView(
      padding: EdgeInsets.all(10.0 * scale),
      children: <Widget>[
        Text(
          'FLOATING COMMAND PALETTE',
          style: BuiTypography.style(
            metrics: metrics,
            color: palette.accent,
            bold: true,
            fontSizeOverride: 9.5 * scale,
          ),
        ),
        SizedBox(height: 6.0 * scale),
        Text(
          'Drag this header onto any panel edge to dock it, or resize from any of its 8 edges/corners.',
          style: BuiTypography.style(
            metrics: metrics,
            color: palette.text,
            fontSizeOverride: 10.5 * scale,
          ),
        ),
        SizedBox(height: 8.0 * scale),
        Wrap(
          spacing: 5.0 * scale,
          runSpacing: 5.0 * scale,
          children: <Widget>[
            _PillButton(
              label: 'Overview',
              icon: BuiIcons.zoomAll,
              onTap: controller.toggleOverview,
            ),
            _PillButton(
              label: 'Dock This',
              icon: BuiIcons.workspace,
              onTap: () => controller.toggleDock('notes-float'),
            ),
            _PillButton(
              label: 'Hide Right',
              icon: BuiIcons.hideOn,
              onTap: () => controller.hidePanel('right'),
            ),
          ],
        ),
        SizedBox(height: 8.0 * scale),
        Container(
          padding: EdgeInsets.all(8.0 * scale),
          decoration: BoxDecoration(
            color: palette.tabbar.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(4.0 * scale),
            border: Border.all(color: palette.border, width: metrics.px),
          ),
          child: Text(
            'Tip: main.dart starts dirty with an active close guard (amber dot). '
            'Click "Save Buffer" to unlock closing, then try the Undo toast.',
            style: BuiTypography.style(
              metrics: metrics,
              color: palette.textMuted,
              fontSizeOverride: 10.0 * scale,
            ),
          ),
        ),
      ],
    );
  }
}

class _RuleBadgeInfoView extends StatelessWidget {
  const _RuleBadgeInfoView({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.badges,
  });

  final String title;
  final String subtitle;
  final String description;
  final List<String> badges;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return ListView(
      padding: EdgeInsets.all(10.0 * scale),
      children: <Widget>[
        Text(
          title,
          style: BuiTypography.style(
            metrics: metrics,
            color: _fg(palette),
            bold: true,
            fontSizeOverride: 11.5 * scale,
          ),
        ),
        SizedBox(height: 2.0 * scale),
        Text(
          subtitle,
          style: BuiTypography.style(
            metrics: metrics,
            color: palette.accent,
            fontSizeOverride: 10.0 * scale,
          ),
        ),
        SizedBox(height: 6.0 * scale),
        Text(
          description,
          style: BuiTypography.style(
            metrics: metrics,
            color: palette.textMuted,
            fontSizeOverride: 10.5 * scale,
          ),
        ),
        SizedBox(height: 8.0 * scale),
        Wrap(
          spacing: 5.0 * scale,
          runSpacing: 4.0 * scale,
          children: <Widget>[
            for (final String b in badges)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 6.0 * scale,
                  vertical: 2.0 * scale,
                ),
                decoration: BoxDecoration(
                  color: palette.tabbar,
                  borderRadius: BorderRadius.circular(3.0 * scale),
                  border: Border.all(color: palette.border, width: metrics.px),
                ),
                child: Text(
                  b,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: palette.text,
                    fontSizeOverride: 9.5 * scale,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BasicRuleDemoView extends StatelessWidget {
  const _BasicRuleDemoView({
    required this.handle,
    required this.controller,
    required this.summary,
    required this.rules,
  });

  final BuiPanelViewHandle handle;
  final BuiPanelWorkspaceController controller;
  final String summary;
  final List<String> rules;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return ListView(
      padding: EdgeInsets.all(12.0 * scale),
      children: <Widget>[
        Text(
          '${handle.title} · ${handle.viewId}',
          style: BuiTypography.style(
            metrics: metrics,
            color: _fg(palette),
            bold: true,
            fontSizeOverride: 12.0 * scale,
          ),
        ),
        SizedBox(height: 4.0 * scale),
        Text(
          summary,
          style: BuiTypography.style(
            metrics: metrics,
            color: palette.textMuted,
            fontSizeOverride: 10.5 * scale,
          ),
        ),
        SizedBox(height: 10.0 * scale),
        Wrap(
          spacing: 5.0 * scale,
          runSpacing: 5.0 * scale,
          children: <Widget>[
            for (final String rule in rules)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 7.0 * scale,
                  vertical: 3.0 * scale,
                ),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(4.0 * scale),
                  border: Border.all(
                    color: palette.accent.withValues(alpha: 0.45),
                    width: metrics.px,
                  ),
                ),
                child: Text(
                  rule,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: _fg(palette),
                    fontSizeOverride: 10.0 * scale,
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: 12.0 * scale),
        Wrap(
          spacing: 6.0 * scale,
          runSpacing: 6.0 * scale,
          children: <Widget>[
            _PillButton(
              label: 'Split Right',
              onTap: () =>
                  controller.splitView(handle.viewId, edge: BuiPanelEdge.right),
            ),
            _PillButton(
              label: 'Float',
              onTap: () => controller.floatPanel(handle.viewId),
            ),
            _PillButton(
              label: 'Frame',
              onTap: () => controller.toggleMaximize(handle.viewId),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Studio 3D Preset Views
// ---------------------------------------------------------------------------

class _StudioViewport3DView extends StatelessWidget {
  const _StudioViewport3DView({required this.appState});

  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return ListenableBuilder(
      listenable: appState,
      builder: (BuildContext context, _) {
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            CustomPaint(
              painter: _Viewport3DPainter(
                isDark: palette.isDark,
                accent: palette.accent,
                rotationDeg: appState.cubeRotationDeg,
                shadingMode: appState.shadingMode,
                showGrid: appState.showGrid,
                showGizmo: appState.showGizmo,
              ),
            ),
            Positioned(
              left: 10.0 * scale,
              top: 8.0 * scale,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 8.0 * scale,
                  vertical: 4.0 * scale,
                ),
                decoration: BoxDecoration(
                  color: palette.toastBackground.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(4.0 * scale),
                ),
                child: Text(
                  'User Perspective · ${appState.selectedSceneObject} · '
                  'Frame ${appState.timelineFrame.round()}',
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: palette.toastText,
                    fontSizeOverride: 10.0 * scale,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10.0 * scale,
              top: 8.0 * scale,
              child: SizedBox(
                width: 170.0 * scale,
                child: BuiEnumRow(
                  items: const <String>['Wire', 'Solid', 'Render'],
                  value: appState.shadingMode,
                  onChanged: (int v) => appState.updateStudio(shadingMode: v),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Viewport3DPainter extends CustomPainter {
  const _Viewport3DPainter({
    required this.isDark,
    required this.accent,
    required this.rotationDeg,
    required this.shadingMode,
    required this.showGrid,
    required this.showGizmo,
  });

  final bool isDark;
  final Color accent;
  final double rotationDeg;
  final int shadingMode;
  final bool showGrid;
  final bool showGizmo;

  @override
  void paint(Canvas canvas, Size size) {
    final bgTop = isDark ? const Color(0xFF282B30) : const Color(0xFFDCE0E6);
    final bgBot = isDark ? const Color(0xFF1D1F23) : const Color(0xFFC8CDD6);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[bgTop, bgBot],
        ).createShader(Offset.zero & size),
    );

    final cx = size.width * 0.5;
    final cy = size.height * 0.56;
    final horizon = size.height * 0.34;

    if (showGrid) {
      final gridPaint = Paint()
        ..color = (isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111318))
            .withValues(alpha: isDark ? 0.08 : 0.12)
        ..strokeWidth = 1.0;
      for (var i = -6; i <= 6; i++) {
        final topX = cx + i * size.width * 0.045;
        final botX = cx + i * size.width * 0.14;
        canvas.drawLine(
          Offset(topX, horizon),
          Offset(botX, size.height),
          gridPaint,
        );
      }
      for (var j = 1; j <= 6; j++) {
        final t = j / 6.0;
        final y = horizon + (size.height - horizon) * (t * t);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
      // X (red) and Y (green) Blender floor axes
      canvas.drawLine(
        Offset(0, cy + 28),
        Offset(size.width, cy + 28),
        Paint()
          ..color = const Color(0xFFE05A5A).withValues(alpha: 0.55)
          ..strokeWidth = 1.3,
      );
      canvas.drawLine(
        Offset(cx, horizon),
        Offset(cx, size.height),
        Paint()
          ..color = const Color(0xFF68B85B).withValues(alpha: 0.55)
          ..strokeWidth = 1.3,
      );
    }

    // Isometric rotating Blender cube
    final rad = rotationDeg * math.pi / 180.0;
    final cosR = math.cos(rad);
    final sinR = math.sin(rad);
    final scale = math.min(size.width, size.height) * 0.22;

    Offset project(double x, double y, double z) {
      final rx = x * cosR - z * sinR;
      final rz = x * sinR + z * cosR;
      final sx = cx + rx * scale;
      final sy = cy - y * scale + rz * scale * 0.42;
      return Offset(sx, sy);
    }

    final pts = <Offset>[
      project(-1, -1, -1),
      project(1, -1, -1),
      project(1, 1, -1),
      project(-1, 1, -1),
      project(-1, -1, 1),
      project(1, -1, 1),
      project(1, 1, 1),
      project(-1, 1, 1),
    ];

    if (shadingMode > 0) {
      final topFace = Path()
        ..moveTo(pts[3].dx, pts[3].dy)
        ..lineTo(pts[2].dx, pts[2].dy)
        ..lineTo(pts[6].dx, pts[6].dy)
        ..lineTo(pts[7].dx, pts[7].dy)
        ..close();
      final frontFace = Path()
        ..moveTo(pts[4].dx, pts[4].dy)
        ..lineTo(pts[5].dx, pts[5].dy)
        ..lineTo(pts[6].dx, pts[6].dy)
        ..lineTo(pts[7].dx, pts[7].dy)
        ..close();
      final sideFace = Path()
        ..moveTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy)
        ..lineTo(pts[6].dx, pts[6].dy)
        ..lineTo(pts[5].dx, pts[5].dy)
        ..close();

      final base = shadingMode == 2
          ? accent
          : (isDark ? const Color(0xFF7B818C) : const Color(0xFF98A0AD));
      canvas.drawPath(frontFace, Paint()..color = base.withValues(alpha: 0.78));
      canvas.drawPath(
        sideFace,
        Paint()
          ..color = Color.lerp(
            base,
            const Color(0xFF000000),
            0.25,
          )!.withValues(alpha: 0.85),
      );
      canvas.drawPath(
        topFace,
        Paint()
          ..color = Color.lerp(
            base,
            const Color(0xFFFFFFFF),
            0.22,
          )!.withValues(alpha: 0.88),
      );
    }

    const edges = <(int, int)>[
      (0, 1),
      (1, 2),
      (2, 3),
      (3, 0),
      (4, 5),
      (5, 6),
      (6, 7),
      (7, 4),
      (0, 4),
      (1, 5),
      (2, 6),
      (3, 7),
    ];
    final wirePaint = Paint()
      ..color = const Color(0xFFED8E3B)
      ..strokeWidth = shadingMode == 0 ? 1.8 : 1.4
      ..style = PaintingStyle.stroke;
    for (final (a, b) in edges) {
      canvas.drawLine(pts[a], pts[b], wirePaint);
    }

    if (showGizmo) {
      final g = Offset(size.width - 38.0, size.height - 38.0);
      canvas.drawCircle(g, 22.0, Paint()..color = const Color(0x44000000));
      canvas.drawLine(
        g,
        g + const Offset(16, 4),
        Paint()
          ..color = const Color(0xFFE05A5A)
          ..strokeWidth = 2.0,
      );
      canvas.drawLine(
        g,
        g + const Offset(-12, 8),
        Paint()
          ..color = const Color(0xFF68B85B)
          ..strokeWidth = 2.0,
      );
      canvas.drawLine(
        g,
        g + const Offset(0, -16),
        Paint()
          ..color = const Color(0xFF5694E8)
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(_Viewport3DPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.rotationDeg != rotationDeg ||
      oldDelegate.shadingMode != shadingMode ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.showGizmo != showGizmo;
}

class _StudioUvGridView extends StatelessWidget {
  const _StudioUvGridView();

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return CustomPaint(
      painter: _UvGridPainter(isDark: palette.isDark, accent: palette.accent),
      child: const SizedBox.expand(),
    );
  }
}

class _UvGridPainter extends CustomPainter {
  const _UvGridPainter({required this.isDark, required this.accent});

  final bool isDark;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height) * 0.72;
    final rect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.5),
      width: side,
      height: side,
    );
    const cells = 8;
    final cellW = side / cells;
    for (var r = 0; r < cells; r++) {
      for (var c = 0; c < cells; c++) {
        final even = (r + c).isEven;
        final color = isDark
            ? (even ? const Color(0xFF2B2E34) : const Color(0xFF212429))
            : (even ? const Color(0xFFDCE0E6) : const Color(0xFFC5CBD4));
        canvas.drawRect(
          Rect.fromLTWH(
            rect.left + c * cellW,
            rect.top + r * cellW,
            cellW,
            cellW,
          ),
          Paint()..color = color,
        );
      }
    }
    canvas.drawRect(
      rect.deflate(cellW * 1.2),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_UvGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _StudioShaderNodesView extends StatelessWidget {
  const _StudioShaderNodesView({required this.appState});

  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    return ListenableBuilder(
      listenable: appState,
      builder: (BuildContext context, _) {
        return CustomPaint(
          painter: _ShaderNodesPainter(
            palette: palette,
            metrics: metrics,
            roughness: appState.roughness,
            metallic: appState.metallic,
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _ShaderNodesPainter extends CustomPainter {
  const _ShaderNodesPainter({
    required this.palette,
    required this.metrics,
    required this.roughness,
    required this.metallic,
  });

  final BuiPanelPalette palette;
  final BuiMetrics metrics;
  final double roughness;
  final double metallic;

  @override
  void paint(Canvas canvas, Size size) {
    // Dot grid backdrop
    final dotPaint = Paint()..color = palette.textMuted.withValues(alpha: 0.16);
    for (var x = 14.0; x < size.width; x += 22.0) {
      for (var y = 14.0; y < size.height; y += 22.0) {
        canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
      }
    }

    final leftNode = Rect.fromLTWH(
      14.0,
      math.max(96.0, size.height * 0.42),
      math.min(132.0, size.width * 0.44),
      106.0,
    );
    final rightNode = Rect.fromLTWH(
      math.max(leftNode.right + 22.0, size.width - 126.0),
      math.max(114.0, size.height * 0.48),
      math.min(112.0, size.width * 0.36),
      72.0,
    );

    // Noodle curve
    final start = Offset(leftNode.right, leftNode.top + 38.0);
    final end = Offset(rightNode.left, rightNode.top + 38.0);
    final noodle = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        start.dx + 28.0,
        start.dy,
        end.dx - 28.0,
        end.dy,
        end.dx,
        end.dy,
      );
    canvas.drawPath(
      noodle,
      Paint()
        ..color = const Color(0xFF63C763)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    _drawNode(
      canvas,
      leftNode,
      headerColor: const Color(0xFF2D6B42),
      title: 'Principled BSDF',
      rows: <String>[
        'Metallic: ${metallic.toStringAsFixed(2)}',
        'Roughness: ${roughness.toStringAsFixed(2)}',
        'IOR: 1.45',
      ],
    );
    _drawNode(
      canvas,
      rightNode,
      headerColor: const Color(0xFF7B3333),
      title: 'Material Output',
      rows: const <String>['Surface', 'Volume'],
    );
  }

  void _drawNode(
    Canvas canvas,
    Rect rect, {
    required Color headerColor,
    required String title,
    required List<String> rows,
  }) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(6.0));
    canvas.drawRRect(rr, Paint()..color = palette.panel);
    final header = Rect.fromLTWH(rect.left, rect.top, rect.width, 22.0);
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(header, Paint()..color = headerColor);
    canvas.restore();
    canvas.drawRRect(
      rr,
      Paint()
        ..color = palette.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    _drawText(
      canvas,
      title,
      Offset(rect.left + 8.0, rect.top + 4.0),
      const Color(0xFFFFFFFF),
      10.0,
      bold: true,
    );
    for (var i = 0; i < rows.length; i++) {
      _drawText(
        canvas,
        rows[i],
        Offset(rect.left + 8.0, rect.top + 30.0 + i * 20.0),
        palette.text,
        9.5,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color,
    double size, {
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: BuiTypography.style(
          metrics: metrics,
          color: color,
          bold: bold,
          fontSizeOverride: size,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 120.0);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_ShaderNodesPainter oldDelegate) =>
      oldDelegate.roughness != roughness ||
      oldDelegate.metallic != metallic ||
      oldDelegate.palette != palette;
}

class _StudioOutlinerView extends StatelessWidget {
  const _StudioOutlinerView({required this.appState});

  final ShowcaseAppState appState;

  static const List<(String, BuiIconData)> _objects = <(String, BuiIconData)>[
    ('Scene Collection', BuiIcons.outlinerCollection),
    ('BevelCube', BuiIcons.outlinerObMesh),
    ('KeyLight', BuiIcons.outlinerObLight),
    ('MainCamera', BuiIcons.outlinerObCamera),
    ('RigEmpty', BuiIcons.outlinerObEmpty),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return ListenableBuilder(
      listenable: appState,
      builder: (BuildContext context, _) {
        return ListView(
          padding: EdgeInsets.all(6.0 * scale),
          children: <Widget>[
            for (var i = 0; i < _objects.length; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    appState.updateStudio(selectedSceneObject: _objects[i].$1),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    (i == 0 ? 6.0 : 18.0) * scale,
                    4.0 * scale,
                    6.0 * scale,
                    4.0 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: appState.selectedSceneObject == _objects[i].$1
                        ? palette.accent.withValues(alpha: 0.22)
                        : const Color(0x00000000),
                    borderRadius: BorderRadius.circular(4.0 * scale),
                  ),
                  child: Row(
                    children: <Widget>[
                      BuiIcon(
                        _objects[i].$2,
                        size: 13.0 * scale,
                        color: appState.selectedSceneObject == _objects[i].$1
                            ? palette.accent
                            : palette.textMuted,
                      ),
                      SizedBox(width: 6.0 * scale),
                      Expanded(
                        child: Text(
                          _objects[i].$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: _fg(palette),
                            fontSizeOverride: 10.5 * scale,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StudioAssetsView extends StatelessWidget {
  const _StudioAssetsView();

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    const assets = <String>[
      'Anodized Metal',
      'Studio Clay',
      'Procedural Grid',
      'HDRI Loft',
    ];
    return Padding(
      padding: EdgeInsets.all(8.0 * scale),
      child: Wrap(
        spacing: 6.0 * scale,
        runSpacing: 6.0 * scale,
        children: <Widget>[
          for (final String name in assets)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 8.0 * scale,
                vertical: 6.0 * scale,
              ),
              decoration: BoxDecoration(
                color: palette.tabbar,
                borderRadius: BorderRadius.circular(4.0 * scale),
                border: Border.all(color: palette.border, width: metrics.px),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  BuiIcon(BuiIcons.material, size: 12.0 * scale),
                  SizedBox(width: 5.0 * scale),
                  Text(
                    name,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: palette.text,
                      fontSizeOverride: 10.0 * scale,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StudioRenderLogView extends StatelessWidget {
  const _StudioRenderLogView();

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    const lines = <String>[
      'Cycles Metal/Vulkan · 64 samples · 0.42s',
      'Denoising OpenImageDenoise · pass complete',
      'Compositor: Filmic AgX · exposure 0.0 EV',
    ];
    return ListView(
      padding: EdgeInsets.all(8.0 * scale),
      children: <Widget>[
        for (final String l in lines)
          Padding(
            padding: EdgeInsets.only(bottom: 4.0 * scale),
            child: Text(
              l,
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.textMuted,
                fontSizeOverride: 10.0 * scale,
              ),
            ),
          ),
      ],
    );
  }
}

class _StudioTimelineView extends StatelessWidget {
  const _StudioTimelineView({required this.appState});

  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return ListenableBuilder(
      listenable: appState,
      builder: (BuildContext context, _) {
        return Padding(
          padding: EdgeInsets.all(10.0 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  BuiIcon(
                    BuiIcons.time,
                    size: 13.0 * scale,
                    color: palette.accent,
                  ),
                  SizedBox(width: 6.0 * scale),
                  Text(
                    'Playback · 24 fps',
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: _fg(palette),
                      bold: true,
                      fontSizeOverride: 10.5 * scale,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 140.0 * scale,
                    child: BuiNumberSlider(
                      label: 'Frame',
                      value: appState.timelineFrame,
                      min: 1.0,
                      max: 250.0,
                      precision: 0,
                      onChanged: (double v) =>
                          appState.updateStudio(timelineFrame: v),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.0 * scale),
              Expanded(
                child: CustomPaint(
                  painter: _TimelineRulerPainter(
                    palette: palette,
                    frame: appState.timelineFrame,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TimelineRulerPainter extends CustomPainter {
  const _TimelineRulerPainter({required this.palette, required this.frame});

  final BuiPanelPalette palette;
  final double frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4.0)),
      Paint()..color = palette.tabbar,
    );
    final tickPaint = Paint()
      ..color = palette.textMuted.withValues(alpha: 0.35)
      ..strokeWidth = 1.0;
    for (var f = 0; f <= 250; f += 10) {
      final x = (f / 250.0) * size.width;
      final h = f % 50 == 0 ? size.height * 0.45 : size.height * 0.25;
      canvas.drawLine(Offset(x, 0), Offset(x, h), tickPaint);
    }
    // Keyframe diamonds
    const keyframes = <double>[12, 42, 96, 150, 210];
    final kfPaint = Paint()..color = const Color(0xFFEDB63B);
    for (final double kf in keyframes) {
      final x = (kf / 250.0) * size.width;
      final y = size.height * 0.68;
      final diamond = Path()
        ..moveTo(x, y - 4.5)
        ..lineTo(x + 4.5, y)
        ..lineTo(x, y + 4.5)
        ..lineTo(x - 4.5, y)
        ..close();
      canvas.drawPath(diamond, kfPaint);
    }
    // Playhead
    final px = ((frame - 1.0) / 249.0).clamp(0.0, 1.0) * size.width;
    canvas.drawLine(
      Offset(px, 0),
      Offset(px, size.height),
      Paint()
        ..color = palette.accent
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(_TimelineRulerPainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.palette != palette;
}

class _StudioPropertiesView extends StatelessWidget {
  const _StudioPropertiesView({required this.appState});

  final ShowcaseAppState appState;

  @override
  Widget build(BuildContext context) {
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return ListenableBuilder(
      listenable: appState,
      builder: (BuildContext context, _) {
        return ListView(
          padding: EdgeInsets.all(10.0 * scale),
          children: <Widget>[
            const _InspectorSectionHeader(title: 'TRANSFORM & MATERIAL'),
            BuiNumberSlider(
              label: 'Yaw',
              value: appState.cubeRotationDeg,
              min: 0.0,
              max: 360.0,
              precision: 0,
              suffix: '°',
              onChanged: (double v) =>
                  appState.updateStudio(cubeRotationDeg: v),
            ),
            SizedBox(height: 6.0 * scale),
            BuiNumberSlider(
              label: 'Metallic',
              value: appState.metallic,
              min: 0.0,
              max: 1.0,
              precision: 2,
              onChanged: (double v) => appState.updateStudio(metallic: v),
            ),
            SizedBox(height: 6.0 * scale),
            BuiNumberSlider(
              label: 'Roughness',
              value: appState.roughness,
              min: 0.0,
              max: 1.0,
              precision: 2,
              onChanged: (double v) => appState.updateStudio(roughness: v),
            ),
            SizedBox(height: 10.0 * scale),
            const _InspectorSectionHeader(title: 'VIEWPORT OVERLAYS'),
            Row(
              children: <Widget>[
                Expanded(
                  child: BuiToggle(
                    value: appState.showGrid,
                    label: 'Floor Grid',
                    onChanged: (bool v) => appState.updateStudio(showGrid: v),
                  ),
                ),
                SizedBox(width: 6.0 * scale),
                Expanded(
                  child: BuiToggle(
                    value: appState.showGizmo,
                    label: 'Axis Gizmo',
                    onChanged: (bool v) => appState.updateStudio(showGizmo: v),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StudioQuickToolsFloatView extends StatelessWidget {
  const _StudioQuickToolsFloatView({
    required this.appState,
    required this.controller,
  });

  final ShowcaseAppState appState;
  final BuiPanelWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return ListenableBuilder(
      listenable: appState,
      builder: (BuildContext context, _) {
        return ListView(
          padding: EdgeInsets.all(10.0 * scale),
          children: <Widget>[
            Text(
              'FLOATING PROPERTIES',
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.accent,
                bold: true,
                fontSizeOverride: 9.5 * scale,
              ),
            ),
            SizedBox(height: 6.0 * scale),
            BuiNumberSlider(
              label: 'Orbit Yaw',
              value: appState.cubeRotationDeg,
              min: 0.0,
              max: 360.0,
              precision: 0,
              suffix: '°',
              onChanged: (double v) =>
                  appState.updateStudio(cubeRotationDeg: v),
            ),
            SizedBox(height: 6.0 * scale),
            BuiNumberSlider(
              label: 'Roughness',
              value: appState.roughness,
              min: 0.0,
              max: 1.0,
              precision: 2,
              onChanged: (double v) => appState.updateStudio(roughness: v),
            ),
            SizedBox(height: 8.0 * scale),
            BuiEnumRow(
              items: const <String>['Wireframe', 'Solid', 'Rendered'],
              value: appState.shadingMode,
              onChanged: (int v) => appState.updateStudio(shadingMode: v),
            ),
            SizedBox(height: 8.0 * scale),
            Wrap(
              spacing: 5.0 * scale,
              runSpacing: 5.0 * scale,
              children: <Widget>[
                _PillButton(
                  label: 'Frame Viewport',
                  icon: BuiIcons.fullscreenEnter,
                  onTap: () => controller.framePanel('viewport-panel'),
                ),
                _PillButton(
                  label: 'Overview',
                  icon: BuiIcons.zoomAll,
                  onTap: controller.toggleOverview,
                ),
                _PillButton(
                  label: 'Dock Panel',
                  icon: BuiIcons.workspace,
                  onTap: () => controller.toggleDock('floating-props'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Free Navigation Canvas Preset Views
// ---------------------------------------------------------------------------

class _FreeNavCameraHubView extends StatelessWidget {
  const _FreeNavCameraHubView({required this.controller});

  final BuiPanelWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final cam = controller.cameraRect;
        final zoom = (100.0 / math.max(0.05, cam.w)).round();
        return ListView(
          padding: EdgeInsets.all(10.0 * scale),
          children: <Widget>[
            Text(
              'FREE CAMERA PLAYGROUND',
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.accent,
                bold: true,
                fontSizeOverride: 9.5 * scale,
              ),
            ),
            SizedBox(height: 4.0 * scale),
            Text(
              'Middle-drag or Space+drag to pan, Ctrl+scroll to zoom, or jump directly to any region.',
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.textMuted,
                fontSizeOverride: 10.0 * scale,
              ),
            ),
            SizedBox(height: 8.0 * scale),
            _InspectorKeyValue(label: 'Zoom', value: '$zoom%'),
            _InspectorKeyValue(
              label: 'Framed',
              value: controller.framedNodeId ?? 'Overview',
            ),
            SizedBox(height: 8.0 * scale),
            Wrap(
              spacing: 5.0 * scale,
              runSpacing: 5.0 * scale,
              children: <Widget>[
                _PillButton(
                  label: 'Overview',
                  icon: BuiIcons.zoomAll,
                  highlighted: controller.framedNodeId == null,
                  onTap: controller.overview,
                ),
                _PillButton(
                  label: 'Frame Stage',
                  icon: BuiIcons.fullscreenEnter,
                  onTap: controller.frameStage,
                ),
                _PillButton(
                  label: 'Zoom In',
                  icon: BuiIcons.zoomIn,
                  onTap: () => controller.zoomCamera(0.78, 640.0, 380.0),
                ),
                _PillButton(
                  label: 'Zoom Out',
                  icon: BuiIcons.zoomOut,
                  onTap: () => controller.zoomCamera(1.25, 640.0, 380.0),
                ),
                _PillButton(
                  label: 'Zone A',
                  onTap: () => controller.framePanel('zone-alpha'),
                ),
                _PillButton(
                  label: 'Zone B',
                  onTap: () => controller.framePanel('zone-beta'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _FreeNavFractalStageView extends StatelessWidget {
  const _FreeNavFractalStageView({required this.controller});

  final BuiPanelWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        CustomPaint(
          painter: _GoldenSpiralPanelsPainter(
            isDark: palette.isDark,
            accent: palette.accent,
            border: palette.border,
          ),
        ),
        Positioned(
          left: 12.0 * scale,
          bottom: 10.0 * scale,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 8.0 * scale,
              vertical: 5.0 * scale,
            ),
            decoration: BoxDecoration(
              color: palette.toastBackground.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.5),
                width: metrics.px,
              ),
            ),
            child: Text(
              'Fractal Tiling Stage · Ctrl+Shift+O Overview · Alt+Left/Right History',
              style: BuiTypography.style(
                metrics: metrics,
                color: palette.toastText,
                fontSizeOverride: 10.0 * scale,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Golden-ratio fractal spiral inspired by `BUI/website/src/components/landing/PanelsLoop.astro`.
class _GoldenSpiralPanelsPainter extends CustomPainter {
  const _GoldenSpiralPanelsPainter({
    required this.isDark,
    required this.accent,
    required this.border,
  });

  final bool isDark;
  final Color accent;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final phi = (1.0 + math.sqrt(5.0)) / 2.0;
    final side = math.min(size.width, size.height) * 0.78;
    final origin = Offset(
      (size.width - side * phi) * 0.5,
      (size.height - side) * 0.5,
    );
    var rect = Rect.fromLTWH(origin.dx, origin.dy, side * phi, side);
    const orange = Color(0xFFED8E3B);

    for (var i = 0; i < 8; i++) {
      final sqSide = math.min(rect.width, rect.height);
      final Rect sq;
      final Rect rest;
      switch (i % 4) {
        case 0:
          sq = Rect.fromLTWH(rect.left, rect.top, sqSide, sqSide);
          rest = Rect.fromLTWH(
            rect.left + sqSide,
            rect.top,
            rect.width - sqSide,
            rect.height,
          );
        case 1:
          sq = Rect.fromLTWH(rect.left, rect.top, sqSide, sqSide);
          rest = Rect.fromLTWH(
            rect.left,
            rect.top + sqSide,
            rect.width,
            rect.height - sqSide,
          );
        case 2:
          sq = Rect.fromLTWH(rect.right - sqSide, rect.top, sqSide, sqSide);
          rest = Rect.fromLTWH(
            rect.left,
            rect.top,
            rect.width - sqSide,
            rect.height,
          );
        default:
          sq = Rect.fromLTWH(rect.left, rect.bottom - sqSide, sqSide, sqSide);
          rest = Rect.fromLTWH(
            rect.left,
            rect.top,
            rect.width,
            rect.height - sqSide,
          );
      }

      final highlight = i == 2 || i == 3;
      canvas.drawRRect(
        RRect.fromRectAndRadius(sq.deflate(2.5), const Radius.circular(4.0)),
        Paint()
          ..color = highlight
              ? accent.withValues(alpha: isDark ? 0.24 : 0.16)
              : (isDark ? const Color(0xFF23252A) : const Color(0xFFE5E8EE)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(sq.deflate(2.5), const Radius.circular(4.0)),
        Paint()
          ..color = highlight ? orange : border
          ..style = PaintingStyle.stroke
          ..strokeWidth = highlight ? 1.5 : 1.0,
      );
      if (sqSide > 44.0) {
        canvas.drawLine(
          Offset(sq.left + 8.0, sq.top + 14.0),
          Offset(sq.right - 8.0, sq.top + 14.0),
          Paint()
            ..color = border.withValues(alpha: 0.7)
            ..strokeWidth = 1.0,
        );
      }
      rect = rest;
    }
  }

  @override
  bool shouldRepaint(_GoldenSpiralPanelsPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.accent != accent;
}

class _FreeNavZoneCardView extends StatelessWidget {
  const _FreeNavZoneCardView({required this.handle, required this.controller});

  final BuiPanelViewHandle handle;
  final BuiPanelWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    final params = handle.params is Map<Object?, Object?>
        ? handle.params! as Map<Object?, Object?>
        : const <Object?, Object?>{};
    final zone = (params['zone'] as String?) ?? 'X';
    final subtitle =
        (params['subtitle'] as String?) ?? 'Interactive spatial panel';

    return Padding(
      padding: EdgeInsets.all(10.0 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 24.0 * scale,
                height: 24.0 * scale,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(5.0 * scale),
                  border: Border.all(color: palette.accent, width: metrics.px),
                ),
                child: Text(
                  zone,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: _fg(palette),
                    bold: true,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
              ),
              SizedBox(width: 8.0 * scale),
              Expanded(
                child: Text(
                  handle.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: _fg(palette),
                    bold: true,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.0 * scale),
          Text(
            subtitle,
            style: BuiTypography.style(
              metrics: metrics,
              color: palette.textMuted,
              fontSizeOverride: 10.5 * scale,
            ),
          ),
          const Spacer(),
          Wrap(
            spacing: 5.0 * scale,
            runSpacing: 5.0 * scale,
            children: <Widget>[
              _PillButton(
                label: 'Frame Here',
                icon: BuiIcons.fullscreenEnter,
                onTap: () => controller.framePanel(handle.viewId),
              ),
              _PillButton(
                label: 'Overview',
                icon: BuiIcons.zoomAll,
                onTap: controller.overview,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FreeNavMinimapView extends StatelessWidget {
  const _FreeNavMinimapView({required this.controller});

  final BuiPanelWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        return Padding(
          padding: EdgeInsets.all(8.0 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'WORLD BOUNDS & CAMERA',
                style: BuiTypography.style(
                  metrics: metrics,
                  color: palette.textMuted,
                  bold: true,
                  fontSizeOverride: 9.0 * scale,
                ),
              ),
              SizedBox(height: 6.0 * scale),
              Expanded(
                child: CustomPaint(
                  painter: _WorldMinimapPainter(
                    entries: controller.entries,
                    cameraRect: controller.cameraRect,
                    palette: palette,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WorldMinimapPainter extends CustomPainter {
  const _WorldMinimapPainter({
    required this.entries,
    required this.cameraRect,
    required this.palette,
  });

  final BuiLayoutEntries entries;
  final BuiPanelRect cameraRect;
  final BuiPanelPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4.0)),
      Paint()..color = palette.background,
    );
    const pad = 6.0;
    final w = math.max(1.0, size.width - pad * 2.0);
    final h = math.max(1.0, size.height - pad * 2.0);

    for (final BuiLayoutEntry e in entries.values) {
      if (e.kind is! BuiPanelEntryKind) continue;
      final r = Rect.fromLTWH(
        pad + e.rect.x * w,
        pad + e.rect.y * h,
        e.rect.w * w,
        e.rect.h * h,
      ).deflate(1.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(2.0)),
        Paint()..color = palette.panel,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(2.0)),
        Paint()
          ..color = palette.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    final camR = Rect.fromLTWH(
      pad + cameraRect.x * w,
      pad + cameraRect.y * h,
      cameraRect.w * w,
      cameraRect.h * h,
    );
    canvas.drawRect(
      camR,
      Paint()..color = palette.accent.withValues(alpha: 0.18),
    );
    canvas.drawRect(
      camR,
      Paint()
        ..color = const Color(0xFFED8E3B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_WorldMinimapPainter oldDelegate) =>
      oldDelegate.cameraRect != cameraRect ||
      oldDelegate.entries != entries ||
      oldDelegate.palette != palette;
}
