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

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../core/bui_undo_stack.dart';
import '../math_eval/bui_expr_evaluator.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_float_precision.dart';
import '../typography/bui_typography.dart';
import 'bui_node_geometry.dart';
import 'bui_node_models.dart';
import 'bui_node_painter.dart';

enum _NodeDragMode {
  none,
  pan,
  zoom,
  moveNodes,
  boxSelect,
  linkDrag,
  scrubInputValue,
  knifeCut,
}

/// Blender Node Editor (`space_node` / `bk_cls_nodeeditor` in `kit_nodes.c`).
///
/// Features:
/// - `theme.nodeBack` canvas + **3-level zooming View2D dot grid** (`0.15x .. 4.0x`)
/// - **24-segment cubic Bezier noodles** with `theme.nodeWire` casing, endpoint
///   socket-color gradient, selected/active highlight, and muted dashed-red links
/// - All 16 [BuiNodeClass] header colors & all 24+ [BuiSocketType] colors/shapes
/// - Interactive inline unlinked input socket `defaultValue` controls (`double`,
///   `int`, `bool`, `String`, `Color`) with drag-scrub & click-to-edit math eval
/// - Complete Blender canvas controls: MMB / trackpad / `Space+LMB` pan, wheel /
///   `Ctrl+MMB` / pinch zoom around cursor, multi-node move (`Ctrl` grid snap),
///   dashed marquee box-select, magnetic socket link & unplug re-route, and
///   **`Ctrl+RMB` (`Alt+RMB`) Red Knife Link-Cut trail**
/// - Hover/focus shortcuts (`A`, `Alt+A`, `H`, `M`, `X`/`Delete`, `Home`/`F`, `Esc`)
/// - Full [BuiUndoStack] integration and per-node [Semantics] actions.
class BuiNodeEditor extends StatefulWidget {
  const BuiNodeEditor({
    super.key,
    required this.nodes,
    this.links = const <BuiNodeLink>[],
    this.onNodesChanged,
    this.onLinksChanged,
    this.onSocketValueChanged,
    this.initialZoom = 1.0,
    this.initialPan,
    this.minZoom = 0.15,
    this.maxZoom = 4.0,
    this.noodleCurving = 4.0,
    this.enabled = true,
    this.semanticLabel,
  });

  final List<BuiGraphNode> nodes;
  final List<BuiNodeLink> links;
  final ValueChanged<List<BuiGraphNode>>? onNodesChanged;
  final ValueChanged<List<BuiNodeLink>>? onLinksChanged;
  final void Function(String nodeId, String socketId, Object? value)?
  onSocketValueChanged;
  final double initialZoom;
  final Offset? initialPan;
  final double minZoom;
  final double maxZoom;
  final double noodleCurving;
  final bool enabled;
  final String? semanticLabel;

  @override
  State<BuiNodeEditor> createState() => _BuiNodeEditorState();
}

