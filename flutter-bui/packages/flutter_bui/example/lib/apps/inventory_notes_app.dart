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

class _InventoryItem {
  const _InventoryItem({
    required this.name,
    required this.kind,
    required this.count,
    required this.scalePct,
    required this.visible,
  });

  final String name;
  final String kind;
  final int count;
  final double scalePct;
  final bool visible;

  _InventoryItem copyWith({
    String? name,
    String? kind,
    int? count,
    double? scalePct,
    bool? visible,
  }) {
    return _InventoryItem(
      name: name ?? this.name,
      kind: kind ?? this.kind,
      count: count ?? this.count,
      scalePct: scalePct ?? this.scalePct,
      visible: visible ?? this.visible,
    );
  }
}

/// Multi-tab Studio Inventory, Rich Notes, Interactive Floorplan Canvas, and
/// File Browser showcase (`examples/tk_unchanged_app.py`).
class InventoryNotesApp extends StatefulWidget {
  const InventoryNotesApp({super.key});

  @override
  State<InventoryNotesApp> createState() => _InventoryNotesAppState();
}

class _InventoryNotesAppState extends State<InventoryNotesApp> {
  static const List<String> _kinds = <String>[
    'Mesh',
    'Light',
    'Camera',
    'Armature',
    'Volume',
  ];

  static const String _defaultNotes = '''
TODO: light the scene with 3-point key/fill/rim rig
DONE: block out Cube, Sun, and Cam studio layout
NOTE: verify camera 50mm focal length before turntable bake
TODO: export inventory manifest to /Projects/StudioShort/inventory.txt
FIXME: clamp rim light specular highlight on brushed steel arm''';

  late final BuiMemoryFileSystemProvider _fsProvider;
  late final BuiCanvasController _canvasController;

  int _currentTab = 0;
  String _activeFileLabel = 'inventory_manifest.txt';
  String _statusMessage = 'Ready · Studio Inventory loaded';

  // Tab 0: Inventory state
  late List<_InventoryItem> _items;
  int _selectedItemIndex = 0;
  String _draftName = 'Cube';
  int _draftKindIndex = 0;
  double _draftCount = 2;
  double _draftScale = 40;
  bool _draftVisible = true;
  String _inventoryFilter = '';

  // Tab 1: Notes state
  String _notesText = _defaultNotes;
  bool _wordWrap = true;

  // Tab 2: Canvas floorplan state
  bool _showCanvasGrid = true;
  int _canvasTool = 0; // 0: Drag/Select, 1: Add Prop Box, 2: Add Light Oval
  int? _selectedCanvasId;
  String _canvasHoverInfo = 'Drag items on the floorplan or add studio rigs';
  int _spawnCounter = 1;

  // Tab 3: File browser state
  String _currentDirectory = '/Projects/StudioShort';
  List<String> _lastSelectedEntries = const <String>[];

  @override
  void initState() {
    super.initState();
    _items = _initialItems();
    _fsProvider =
        BuiMemoryFileSystemProvider(initialDirectory: '/Projects/StudioShort')
          ..putFile('/Projects/StudioShort/inventory_manifest.txt', size: 2480)
          ..putFile('/Projects/StudioShort/lighting_notes.txt', size: 1540)
          ..putFile('/Projects/StudioShort/stage_floorplan.svg', size: 6120);
    _canvasController = BuiCanvasController();
    _seedFloorplanCanvas();
  }

  @override
  void dispose() {
    _canvasController.dispose();
    super.dispose();
  }

  List<_InventoryItem> _initialItems() {
    return const <_InventoryItem>[
      _InventoryItem(
        name: 'Cube',
        kind: 'Mesh',
        count: 2,
        scalePct: 40,
        visible: true,
      ),
      _InventoryItem(
        name: 'Sun',
        kind: 'Light',
        count: 1,
        scalePct: 100,
        visible: true,
      ),
      _InventoryItem(
        name: 'Cam',
        kind: 'Camera',
        count: 1,
        scalePct: 50,
        visible: true,
      ),
      _InventoryItem(
        name: 'Robot Arm Rig',
        kind: 'Armature',
        count: 1,
        scalePct: 85,
        visible: true,
      ),
      _InventoryItem(
        name: 'Cyclorama Backdrop',
        kind: 'Mesh',
        count: 1,
        scalePct: 100,
        visible: true,
      ),
      _InventoryItem(
        name: 'Haze Fog Box',
        kind: 'Volume',
        count: 1,
        scalePct: 25,
        visible: false,
      ),
    ];
  }

