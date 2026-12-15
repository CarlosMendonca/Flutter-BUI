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

/// All interactive routes for Group 3: Layout Model & Persistence.
List<PlaygroundRouteSpec> buildLayoutModelRoutes() => <PlaygroundRouteSpec>[
  PlaygroundRouteSpec(
    route: '/layout-model/tree-inspector',
    title: 'Layout Model — Live Tree Inspector',
    group: 'Layout Model',
    builder: (_) => const _TreeInspectorDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/layout-model/sanitize-and-rect',
    title: 'Layout Model — Sanitize & Rect Clamping',
    group: 'Layout Model',
    builder: (_) => const _SanitizeAndRectDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/layout-builder/presets',
    title: 'BuiLayoutBuilder — Multi-Preset Compilation',
    group: 'Layout Model',
    builder: (_) => const _BuilderPresetsDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/layout-builder/validation',
    title: 'BuiLayoutBuilder — BuiLayoutError Validation',
    group: 'Layout Model',
    builder: (_) => const _BuilderValidationDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/persistence/memory-roundtrip',
    title: 'Layout Persistence — Memory Round-Trip',
    group: 'Layout Model',
    builder: (_) => const _MemoryPersistenceDemo(),
  ),
  PlaygroundRouteSpec(
    route: '/persistence/version-gating',
    title: 'Layout Persistence — Schema & Version Gating',
    group: 'Layout Model',
    builder: (_) => const _VersionGatingDemo(),
  ),
];

// ---------------------------------------------------------------------------
// 1. Live Document Tree Inspector
// ---------------------------------------------------------------------------

class _TreeInspectorDemo extends StatefulWidget {
  const _TreeInspectorDemo();

  @override
  State<_TreeInspectorDemo> createState() => _TreeInspectorDemoState();
}

class _TreeInspectorDemoState extends State<_TreeInspectorDemo> {
  late final BuiPanelWorkspaceController _controller;

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument(includeFloat: true);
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

