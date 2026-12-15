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

/// Metadata and widget factory for a single showcase application in
/// [BuiGalleryApp].
@immutable
class BuiExampleEntry {
  const BuiExampleEntry({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.category,
    required this.upstreamSource,
    this.icon = BuiIcons.blender,
    required this.builder,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;

  /// Upstream BUI reference source path(s) (e.g. `examples/components_demo.py`).
  final String upstreamSource;

  /// Blender icon (`BuiIconData` from [BuiIcons] or icon name `String`).
  final Object icon;

  /// Builds the live interactive example widget.
  final WidgetBuilder builder;
}

/// Top-level Blender-themed interactive gallery shell hosting all `flutter_bui`
/// example apps with live Theme, UI Scale, Focus Mode, Undo/Redo, and
/// searchable Outliner navigation.
class BuiGalleryApp extends StatefulWidget {
  const BuiGalleryApp({
    super.key,
    required this.examples,
    this.initialIsDark = true,
  });

  final List<BuiExampleEntry> examples;
  final bool initialIsDark;

  @override
  State<BuiGalleryApp> createState() => _BuiGalleryAppState();
}

class _BuiGalleryAppState extends State<BuiGalleryApp> {
  final BuiUndoStack _undoStack = BuiUndoStack();

  late bool _isDark;
  double _scale = 1.0;
  BuiFocusMode _focusMode = BuiFocusMode.blenderClassic;
  bool _sidebarOpen = true;
  String _searchQuery = '';
  String? _selectedId;
  double _splitRatio = 0.24;

  @override
  void initState() {
    super.initState();
    _isDark = widget.initialIsDark;
    if (widget.examples.isNotEmpty) {
      _selectedId = widget.examples.first.id;
    }
  }

  @override
  void didUpdateWidget(BuiGalleryApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.examples.isEmpty) {
      _selectedId = null;
    } else if (_selectedId == null ||
        !widget.examples.any((BuiExampleEntry e) => e.id == _selectedId)) {
      _selectedId = widget.examples.first.id;
    }
  }

  @override
  void dispose() {
    _undoStack.dispose();
    super.dispose();
  }

  List<BuiExampleEntry> _filteredExamples() {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return widget.examples;
    }
    return <BuiExampleEntry>[
      for (final entry in widget.examples)
        if (entry.title.toLowerCase().contains(q) ||
            entry.subtitle.toLowerCase().contains(q) ||
            entry.category.toLowerCase().contains(q) ||
            entry.upstreamSource.toLowerCase().contains(q) ||
            entry.id.toLowerCase().contains(q))
          entry,
    ];
  }

  BuiExampleEntry? _activeExample() {
    if (widget.examples.isEmpty) return null;
    final id = _selectedId;
    if (id != null) {
      for (final entry in widget.examples) {
        if (entry.id == id) return entry;
      }
    }
    return widget.examples.first;
  }

  void _stepExample(int delta) {
    final list = _filteredExamples();
    if (list.isEmpty) return;
    final curIdx = list.indexWhere((BuiExampleEntry e) => e.id == _selectedId);
    final nextIdx = curIdx < 0
        ? 0
        : (curIdx + delta + list.length) % list.length;
    setState(() {
      _selectedId = list[nextIdx].id;
    });
  }

  List<BuiTreeItem> _buildCategoryTree(List<BuiExampleEntry> entries) {
    final grouped = <String, List<BuiExampleEntry>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(entry.category, () => <BuiExampleEntry>[]).add(entry);
    }