  void _seedFloorplanCanvas() {
    _canvasController.clear();
    _selectedCanvasId = null;

    // Stage boundary
    _canvasController.addRoundRect(
      const Rect.fromLTWH(16, 16, 480, 250),
      cornerRadius: 8,
      fillColor: const Color(0x184772B3),
      strokeColor: const Color(0x668AB4F8),
      strokeWidth: 1.2,
      dashPattern: const <double>[6, 4],
      tags: const <String>['stage'],
      zIndex: 0,
    );

    // Classic tk_unchanged_app.py primitives + studio stage labels
    _canvasController.addRoundRect(
      const Rect.fromLTWH(42, 42, 124, 68),
      cornerRadius: 5,
      fillColor: const Color(0xFF4772B3),
      strokeColor: const Color(0xFFA8C7FA),
      strokeWidth: 1.5,
      tags: const <String>['draggable', 'Cube Turntable'],
      zIndex: 2,
    );
    _canvasController.addText(
      'Cube Stage',
      const Offset(66, 68),
      fillColor: const Color(0xFFFFFFFF),
      fontSize: 12,
      tags: const <String>['draggable', 'Cube Stage Label'],
      zIndex: 3,
    );

    _canvasController.addOval(
      const Rect.fromLTWH(220, 44, 84, 84),
      fillColor: const Color(0xFFE6A23C),
      strokeColor: const Color(0xFFFFD591),
      strokeWidth: 1.5,
      tags: const <String>['draggable', 'Key Light Sun'],
      zIndex: 2,
    );
    _canvasController.addText(
      'Sun Rig',
      const Offset(240, 79),
      fillColor: const Color(0xFF1D1D1D),
      fontSize: 11.5,
      tags: const <String>['draggable', 'Sun Label'],
      zIndex: 3,
    );

    _canvasController.addPolygon(
      const <Offset>[Offset(388, 196), Offset(436, 172), Offset(436, 220)],
      fillColor: const Color(0xFF3FA66B),
      strokeColor: const Color(0xFFA8E6CF),
      strokeWidth: 1.5,
      tags: const <String>['draggable', 'Camera A'],
      zIndex: 2,
    );

    _canvasController.addLine(
      const Offset(42, 224),
      const Offset(380, 196),
      strokeColor: const Color(0xFFD0D0D0),
      strokeWidth: 2.0,
      dashPattern: const <double>[5, 3],
      tags: const <String>['Sightline'],
      zIndex: 1,
    );
  }

  static String _sanitizeFileName(String rawPath) {
    final cleaned = rawPath.replaceAll('\x00', '').trim();
    if (cleaned.isEmpty) return 'untitled.txt';
    final parts = cleaned.split(RegExp(r'[/\\]+'));
    final last = parts.isNotEmpty ? parts.last.trim() : '';
    return last.isEmpty ? 'untitled.txt' : last;
  }

  BuiIconData _iconForKind(String kind) {
    switch (kind) {
      case 'Light':
        return BuiIcons.lightSun;
      case 'Camera':
        return BuiIcons.cameraData;
      case 'Armature':
        return BuiIcons.outlinerDataArmature;
      case 'Volume':
        return BuiIcons.world;
      default:
        return BuiIcons.meshCube;
    }
  }

  void _selectInventoryRow(int index) {
    if (index < 0 || index >= _items.length) return;
    final it = _items[index];
    final kIdx = _kinds.indexOf(it.kind);
    setState(() {
      _selectedItemIndex = index;
      _draftName = it.name;
      _draftKindIndex = kIdx >= 0 ? kIdx : 0;
      _draftCount = it.count.toDouble();
      _draftScale = it.scalePct;
      _draftVisible = it.visible;
    });
  }

  void _addInventoryItem() {
    final cleanName = _draftName.trim().isEmpty ? 'Item' : _draftName.trim();
    final added = _InventoryItem(
      name: cleanName,
      kind: _kinds[_draftKindIndex.clamp(0, _kinds.length - 1)],
      count: _draftCount.round().clamp(1, 999),
      scalePct: _draftScale.clamp(0.0, 100.0),
      visible: _draftVisible,
    );
    setState(() {
      _items = <_InventoryItem>[..._items, added];
      _selectedItemIndex = _items.length - 1;
      _statusMessage = 'Added "${added.name}" (${added.kind} ×${added.count})';
    });
  }