  List<String> _dumpTree(BuiLayoutDocument doc) {
    final lines = <String>[
      'BuiLayoutDocument(schema: ${doc.schema}, views: ${doc.views.length})',
    ];
    void walk(BuiLayoutNode? node, String indent) {
      if (node == null) {
        lines.add('$indent(null root)');
        return;
      }
      switch (node) {
        case BuiSplitNode(
          :final id,
          :final axis,
          :final ratios,
          :final children,
        ):
          final pct = ratios
              .map((double r) => '${(r * 100).round()}%')
              .join(', ');
          lines.add('${indent}Split($id, axis: ${axis.name}, [$pct])');
          for (final BuiLayoutNode c in children) {
            walk(c, '$indent  ');
          }
        case BuiStageNode(:final id, :final child):
          lines.add('${indent}Stage($id)');
          walk(child, '$indent  ');
        case BuiPanelNode(:final id, :final views, :final selected):
          lines.add('${indent}Panel($id, tabs: $views, active: $selected)');
      }
    }

    walk(doc.root, '  ');
    for (final BuiFloatingPanel f in doc.floating) {
      lines.add(
        '  Float(${f.panel.id}, z: ${f.z}, ${f.layer.name}, '
        '${f.rect.w.toStringAsFixed(2)}×${f.rect.h.toStringAsFixed(2)})',
      );
    }
    for (final BuiHiddenPanel h in doc.hidden) {
      lines.add('  Hidden(${h.panel.id}, restore: ${h.restore.runtimeType})');
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final lines = _dumpTree(_controller.document);
        return Row(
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
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Live Node Tree',
                              style: TextStyle(
                                color: palette.textHi,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          PgChip(label: 'Reset', onTap: _controller.reset),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(8.0),
                        children: <Widget>[
                          for (final String l in lines)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3.0),
                              child: Text(
                                l,
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 10.5,
                                  fontFamily: 'monospace',
                                ),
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
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Sanitize & ClampFloatRect
// ---------------------------------------------------------------------------

class _SanitizeAndRectDemo extends StatefulWidget {
  const _SanitizeAndRectDemo();

  @override
  State<_SanitizeAndRectDemo> createState() => _SanitizeAndRectDemoState();
}

class _SanitizeAndRectDemoState extends State<_SanitizeAndRectDemo> {
  bool _sanitized = false;
  BuiPanelRect _rawRect = const BuiPanelRect(
    x: 1.35,
    y: -0.25,
    w: 0.42,
    h: 0.35,
  );

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final dirtyDoc = BuiLayoutDocument(
      root: BuiSplitNode(
        id: 'root',
        axis: BuiSplitAxis.x,
        weights: const <double>[1.0, 1.0, 1.0],
        children: <BuiLayoutNode>[
          BuiPanelNode(
            id: 'p1',
            views: const <String>['ok-view', 'unknown-view'],
            selected: 'unknown-view',
          ),
          BuiPanelNode(
            id: 'p1', // Duplicate panel ID
            views: const <String>['orphan-dup'],
            selected: 'orphan-dup',
          ),
          const BuiStageNode(id: 'stage-a'),
        ],
      ),
      views: const <String, BuiViewInstance>{
        'ok-view': BuiViewInstance(type: 'editor', title: 'main.dart'),
        'unknown-view': BuiViewInstance(type: 'legacy_plugin', title: 'Old'),
        'orphan-dup': BuiViewInstance(type: 'editor', title: 'Dup'),
        'dangling-record': BuiViewInstance(type: 'editor', title: 'Orphan'),
      },
    );

    final shownDoc = _sanitized
        ? sanitizeLayoutDocument(
            dirtyDoc,
            isKnownType: (String t) => t == 'editor',
          )
        : dirtyDoc;
    final clamped = clampFloatRect(_rawRect);

    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: _sanitized
                  ? 'Showing Sanitized Output'
                  : 'Run sanitizeLayoutDocument(...)',
              active: _sanitized,
              onTap: () => setState(() => _sanitized = !_sanitized),
            ),
            PgChip(
              label: 'Out-of-Bounds Float Rect',
              onTap: () => setState(() {
                _rawRect = _rawRect.x > 0
                    ? const BuiPanelRect(x: -0.9, y: 1.2, w: 0.5, h: 0.4)
                    : const BuiPanelRect(x: 1.35, y: -0.25, w: 0.42, h: 0.35);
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
                        border: Border.all(
                          color: _sanitized ? palette.accent : palette.border,
                        ),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          shownDoc.toJsonString(pretty: true),
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 10.5,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  SizedBox(
                    width: 240.0,
                    child: Container(
                      padding: const EdgeInsets.all(10.0),
                      decoration: BoxDecoration(
                        color: palette.panel,
                        borderRadius: BorderRadius.circular(6.0),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'clampFloatRect',
                            style: TextStyle(
                              color: palette.textHi,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.0,
                            ),
                          ),
                          const SizedBox(height: 8.0),
                          Text(
                            'Raw:\n(${_rawRect.x.toStringAsFixed(2)}, ${_rawRect.y.toStringAsFixed(2)}, ${_rawRect.w.toStringAsFixed(2)}×${_rawRect.h.toStringAsFixed(2)})',
                            style: TextStyle(
                              color: palette.textMuted,
                              fontSize: 11.0,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(height: 8.0),
                          Text(
                            'Clamped:\n(${clamped.x.toStringAsFixed(2)}, ${clamped.y.toStringAsFixed(2)}, ${clamped.w.toStringAsFixed(2)}×${clamped.h.toStringAsFixed(2)})',
                            style: TextStyle(
                              color: palette.accent,
                              fontSize: 11.0,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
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

// ---------------------------------------------------------------------------
// 3. BuiLayoutBuilder Presets
// ---------------------------------------------------------------------------

class _BuilderPresetsDemo extends StatefulWidget {
  const _BuilderPresetsDemo();

  @override
  State<_BuilderPresetsDemo> createState() => _BuilderPresetsDemoState();
}

class _BuilderPresetsDemoState extends State<_BuilderPresetsDemo> {
  late final BuiPanelWorkspaceController _controller;
  String _preset = 'ide';

  @override
  void initState() {
    super.initState();
    final doc = _buildPreset('ide');
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(defaultLayout: doc, initialDocument: doc),
    );
  }

  BuiLayoutDocument _buildPreset(String name) {
    switch (name) {
      case 'quad':
        return BuiLayoutBuilder.createDocument(
          version: 'quad-v1',
          root: BuiLayoutBuilder.column(
            children: <BuiLayoutSpec>[
              BuiLayoutBuilder.row(
                children: <BuiLayoutSpec>[
                  BuiLayoutBuilder.view(
                    'viewport',
                    id: 'top-view',
                    title: 'Top Ortho',
                  ),
                  BuiLayoutBuilder.view(
                    'viewport',
                    id: 'persp-view',
                    title: 'Perspective',
                  ),
                ],
              ),
              BuiLayoutBuilder.row(
                children: <BuiLayoutSpec>[
                  BuiLayoutBuilder.view('outline', id: 'outline'),
                  BuiLayoutBuilder.view('inspector', id: 'inspector'),
                ],
              ),
            ],
          ),
        );
      case 'float':
        return BuiLayoutBuilder.createDocument(
          version: 'float-v1',
          root: BuiLayoutBuilder.stage(
            child: BuiLayoutBuilder.view(
              'viewport',
              id: 'main-vp',
              title: 'Stage Viewport',
            ),
          ),
          floating: <BuiFloatSpec>[
            BuiLayoutBuilder.float(
              rect: const BuiPanelRect(x: 0.62, y: 0.12, w: 0.34, h: 0.64),
              panel: BuiLayoutBuilder.panel(
                id: 'tool-float',
                views: <BuiViewSpec>[
                  BuiLayoutBuilder.view('inspector', id: 'inspector'),
                  BuiLayoutBuilder.view('outline', id: 'outline'),
                ],
              ),
            ),
          ],
        );
      default:
        return buildStandardIdeDocument(version: 'ide-v1');
    }
  }

  void _select(String name) {
    setState(() => _preset = name);
    _controller.setDocument(_buildPreset(name));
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
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: 'IDE Workbench',
              active: _preset == 'ide',
              onTap: () => _select('ide'),
            ),
            PgChip(
              label: 'Studio 4-Quad',
              active: _preset == 'quad',
              onTap: () => _select('quad'),
            ),
            PgChip(
              label: 'Stage + Floating Inspector',
              active: _preset == 'float',
              onTap: () => _select('float'),
            ),
          ],
        ),
        Expanded(child: BuiPanelWorkspace(controller: _controller)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. BuiLayoutError Validation
// ---------------------------------------------------------------------------

class _BuilderValidationDemo extends StatefulWidget {
  const _BuilderValidationDemo();

  @override
  State<_BuilderValidationDemo> createState() => _BuilderValidationDemoState();
}

class _BuilderValidationDemoState extends State<_BuilderValidationDemo> {
  String _selectedCase = 'duplicate';
  String _result = '';

  @override
  void initState() {
    super.initState();
    _runCase('duplicate');
  }

  void _runCase(String which) {
    try {
      switch (which) {
        case 'multipleStages':
          BuiLayoutBuilder.createDocument(
            root: BuiLayoutBuilder.row(
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.stage(id: 'stage-1'),
                BuiLayoutBuilder.stage(id: 'stage-2'),
              ],
            ),
          );
        case 'nestedStage':
          BuiLayoutBuilder.createDocument(
            root: BuiLayoutBuilder.stage(
              id: 'outer',
              child: BuiLayoutBuilder.stage(id: 'inner'),
            ),
          );
        default:
          BuiLayoutBuilder.createDocument(
            root: BuiLayoutBuilder.row(
              children: <BuiLayoutSpec>[
                BuiLayoutBuilder.view('editor', id: 'main.dart'),
                BuiLayoutBuilder.view('editor', id: 'main.dart'),
              ],
            ),
          );
      }
      _result = 'Compiled with zero errors.';
    } on BuiLayoutError catch (err) {
      _result =
          'Caught BuiLayoutError\nkind: ${err.kind}\nviewId: ${err.viewId}\nmessage: $err';
    }
    setState(() => _selectedCase = which);
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Column(
      children: <Widget>[
        PgToolbar(
          items: <Widget>[
            PgChip(
              label: 'duplicateView',
              active: _selectedCase == 'duplicate',
              onTap: () => _runCase('duplicate'),
            ),
            PgChip(
              label: 'multipleStages',
              active: _selectedCase == 'multipleStages',
              onTap: () => _runCase('multipleStages'),
            ),
            PgChip(
              label: 'nestedStage',
              active: _selectedCase == 'nestedStage',
              onTap: () => _runCase('nestedStage'),
            ),
          ],
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Center(
              child: Container(
                width: 440.0,
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: palette.panel,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: palette.danger),
                ),
                child: Text(
                  _result,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 12.0,
                    fontFamily: 'monospace',
                    height: 1.45,
                  ),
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
// 5. Memory Persistence Round-Trip
// ---------------------------------------------------------------------------

class _MemoryPersistenceDemo extends StatefulWidget {
  const _MemoryPersistenceDemo();

  @override
  State<_MemoryPersistenceDemo> createState() => _MemoryPersistenceDemoState();
}

class _MemoryPersistenceDemoState extends State<_MemoryPersistenceDemo> {
  final BuiMemoryLayoutPersistence _storage = BuiMemoryLayoutPersistence();
  late final BuiPanelWorkspaceController _controller;
  String _status = 'Auto-saving to BuiMemoryLayoutPersistence (120ms debounce)';

  @override
  void initState() {
    super.initState();
    final doc = buildStandardIdeDocument(version: 'workbench-v1');
    _controller = BuiPanelWorkspaceController(
      types: buildStandardPlaygroundTypes(getController: () => _controller),
      options: BuiWorkspaceOptions(
        defaultLayout: doc,
        initialDocument: doc,
        persistence: _storage,
        persistVersion: 'workbench-v1',
        persistDebounce: const Duration(milliseconds: 120),
      ),
    );
    _controller.savePersisted();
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
        final raw = _storage.rawJson;
        final pretty = raw == null
            ? '(storage empty)'
            : BuiLayoutDocument.fromJsonString(raw).toJsonString(pretty: true);
        return Column(
          children: <Widget>[
            PgToolbar(
              items: <Widget>[
                PgChip(
                  label: 'Save Now',
                  icon: BuiIcons.fileTick,
                  onTap: () async {
                    await _controller.savePersisted();
                    if (!mounted) return;
                    setState(
                      () => _status =
                          'Saved ${_storage.rawJson?.length ?? 0} bytes',
                    );
                  },
                ),
                PgChip(
                  label: 'Reload Stored',
                  icon: BuiIcons.fileRefresh,
                  onTap: () async {
                    final ok = await _controller.loadPersisted();
                    if (!mounted) return;
                    setState(
                      () => _status = ok
                          ? 'Hydrated from BuiMemoryLayoutPersistence'
                          : 'Nothing stored to load',
                    );
                  },
                ),
                PgChip(
                  label: 'Reset & Clear',
                  danger: true,
                  onTap: () async {
                    await _controller.reset();
                    if (!mounted) return;
                    setState(() => _status = 'Cleared storage & reset layout');
                  },
                ),
              ],
              trailing: PgStatusPill(text: _status),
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
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          pretty,
                          style: TextStyle(
                            color: palette.textMuted,
                            fontSize: 10.0,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Schema & Version Gating
// ---------------------------------------------------------------------------

class _VersionGatingDemo extends StatefulWidget {
  const _VersionGatingDemo();

  @override
  State<_VersionGatingDemo> createState() => _VersionGatingDemoState();
}

class _VersionGatingDemoState extends State<_VersionGatingDemo> {
  final BuiMemoryLayoutPersistence _storage = BuiMemoryLayoutPersistence();
  String _storedVersion = 'v1';
  String _expectedVersion = 'v1';
  String _outcome = 'Click "Test load(expectedVersion: ...)" to verify gating.';

  @override
  void initState() {
    super.initState();
    _writeStored('v1');
  }

  Future<void> _writeStored(String version) async {
    final doc = buildStandardIdeDocument(version: version);
    await _storage.save(doc);
    if (!mounted) return;
    setState(() => _storedVersion = version);
  }

  Future<void> _runLoad() async {
    final doc = await _storage.load(expectedVersion: _expectedVersion);
    if (!mounted) return;
    setState(() {
      _outcome = doc != null
          ? 'MATCH: Loaded schema ${doc.schema}, version "${doc.version}" (${doc.views.length} views).'
          : 'REJECTED (null): Stored version "$_storedVersion" != expected "$_expectedVersion". Workspace falls back to defaultLayout.';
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
              label: 'Store v1',
              active: _storedVersion == 'v1',
              onTap: () => _writeStored('v1'),
            ),
            PgChip(
              label: 'Store v2',
              active: _storedVersion == 'v2',
              onTap: () => _writeStored('v2'),
            ),
            PgChip(
              label: 'Expect v1',
              active: _expectedVersion == 'v1',
              onTap: () => setState(() => _expectedVersion = 'v1'),
            ),
            PgChip(
              label: 'Expect v2',
              active: _expectedVersion == 'v2',
              onTap: () => setState(() => _expectedVersion = 'v2'),
            ),
            PgChip(label: 'Test load()', icon: BuiIcons.play, onTap: _runLoad),
          ],
        ),
        Expanded(
          child: ColoredBox(
            color: palette.background,
            child: Center(
              child: Container(
                width: 460.0,
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: palette.panel,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(
                    color: _storedVersion == _expectedVersion
                        ? palette.accent
                        : palette.danger,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'stored: "$_storedVersion"  •  expectedVersion: "$_expectedVersion"',
                      style: TextStyle(
                        color: palette.textHi,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.0,
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    Text(
                      _outcome,
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 11.5,
                        fontFamily: 'monospace',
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
  }
}