    return <BuiTreeItem>[
      for (final group in grouped.entries)
        BuiTreeItem(
          id: '__cat__${group.key}',
          label: '${group.key} (${group.value.length})',
          icon: BuiIcons.outlinerCollection,
          expanded: true,
          children: <BuiTreeItem>[
            for (final item in group.value)
              BuiTreeItem(
                id: item.id,
                label: item.title,
                icon: item.icon,
                data: item,
              ),
          ],
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return BuiApp(
      title: 'Flutter BUI — Blender UI Gallery',
      theme: _isDark ? BuiThemeData.dark() : BuiThemeData.light(),
      scale: _scale,
      focusMode: _focusMode,
      undoStack: _undoStack,
      home: Builder(builder: _buildShell),
    );
  }

  Widget _buildShell(BuildContext innerContext) {
    final theme = BuiScope.themeOf(innerContext);
    final metrics = BuiScope.metricsOf(innerContext);
    final filtered = _filteredExamples();
    final active = _activeExample();

    final mainPane = _buildMainWorkspace(
      innerContext: innerContext,
      theme: theme,
      metrics: metrics,
      active: active,
      filteredCount: filtered.length,
    );

    Widget body;
    if (_sidebarOpen) {
      final sidebarPane = _buildOutlinerSidebar(
        innerContext: innerContext,
        theme: theme,
        metrics: metrics,
        filtered: filtered,
        active: active,
      );
      body = BuiSplitter(
        axis: Axis.horizontal,
        ratio: _splitRatio,
        minExtent: 190.0 * metrics.scale,
        onRatioChanged: (double next) {
          setState(() => _splitRatio = next.clamp(0.14, 0.48));
        },
        first: sidebarPane,
        second: mainPane,
      );
    } else {
      body = mainPane;
    }

    return ColoredBox(
      color: theme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _buildTopbar(innerContext, theme, metrics),
          Container(height: metrics.px, color: theme.panelOutline),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _buildTopbar(
    BuildContext innerContext,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final undoStack = BuiScope.of(innerContext).undoStack;
    final topbarHeight = (30.0 * metrics.scale).roundToDouble();

    return ColoredBox(
      color: theme.headerBg,
      child: SizedBox(
        height: topbarHeight,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 8.0 * metrics.scale),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth:
                  MediaQuery.sizeOf(innerContext).width - 16.0 * metrics.scale,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                // Left cluster: Sidebar toggle, Blender emblem & Gallery title
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    BuiToggle(
                      value: _sidebarOpen,
                      icon: BuiIcons.outliner,
                      tooltip: _sidebarOpen
                          ? 'Collapse Examples Outliner'
                          : 'Expand Examples Outliner',
                      onChanged: (bool open) {
                        setState(() => _sidebarOpen = open);
                      },
                    ),
                    SizedBox(width: 6.0 * metrics.scale),
                    BuiIcon(BuiIcons.blender, size: metrics.iconSize * 1.1),
                    SizedBox(width: 5.0 * metrics.scale),
                    Text(
                      'Flutter BUI',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: theme.textHi,
                        bold: true,
                      ),
                    ),
                    SizedBox(width: 6.0 * metrics.scale),
                    _buildBadgePill(
                      theme: theme,
                      metrics: metrics,
                      text: '${widget.examples.length} Demos',
                    ),
                    SizedBox(width: 10.0 * metrics.scale),
                    // Live Undo / Redo bound to BuiScope.of(innerContext).undoStack
                    ListenableBuilder(
                      listenable: undoStack,
                      builder: (BuildContext context, _) {
                        final undoLabel = undoStack.lastUndoLabel;
                        final redoLabel = undoStack.lastRedoLabel;
                        final undoTip = undoLabel != null
                            ? 'Undo: $undoLabel (Ctrl+Z)'
                            : 'Nothing to Undo (Ctrl+Z)';
                        final redoTip = redoLabel != null
                            ? 'Redo: $redoLabel (Ctrl+Shift+Z)'
                            : 'Nothing to Redo (Ctrl+Shift+Z)';
                        return SizedBox(
                          width: 124.0 * metrics.scale,
                          child: BuiRow(
                            align: true,
                            children: <Widget>[
                              BuiButton(
                                text: 'Undo',
                                icon: BuiIcons.undo,
                                enabled: undoStack.canUndo,
                                tooltip: undoTip,
                                onPressed: undoStack.canUndo
                                    ? undoStack.undo
                                    : null,
                              ),
                              BuiButton(
                                text: 'Redo',
                                icon: BuiIcons.redo,
                                enabled: undoStack.canRedo,
                                tooltip: redoTip,
                                onPressed: undoStack.canRedo
                                    ? undoStack.redo
                                    : null,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                SizedBox(width: 12.0 * metrics.scale),
                // Right cluster: Theme, UI Scale, and Focus Mode live controls
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 124.0 * metrics.scale,
                      child: BuiEnumRow(
                        items: const <String>['Dark', 'Light'],
                        icons: const <Object>[
                          BuiIcons.shadingRendered,
                          BuiIcons.lightSun,
                        ],
                        value: _isDark ? 0 : 1,
                        tooltip: 'Switch Blender 5.x Dark / Light Theme Preset',
                        onChanged: (int index) {
                          setState(() => _isDark = index == 0);
                        },
                      ),
                    ),
                    SizedBox(width: 8.0 * metrics.scale),
                    SizedBox(
                      width: 138.0 * metrics.scale,
                      child: BuiNumberSlider(
                        label: 'Scale',
                        value: _scale,
                        min: 0.5,
                        max: 2.5,
                        softMin: 0.5,
                        softMax: 2.5,
                        step: 5.0,
                        precision: 2,
                        suffix: 'x',
                        defaultValue: 1.0,
                        tooltip:
                            'Global BUI Resolution Scale (0.50x – 2.50x). Hover + Backspace resets to 1.00x.',
                        onChanged: (double v) {
                          setState(() => _scale = v.clamp(0.5, 2.5));
                        },
                      ),
                    ),
                    SizedBox(width: 8.0 * metrics.scale),
                    SizedBox(
                      width: 156.0 * metrics.scale,
                      child: BuiEnumRow(
                        items: const <String>['Desktop', 'Accessible'],
                        icons: const <Object>[
                          BuiIcons.view3d,
                          BuiIcons.preferences,
                        ],
                        value: _focusMode == BuiFocusMode.blenderClassic
                            ? 0
                            : 1,
                        tooltip:
                            'Focus Mode: Blender Desktop (blenderClassic) vs Full Keyboard/Screen-Reader Accessible (fullAccessible)',
                        onChanged: (int index) {
                          setState(() {
                            _focusMode = index == 0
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

  Widget _buildOutlinerSidebar({
    required BuildContext innerContext,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required List<BuiExampleEntry> filtered,
    required BuiExampleEntry? active,
  }) {
    final treeRoots = _buildCategoryTree(filtered);

    return ColoredBox(
      color: theme.regionBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiAreaHeader(
            children: <Widget>[
              BuiIcon(BuiIcons.outliner, size: metrics.iconSize),
              Text(
                'Examples',
                style: BuiTypography.style(
                  metrics: metrics,
                  color: theme.textHi,
                  bold: true,
                ),
              ),
              const Spacer(),
              Text(
                '${filtered.length}/${widget.examples.length}',
                style: BuiTypography.style(
                  metrics: metrics,
                  color: theme.text.withValues(alpha: 0.65),
                  fontSizeOverride: 10.5 * metrics.scale,
                ),
              ),
              BuiIconButton(
                icon: BuiIcons.triaLeft,
                tooltip: 'Collapse Sidebar',
                onPressed: () => setState(() => _sidebarOpen = false),
              ),
            ],
          ),
          Container(height: metrics.px, color: theme.panelOutline),
          Padding(
            padding: EdgeInsets.all(6.0 * metrics.scale),
            child: BuiSearchField(
              value: _searchQuery,
              placeholder: 'Filter examples or source…',
              tooltip: 'Search by title, category, or upstream file path',
              onChanged: (String query) {
                setState(() => _searchQuery = query);
              },
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.0 * metrics.scale),
              child: filtered.isEmpty
                  ? BuiBox(
                      children: <Widget>[
                        const BuiLabel(
                          text: 'No matching examples.',
                          dim: true,
                        ),
                        BuiButton(
                          text: 'Clear Filter',
                          icon: BuiIcons.x,
                          onPressed: () => setState(() => _searchQuery = ''),
                        ),
                      ],
                    )
                  : BuiTreeView(
                      roots: treeRoots,
                      selectedId: active?.id,
                      columns: const <BuiTreeColumn>[],
                      semanticLabel: 'Example Applications Outliner',
                      onSelected: (BuiTreeItem node) {
                        final payload = node.data;
                        if (payload is BuiExampleEntry) {
                          setState(() => _selectedId = payload.id);
                        } else if (node.children.isNotEmpty) {
                          final firstLeaf = node.children.first.data;
                          if (firstLeaf is BuiExampleEntry) {
                            setState(() => _selectedId = firstLeaf.id);
                          }
                        }
                      },
                    ),
            ),
          ),
          if (active != null)
            Padding(
              padding: EdgeInsets.all(6.0 * metrics.scale),
              child: BuiBox(
                spacing: 3.0 * metrics.scale,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      BuiIcon(active.icon, size: metrics.iconSize),
                      SizedBox(width: 5.0 * metrics.scale),
                      Expanded(
                        child: Text(
                          active.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: theme.textHi,
                            bold: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (active.subtitle.isNotEmpty)
                    Text(
                      active.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: theme.text.withValues(alpha: 0.78),
                        fontSizeOverride: 10.5 * metrics.scale,
                      ),
                    ),
                  Text(
                    active.upstreamSource,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: theme.text.withValues(alpha: 0.58),
                      fontSizeOverride: 10.0 * metrics.scale,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMainWorkspace({
    required BuildContext innerContext,
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required BuiExampleEntry? active,
    required int filteredCount,
  }) {
    if (active == null) {
      return const Center(
        child: BuiBox(
          children: <Widget>[
            BuiLabel(
              text: 'No example entries registered.',
              icon: BuiIcons.info,
              bold: true,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BuiAreaHeader(
          children: <Widget>[
            if (!_sidebarOpen)
              BuiIconButton(
                icon: BuiIcons.triaRight,
                tooltip: 'Show Examples Outliner',
                onPressed: () => setState(() => _sidebarOpen = true),
              ),
            BuiIcon(active.icon, size: metrics.iconSize),
            Flexible(
              child: Text(
                active.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: theme.textHi,
                  bold: true,
                ),
              ),
            ),
            if (active.subtitle.isNotEmpty)
              Flexible(
                child: Padding(
                  padding: EdgeInsets.only(left: 4.0 * metrics.scale),
                  child: Text(
                    '— ${active.subtitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: theme.text.withValues(alpha: 0.68),
                    ),
                  ),
                ),
              ),
            const Spacer(),
            // Upstream source file badge
            _buildSourceBadge(
              theme: theme,
              metrics: metrics,
              source: active.upstreamSource,
            ),
            if (filteredCount > 1) ...<Widget>[
              SizedBox(width: 4.0 * metrics.scale),
              SizedBox(
                width: 44.0 * metrics.scale,
                child: BuiRow(
                  align: true,
                  children: <Widget>[
                    BuiButton(
                      icon: BuiIcons.triaLeft,
                      tooltip: 'Previous Example',
                      onPressed: () => _stepExample(-1),
                    ),
                    BuiButton(
                      icon: BuiIcons.triaRight,
                      tooltip: 'Next Example',
                      onPressed: () => _stepExample(1),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        Container(height: metrics.px, color: theme.panelOutline),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey<String>(active.id),
            child: active.builder(innerContext),
          ),
        ),
      ],
    );
  }

  Widget _buildBadgePill({
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required String text,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.box.inner,
        borderRadius: BorderRadius.circular(4.0 * metrics.scale),
        border: Border.all(color: theme.box.outline, width: metrics.px),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 6.0 * metrics.scale,
          vertical: 2.0 * metrics.scale,
        ),
        child: Text(
          text,
          style: BuiTypography.style(
            metrics: metrics,
            color: theme.text.withValues(alpha: 0.85),
            fontSizeOverride: 10.0 * metrics.scale,
          ),
        ),
      ),
    );
  }

  Widget _buildSourceBadge({
    required BuiThemeData theme,
    required BuiMetrics metrics,
    required String source,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.box.inner,
        borderRadius: BorderRadius.circular(4.0 * metrics.scale),
        border: Border.all(color: theme.box.outline, width: metrics.px),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 7.0 * metrics.scale,
          vertical: 2.5 * metrics.scale,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            BuiIcon(
              BuiIcons.fileText,
              size: metrics.iconSize * 0.82,
              color: theme.text.withValues(alpha: 0.78),
            ),
            SizedBox(width: 4.0 * metrics.scale),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 260.0 * metrics.scale),
              child: Text(
                source,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: theme.text.withValues(alpha: 0.88),
                  fontSizeOverride: 10.5 * metrics.scale,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