  void _updateSelectedItem() {
    if (_selectedItemIndex < 0 || _selectedItemIndex >= _items.length) return;
    final cleanName = _draftName.trim().isEmpty ? 'Item' : _draftName.trim();
    final updated = _InventoryItem(
      name: cleanName,
      kind: _kinds[_draftKindIndex.clamp(0, _kinds.length - 1)],
      count: _draftCount.round().clamp(1, 999),
      scalePct: _draftScale.clamp(0.0, 100.0),
      visible: _draftVisible,
    );
    setState(() {
      final copy = List<_InventoryItem>.of(_items);
      copy[_selectedItemIndex] = updated;
      _items = copy;
      _statusMessage = 'Updated "${updated.name}"';
    });
  }

  void _deleteSelectedItem() {
    if (_items.isEmpty ||
        _selectedItemIndex < 0 ||
        _selectedItemIndex >= _items.length) {
      return;
    }
    final removed = _items[_selectedItemIndex].name;
    setState(() {
      final copy = List<_InventoryItem>.of(_items)
        ..removeAt(_selectedItemIndex);
      _items = copy;
      _selectedItemIndex = copy.isEmpty
          ? -1
          : _selectedItemIndex.clamp(0, copy.length - 1);
      if (_selectedItemIndex >= 0) {
        final active = copy[_selectedItemIndex];
        _draftName = active.name;
        _draftKindIndex = _kinds
            .indexOf(active.kind)
            .clamp(0, _kinds.length - 1);
        _draftCount = active.count.toDouble();
        _draftScale = active.scalePct;
        _draftVisible = active.visible;
      }
      _statusMessage = 'Removed "$removed"';
    });
  }

  Future<void> _openInventoryDialog(BuildContext context) async {
    final chosen = await BuiFileDialog.openFile(
      context,
      provider: _fsProvider,
      initialDirectory: _currentDirectory,
      title: 'Open Inventory Manifest',
      filters: const <BuiFileFilterGroup>[
        BuiFileFilterGroup(
          label: 'Text & Scene Files',
          patterns: <String>['*.txt', '*.blend', '*.svg', '*.py'],
        ),
        BuiFileFilterGroup(label: 'All Files', patterns: <String>['*']),
      ],
    );
    if (!mounted || chosen == null) return;
    final safeName = _sanitizeFileName(chosen);
    setState(() {
      _activeFileLabel = safeName;
      _statusMessage = 'Opened $safeName';
    });
  }

  Future<void> _saveInventoryDialog(BuildContext context) async {
    final chosen = await BuiFileDialog.show(
      context,
      mode: BuiFileDialogMode.saveFile,
      provider: _fsProvider,
      initialDirectory: _currentDirectory,
      initialFileName: _activeFileLabel,
      title: 'Save Inventory Snapshot',
      confirmLabel: 'Save Snapshot',
    );
    if (!mounted || chosen == null || chosen.isEmpty) return;
    final path = chosen.first;
    final safeName = _sanitizeFileName(path);
    _fsProvider.putFile(path, size: _notesText.length + _items.length * 64);
    setState(() {
      _activeFileLabel = safeName;
      _statusMessage = 'Saved snapshot to $safeName';
    });
  }

