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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

/// Interactive 2D vector scene editor (`examples/svg_demo.c` & `python_demo.py`)
/// pairing `BuiCanvas` + `BuiCanvasController` with a live sanitized SVG
/// preview (`BuiImage`) and live XML source inspector (`BuiTextArea`).
class DemoSceneCanvasApp extends StatefulWidget {
  const DemoSceneCanvasApp({super.key});

  @override
  State<DemoSceneCanvasApp> createState() => _DemoSceneCanvasAppState();
}

class _DemoSceneCanvasAppState extends State<DemoSceneCanvasApp> {
  static const Size _exportSvgSize = Size(520, 340);
  static const Color _canvasBg = Color(0xFF1D1D1D);

  late final BuiCanvasController _controller;

  int? _selectedId;
  int? _hoveredId;
  bool _showGrid = true;
  bool _moveByTagGroup = false;
  bool _checkerboardSvg = false;
  int _spawnCounter = 0;

  Color _fillColor = const Color(0xFF4772B3);
  Color _strokeColor = const Color(0xFFE8EEF7);
  double _strokeWidth = 2.0;
  String _statusMessage =
      'Click or drag shapes on the vector canvas — live SVG & XML update automatically';

  @override
  void initState() {
    super.initState();
    _controller = BuiCanvasController()..addListener(_onSceneChanged);
    _seedInitialScene();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onSceneChanged)
      ..dispose();
    super.dispose();
  }

  void _onSceneChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _seedInitialScene() {
    _controller.clear();

    // Backdrop frame card
    _controller.addRoundRect(
      const Rect.fromLTWH(28, 28, 220, 150),
      cornerRadius: 10,
      fillColor: const Color(0xFF283240),
      strokeColor: const Color(0xFF5A8AD3),
      strokeWidth: 2.0,
      tags: const <String>['card_group', 'backdrop'],
      zIndex: 0,
    );

    // Sun oval
    _controller.addOval(
      const Rect.fromLTWH(310, 38, 92, 92),
      fillColor: const Color(0xFFE08838),
      strokeColor: const Color(0xFFFFD199),
      strokeWidth: 2.2,
      tags: const <String>['solar_group', 'sun_oval'],
      zIndex: 1,
    );

    // Orbit gizmo arc
    _controller.addArc(
      const Rect.fromLTWH(286, 18, 140, 132),
      startAngle: -math.pi * 0.75,
      sweepAngle: math.pi * 1.15,
      strokeColor: const Color(0xFF6CC4A1),
      strokeWidth: 2.5,
      dashPattern: const <double>[6, 4],
      tags: const <String>['solar_group', 'gizmo_arc'],
      zIndex: 2,
    );

    // Hero triangle polygon (selected initially)
    final heroId = _controller.addPolygon(
      const <Offset>[Offset(138, 56), Offset(204, 154), Offset(72, 154)],
      fillColor: const Color(0xFF4772B3),
      strokeColor: const Color(0xFFE8EEF7),
      strokeWidth: 2.0,
      tags: const <String>['card_group', 'hero_triangle'],
      zIndex: 3,
    );

    // Accent sine/wave polyline
    _controller.addPolyline(
      const <Offset>[
        Offset(36, 236),
        Offset(105, 198),
        Offset(178, 256),
        Offset(252, 206),
        Offset(332, 252),
        Offset(420, 212),
      ],
      strokeColor: const Color(0xFF7CB342),
      strokeWidth: 3.0,
      tags: const <String>['wave_group', 'accent_wave'],
      zIndex: 4,
    );

    // Guide baseline
    _controller.addLine(
      const Offset(28, 286),
      const Offset(460, 286),
      strokeColor: const Color(0xFF777777),
      strokeWidth: 1.5,
      dashPattern: const <double>[4, 4],
      tags: const <String>['guide_line'],
      zIndex: 1,
    );

    // Scene caption label
    _controller.addText(
      'BUI 2D Vector Scene <SVG>',
      const Offset(36, 302),
      fillColor: const Color(0xFFDADADA),
      fontSize: 13.0,
      tags: const <String>['title_text'],
      zIndex: 5,
    );

    _selectedId = heroId;
    _syncInspectorFromItem(_controller.getById(heroId));
  }

  void _syncInspectorFromItem(BuiCanvasItem? item) {
    if (item == null) return;
    if (item.fillColor != null) {
      _fillColor = item.fillColor!;
    }
    if (item.strokeColor != null) {
      _strokeColor = item.strokeColor!;
    }
    _strokeWidth = item.strokeWidth;
  }

  void _selectItem(BuiCanvasItem item, Offset pos) {
    setState(() {
      _selectedId = item.id;
      _syncInspectorFromItem(item);
      final tagInfo = item.tags.isEmpty ? 'no tags' : item.tags.join(', ');
      _statusMessage =
          'Selected #${item.id} (${item.shape.name} · $tagInfo) at '
          '(${pos.dx.toStringAsFixed(0)}, ${pos.dy.toStringAsFixed(0)})';
    });
  }

  void _dragItem(BuiCanvasItem item, Offset delta) {
    if (_moveByTagGroup && item.tags.isNotEmpty) {
      final primaryTag = item.tags.first;
      _controller.moveByTag(primaryTag, delta);
      _statusMessage = 'Moved tag group "$primaryTag"';
    } else {
      _controller.moveById(item.id, delta);
      _statusMessage = 'Moved #${item.id} (${item.shape.name})';
    }
  }

  Offset _nextSpawnOrigin() {
    final step = (_spawnCounter++ % 7) * 22.0;
    return Offset(84 + step, 68 + step * 0.7);
  }

  void _spawnRect() {
    final o = _nextSpawnOrigin();
    final id = _controller.addRoundRect(
      Rect.fromLTWH(o.dx, o.dy, 108, 72),
      cornerRadius: 8,
      fillColor: _fillColor,
      strokeColor: _strokeColor,
      strokeWidth: _strokeWidth,
      tags: <String>['spawned', 'rect_$_spawnCounter'],
      zIndex: 10 + _spawnCounter,
    );
    setState(() {
      _selectedId = id;
      _statusMessage = 'Added RoundRect #$id';
    });
  }

  void _spawnOval() {
    final o = _nextSpawnOrigin();
    final id = _controller.addOval(
      Rect.fromLTWH(o.dx, o.dy, 84, 84),
      fillColor: _fillColor,
      strokeColor: _strokeColor,
      strokeWidth: _strokeWidth,
      tags: <String>['spawned', 'oval_$_spawnCounter'],
      zIndex: 10 + _spawnCounter,
    );
    setState(() {
      _selectedId = id;
      _statusMessage = 'Added Oval #$id';
    });
  }

  void _spawnTriangle() {
    final o = _nextSpawnOrigin();
    final id = _controller.addPolygon(
      <Offset>[
        Offset(o.dx + 46, o.dy),
        Offset(o.dx + 92, o.dy + 80),
        Offset(o.dx, o.dy + 80),
      ],
      fillColor: _fillColor,
      strokeColor: _strokeColor,
      strokeWidth: _strokeWidth,
      tags: <String>['spawned', 'poly_$_spawnCounter'],
      zIndex: 10 + _spawnCounter,
    );
    setState(() {
      _selectedId = id;
      _statusMessage = 'Added Polygon #$id';
    });
  }

  void _spawnArc() {
    final o = _nextSpawnOrigin();
    final id = _controller.addArc(
      Rect.fromLTWH(o.dx, o.dy, 96, 96),
      startAngle: -math.pi * 0.65,
      sweepAngle: math.pi * 1.25,
      strokeColor: _strokeColor,
      strokeWidth: math.max(1.5, _strokeWidth),
      tags: <String>['spawned', 'arc_$_spawnCounter'],
      zIndex: 10 + _spawnCounter,
    );
    setState(() {
      _selectedId = id;
      _statusMessage = 'Added Arc #$id';
    });
  }

  void _spawnText() {
    final o = _nextSpawnOrigin();
    final id = _controller.addText(
      'Node $_spawnCounter',
      o,
      fillColor: _strokeColor,
      fontSize: 13.0,
      tags: <String>['spawned', 'label_$_spawnCounter'],
      zIndex: 10 + _spawnCounter,
    );
    setState(() {
      _selectedId = id;
      _statusMessage = 'Added Text #$id';
    });
  }

  void _applyFillColor(Color next) {
    setState(() => _fillColor = next);
    final id = _selectedId;
    if (id != null) {
      _controller.updateById(id, (item) => item.copyWith(fillColor: next));
    }
  }

  void _applyStrokeColor(Color next) {
    setState(() => _strokeColor = next);
    final id = _selectedId;
    if (id != null) {
      _controller.updateById(id, (item) => item.copyWith(strokeColor: next));
    }
  }

  void _applyStrokeWidth(double next) {
    setState(() => _strokeWidth = next);
    final id = _selectedId;
    if (id != null) {
      _controller.updateById(id, (item) => item.copyWith(strokeWidth: next));
    }
  }

  void _deleteSelected() {
    final id = _selectedId;
    if (id == null) return;
    _controller.deleteById(id);
    final remaining = _controller.items;
    setState(() {
      _selectedId = remaining.isNotEmpty ? remaining.last.id : null;
      _syncInspectorFromItem(
        _selectedId != null ? _controller.getById(_selectedId!) : null,
      );
      _statusMessage = 'Deleted item #$id';
    });
  }

  Future<void> _copySvgToClipboard(String svgXml) async {
    await Clipboard.setData(ClipboardData(text: svgXml));
    if (!mounted) return;
    setState(() {
      _statusMessage =
          'Copied ${svgXml.length} bytes of XML-escaped SVG to clipboard';
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedItem = _selectedId != null
        ? _controller.getById(_selectedId!)
        : null;
    final svgXml = _controller.toSvgString(
      size: _exportSvgSize,
      backgroundColor: _checkerboardSvg ? null : _canvasBg,
    );

    return BuiArea(
      editor: BuiEditorType.imageEditor,
      headerWidgets: <Widget>[
        const BuiLabel(
          text: '2D Vector Scene & SVG Export',
          icon: 'IMAGE_DATA',
          bold: true,
        ),
        BuiButton(text: '+ Rect', icon: 'MESH_PLANE', onPressed: _spawnRect),
        BuiButton(text: '+ Oval', icon: 'MESH_UVSPHERE', onPressed: _spawnOval),
        BuiButton(text: '+ Tri', icon: 'MESH_CONE', onPressed: _spawnTriangle),
        BuiButton(text: '+ Arc', icon: 'CURVE_DATA', onPressed: _spawnArc),
        BuiButton(text: '+ Text', icon: 'FILE_TEXT', onPressed: _spawnText),
        const BuiSpacer(),
        BuiButton(
          text: 'Delete',
          icon: 'TRASH',
          enabled: selectedItem != null,
          onPressed: _deleteSelected,
        ),
        BuiButton(
          text: 'Reset Scene',
          icon: 'LOOP_BACK',
          onPressed: () {
            setState(() {
              _seedInitialScene();
              _statusMessage = 'Reset vector scene to default primitives';
            });
          },
        ),
      ],
      body: BuiColumn(
        spacing: 6,
        padding: const EdgeInsets.all(8),
        children: <Widget>[
          BuiBox(
            child: BuiRow(
              spacing: 8,
              children: <Widget>[
                BuiColorSwatch(
                  label: 'Fill',
                  color: _fillColor,
                  onChanged: _applyFillColor,
                ),
                BuiColorSwatch(
                  label: 'Stroke',
                  color: _strokeColor,
                  onChanged: _applyStrokeColor,
                ),
                BuiNumberSlider(
                  label: 'Width',
                  value: _strokeWidth,
                  min: 0.5,
                  max: 12.0,
                  precision: 1,
                  suffix: ' px',
                  defaultValue: 2.0,
                  onChanged: _applyStrokeWidth,
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiCheckbox(
                    label: 'Grid',
                    value: _showGrid,
                    defaultValue: true,
                    onChanged: (bool v) => setState(() => _showGrid = v),
                  ),
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiCheckbox(
                    label: 'Drag Tag Group',
                    value: _moveByTagGroup,
                    tooltip:
                        'Move all shapes sharing the selected primary tag together',
                    onChanged: (bool v) => setState(() => _moveByTagGroup = v),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: BuiSplitter(
              initialRatio: 0.56,
              minExtent: 200,
              first: BuiColumn(
                spacing: 4,
                children: <Widget>[
                  BuiRow(
                    children: <Widget>[
                      const BuiLabel(
                        text: 'Interactive BuiCanvas (Drag Primitives)',
                        icon: 'VIEW3D',
                        bold: true,
                      ),
                      BuiWeighted(
                        weight: 0,
                        child: BuiLabel(
                          text:
                              '${_controller.length} items${_hoveredId != null ? " · Hover #$_hoveredId" : ""}',
                          dim: true,
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: BuiCanvas(
                      controller: _controller,
                      backgroundColor: _canvasBg,
                      showGrid: _showGrid,
                      semanticLabel: 'Interactive 2D vector scene canvas',
                      onItemDown: _selectItem,
                      onItemDrag:
                          (BuiCanvasItem item, Offset pos, Offset delta) {
                            setState(() {
                              _selectedId = item.id;
                              _dragItem(item, delta);
                            });
                          },
                      onItemHover: (BuiCanvasItem? item, Offset _) {
                        if (_hoveredId != item?.id) {
                          setState(() => _hoveredId = item?.id);
                        }
                      },
                      onCanvasDown: (Offset pos) {
                        setState(() {
                          _selectedId = null;
                          _statusMessage =
                              'Cleared selection at (${pos.dx.toStringAsFixed(0)}, ${pos.dy.toStringAsFixed(0)})';
                        });
                      },
                    ),
                  ),
                ],
              ),
              second: BuiSplitter(
                axis: Axis.vertical,
                initialRatio: 0.52,
                minExtent: 110,
                first: BuiColumn(
                  spacing: 4,
                  children: <Widget>[
                    BuiRow(
                      children: <Widget>[
                        const BuiLabel(
                          text: 'Sanitized SVG Preview (BuiImage)',
                          icon: 'RENDER_RESULT',
                          bold: true,
                        ),
                        BuiWeighted(
                          weight: 0,
                          child: BuiCheckbox(
                            label: 'Alpha Grid',
                            value: _checkerboardSvg,
                            onChanged: (bool v) =>
                                setState(() => _checkerboardSvg = v),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: BuiBox(
                        padding: const EdgeInsets.all(6),
                        child: BuiImage(
                          svgString: svgXml,
                          fit: BoxFit.contain,
                          showCheckerboard: _checkerboardSvg,
                          borderRadius: 4,
                          semanticLabel: 'Live SVG vector preview',
                        ),
                      ),
                    ),
                  ],
                ),
                second: BuiColumn(
                  spacing: 4,
                  children: <Widget>[
                    BuiRow(
                      children: <Widget>[
                        const BuiLabel(
                          text: 'Live XML Source Inspector',
                          icon: 'SCRIPT',
                          bold: true,
                        ),
                        BuiWeighted(
                          weight: 0,
                          child: BuiButton(
                            text: 'Copy SVG',
                            icon: 'COPYDOWN',
                            onPressed: () => _copySvgToClipboard(svgXml),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: BuiTextArea(
                        value: svgXml,
                        rows: 7,
                        readOnly: true,
                        wordWrap: false,
                        tooltip: 'Strictly XML-escaped SVG output',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          BuiBox(
            child: BuiRow(
              children: <Widget>[
                BuiLabel(text: _statusMessage, icon: 'INFO', dim: true),
                BuiWeighted(
                  weight: 0,
                  child: BuiLabel(
                    text: selectedItem != null
                        ? 'Active: #${selectedItem.id} (${selectedItem.shape.name})'
                        : 'Active: None',
                    dim: true,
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