class _BuiNodeEditorState extends State<BuiNodeEditor> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiNodeEditor');

  late List<BuiGraphNode> _nodes;
  late List<BuiNodeLink> _links;
  String? _activeNodeId;

  late double _zoom;
  Offset _pan = Offset.zero;
  bool _panInitialized = false;
  Size _viewportSize = const Size(600, 400);

  bool _focused = false;
  BuiSocketRef? _hoveredSocket;
  BuiSocketRef? _hoveredInputField;
  BuiSocketRef? _editingInputField;

  // Semantics two-step socket linking state
  BuiSocketRef? _semanticPendingLinkSource;

  // Active pointer / gesture interaction state
  _NodeDragMode _dragMode = _NodeDragMode.none;
  int? _activePointer;
  Offset _pressLocalPos = Offset.zero;
  Offset _currentLocalPos = Offset.zero;
  bool _hasDraggedBeyondSlop = false;
  bool _pressShift = false;

  // Pan / Zoom scratch
  Offset _startPan = Offset.zero;
  double _startZoom = 1.0;
  Offset _trackpadPinchStartPan = Offset.zero;
  double _trackpadPinchStartZoom = 1.0;

  // Move nodes scratch
  String? _pressedNodeId;
  List<BuiGraphNode> _moveStartNodes = const <BuiGraphNode>[];
  Map<String, Offset> _moveStartPositions = const <String, Offset>{};

  // Link drag scratch
  BuiSocketRef? _linkAnchorSocket;
  Color _linkDragColor = const Color(0xFFA1A1A1);
  BuiSocketRef? _snappedTargetSocket;
  List<BuiNodeLink> _linksBeforeDrag = const <BuiNodeLink>[];

  // Unlinked input value scrub scratch
  BuiSocketRef? _scrubTargetRef;
  double _scrubBaseValue = 0.0;
  double _scrubInitialValue = 0.0;
  double _scrubAnchorX = 0.0;
  bool _scrubLastShift = false;
  List<BuiGraphNode> _nodesBeforeScrub = const <BuiGraphNode>[];

  // Knife cut scratch
  final List<Offset> _knifeTrail = <Offset>[];

  @override
  void initState() {
    super.initState();
    _nodes = List<BuiGraphNode>.of(widget.nodes);
    _links = List<BuiNodeLink>.of(widget.links);
    _zoom = widget.initialZoom.clamp(widget.minZoom, widget.maxZoom);
    if (widget.initialPan != null) {
      _pan = widget.initialPan!;
      _panInitialized = true;
    }
    for (final n in _nodes.reversed) {
      if (n.selected) {
        _activeNodeId = n.id;
        break;
      }
    }
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(BuiNodeEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.nodes != oldWidget.nodes && _dragMode == _NodeDragMode.none) {
      _nodes = List<BuiGraphNode>.of(widget.nodes);
    }
    if (widget.links != oldWidget.links && _dragMode == _NodeDragMode.none) {
      _links = List<BuiNodeLink>.of(widget.links);
    }
    _zoom = _zoom.clamp(widget.minZoom, widget.maxZoom);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _emitNodes(List<BuiGraphNode> nextNodes) {
    setState(() => _nodes = List<BuiGraphNode>.unmodifiable(nextNodes));
    widget.onNodesChanged?.call(_nodes);
  }

  void _emitLinks(List<BuiNodeLink> nextLinks) {
    setState(() => _links = List<BuiNodeLink>.unmodifiable(nextLinks));
    widget.onLinksChanged?.call(_links);
  }

  void _recordGraphUndo({
    required String label,
    List<BuiGraphNode>? nodesBefore,
    List<BuiGraphNode>? nodesAfter,
    List<BuiNodeLink>? linksBefore,
    List<BuiNodeLink>? linksAfter,
  }) {
    final nBefore = nodesBefore != null
        ? List<BuiGraphNode>.of(nodesBefore)
        : null;
    final nAfter = nodesAfter != null
        ? List<BuiGraphNode>.of(nodesAfter)
        : null;
    final lBefore = linksBefore != null
        ? List<BuiNodeLink>.of(linksBefore)
        : null;
    final lAfter = linksAfter != null ? List<BuiNodeLink>.of(linksAfter) : null;

    BuiScope.read(context).undoStack.push(
      BuiUndoCommand(
        label: label,
        undo: () {
          if (nBefore != null) _emitNodes(nBefore);
          if (lBefore != null) _emitLinks(lBefore);
        },
        redo: () {
          if (nAfter != null) _emitNodes(nAfter);
          if (lAfter != null) _emitLinks(lAfter);
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Viewport Pan, Zoom, & Frame All (`view_all` / `zoom_at` in `kit_nodes.c`)
  // ---------------------------------------------------------------------------

  void _frameAllNodes(
    Size size,
    BuiMetrics metrics, {
    bool setStateNow = true,
  }) {
    if (size.isEmpty) return;
    double nextZoom;
    Offset nextPan;

    if (_nodes.isEmpty) {
      nextZoom = 1.0.clamp(widget.minZoom, widget.maxZoom);
      nextPan = Offset(size.width * 0.5, size.height * 0.5);
    } else {
      var minX = double.infinity;
      var minY = double.infinity;
      var maxX = double.negativeInfinity;
      var maxY = double.negativeInfinity;
      for (final node in _nodes) {
        final b = BuiNodeGeometry.nodeBoundsGraph(node);
        minX = math.min(minX, b.left);
        minY = math.min(minY, b.top);
        maxX = math.max(maxX, b.right);
        maxY = math.max(maxY, b.bottom);
      }
      final margin = 2.0 * metrics.unitDouble;
      final bw = math.max(1.0, (maxX - minX) * metrics.scale);
      final bh = math.max(1.0, (maxY - minY) * metrics.scale);
      final availW = math.max(40.0, size.width - margin * 2.0);
      final availH = math.max(40.0, size.height - margin * 2.0);
      final fitZ = math.min(availW / bw, availH / bh);
      // Match `space_node_view_flag`: don't zoom past 1.0x when framing all
      nextZoom = fitZ.clamp(widget.minZoom, math.min(1.0, widget.maxZoom));
      final s = metrics.scale * nextZoom;
      nextPan = Offset(
        size.width * 0.5 - (minX + maxX) * 0.5 * s,
        size.height * 0.5 - (minY + maxY) * 0.5 * s,
      );
    }

    if (setStateNow) {
      setState(() {
        _zoom = nextZoom;
        _pan = nextPan;
      });
    } else {
      _zoom = nextZoom;
      _pan = nextPan;
    }
  }

  void _zoomAroundPoint(
    double nextZoomUnclamped,
    Offset anchorLocal,
    BuiMetrics metrics,
  ) {
    final graphPt = BuiNodeGeometry.screenToGraph(
      anchorLocal,
      pan: _pan,
      uiScale: metrics.scale,
      zoom: _zoom,
    );
    final nextZoom = nextZoomUnclamped.clamp(widget.minZoom, widget.maxZoom);
    final nextScale = metrics.scale * nextZoom;
    final nextPan = Offset(
      anchorLocal.dx - graphPt.dx * nextScale,
      anchorLocal.dy - graphPt.dy * nextScale,
    );
    setState(() {
      _zoom = nextZoom;
      _pan = nextPan;
    });
  }

  // ---------------------------------------------------------------------------
  // Hit Testing (`socket_at`, `field_at`, `node_at` in `kit_nodes.c`)
  // ---------------------------------------------------------------------------

  BuiSocketRef? _hitTestSocket(Offset localPos, BuiMetrics metrics) {
    final s = metrics.scale * _zoom;
    final reach = math.max(7.0, (BuiNodeGeometry.sockRadius + 4.5) * s);
    var bestDistSq = reach * reach;
    BuiSocketRef? found;

    for (var i = _nodes.length - 1; i >= 0; i--) {
      final node = _nodes[i];
      for (var k = 0; k < node.outputs.length; k++) {
        final c = BuiNodeGeometry.socketCenterScreen(
          node,
          isOutput: true,
          index: k,
          pan: _pan,
          uiScale: metrics.scale,
          zoom: _zoom,
        );
        final d2 = (c - localPos).distanceSquared;
        if (d2 < bestDistSq) {
          bestDistSq = d2;
          found = BuiSocketRef(
            nodeId: node.id,
            socketId: node.outputs[k].id,
            isOutput: true,
            index: k,
          );
        }
      }
      for (var k = 0; k < node.inputs.length; k++) {
        final c = BuiNodeGeometry.socketCenterScreen(
          node,
          isOutput: false,
          index: k,
          pan: _pan,
          uiScale: metrics.scale,
          zoom: _zoom,
        );
        final d2 = (c - localPos).distanceSquared;
        if (d2 < bestDistSq) {
          bestDistSq = d2;
          found = BuiSocketRef(
            nodeId: node.id,
            socketId: node.inputs[k].id,
            isOutput: false,
            index: k,
          );
        }
      }
    }
    return found;
  }

  BuiSocketRef? _findSnapTargetSocket(
    Offset cursorLocal,
    BuiSocketRef anchor,
    BuiMetrics metrics,
  ) {
    final anchorNodeIdx = _nodes.indexWhere(
      (BuiGraphNode n) => n.id == anchor.nodeId,
    );
    if (anchorNodeIdx < 0) return null;
    final anchorNode = _nodes[anchorNodeIdx];
    final anchorSock = anchor.isOutput
        ? anchorNode.outputs[anchor.index]
        : anchorNode.inputs[anchor.index];

    final s = metrics.scale * _zoom;
    final snapRadius = math.max(14.0, (BuiNodeGeometry.sockRadius + 11.0) * s);
    var bestDistSq = snapRadius * snapRadius;
    BuiSocketRef? best;

    for (var i = _nodes.length - 1; i >= 0; i--) {
      final node = _nodes[i];
      if (node.id == anchor.nodeId) continue;

      if (anchor.isOutput) {
        for (var k = 0; k < node.inputs.length; k++) {
          final targetSock = node.inputs[k];
          if (!anchorSock.type.isCompatibleWith(targetSock.type)) continue;
          final c = BuiNodeGeometry.socketCenterScreen(
            node,
            isOutput: false,
            index: k,
            pan: _pan,
            uiScale: metrics.scale,
            zoom: _zoom,
          );
          final d2 = (c - cursorLocal).distanceSquared;
          if (d2 < bestDistSq) {
            bestDistSq = d2;
            best = BuiSocketRef(
              nodeId: node.id,
              socketId: targetSock.id,
              isOutput: false,
              index: k,
            );
          }
        }
      } else {
        for (var k = 0; k < node.outputs.length; k++) {
          final sourceSock = node.outputs[k];
          if (!sourceSock.type.isCompatibleWith(anchorSock.type)) continue;
          final c = BuiNodeGeometry.socketCenterScreen(
            node,
            isOutput: true,
            index: k,
            pan: _pan,
            uiScale: metrics.scale,
            zoom: _zoom,
          );
          final d2 = (c - cursorLocal).distanceSquared;
          if (d2 < bestDistSq) {
            bestDistSq = d2;
            best = BuiSocketRef(
              nodeId: node.id,
              socketId: sourceSock.id,
              isOutput: true,
              index: k,
            );
          }
        }
      }
    }
    return best;
  }

  int _hitTestNodeIndex(Offset localPos, BuiMetrics metrics) {
    final gPt = BuiNodeGeometry.screenToGraph(
      localPos,
      pan: _pan,
      uiScale: metrics.scale,
      zoom: _zoom,
    );
    for (var i = _nodes.length - 1; i >= 0; i--) {
      if (BuiNodeGeometry.nodeBoundsGraph(_nodes[i]).contains(gPt)) {
        return i;
      }
    }
    return -1;
  }

  BuiSocketRef? _hitTestUnlinkedInputField(
    Offset localPos,
    BuiMetrics metrics,
  ) {
    final nodeIdx = _hitTestNodeIndex(localPos, metrics);
    if (nodeIdx < 0) return null;
    final node = _nodes[nodeIdx];
    if (node.collapsed) return null;

    for (var k = 0; k < node.inputs.length; k++) {
      final sock = node.inputs[k];
      if (sock.defaultValue == null) continue;
      final isLinked = _links.any(
        (BuiNodeLink l) => l.toNodeId == node.id && l.toSocketId == sock.id,
      );
      if (isLinked) continue;
      final rect = BuiNodeGeometry.inputFieldRectScreen(
        node,
        inputIndex: k,
        pan: _pan,
        uiScale: metrics.scale,
        zoom: _zoom,
      );
      if (rect.contains(localPos)) {
        return BuiSocketRef(
          nodeId: node.id,
          socketId: sock.id,
          isOutput: false,
          index: k,
        );
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Pointer & Gesture Handlers
  // ---------------------------------------------------------------------------

  void _handlePointerDown(PointerDownEvent event, BuiMetrics metrics) {
    if (!widget.enabled) return;
    if (_editingInputField != null) {
      // Let outside click commit the active inline socket editor first.
      return;
    }

    _focusNode.requestFocus();
    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    final alt = hw.isAltPressed;
    final shift = hw.isShiftPressed;
    final spaceHeld = hw.isLogicalKeyPressed(LogicalKeyboardKey.space);

    _activePointer = event.pointer;
    _pressLocalPos = event.localPosition;
    _currentLocalPos = event.localPosition;
    _hasDraggedBeyondSlop = false;
    _pressShift = shift;

    // 1. MMB drag -> Pan (`Ctrl + MMB` -> Zoom)
    if ((event.buttons & kMiddleMouseButton) != 0) {
      setState(() {
        _dragMode = ctrlOrMeta ? _NodeDragMode.zoom : _NodeDragMode.pan;
        _startPan = _pan;
        _startZoom = _zoom;
      });
      return;
    }

    // 2. `Ctrl + RMB` (or `Alt + RMB`) -> Red Knife Link-Cut trail!
    if ((event.buttons & kSecondaryMouseButton) != 0) {
      if (ctrlOrMeta || alt) {
        setState(() {
          _dragMode = _NodeDragMode.knifeCut;
          _knifeTrail
            ..clear()
            ..add(event.localPosition);
        });
      }
      return;
    }

    if ((event.buttons & kPrimaryMouseButton) == 0) return;

    // 3. `Space + LMB` -> Pan
    if (spaceHeld) {
      setState(() {
        _dragMode = _NodeDragMode.pan;
        _startPan = _pan;
      });
      return;
    }

    // 4. Socket hit -> Link drag (or unplug & re-route existing input link!)
    final hitSock = _hitTestSocket(event.localPosition, metrics);
    if (hitSock != null) {
      _linksBeforeDrag = List<BuiNodeLink>.of(_links);
      if (!hitSock.isOutput) {
        final existingIdx = _links.indexWhere(
          (BuiNodeLink l) =>
              l.toNodeId == hitSock.nodeId && l.toSocketId == hitSock.socketId,
        );
        if (existingIdx >= 0) {
          // Unplug incoming link and drag from its source output socket!
          final unplugged = _links[existingIdx];
          final srcNodeIdx = _nodes.indexWhere(
            (BuiGraphNode n) => n.id == unplugged.fromNodeId,
          );
          final srcOutIdx = srcNodeIdx >= 0
              ? _nodes[srcNodeIdx].outputs.indexWhere(
                  (BuiNodeSocket s) => s.id == unplugged.fromSocketId,
                )
              : -1;
          if (srcNodeIdx >= 0 && srcOutIdx >= 0) {
            final nextLinks = List<BuiNodeLink>.of(_links)
              ..removeAt(existingIdx);
            final srcSock = _nodes[srcNodeIdx].outputs[srcOutIdx];
            setState(() {
              _links = nextLinks;
              _dragMode = _NodeDragMode.linkDrag;
              _linkAnchorSocket = BuiSocketRef(
                nodeId: unplugged.fromNodeId,
                socketId: unplugged.fromSocketId,
                isOutput: true,
                index: srcOutIdx,
              );
              _linkDragColor = srcSock.type.color;
              _snappedTargetSocket = null;
            });
            widget.onLinksChanged?.call(_links);
            return;
          }
        }
      }

      final anchorNode = _nodes.firstWhere(
        (BuiGraphNode n) => n.id == hitSock.nodeId,
      );
      final sockObj = hitSock.isOutput
          ? anchorNode.outputs[hitSock.index]
          : anchorNode.inputs[hitSock.index];
      setState(() {
        _dragMode = _NodeDragMode.linkDrag;
        _linkAnchorSocket = hitSock;
        _linkDragColor = sockObj.type.color;
        _snappedTargetSocket = null;
      });
      return;
    }

    // 5. Unlinked input socket defaultValue control hit
    final hitField = _hitTestUnlinkedInputField(event.localPosition, metrics);
    if (hitField != null) {
      final node = _nodes.firstWhere(
        (BuiGraphNode n) => n.id == hitField.nodeId,
      );
      final sock = node.inputs[hitField.index];
      final val = sock.defaultValue;

      if (val is bool) {
        _updateSocketDefaultValue(
          nodeId: node.id,
          socketId: sock.id,
          nextValue: !val,
          recordUndo: true,
        );
        _dragMode = _NodeDragMode.none;
        return;
      }

      if (val is num) {
        _nodesBeforeScrub = List<BuiGraphNode>.of(_nodes);
        _scrubTargetRef = hitField;
        _scrubInitialValue = val.toDouble();
        _scrubBaseValue = val.toDouble();
        _scrubAnchorX = event.localPosition.dx;
        _scrubLastShift = shift;
        _dragMode = _NodeDragMode.scrubInputValue;
        return;
      }

      // String or Color -> open inline click-to-edit field immediately
      setState(() => _editingInputField = hitField);
      _dragMode = _NodeDragMode.none;
      return;
    }

    // 6. Node card hit -> Collapse arrow OR Select & Move
    final nodeIdx = _hitTestNodeIndex(event.localPosition, metrics);
    if (nodeIdx >= 0) {
      final hitNode = _nodes[nodeIdx];
      final s = metrics.scale * _zoom;
      final nodeRect = BuiNodeGeometry.nodeBoundsScreen(
        hitNode,
        pan: _pan,
        uiScale: metrics.scale,
        zoom: _zoom,
      );

      // Header collapse chevron hit (`kit_nodes.c` line 940)
      if (event.localPosition.dx <
              nodeRect.left + 0.95 * BuiNodeGeometry.nodeDy * s &&
          event.localPosition.dy < nodeRect.top + BuiNodeGeometry.nodeDy * s) {
        final before = List<BuiGraphNode>.of(_nodes);
        final updated = List<BuiGraphNode>.of(_nodes);
        updated[nodeIdx] = hitNode.copyWith(collapsed: !hitNode.collapsed);
        _emitNodes(updated);
        _recordGraphUndo(
          label: hitNode.collapsed ? 'Expand Node' : 'Collapse Node',
          nodesBefore: before,
          nodesAfter: _nodes,
        );
        _dragMode = _NodeDragMode.none;
        return;
      }

      final nextNodes = List<BuiGraphNode>.of(_nodes);
      var updatedHit = hitNode;

      if (shift) {
        final nextSel = !hitNode.selected || _activeNodeId != hitNode.id;
        updatedHit = hitNode.copyWith(selected: nextSel);
        nextNodes[nodeIdx] = updatedHit;
      } else if (!hitNode.selected) {
        for (var j = 0; j < nextNodes.length; j++) {
          nextNodes[j] = nextNodes[j].copyWith(selected: j == nodeIdx);
        }
        updatedHit = nextNodes[nodeIdx];
      }

      // Raise clicked node to top of Z-order (`raise_node` in `kit_nodes.c`)
      nextNodes.removeAt(nodeIdx);
      nextNodes.add(updatedHit);

      setState(() {
        if (updatedHit.selected) {
          _activeNodeId = updatedHit.id;
        }
        _pressedNodeId = updatedHit.id;
        _nodes = nextNodes;
        _moveStartNodes = List<BuiGraphNode>.of(nextNodes);
        _moveStartPositions = <String, Offset>{
          for (final BuiGraphNode n in nextNodes) n.id: n.position,
        };
        _dragMode = _NodeDragMode.moveNodes;
      });
      widget.onNodesChanged?.call(_nodes);
      return;
    }

    // 7. Empty canvas -> Box-select marquee (or deselect on click)
    setState(() {
      _dragMode = _NodeDragMode.boxSelect;
    });
  }

  void _handlePointerMove(PointerMoveEvent event, BuiMetrics metrics) {
    if (!widget.enabled ||
        event.pointer != _activePointer ||
        _dragMode == _NodeDragMode.none) {
      return;
    }

    _currentLocalPos = event.localPosition;
    final delta = _currentLocalPos - _pressLocalPos;
    if (!_hasDraggedBeyondSlop && delta.distance >= metrics.dragThreshold) {
      _hasDraggedBeyondSlop = true;
    }

    final hw = HardwareKeyboard.instance;
    final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;
    final shiftHeld = hw.isShiftPressed;

    switch (_dragMode) {
      case _NodeDragMode.pan:
        setState(() => _pan = _startPan + delta);

      case _NodeDragMode.zoom:
        final factor = math.pow(1.005, delta.dx - delta.dy).toDouble();
        _pan = _startPan;
        _zoom = _startZoom;
        _zoomAroundPoint(_startZoom * factor, _pressLocalPos, metrics);

      case _NodeDragMode.moveNodes:
        if (!_hasDraggedBeyondSlop) return;
        final s = math.max(1e-5, metrics.scale * _zoom);
        final graphDelta = delta / s;
        final nextNodes = <BuiGraphNode>[];
        for (final node in _nodes) {
          if (node.selected) {
            final startPos = _moveStartPositions[node.id] ?? node.position;
            var nx = startPos.dx + graphDelta.dx;
            var ny = startPos.dy + graphDelta.dy;
            if (ctrlHeld) {
              nx =
                  (nx / BuiNodeGeometry.nodeDy).roundToDouble() *
                  BuiNodeGeometry.nodeDy;
              ny =
                  (ny / BuiNodeGeometry.nodeDy).roundToDouble() *
                  BuiNodeGeometry.nodeDy;
            }
            nextNodes.add(node.copyWith(position: Offset(nx, ny)));
          } else {
            nextNodes.add(node);
          }
        }
        _emitNodes(nextNodes);

      case _NodeDragMode.boxSelect:
        setState(() {});

      case _NodeDragMode.linkDrag:
        final anchor = _linkAnchorSocket;
        if (anchor != null) {
          final snap = _findSnapTargetSocket(_currentLocalPos, anchor, metrics);
          setState(() => _snappedTargetSocket = snap);
        }

      case _NodeDragMode.scrubInputValue:
        if (!_hasDraggedBeyondSlop) return;
        final ref = _scrubTargetRef;
        if (ref == null) return;
        final nodeIdx = _nodes.indexWhere(
          (BuiGraphNode n) => n.id == ref.nodeId,
        );
        if (nodeIdx < 0) return;
        final sock = _nodes[nodeIdx].inputs[ref.index];
        final isInt =
            sock.type == BuiSocketType.int || sock.defaultValue is int;

        if (shiftHeld != _scrubLastShift) {
          _scrubLastShift = shiftHeld;
          _scrubAnchorX = _currentLocalPos.dx;
          _scrubBaseValue = (sock.defaultValue as num).toDouble();
        }
        final dx = _currentLocalPos.dx - _scrubAnchorX;
        final fac = isInt ? (1.0 / 16.0) : (shiftHeld ? 0.001 : 0.01);
        var nextVal = _scrubBaseValue + dx * fac;
        if (ctrlHeld) {
          nextVal = isInt
              ? nextVal.roundToDouble()
              : (nextVal * 10.0).roundToDouble() * 0.1;
        }
        final typedVal = isInt ? nextVal.round() : nextVal;
        _updateSocketDefaultValue(
          nodeId: ref.nodeId,
          socketId: ref.socketId,
          nextValue: typedVal,
          recordUndo: false,
        );

      case _NodeDragMode.knifeCut:
        if (_knifeTrail.isEmpty ||
            (_knifeTrail.last - _currentLocalPos).distance >= 2.0) {
          setState(() => _knifeTrail.add(_currentLocalPos));
        }

      case _NodeDragMode.none:
        break;
    }
  }

  void _handlePointerUp(PointerUpEvent event, BuiMetrics metrics) {
    if (event.pointer != _activePointer) return;
    final mode = _dragMode;
    _dragMode = _NodeDragMode.none;
    _activePointer = null;

    switch (mode) {
      case _NodeDragMode.moveNodes:
        if (_hasDraggedBeyondSlop) {
          final anyMoved = _nodes.any(
            (BuiGraphNode n) =>
                (_moveStartPositions[n.id] ?? n.position) != n.position,
          );
          if (anyMoved) {
            _recordGraphUndo(
              label: 'Move Nodes',
              nodesBefore: _moveStartNodes,
              nodesAfter: _nodes,
            );
          }
        } else if (_pressedNodeId != null && !_pressShift) {
          // Simple click on an already-selected node narrows selection to just it.
          final nextNodes = <BuiGraphNode>[
            for (final BuiGraphNode n in _nodes)
              n.copyWith(selected: n.id == _pressedNodeId),
          ];
          _emitNodes(nextNodes);
        }

      case _NodeDragMode.boxSelect:
        if (!_hasDraggedBeyondSlop) {
          if (!_pressShift && _nodes.any((BuiGraphNode n) => n.selected)) {
            _emitNodes(<BuiGraphNode>[
              for (final BuiGraphNode n in _nodes) n.copyWith(selected: false),
            ]);
          }
        } else {
          final g0 = BuiNodeGeometry.screenToGraph(
            _pressLocalPos,
            pan: _pan,
            uiScale: metrics.scale,
            zoom: _zoom,
          );
          final g1 = BuiNodeGeometry.screenToGraph(
            event.localPosition,
            pan: _pan,
            uiScale: metrics.scale,
            zoom: _zoom,
          );
          final marqueeGraph = Rect.fromLTRB(
            math.min(g0.dx, g1.dx),
            math.min(g0.dy, g1.dy),
            math.max(g0.dx, g1.dx),
            math.max(g0.dy, g1.dy),
          );
          final nextNodes = <BuiGraphNode>[];
          for (final n in _nodes) {
            final overlaps = BuiNodeGeometry.nodeBoundsGraph(
              n,
            ).overlaps(marqueeGraph);
            if (overlaps) {
              nextNodes.add(n.copyWith(selected: true));
              _activeNodeId = n.id;
            } else if (!_pressShift) {
              nextNodes.add(n.copyWith(selected: false));
            } else {
              nextNodes.add(n);
            }
          }
          _emitNodes(nextNodes);
        }
        setState(() {});

      case _NodeDragMode.linkDrag:
        final anchor = _linkAnchorSocket;
        final target =
            _snappedTargetSocket ??
            _hitTestSocket(event.localPosition, metrics);
        _linkAnchorSocket = null;
        _snappedTargetSocket = null;

        if (anchor != null &&
            target != null &&
            target.nodeId != anchor.nodeId &&
            target.isOutput != anchor.isOutput) {
          final outRef = anchor.isOutput ? anchor : target;
          final inRef = anchor.isOutput ? target : anchor;
          final outNode = _nodes.firstWhere(
            (BuiGraphNode n) => n.id == outRef.nodeId,
          );
          final inNode = _nodes.firstWhere(
            (BuiGraphNode n) => n.id == inRef.nodeId,
          );
          if (outNode.outputs[outRef.index].type.isCompatibleWith(
            inNode.inputs[inRef.index].type,
          )) {
            final nextLinks = <BuiNodeLink>[
              for (final BuiNodeLink l in _links)
                if (!(l.toNodeId == inRef.nodeId &&
                    l.toSocketId == inRef.socketId))
                  l,
              BuiNodeLink(
                fromNodeId: outRef.nodeId,
                fromSocketId: outRef.socketId,
                toNodeId: inRef.nodeId,
                toSocketId: inRef.socketId,
              ),
            ];
            _emitLinks(nextLinks);
          }
        } else {
          setState(() {});
        }

        if (!_sameLinkList(_linksBeforeDrag, _links)) {
          _recordGraphUndo(
            label: 'Modify Node Links',
            linksBefore: _linksBeforeDrag,
            linksAfter: _links,
          );
        }

      case _NodeDragMode.scrubInputValue:
        final ref = _scrubTargetRef;
        _scrubTargetRef = null;
        if (!_hasDraggedBeyondSlop && ref != null) {
          // Click without drag -> open click-to-edit inline text field!
          setState(() => _editingInputField = ref);
        } else if (ref != null) {
          final nodeIdx = _nodes.indexWhere(
            (BuiGraphNode n) => n.id == ref.nodeId,
          );
          if (nodeIdx >= 0) {
            final afterVal = _nodes[nodeIdx].inputs[ref.index].defaultValue;
            if (afterVal is num && afterVal.toDouble() != _scrubInitialValue) {
              _recordGraphUndo(
                label: 'Edit Socket Value',
                nodesBefore: _nodesBeforeScrub,
                nodesAfter: _nodes,
              );
            }
          }
        }

      case _NodeDragMode.knifeCut:
        _applyKnifeCut(metrics);
        setState(() => _knifeTrail.clear());

      case _NodeDragMode.pan:
      case _NodeDragMode.zoom:
      case _NodeDragMode.none:
        setState(() {});
    }
  }

  void _cancelActiveDrag() {
    if (_dragMode == _NodeDragMode.none) return;
    final mode = _dragMode;
    _dragMode = _NodeDragMode.none;
    _activePointer = null;

    switch (mode) {
      case _NodeDragMode.pan:
      case _NodeDragMode.zoom:
        setState(() {
          _pan = _startPan;
          _zoom = _startZoom;
        });
      case _NodeDragMode.moveNodes:
        _emitNodes(_moveStartNodes);
      case _NodeDragMode.linkDrag:
        _linkAnchorSocket = null;
        _snappedTargetSocket = null;
        _emitLinks(_linksBeforeDrag);
      case _NodeDragMode.scrubInputValue:
        _scrubTargetRef = null;
        _emitNodes(_nodesBeforeScrub);
      case _NodeDragMode.knifeCut:
        setState(() => _knifeTrail.clear());
      case _NodeDragMode.boxSelect:
      case _NodeDragMode.none:
        setState(() {});
    }
  }

  void _applyKnifeCut(BuiMetrics metrics) {
    if (_knifeTrail.length < 2 || _links.isEmpty) return;
    final nodeMap = <String, BuiGraphNode>{
      for (final BuiGraphNode n in _nodes) n.id: n,
    };
    final before = List<BuiNodeLink>.of(_links);
    final kept = <BuiNodeLink>[];

    for (final link in _links) {
      final fromNode = nodeMap[link.fromNodeId];
      final toNode = nodeMap[link.toNodeId];
      if (fromNode == null || toNode == null) {
        kept.add(link);
        continue;
      }
      final outIdx = fromNode.outputs.indexWhere(
        (BuiNodeSocket s) => s.id == link.fromSocketId,
      );
      final inIdx = toNode.inputs.indexWhere(
        (BuiNodeSocket s) => s.id == link.toSocketId,
      );
      if (outIdx < 0 || inIdx < 0) {
        kept.add(link);
        continue;
      }

      final p0 = BuiNodeGeometry.socketCenterScreen(
        fromNode,
        isOutput: true,
        index: outIdx,
        pan: _pan,
        uiScale: metrics.scale,
        zoom: _zoom,
      );
      final p3 = BuiNodeGeometry.socketCenterScreen(
        toNode,
        isOutput: false,
        index: inIdx,
        pan: _pan,
        uiScale: metrics.scale,
        zoom: _zoom,
      );
      final bezierPts = BuiNodeGeometry.computeBezierPoints(
        p0,
        p3,
        noodleCurving: widget.noodleCurving,
      );
      if (!BuiNodeGeometry.doesKnifeIntersectBezier(bezierPts, _knifeTrail)) {
        kept.add(link);
      }
    }

    if (kept.length != before.length) {
      _emitLinks(kept);
      _recordGraphUndo(
        label: 'Knife Cut Links (${before.length - kept.length})',
        linksBefore: before,
        linksAfter: kept,
      );
    }
  }

  static bool _sameLinkList(List<BuiNodeLink> a, List<BuiNodeLink> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _updateSocketDefaultValue({
    required String nodeId,
    required String socketId,
    required Object? nextValue,
    required bool recordUndo,
  }) {
    final nodeIdx = _nodes.indexWhere((BuiGraphNode n) => n.id == nodeId);
    if (nodeIdx < 0) return;
    final node = _nodes[nodeIdx];
    final inIdx = node.inputs.indexWhere((BuiNodeSocket s) => s.id == socketId);
    if (inIdx < 0) return;
    final oldVal = node.inputs[inIdx].defaultValue;
    if (oldVal == nextValue) return;

    final beforeNodes = List<BuiGraphNode>.of(_nodes);
    final nextInputs = List<BuiNodeSocket>.of(node.inputs);
    nextInputs[inIdx] = nextInputs[inIdx].copyWith(defaultValue: nextValue);
    final nextNodes = List<BuiGraphNode>.of(_nodes);
    nextNodes[nodeIdx] = node.copyWith(inputs: nextInputs);

    _emitNodes(nextNodes);
    widget.onSocketValueChanged?.call(nodeId, socketId, nextValue);

    if (recordUndo) {
      _recordGraphUndo(
        label: 'Edit Socket ${node.inputs[inIdx].name}',
        nodesBefore: beforeNodes,
        nodesAfter: _nodes,
      );
    }
  }

  void _commitInlineSocketEdit(BuiSocketRef ref, String rawText) {
    setState(() => _editingInputField = null);
    _focusNode.requestFocus();

    final nodeIdx = _nodes.indexWhere((BuiGraphNode n) => n.id == ref.nodeId);
    if (nodeIdx < 0) return;
    final sock = _nodes[nodeIdx].inputs[ref.index];
    final prevVal = sock.defaultValue;

    if (prevVal is num) {
      final isInt = sock.type == BuiSocketType.int || prevVal is int;
      final evaluated = BuiExprEvaluator.tryEvaluate(
        rawText,
        parameters: <String, double>{'x': prevVal.toDouble()},
      );
      if (evaluated == null || !evaluated.isFinite) return;
      final nextVal = isInt ? evaluated.round() : evaluated;
      _updateSocketDefaultValue(
        nodeId: ref.nodeId,
        socketId: ref.socketId,
        nextValue: nextVal,
        recordUndo: true,
      );
      return;
    }

    if (prevVal is Color) {
      final parsedColor = _tryParseHexColor(rawText);
      if (parsedColor != null) {
        _updateSocketDefaultValue(
          nodeId: ref.nodeId,
          socketId: ref.socketId,
          nextValue: parsedColor,
          recordUndo: true,
        );
      }
      return;
    }

    _updateSocketDefaultValue(
      nodeId: ref.nodeId,
      socketId: ref.socketId,
      nextValue: rawText,
      recordUndo: true,
    );
  }

  static Color? _tryParseHexColor(String input) {
    final hex = input.trim().replaceFirst('#', '');
    if (hex.length == 6) {
      final rgb = int.tryParse(hex, radix: 16);
      if (rgb != null) return Color(0xFF000000 | rgb);
    } else if (hex.length == 8) {
      final rgba = int.tryParse(hex, radix: 16);
      if (rgba != null) {
        // Support #RRGGBBAA
        final r = (rgba >> 24) & 0xFF;
        final g = (rgba >> 16) & 0xFF;
        final b = (rgba >> 8) & 0xFF;
        final a = rgba & 0xFF;
        return Color.fromARGB(a, r, g, b);
      }
    }
    return null;
  }

  static String _formatHexColor(Color c) {
    final r = (c.r * 255.0).round().toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255.0).round().toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255.0).round().toRadixString(16).padLeft(2, '0');
    final a = (c.a * 255.0).round();
    if (a < 255) {
      final aHex = a.toRadixString(16).padLeft(2, '0');
      return '#$r$g$b$aHex'.toUpperCase();
    }
    return '#$r$g$b'.toUpperCase();
  }

  // ---------------------------------------------------------------------------
  // Scroll Wheel & Trackpad Pan/Pinch
  // ---------------------------------------------------------------------------

  void _handlePointerSignal(PointerSignalEvent event, BuiMetrics metrics) {
    if (!widget.enabled || event is! PointerScrollEvent) return;
    if (event.scrollDelta.dy == 0 && event.scrollDelta.dx == 0) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      if (!mounted) return;
      final factor = event.scrollDelta.dy < 0 ? 1.18 : (1.0 / 1.18);
      _zoomAroundPoint(_zoom * factor, event.localPosition, metrics);
    });
  }

  // ---------------------------------------------------------------------------
  // Keyboard Shortcuts (`A`, `Alt+A`, `H`, `M`, `X`/`Delete`, `Home`/`F`, `Esc`)
  // ---------------------------------------------------------------------------

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enabled || _editingInputField != null) {
      return KeyEventResult.ignored;
    }
    if (BuiScope.read(context).activeInlineEditorCount > 0) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    final alt = hw.isAltPressed;

    if (key == LogicalKeyboardKey.escape && _dragMode != _NodeDragMode.none) {
      _cancelActiveDrag();
      return KeyEventResult.handled;
    }

    // `A` select all / `Alt + A` deselect all
    if (!ctrlOrMeta && key == LogicalKeyboardKey.keyA) {
      final selectAll = !alt;
      final nextNodes = <BuiGraphNode>[
        for (final BuiGraphNode n in _nodes) n.copyWith(selected: selectAll),
      ];
      if (selectAll && nextNodes.isNotEmpty) {
        _activeNodeId ??= nextNodes.last.id;
      }
      _emitNodes(nextNodes);
      return KeyEventResult.handled;
    }

    // `H` toggle collapse on selected nodes
    if (!ctrlOrMeta && !alt && key == LogicalKeyboardKey.keyH) {
      if (_nodes.any((BuiGraphNode n) => n.selected)) {
        final before = List<BuiGraphNode>.of(_nodes);
        final nextNodes = <BuiGraphNode>[
          for (final BuiGraphNode n in _nodes)
            n.selected ? n.copyWith(collapsed: !n.collapsed) : n,
        ];
        _emitNodes(nextNodes);
        _recordGraphUndo(
          label: 'Toggle Collapse Nodes',
          nodesBefore: before,
          nodesAfter: _nodes,
        );
        return KeyEventResult.handled;
      }
    }

    // `M` toggle mute on selected nodes
    if (!ctrlOrMeta && !alt && key == LogicalKeyboardKey.keyM) {
      if (_nodes.any((BuiGraphNode n) => n.selected)) {
        final before = List<BuiGraphNode>.of(_nodes);
        final nextNodes = <BuiGraphNode>[
          for (final BuiGraphNode n in _nodes)
            n.selected ? n.copyWith(muted: !n.muted) : n,
        ];
        _emitNodes(nextNodes);
        _recordGraphUndo(
          label: 'Toggle Mute Nodes',
          nodesBefore: before,
          nodesAfter: _nodes,
        );
        return KeyEventResult.handled;
      }
    }

    // `X` or `Delete` delete selected nodes & attached links
    if (!ctrlOrMeta &&
        !alt &&
        (key == LogicalKeyboardKey.keyX || key == LogicalKeyboardKey.delete)) {
      final doomedIds = <String>{
        for (final BuiGraphNode n in _nodes)
          if (n.selected) n.id,
      };
      if (doomedIds.isNotEmpty) {
        _deleteNodeIds(doomedIds);
        return KeyEventResult.handled;
      }
    }

    // `Home` or `F` frame all nodes in viewport
    if (!ctrlOrMeta &&
        !alt &&
        (key == LogicalKeyboardKey.home || key == LogicalKeyboardKey.keyF)) {
      _frameAllNodes(_viewportSize, BuiScope.read(context).metrics);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _deleteNodeIds(Set<String> doomedIds) {
    if (doomedIds.isEmpty) return;
    final nodesBefore = List<BuiGraphNode>.of(_nodes);
    final linksBefore = List<BuiNodeLink>.of(_links);

    final nextNodes = <BuiGraphNode>[
      for (final BuiGraphNode n in _nodes)
        if (!doomedIds.contains(n.id)) n,
    ];
    final nextLinks = <BuiNodeLink>[
      for (final BuiNodeLink l in _links)
        if (!doomedIds.contains(l.fromNodeId) &&
            !doomedIds.contains(l.toNodeId))
          l,
    ];

    if (_activeNodeId != null && doomedIds.contains(_activeNodeId)) {
      _activeNodeId = nextNodes.isNotEmpty ? nextNodes.last.id : null;
    }

    _emitNodes(nextNodes);
    if (nextLinks.length != linksBefore.length) {
      _emitLinks(nextLinks);
    }

    _recordGraphUndo(
      label: 'Delete Nodes (${doomedIds.length})',
      nodesBefore: nodesBefore,
      nodesAfter: _nodes,
      linksBefore: linksBefore,
      linksAfter: _links,
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  MouseCursor _resolveCursor() {
    if (!widget.enabled) return MouseCursor.defer;
    switch (_dragMode) {
      case _NodeDragMode.pan:
        return SystemMouseCursors.move;
      case _NodeDragMode.zoom:
        return SystemMouseCursors.resizeUpDown;
      case _NodeDragMode.knifeCut:
        return SystemMouseCursors.precise;
      case _NodeDragMode.scrubInputValue:
        return SystemMouseCursors.resizeLeftRight;
      case _NodeDragMode.moveNodes:
      case _NodeDragMode.boxSelect:
      case _NodeDragMode.linkDrag:
      case _NodeDragMode.none:
        if (_hoveredSocket != null) return SystemMouseCursors.precise;
        if (_hoveredInputField != null) {
          final nIdx = _nodes.indexWhere(
            (BuiGraphNode n) => n.id == _hoveredInputField!.nodeId,
          );
          if (nIdx >= 0) {
            final val =
                _nodes[nIdx].inputs[_hoveredInputField!.index].defaultValue;
            if (val is num) return SystemMouseCursors.resizeLeftRight;
            return SystemMouseCursors.click;
          }
        }
        return SystemMouseCursors.basic;
    }
  }

  BuiDraggedLinkPreview? _buildDraggedLinkPreview(BuiMetrics metrics) {
    if (_dragMode != _NodeDragMode.linkDrag || _linkAnchorSocket == null) {
      return null;
    }
    final anchor = _linkAnchorSocket!;
    final anchorNodeIdx = _nodes.indexWhere(
      (BuiGraphNode n) => n.id == anchor.nodeId,
    );
    if (anchorNodeIdx < 0) return null;

    final anchorScreen = BuiNodeGeometry.socketCenterScreen(
      _nodes[anchorNodeIdx],
      isOutput: anchor.isOutput,
      index: anchor.index,
      pan: _pan,
      uiScale: metrics.scale,
      zoom: _zoom,
    );

    var cursorScreen = _currentLocalPos;
    final snap = _snappedTargetSocket;
    if (snap != null) {
      final snapNodeIdx = _nodes.indexWhere(
        (BuiGraphNode n) => n.id == snap.nodeId,
      );
      if (snapNodeIdx >= 0) {
        cursorScreen = BuiNodeGeometry.socketCenterScreen(
          _nodes[snapNodeIdx],
          isOutput: snap.isOutput,
          index: snap.index,
          pan: _pan,
          uiScale: metrics.scale,
          zoom: _zoom,
        );
      }
    }

    return BuiDraggedLinkPreview(
      anchorScreen: anchorScreen,
      cursorScreen: cursorScreen,
      fromOutput: anchor.isOutput,
      color: _linkDragColor,
      snappedTarget: snap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);

    return Semantics(
      container: true,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? 'Blender Node Editor',
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus: widget.enabled,
        onKeyEvent: _handleKeyEvent,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 24.0 * metrics.unit;
            final height = constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : 15.0 * metrics.unit;
            final size = Size(width, height);
            _viewportSize = size;

            if (!_panInitialized && width > 0 && height > 0) {
              _panInitialized = true;
              _frameAllNodes(size, metrics, setStateNow: false);
            }

            final boxMarquee =
                (_dragMode == _NodeDragMode.boxSelect && _hasDraggedBeyondSlop)
                ? Rect.fromPoints(_pressLocalPos, _currentLocalPos)
                : null;

            return SizedBox(
              width: width,
              height: height,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (PointerDownEvent ev) =>
                    _handlePointerDown(ev, metrics),
                onPointerMove: (PointerMoveEvent ev) =>
                    _handlePointerMove(ev, metrics),
                onPointerUp: (PointerUpEvent ev) =>
                    _handlePointerUp(ev, metrics),
                onPointerCancel: (PointerCancelEvent _) => _cancelActiveDrag(),
                onPointerSignal: (PointerSignalEvent ev) =>
                    _handlePointerSignal(ev, metrics),
                onPointerPanZoomStart: (PointerPanZoomStartEvent _) {
                  if (!widget.enabled) return;
                  _trackpadPinchStartPan = _pan;
                  _trackpadPinchStartZoom = _zoom;
                },
                onPointerPanZoomUpdate: (PointerPanZoomUpdateEvent ev) {
                  if (!widget.enabled) return;
                  if ((ev.scale - 1.0).abs() > 1e-3) {
                    _pan = _trackpadPinchStartPan + ev.pan;
                    _zoom = _trackpadPinchStartZoom;
                    _zoomAroundPoint(
                      _trackpadPinchStartZoom * ev.scale,
                      ev.localPosition,
                      metrics,
                    );
                  } else if (ev.panDelta != Offset.zero) {
                    setState(() => _pan += ev.panDelta);
                  }
                },
                child: MouseRegion(
                  cursor: _resolveCursor(),
                  onEnter: (PointerEnterEvent _) {
                    final scope = BuiScope.read(context);
                    if (widget.enabled &&
                        scope.activeInlineEditorCount == 0 &&
                        !scope.hasOpenPopups) {
                      _focusNode.requestFocus();
                    }
                  },
                  onHover: (PointerHoverEvent ev) {
                    if (!widget.enabled || _dragMode != _NodeDragMode.none) {
                      return;
                    }
                    final sock = _hitTestSocket(ev.localPosition, metrics);
                    final field = sock == null
                        ? _hitTestUnlinkedInputField(ev.localPosition, metrics)
                        : null;
                    if (sock != _hoveredSocket || field != _hoveredInputField) {
                      setState(() {
                        _hoveredSocket = sock;
                        _hoveredInputField = field;
                      });
                    }
                  },
                  onExit: (PointerExitEvent _) {
                    if (_hoveredSocket != null || _hoveredInputField != null) {
                      setState(() {
                        _hoveredSocket = null;
                        _hoveredInputField = null;
                      });
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: <Widget>[
                      Positioned.fill(
                        child: CustomPaint(
                          painter: BuiNodeCanvasPainter(
                            theme: theme,
                            metrics: metrics,
                            nodes: _nodes,
                            links: _links,
                            pan: _pan,
                            zoom: _zoom,
                            noodleCurving: widget.noodleCurving,
                            activeNodeId: _activeNodeId,
                            hoveredSocket: _hoveredSocket,
                            hoveredInputField: _hoveredInputField,
                            editingInputField: _editingInputField,
                            draggedLink: _buildDraggedLinkPreview(metrics),
                            boxSelectRect: boxMarquee,
                            knifeTrail: _knifeTrail,
                            enabled: widget.enabled,
                            showFocusRing:
                                _focused &&
                                focusMode == BuiFocusMode.fullAccessible,
                          ),
                        ),
                      ),

                      // Custom Flutter widget bodies embedded inside expanded nodes
                      ..._buildCustomBodyOverlays(metrics),

                      // Inline click-to-edit EditableText on an unlinked input socket
                      if (_editingInputField != null)
                        _buildInlineSocketEditor(theme, metrics),

                      // Per-node Semantics with collapse, mute, delete, and link/unlink actions
                      ..._buildNodeSemanticsOverlays(size, metrics),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildCustomBodyOverlays(BuiMetrics metrics) {
    final s = metrics.scale * _zoom;
    if (s <= 0.25) return const <Widget>[];
    final out = <Widget>[];

    for (final node in _nodes) {
      final graphRect = BuiNodeGeometry.customBodyRectGraph(node);
      if (graphRect == null || node.customBody == null) continue;
      final topLeft = BuiNodeGeometry.graphToScreen(
        graphRect.topLeft,
        pan: _pan,
        uiScale: metrics.scale,
        zoom: _zoom,
      );
      out.add(
        Positioned(
          key: ValueKey<String>('custom_body_${node.id}'),
          left: topLeft.dx,
          top: topLeft.dy,
          width: graphRect.width * s,
          height: graphRect.height * s,
          child: ClipRect(
            child: Transform.scale(
              scale: _zoom,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: graphRect.width * metrics.scale,
                height: graphRect.height * metrics.scale,
                child: node.customBody,
              ),
            ),
          ),
        ),
      );
    }
    return out;
  }

  Widget _buildInlineSocketEditor(BuiThemeData theme, BuiMetrics metrics) {
    final ref = _editingInputField!;
    final nodeIdx = _nodes.indexWhere((BuiGraphNode n) => n.id == ref.nodeId);
    if (nodeIdx < 0 || _nodes[nodeIdx].collapsed) {
      return const SizedBox.shrink();
    }
    final node = _nodes[nodeIdx];
    final sock = node.inputs[ref.index];
    final val = sock.defaultValue;
    final fieldRect = BuiNodeGeometry.inputFieldRectScreen(
      node,
      inputIndex: ref.index,
      pan: _pan,
      uiScale: metrics.scale,
      zoom: _zoom,
    );

    String initialText;
    if (val is num) {
      final isInt = sock.type == BuiSocketType.int || val is int;
      initialText = BuiFloatPrecision.formatForEdit(
        val.toDouble(),
        isInt: isInt,
      );
    } else if (val is Color) {
      initialText = _formatHexColor(val);
    } else {
      initialText = val?.toString() ?? '';
    }

    return Positioned.fromRect(
      rect: fieldRect,
      child: _BuiSocketInlineEditor(
        initialText: initialText,
        zoom: _zoom,
        onCommit: (String next) => _commitInlineSocketEdit(ref, next),
        onCancel: () {
          setState(() => _editingInputField = null);
          _focusNode.requestFocus();
        },
      ),
    );
  }

  List<Widget> _buildNodeSemanticsOverlays(
    Size viewportSize,
    BuiMetrics metrics,
  ) {
    final out = <Widget>[];

    for (var i = 0; i < _nodes.length; i++) {
      final node = _nodes[i];
      final screenRect = BuiNodeGeometry.nodeBoundsScreen(
        node,
        pan: _pan,
        uiScale: metrics.scale,
        zoom: _zoom,
      );
      final clamped = screenRect.intersect(Offset.zero & viewportSize);
      if (clamped.isEmpty) continue;

      final actions = <CustomSemanticsAction, VoidCallback>{};
      if (widget.enabled) {
        actions[const CustomSemanticsAction(label: 'Toggle collapse')] = () {
          final before = List<BuiGraphNode>.of(_nodes);
          final next = List<BuiGraphNode>.of(_nodes);
          final idx = next.indexWhere((BuiGraphNode n) => n.id == node.id);
          if (idx < 0) return;
          next[idx] = next[idx].copyWith(collapsed: !next[idx].collapsed);
          _emitNodes(next);
          _recordGraphUndo(
            label: 'Toggle Collapse ${node.title}',
            nodesBefore: before,
            nodesAfter: _nodes,
          );
        };

        actions[const CustomSemanticsAction(label: 'Toggle mute')] = () {
          final before = List<BuiGraphNode>.of(_nodes);
          final next = List<BuiGraphNode>.of(_nodes);
          final idx = next.indexWhere((BuiGraphNode n) => n.id == node.id);
          if (idx < 0) return;
          next[idx] = next[idx].copyWith(muted: !next[idx].muted);
          _emitNodes(next);
          _recordGraphUndo(
            label: 'Toggle Mute ${node.title}',
            nodesBefore: before,
            nodesAfter: _nodes,
          );
        };

        actions[const CustomSemanticsAction(label: 'Delete node')] = () {
          _deleteNodeIds(<String>{node.id});
        };

        // Unlink actions for connected sockets on this node
        for (final inSock in node.inputs) {
          final isLinked = _links.any(
            (BuiNodeLink l) =>
                l.toNodeId == node.id && l.toSocketId == inSock.id,
          );
          if (isLinked) {
            actions[CustomSemanticsAction(
              label: 'Unlink ${inSock.name}',
            )] = () {
              final before = List<BuiNodeLink>.of(_links);
              final next = <BuiNodeLink>[
                for (final BuiNodeLink l in _links)
                  if (!(l.toNodeId == node.id && l.toSocketId == inSock.id)) l,
              ];
              _emitLinks(next);
              _recordGraphUndo(
                label: 'Unlink ${inSock.name}',
                linksBefore: before,
                linksAfter: _links,
              );
            };
          }
        }

        // Socket link actions (two-step screen-reader linking)
        final pending = _semanticPendingLinkSource;
        if (pending == null) {
          for (var k = 0; k < node.outputs.length; k++) {
            final outSock = node.outputs[k];
            actions[CustomSemanticsAction(
              label: 'Start link from ${outSock.name}',
            )] = () {
              setState(() {
                _semanticPendingLinkSource = BuiSocketRef(
                  nodeId: node.id,
                  socketId: outSock.id,
                  isOutput: true,
                  index: k,
                );
              });
            };
          }
        } else if (pending.nodeId == node.id) {
          actions[const CustomSemanticsAction(
            label: 'Cancel pending link',
          )] = () =>
              setState(() => _semanticPendingLinkSource = null);
        } else {
          final srcNodeIdx = _nodes.indexWhere(
            (BuiGraphNode n) => n.id == pending.nodeId,
          );
          if (srcNodeIdx >= 0 &&
              pending.index < _nodes[srcNodeIdx].outputs.length) {
            final srcSock = _nodes[srcNodeIdx].outputs[pending.index];
            for (final inSock in node.inputs) {
              if (srcSock.type.isCompatibleWith(inSock.type)) {
                actions[CustomSemanticsAction(
                  label: 'Connect ${srcSock.name} to ${inSock.name}',
                )] = () {
                  final before = List<BuiNodeLink>.of(_links);
                  final next = <BuiNodeLink>[
                    for (final BuiNodeLink l in _links)
                      if (!(l.toNodeId == node.id && l.toSocketId == inSock.id))
                        l,
                    BuiNodeLink(
                      fromNodeId: pending.nodeId,
                      fromSocketId: pending.socketId,
                      toNodeId: node.id,
                      toSocketId: inSock.id,
                    ),
                  ];
                  setState(() => _semanticPendingLinkSource = null);
                  _emitLinks(next);
                  _recordGraphUndo(
                    label: 'Connect ${srcSock.name} to ${inSock.name}',
                    linksBefore: before,
                    linksAfter: _links,
                  );
                };
              }
            }
          }
        }
      }

      final stateDesc = <String>[
        '${node.nodeClass.name} node',
        if (node.collapsed) 'collapsed',
        if (node.muted) 'muted',
      ].join(', ');

      out.add(
        Positioned.fromRect(
          key: ValueKey<String>('sem_node_${node.id}'),
          rect: clamped,
          child: IgnorePointer(
            child: Semantics(
              container: true,
              selected: node.selected,
              enabled: widget.enabled,
              label: '${node.title} ($stateDesc)',
              onTap: widget.enabled
                  ? () {
                      final next = <BuiGraphNode>[
                        for (final BuiGraphNode n in _nodes)
                          n.copyWith(selected: n.id == node.id),
                      ];
                      _activeNodeId = node.id;
                      _emitNodes(next);
                    }
                  : null,
              customSemanticsActions: actions,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
    }

    return out;
  }
}

class _BuiSocketInlineEditor extends StatefulWidget {
  const _BuiSocketInlineEditor({
    required this.initialText,
    required this.zoom,
    required this.onCommit,
    required this.onCancel,
  });

  final String initialText;
  final double zoom;
  final ValueChanged<String> onCommit;
  final VoidCallback onCancel;

  @override
  State<_BuiSocketInlineEditor> createState() => _BuiSocketInlineEditorState();
}

class _BuiSocketInlineEditorState extends State<_BuiSocketInlineEditor> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  BuiScopeController? _scope;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initialText.length,
    );
    _focusNode = FocusNode(onKeyEvent: _handleKey)..addListener(_onFocus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_done) _focusNode.requestFocus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scope == null) {
      _scope = BuiScope.read(context);
      _scope!.beginInlineEdit();
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _focusNode.dispose();
    _controller.dispose();
    _scope?.endInlineEdit();
    super.dispose();
  }

  void _onFocus() {
    if (!_focusNode.hasFocus && !_done) {
      _commit();
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _cancel();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _commit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _commit() {
    if (_done) return;
    _done = true;
    widget.onCommit(_controller.text);
  }

  void _cancel() {
    if (_done) return;
    _done = true;
    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context).withTextScale(widget.zoom);
    final style = BuiTypography.style(
      metrics: metrics,
      color: theme.textfield.textSelected,
    );

    return CustomPaint(
      painter: _BuiSocketEditorBoxPainter(theme: theme, metrics: metrics),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.0 * metrics.scale),
        child: Center(
          child: EditableText(
            controller: _controller,
            focusNode: _focusNode,
            style: style,
            cursorColor: theme.cursor,
            backgroundCursorColor: theme.textfield.innerSelected,
            selectionColor: theme.selection,
            maxLines: 1,
            onSubmitted: (_) => _commit(),
          ),
        ),
      ),
    );
  }
}

class _BuiSocketEditorBoxPainter extends CustomPainter {
  const _BuiSocketEditorBoxPainter({
    required this.theme,
    required this.metrics,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      Offset.zero & size,
      wcol: theme.textfield,
      theme: theme,
      metrics: metrics,
      state: BuiWidgetState.selected | BuiWidgetState.suppressBottomEmboss,
      corners: BuiCorners.all,
      roundnessOverride: 0.2,
    );
  }

  @override
  bool shouldRepaint(_BuiSocketEditorBoxPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.metrics != metrics;
}