  List<TextSpan> _buildStyledNoteSpans(BuiThemeData theme, BuiMetrics metrics) {
    final spans = <TextSpan>[];
    final lines = _notesText.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final suffix = i < lines.length - 1 ? '\n' : '';
      if (line.startsWith('TODO:')) {
        spans.add(
          TextSpan(
            text: 'TODO:',
            style: BuiTypography.style(
              metrics: metrics,
              color: const Color(0xFFE6A23C),
              bold: true,
            ),
          ),
        );
        spans.add(TextSpan(text: '${line.substring(5)}$suffix'));
      } else if (line.startsWith('DONE:')) {
        spans.add(
          TextSpan(
            text: 'DONE:',
            style: BuiTypography.style(
              metrics: metrics,
              color: const Color(0xFF3FA66B),
              bold: true,
            ),
          ),
        );
        spans.add(TextSpan(text: '${line.substring(5)}$suffix'));
      } else if (line.startsWith('NOTE:')) {
        spans.add(
          TextSpan(
            text: 'NOTE:',
            style: BuiTypography.style(
              metrics: metrics,
              color: const Color(0xFF6FA8FF),
              bold: true,
            ),
          ),
        );
        spans.add(TextSpan(text: '${line.substring(5)}$suffix'));
      } else if (line.startsWith('FIXME:')) {
        spans.add(
          TextSpan(
            text: 'FIXME:',
            style: BuiTypography.style(
              metrics: metrics,
              color: const Color(0xFFE06C75),
              bold: true,
            ),
          ),
        );
        spans.add(TextSpan(text: '${line.substring(6)}$suffix'));
      } else {
        spans.add(TextSpan(text: '$line$suffix'));
      }
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final undoStack = BuiScope.of(context).undoStack;

    final menuBar = BuiMenuBar(
      menus: <(String, List<BuiMenuItem>)>[
        (
          'File',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'New Inventory',
              icon: BuiIcons.fileNew,
              shortcut: 'Ctrl N',
              onSelected: () {
                setState(() {
                  _items = _initialItems();
                  _selectedItemIndex = 0;
                  _activeFileLabel = 'untitled_inventory.txt';
                  _statusMessage = 'Reset to default studio inventory';
                });
              },
            ),
            BuiMenuItem(
              label: 'Open…',
              icon: BuiIcons.fileFolder,
              shortcut: 'Ctrl O',
              onSelected: () => unawaited(_openInventoryDialog(context)),
            ),
            BuiMenuItem(
              label: 'Save Snapshot…',
              icon: BuiIcons.fileTick,
              shortcut: 'Ctrl S',
              onSelected: () => unawaited(_saveInventoryDialog(context)),
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Switch to Files Tab',
              icon: BuiIcons.filebrowser,
              onSelected: () => setState(() => _currentTab = 3),
            ),
          ],
        ),
        (
          'Edit',
          <BuiMenuItem>[
            BuiMenuItem(
              label: 'Undo',
              icon: BuiIcons.undo,
              shortcut: 'Ctrl Z',
              enabled: undoStack.canUndo,
              onSelected: undoStack.undo,
            ),
            BuiMenuItem(
              label: 'Redo',
              icon: BuiIcons.redo,
              shortcut: 'Ctrl Shift Z',
              enabled: undoStack.canRedo,
              onSelected: undoStack.redo,
            ),
            const BuiMenuItem.separator(),
            BuiMenuItem(
              label: 'Add Current Form Item',
              icon: BuiIcons.add,
              onSelected: _addInventoryItem,
            ),
          ],
        ),
      ],
      trailing: <Widget>[
        BuiLabel(
          text: 'Inventory — $_activeFileLabel',
          icon: BuiIcons.fileText,
          dim: true,
        ),
      ],
    );

    final tabs = BuiTabs(
      current: _currentTab,
      onChanged: (int next) => setState(() => _currentTab = next),
      tabs: <BuiTab>[
        BuiTab(
          label: 'Items (${_items.length})',
          icon: BuiIcons.meshCube,
          content: _buildItemsTab(context, theme, metrics),
        ),
        BuiTab(
          label: 'Notes',
          icon: BuiIcons.text,
          content: _buildNotesTab(context, theme, metrics),
        ),
        BuiTab(
          label: 'Canvas',
          icon: BuiIcons.view3d,
          content: _buildCanvasTab(context, theme, metrics),
        ),
        BuiTab(
          label: 'Files',
          icon: BuiIcons.filebrowser,
          content: _buildFilesTab(context, theme, metrics),
        ),
      ],
    );

    final footer = ColoredBox(
      color: theme.headerBg,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 8.0 * metrics.scale,
          vertical: 3.0 * metrics.scale,
        ),
        child: Row(
          children: <Widget>[
            BuiIcon(
              BuiIcons.info,
              size: metrics.iconSize * 0.85,
              color: theme.text.withValues(alpha: 0.7),
            ),
            SizedBox(width: 6.0 * metrics.scale),
            Expanded(
              child: Text(
                _statusMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BuiTypography.style(
                  metrics: metrics,
                  color: theme.text.withValues(alpha: 0.85),
                ),
              ),
            ),
            Text(
              'Total units: ${_items.fold<int>(0, (int sum, _InventoryItem e) => sum + e.count)}',
              style: BuiTypography.style(
                metrics: metrics,
                color: theme.text.withValues(alpha: 0.68),
              ),
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            menuBar,
            Container(height: metrics.px, color: theme.panelOutline),
            Expanded(child: tabs),
            Container(height: metrics.px, color: theme.panelOutline),
            footer,
          ],
        );
        if (constraints.hasBoundedHeight) {
          return content;
        }
        return SizedBox(height: 560.0 * metrics.scale, child: content);
      },
    );
  }

  Widget _buildItemsTab(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final formPane = BuiScrollView(
      padding: EdgeInsets.all(8.0 * metrics.scale),
      child: BuiColumn(
        spacing: 8.0 * metrics.scale,
        children: <Widget>[
          BuiPanel(
            title: 'New / Selected Item',
            icon: BuiIcons.properties,
            children: <Widget>[
              BuiSplit(
                factor: 0.34,
                left: const BuiLabel(text: 'Name', align: TextAlign.right),
                right: BuiTextField(
                  value: _draftName,
                  placeholder: 'Asset name…',
                  live: true,
                  onChanged: (String v) => setState(() => _draftName = v),
                ),
              ),
              BuiSplit(
                factor: 0.34,
                left: const BuiLabel(text: 'Kind', align: TextAlign.right),
                right: BuiDropdown(
                  items: _kinds,
                  value: _draftKindIndex,
                  onChanged: (int idx) => setState(() => _draftKindIndex = idx),
                ),
              ),
              BuiSplit(
                factor: 0.34,
                left: const BuiLabel(text: 'Count', align: TextAlign.right),
                right: BuiNumberField(
                  value: _draftCount,
                  min: 1,
                  max: 99,
                  step: 1,
                  isInt: true,
                  defaultValue: 1,
                  onChanged: (double v) => setState(() => _draftCount = v),
                ),
              ),
              BuiSplit(
                factor: 0.34,
                left: const BuiLabel(text: 'Scale', align: TextAlign.right),
                right: BuiNumberSlider(
                  value: _draftScale,
                  min: 0,
                  max: 100,
                  softMin: 0,
                  softMax: 100,
                  step: 100,
                  precision: 0,
                  suffix: '%',
                  defaultValue: 40,
                  onChanged: (double v) => setState(() => _draftScale = v),
                ),
              ),
              BuiSplit(
                factor: 0.34,
                left: const BuiLabel(text: 'Viewport', align: TextAlign.right),
                right: BuiCheckbox(
                  label: 'Visible',
                  value: _draftVisible,
                  onChanged: (bool v) => setState(() => _draftVisible = v),
                ),
              ),
              const BuiSeparator(),
              BuiRow(
                align: true,
                children: <Widget>[
                  BuiButton(
                    text: 'Add',
                    icon: BuiIcons.add,
                    activeDefault: true,
                    onPressed: _addInventoryItem,
                  ),
                  BuiButton(
                    text: 'Update',
                    icon: BuiIcons.checkmark,
                    enabled:
                        _selectedItemIndex >= 0 &&
                        _selectedItemIndex < _items.length,
                    onPressed: _updateSelectedItem,
                  ),
                  BuiButton(
                    text: 'Remove',
                    icon: BuiIcons.trash,
                    enabled:
                        _selectedItemIndex >= 0 &&
                        _selectedItemIndex < _items.length,
                    onPressed: _deleteSelectedItem,
                  ),
                ],
              ),
              BuiPopover(
                text: 'About Studio Inventory',
                icon: BuiIcons.info,
                width: 280.0 * metrics.scale,
                childBuilder: (BuildContext popCtx) {
                  return Padding(
                    padding: EdgeInsets.all(8.0 * metrics.scale),
                    child: BuiColumn(
                      spacing: 4.0 * metrics.scale,
                      children: const <Widget>[
                        BuiLabel(
                          text: 'Tkinter Unchanged App Parity',
                          bold: true,
                        ),
                        BuiLabel(
                          text:
                              'Recreates examples/tk_unchanged_app.py using native Flutter BUI tabs, split property rows, UIList, DataTable, styled TextArea, vector Canvas, and FileBrowser.',
                          dim: true,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          BuiPanel(
            title: 'Quick UIList (Double-Click to Rename)',
            icon: BuiIcons.outliner,
            children: <Widget>[
              BuiListView(
                items: <String>[for (final it in _items) it.name],
                icons: <Object>[for (final it in _items) _iconForKind(it.kind)],
                trailingLabels: <String>[
                  for (final it in _items) '${it.kind} ×${it.count}',
                ],
                selectedIndex: _selectedItemIndex,
                rows: 5.0,
                onSelected: _selectInventoryRow,
                onRename: (int index, String newName) {
                  if (index < 0 || index >= _items.length) return;
                  setState(() {
                    final copy = List<_InventoryItem>.of(_items);
                    copy[index] = copy[index].copyWith(name: newName);
                    _items = copy;
                    if (index == _selectedItemIndex) {
                      _draftName = newName;
                    }
                    _statusMessage = 'Renamed item to "$newName"';
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );

    final tablePane = Padding(
      padding: EdgeInsets.all(8.0 * metrics.scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiRow(
            children: <Widget>[
              BuiSearchField(
                value: _inventoryFilter,
                placeholder: 'Filter inventory table…',
                onChanged: (String q) => setState(() => _inventoryFilter = q),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiButton(
                  text: 'Open…',
                  icon: BuiIcons.fileFolder,
                  onPressed: () => unawaited(_openInventoryDialog(context)),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.0 * metrics.scale),
          Expanded(
            child: BuiDataTable(
              rowCount: _items.length,
              filterQuery: _inventoryFilter,
              selectedRows: _selectedItemIndex >= 0
                  ? <int>{_selectedItemIndex}
                  : const <int>{},
              onSelectionChanged: (Set<int> sel) {
                if (sel.isNotEmpty) {
                  _selectInventoryRow(sel.first);
                }
              },
              columns: <BuiTableColumn>[
                BuiTableColumn(
                  id: 'name',
                  title: 'Name',
                  width: 150,
                  pinned: true,
                  cellText: (int r) => _items[r].name,
                ),
                BuiTableColumn(
                  id: 'kind',
                  title: 'Kind',
                  width: 105,
                  cellText: (int r) => _items[r].kind,
                ),
                BuiTableColumn(
                  id: 'count',
                  title: 'Count',
                  width: 80,
                  numeric: true,
                  cellText: (int r) => '${_items[r].count}',
                  numericSortExtractor: (int r) => _items[r].count.toDouble(),
                ),
                BuiTableColumn(
                  id: 'scale',
                  title: 'Scale',
                  width: 90,
                  numeric: true,
                  cellText: (int r) =>
                      '${_items[r].scalePct.toStringAsFixed(0)}%',
                  numericSortExtractor: (int r) => _items[r].scalePct,
                ),
                BuiTableColumn(
                  id: 'visible',
                  title: 'Visible',
                  width: 84,
                  cellText: (int r) => _items[r].visible ? 'Yes' : 'Hidden',
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return BuiSplitter(
      axis: Axis.horizontal,
      initialRatio: 0.42,
      minExtent: 220.0 * metrics.scale,
      first: formPane,
      second: tablePane,
    );
  }

  Widget _buildNotesTab(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final styledSpans = _buildStyledNoteSpans(theme, metrics);
    final lineCount = _notesText.split('\n').length;

    return BuiScrollView(
      padding: EdgeInsets.all(10.0 * metrics.scale),
      child: BuiColumn(
        spacing: 8.0 * metrics.scale,
        children: <Widget>[
          BuiBox(
            children: <Widget>[
              BuiRow(
                children: <Widget>[
                  BuiWeighted(
                    weight: 0,
                    child: BuiCheckbox(
                      label: 'Word Wrap',
                      value: _wordWrap,
                      onChanged: (bool v) => setState(() => _wordWrap = v),
                    ),
                  ),
                  BuiButton(
                    text: '+ TODO:',
                    icon: BuiIcons.add,
                    onPressed: () {
                      setState(() {
                        _notesText =
                            '$_notesText\nTODO: review shader roughness pass';
                      });
                    },
                  ),
                  BuiButton(
                    text: '+ NOTE:',
                    icon: BuiIcons.text,
                    onPressed: () {
                      setState(() {
                        _notesText =
                            '$_notesText\nNOTE: frame 120 camera dolly locked';
                      });
                    },
                  ),
                  BuiButton(
                    text: 'Reset Notes',
                    icon: BuiIcons.fileRefresh,
                    onPressed: () {
                      setState(() => _notesText = _defaultNotes);
                    },
                  ),
                ],
              ),
              BuiLabel(
                text:
                    '$lineCount lines · ${_notesText.length} chars — Prefix lines with TODO:, DONE:, NOTE:, or FIXME: for rich tag highlighting.',
                dim: true,
              ),
            ],
          ),
          BuiPanel(
            title: 'Production Notes Editor (Editable)',
            icon: BuiIcons.text,
            children: <Widget>[
              BuiTextArea(
                value: _notesText,
                rows: 7,
                wordWrap: _wordWrap,
                placeholder: 'Enter production notes…',
                onChanged: (String next) => setState(() => _notesText = next),
              ),
            ],
          ),
          BuiPanel(
            title: 'Rich Tagged Preview (spans)',
            icon: BuiIcons.shadingRendered,
            children: <Widget>[
              BuiTextArea(
                value: _notesText,
                rows: 7,
                readOnly: true,
                wordWrap: _wordWrap,
                spans: styledSpans,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCanvasTab(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    return Padding(
      padding: EdgeInsets.all(8.0 * metrics.scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiBox(
            children: <Widget>[
              BuiRow(
                children: <Widget>[
                  BuiEnumRow(
                    items: const <String>['Drag', '+ Prop Box', '+ Light Rig'],
                    icons: const <Object>[
                      BuiIcons.viewPan,
                      BuiIcons.meshCube,
                      BuiIcons.lightSun,
                    ],
                    value: _canvasTool,
                    onChanged: (int v) => setState(() => _canvasTool = v),
                  ),
                  BuiWeighted(
                    weight: 0,
                    child: BuiCheckbox(
                      label: 'Grid',
                      value: _showCanvasGrid,
                      onChanged: (bool v) =>
                          setState(() => _showCanvasGrid = v),
                    ),
                  ),
                  BuiWeighted(
                    weight: 0,
                    child: BuiButton(
                      text: 'Delete Selected',
                      icon: BuiIcons.trash,
                      enabled: _selectedCanvasId != null,
                      onPressed: () {
                        final id = _selectedCanvasId;
                        if (id != null) {
                          _canvasController.deleteById(id);
                          setState(() {
                            _selectedCanvasId = null;
                            _canvasHoverInfo = 'Deleted item #$id';
                          });
                        }
                      },
                    ),
                  ),
                  BuiWeighted(
                    weight: 0,
                    child: BuiButton(
                      text: 'Reset Stage',
                      icon: BuiIcons.fileRefresh,
                      onPressed: () {
                        setState(_seedFloorplanCanvas);
                      },
                    ),
                  ),
                  BuiWeighted(
                    weight: 0,
                    child: BuiPopover(
                      text: 'SVG Preview',
                      icon: BuiIcons.imageData,
                      width: 300.0 * metrics.scale,
                      childBuilder: (BuildContext ctx) {
                        final svg = _canvasController.toSvgString(
                          size: const Size(520, 290),
                          backgroundColor: const Color(0xFF222222),
                        );
                        return Padding(
                          padding: EdgeInsets.all(8.0 * metrics.scale),
                          child: BuiColumn(
                            spacing: 6.0 * metrics.scale,
                            children: <Widget>[
                              const BuiLabel(
                                text: 'Live Exported SVG (Sanitized BuiImage)',
                                bold: true,
                              ),
                              BuiImage.svg(
                                svg,
                                height: 145.0 * metrics.scale,
                                borderRadius: 4.0,
                                semanticLabel: 'Exported floorplan SVG preview',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              BuiLabel(text: _canvasHoverInfo, dim: true),
            ],
          ),
          SizedBox(height: 6.0 * metrics.scale),
          Expanded(
            child: BuiCanvas(
              controller: _canvasController,
              showGrid: _showCanvasGrid,
              semanticLabel: 'Studio Floorplan Vector Diagram',
              onItemHover: (BuiCanvasItem? item, Offset pos) {
                final desc = item != null
                    ? 'Hovering #${item.id} (${item.shape.name}) ${item.tags.join(", ")} at (${pos.dx.toStringAsFixed(0)}, ${pos.dy.toStringAsFixed(0)})'
                    : 'Stage (${pos.dx.toStringAsFixed(0)}, ${pos.dy.toStringAsFixed(0)}) — ${_canvasController.items.length} vector primitives';
                if (desc != _canvasHoverInfo) {
                  setState(() => _canvasHoverInfo = desc);
                }
              },
              onItemDown: (BuiCanvasItem item, Offset pos) {
                if (_canvasTool == 0 && !item.tags.contains('stage')) {
                  setState(() {
                    _selectedCanvasId = item.id;
                    _canvasHoverInfo = 'Selected floorplan item #${item.id}';
                  });
                }
              },
              onItemDrag: (BuiCanvasItem item, Offset pos, Offset delta) {
                if (_canvasTool == 0 && !item.tags.contains('stage')) {
                  _canvasController.moveById(item.id, delta);
                }
              },
              onCanvasDown: (Offset pos) {
                if (_canvasTool == 1) {
                  final n = _spawnCounter++;
                  final id = _canvasController.addRoundRect(
                    Rect.fromCenter(center: pos, width: 92, height: 52),
                    cornerRadius: 5,
                    fillColor: const Color(0xFF4772B3),
                    strokeColor: const Color(0xFFA8C7FA),
                    strokeWidth: 1.5,
                    tags: <String>['draggable', 'Prop #$n'],
                    zIndex: 2,
                  );
                  setState(() {
                    _selectedCanvasId = id;
                    _canvasHoverInfo = 'Placed Prop #$n';
                  });
                } else if (_canvasTool == 2) {
                  final n = _spawnCounter++;
                  final id = _canvasController.addOval(
                    Rect.fromCenter(center: pos, width: 58, height: 58),
                    fillColor: const Color(0xFFE6A23C),
                    strokeColor: const Color(0xFFFFE0A3),
                    strokeWidth: 1.5,
                    tags: <String>['draggable', 'Light #$n'],
                    zIndex: 2,
                  );
                  setState(() {
                    _selectedCanvasId = id;
                    _canvasHoverInfo = 'Placed Light Rig #$n';
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilesTab(
    BuildContext context,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    return Padding(
      padding: EdgeInsets.all(8.0 * metrics.scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiBox(
            children: <Widget>[
              BuiRow(
                children: <Widget>[
                  BuiLabel(
                    text: 'Dir: $_currentDirectory',
                    icon: BuiIcons.fileFolder,
                    bold: true,
                  ),
                  BuiWeighted(
                    weight: 0,
                    child: BuiButton(
                      text: 'Modal Open…',
                      icon: BuiIcons.fileFolder,
                      onPressed: () => unawaited(_openInventoryDialog(context)),
                    ),
                  ),
                  BuiWeighted(
                    weight: 0,
                    child: BuiButton(
                      text: 'Modal Save…',
                      icon: BuiIcons.fileTick,
                      onPressed: () => unawaited(_saveInventoryDialog(context)),
                    ),
                  ),
                ],
              ),
              if (_lastSelectedEntries.isNotEmpty)
                BuiLabel(
                  text: 'Selected: ${_lastSelectedEntries.join(", ")}',
                  dim: true,
                ),
            ],
          ),
          SizedBox(height: 6.0 * metrics.scale),
          Expanded(
            child: BuiFileBrowser(
              provider: _fsProvider,
              mode: BuiFileDialogMode.openFile,
              initialDirectory: _currentDirectory,
              filters: const <BuiFileFilterGroup>[
                BuiFileFilterGroup(
                  label: 'All Project Assets',
                  patterns: <String>['*'],
                ),
                BuiFileFilterGroup(
                  label: 'Blender & Manifests',
                  patterns: <String>['*.blend', '*.txt', '*.svg'],
                ),
              ],
              confirmLabel: 'Load Into Inventory',
              onDirectoryChanged: (String dir) {
                setState(() => _currentDirectory = dir);
              },
              onSelectionChanged: (List<BuiFileEntry> entries) {
                setState(() {
                  _lastSelectedEntries = <String>[
                    for (final e in entries) _sanitizeFileName(e.name),
                  ];
                });
              },
              onConfirm: (List<String> paths) {
                if (paths.isEmpty) return;
                final safe = _sanitizeFileName(paths.first);
                setState(() {
                  _activeFileLabel = safe;
                  _statusMessage = 'Loaded $safe from File Browser';
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}
