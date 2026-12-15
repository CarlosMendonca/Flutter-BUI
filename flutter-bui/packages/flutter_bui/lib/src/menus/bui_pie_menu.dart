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

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';

/// Blender's exact 8 radial pie slice directions (`kit_menus.c`).
enum BuiPieDirection {
  /// Slot 0: West `(-1, 0)` — shortcut `1`.
  west,

  /// Slot 1: East `(+1, 0)` — shortcut `2`.
  east,

  /// Slot 2: South `(0, +1)` — shortcut `3`.
  south,

  /// Slot 3: North `(0, -1)` — shortcut `4`.
  north,

  /// Slot 4: North-West `(-√½, -√½)` — shortcut `5`.
  northWest,

  /// Slot 5: North-East `(+√½, -√½)` — shortcut `6`.
  northEast,

  /// Slot 6: South-West `(-√½, +√½)` — shortcut `7`.
  southWest,

  /// Slot 7: South-East `(+√½, +√½)` — shortcut `8`.
  southEast;

  static const double _invSqrt2 = 0.7071067811865475;

  /// Unit direction vector in Flutter screen coordinates (`+X` right, `+Y` down).
  Offset get unitVector => switch (this) {
    BuiPieDirection.west => const Offset(-1.0, 0.0),
    BuiPieDirection.east => const Offset(1.0, 0.0),
    BuiPieDirection.south => const Offset(0.0, 1.0),
    BuiPieDirection.north => const Offset(0.0, -1.0),
    BuiPieDirection.northWest => const Offset(-_invSqrt2, -_invSqrt2),
    BuiPieDirection.northEast => const Offset(_invSqrt2, -_invSqrt2),
    BuiPieDirection.southWest => const Offset(-_invSqrt2, _invSqrt2),
    BuiPieDirection.southEast => const Offset(_invSqrt2, _invSqrt2),
  };
}

/// Describes one radial slice inside a [BuiPieMenu].
@immutable
class BuiPieItem {
  const BuiPieItem({
    required this.label,
    this.onSelected,
    this.icon,
    this.direction,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onSelected;
  final Object? icon;

  /// Optional explicit radial slot. When `null`, items fill sequential slots
  /// `0..7` in [BuiPieDirection.values] order (`W, E, S, N, NW, NE, SW, SE`).
  final BuiPieDirection? direction;
  final bool enabled;
}

/// Handle returned by [BuiPieMenu.show] to observe or dismiss an open pie menu.
class BuiPieMenuController {
  BuiPieMenuController._();

  final Completer<void> _closedCompleter = Completer<void>();
  _BuiPieMenuOverlayState? _state;
  VoidCallback? _disposeEntry;
  bool _isOpen = true;

  bool get isOpen => _isOpen;
  Future<void> get closed => _closedCompleter.future;

  /// Currently highlighted radial slot (`0..7`), or `-1` when in the dead-zone.
  int get activeSlot => _state?._activeSlot ?? -1;

  /// Updates the cursor position in global coordinates (used by tests or triggers).
  void updateCursorGlobal(Offset globalPosition) {
    _state?._updateCursorGlobal(globalPosition);
  }

  void dismiss() {
    if (!_isOpen) return;
    _isOpen = false;
    _disposeEntry?.call();
    _disposeEntry = null;
    _state = null;
    if (!_closedCompleter.isCompleted) {
      _closedCompleter.complete();
    }
  }
}

List<BuiPieItem?> _assignPieSlots(List<BuiPieItem?> items) {
  final slots = List<BuiPieItem?>.filled(8, null);
  final unassigned = <BuiPieItem>[];
  for (var i = 0; i < items.length && i < 8; i++) {
    final item = items[i];
    if (item == null) continue;
    if (item.direction != null) {
      slots[item.direction!.index] = item;
    } else {
      unassigned.add(item);
    }
  }
  var nextIdx = 0;
  for (var i = 0; i < items.length && i < 8; i++) {
    final item = items[i];
    if (item == null) {
      // Preserve explicit null holes in positional lists when slot is free.
      if (nextIdx < 8 && slots[nextIdx] == null) {
        nextIdx++;
      }
      continue;
    }
    if (item.direction != null) continue;
    while (nextIdx < 8 && slots[nextIdx] != null) {
      nextIdx++;
    }
    if (nextIdx < 8) {
      slots[nextIdx++] = item;
    }
  }
  return slots;
}

// Clockwise ring order starting from North (`3`):
// `[N(3), NE(5), E(1), SE(7), S(2), SW(6), W(0), NW(4)]`
const List<int> _kClockwiseSlots = <int>[3, 5, 1, 7, 2, 6, 0, 4];
const List<int> _kSlotToRingPos = <int>[6, 2, 4, 0, 7, 1, 5, 3];

int _resolvePieActiveSlot({
  required Offset origin,
  required Offset cursor,
  required double deadZone,
  required List<BuiPieItem?> slots,
  required List<Rect?> pillRects,
}) {
  // Direct pill hover takes priority outside the center dead-zone.
  final delta = cursor - origin;
  final dist = delta.distance;
  if (dist < deadZone) return -1;

  for (var i = 0; i < 8; i++) {
    final item = slots[i];
    final rect = pillRects[i];
    if (item != null && item.enabled && rect != null && rect.contains(cursor)) {
      return i;
    }
  }

  final dir = delta / dist;
  for (var i = 0; i < 8; i++) {
    final item = slots[i];
    if (item == null || !item.enabled) continue;
    final vec = BuiPieDirection.values[i].unitVector;
    final dSelf = dir.dx * vec.dx + dir.dy * vec.dy;
    if (dSelf < 0.70710678) continue;

    final r = _kSlotToRingPos[i];
    final adjCcw1 = _kClockwiseSlots[(r + 7) & 7];
    final adjCw1 = _kClockwiseSlots[(r + 1) & 7];
    final adjCcw2 = _kClockwiseSlots[(r + 6) & 7];
    final adjCw2 = _kClockwiseSlots[(r + 2) & 7];

    var beatsNeighbors = true;
    for (final n in <int>[adjCcw1, adjCw1]) {
      if (slots[n] != null && slots[n]!.enabled) {
        final nv = BuiPieDirection.values[n].unitVector;
        if (dir.dx * nv.dx + dir.dy * nv.dy > dSelf) {
          beatsNeighbors = false;
          break;
        }
      }
    }
    if (!beatsNeighbors) continue;

    if (slots[adjCcw1] == null &&
        slots[adjCcw2] != null &&
        slots[adjCcw2]!.enabled) {
      final nv = BuiPieDirection.values[adjCcw2].unitVector;
      if (dir.dx * nv.dx + dir.dy * nv.dy > dSelf) continue;
    }
    if (slots[adjCw1] == null &&
        slots[adjCw2] != null &&
        slots[adjCw2]!.enabled) {
      final nv = BuiPieDirection.values[adjCw2].unitVector;
      if (dir.dx * nv.dx + dir.dy * nv.dy > dSelf) continue;
    }
    return i;
  }

  // Fallback for sparse pie menus (e.g. only 2 or 4 items): pick closest enabled
  // slice within 90° (`dot > 0.25`).
  var bestSlot = -1;
  var bestDot = 0.25;
  for (var i = 0; i < 8; i++) {
    final item = slots[i];
    if (item == null || !item.enabled) continue;
    final vec = BuiPieDirection.values[i].unitVector;
    final dot = dir.dx * vec.dx + dir.dy * vec.dy;
    if (dot > bestDot) {
      bestDot = dot;
      bestSlot = i;
    }
  }
  return bestSlot;
}

List<Rect?> _computePiePillRects({
  required Offset origin,
  required List<BuiPieItem?> slots,
  required BuiMetrics metrics,
}) {
  final radius = metrics.pieRadius;
  final pillH = (1.5 * metrics.unit).roundToDouble();
  final minLabelW = 3.0 * metrics.unit;
  final out = List<Rect?>.filled(8, null);

  for (var i = 0; i < 8; i++) {
    final item = slots[i];
    if (item == null) continue;
    final textW = BuiTypography.measureWidth(item.label, metrics: metrics);
    final iconW = item.icon != null
        ? (metrics.iconSize + 4.0 * metrics.scale)
        : 0.0;
    final numW = 14.0 * metrics.scale;
    final pillW =
        (math.max(textW + iconW + numW, minLabelW) + 1.35 * metrics.unit)
            .roundToDouble();

    final dir = BuiPieDirection.values[i];
    final vec = dir.unitVector;
    final anchor = origin + vec * radius;

    double cx;
    double cy;
    if (vec.dx < -0.2) {
      cx = anchor.dx - pillW * 0.5;
    } else if (vec.dx > 0.2) {
      cx = anchor.dx + pillW * 0.5;
    } else {
      cx = anchor.dx;
    }

    if (vec.dy < -0.8) {
      cy = anchor.dy - pillH * 0.5;
    } else if (vec.dy > 0.8) {
      cy = anchor.dy + pillH * 0.5;
    } else if (vec.dy < -0.2) {
      cy = anchor.dy - pillH * 0.5;
    } else if (vec.dy > 0.2) {
      cy = anchor.dy + pillH * 0.5;
    } else {
      cy = anchor.dy;
    }

    out[i] = Rect.fromCenter(
      center: Offset(cx.roundToDouble(), cy.roundToDouble()),
      width: pillW,
      height: pillH,
    );
  }
  return out;
}

/// Radial 8-slice Blender pie menu (`BK_pie_menu` in `kit_menus.c`).
///
/// Use [BuiPieMenu.show] for imperative invocation or [BuiPieMenuTrigger] to
/// bind a hotkey (such as `Q`) supporting both press-hold-flick-release and
/// tap-to-open + click / `1`–`8` number key selection.
class BuiPieMenu extends StatelessWidget {
  const BuiPieMenu({
    super.key,
    required this.items,
    this.title,
    this.activeSlot = -1,
    this.cursorOffset,
    this.onSelectSlot,
  });

  final List<BuiPieItem?> items;
  final String? title;
  final int activeSlot;
  final Offset? cursorOffset;
  final ValueChanged<int>? onSelectSlot;

  /// Opens a modal radial [BuiPieMenu] centered at [origin] in global coordinates.
  static BuiPieMenuController show({
    required BuildContext context,
    required Offset origin,
    required List<BuiPieItem?> items,
    String? title,
    LogicalKeyboardKey? holdKey,
    VoidCallback? onClosed,
  }) {
    final controller = BuiPieMenuController._();
    final overlay =
        Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
    if (overlay == null) {
      controller.dismiss();
      onClosed?.call();
      return controller;
    }

    final scope = BuiScope.read(context);
    late final OverlayEntry overlayEntry;
    late final BuiPopupEntry popupEntry;

    var cleanedUp = false;
    void cleanup() {
      if (cleanedUp) return;
      cleanedUp = true;
      scope.removePopup(popupEntry);
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
      overlayEntry.dispose();
      onClosed?.call();
    }

    popupEntry = BuiPopupEntry(
      dismiss: controller.dismiss,
      containsGlobalPoint: (Offset pt) =>
          controller._state?._containsGlobalPoint(pt) ?? false,
    );
    controller._disposeEntry = cleanup;

    overlayEntry = OverlayEntry(
      builder: (BuildContext overlayContext) {
        return _BuiPieMenuOverlay(
          controller: controller,
          scope: scope,
          originGlobal: origin,
          items: items,
          title: title,
          holdKey: holdKey,
        );
      },
    );

    scope.pushPopup(popupEntry);
    overlay.insert(overlayEntry);
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final slots = _assignPieSlots(items);
    final extent = (metrics.pieRadius + metrics.unit * 5.0) * 2.0;

    return SizedBox(
      width: extent,
      height: extent,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final center = Offset(
            constraints.maxWidth * 0.5,
            constraints.maxHeight * 0.5,
          );
          final pillRects = _computePiePillRects(
            origin: center,
            slots: slots,
            metrics: metrics,
          );
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: ListenableBuilder(
                  listenable: BuiIconCache.instance,
                  builder: (BuildContext context, _) {
                    return CustomPaint(
                      painter: _BuiPieMenuPainter(
                        origin: center,
                        cursor: cursorOffset ?? center,
                        slots: slots,
                        pillRects: pillRects,
                        activeSlot: activeSlot,
                        title: title,
                        theme: theme,
                        metrics: metrics,
                      ),
                    );
                  },
                ),
              ),
              for (var i = 0; i < 8; i++)
                if (slots[i] != null && pillRects[i] != null)
                  Positioned.fromRect(
                    rect: pillRects[i]!,
                    child: Semantics(
                      button: true,
                      enabled: slots[i]!.enabled,
                      selected: i == activeSlot,
                      label: '${i + 1}: ${slots[i]!.label}',
                      onTap: slots[i]!.enabled
                          ? () {
                              slots[i]!.onSelected?.call();
                              onSelectSlot?.call(i);
                            }
                          : null,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: slots[i]!.enabled
                            ? () {
                                slots[i]!.onSelected?.call();
                                onSelectSlot?.call(i);
                              }
                            : null,
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// Wraps [child] so pressing [triggerKey] (default `Q`) opens a [BuiPieMenu]
/// at the current cursor position with full support for both:
/// 1. **Press-hold-flick-release**: hold `Q`, move mouse toward a slice, release
///    `Q` to immediately activate that slice!
/// 2. **Tap-to-open**: tap `Q` without flicking to leave the pie menu open, then
///    click a slice or press `1`–`8`!
class BuiPieMenuTrigger extends StatefulWidget {
  const BuiPieMenuTrigger({
    super.key,
    this.triggerKey = LogicalKeyboardKey.keyQ,
    this.title,
    required this.items,
    this.enabled = true,
    required this.child,
  });

  final LogicalKeyboardKey triggerKey;
  final String? title;
  final List<BuiPieItem?> items;
  final bool enabled;
  final Widget child;

  @override
  State<BuiPieMenuTrigger> createState() => _BuiPieMenuTriggerState();
}

class _BuiPieMenuTriggerState extends State<BuiPieMenuTrigger> {
  BuiPieMenuController? _pieController;
  Offset? _lastCursorGlobal;
  bool _disposing = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleGlobalTriggerKey);
  }

  @override
  void dispose() {
    _disposing = true;
    HardwareKeyboard.instance.removeHandler(_handleGlobalTriggerKey);
    final ctrl = _pieController;
    _pieController = null;
    ctrl?.dismiss();
    super.dispose();
  }

  Offset _resolveOriginGlobal() {
    if (_lastCursorGlobal != null) return _lastCursorGlobal!;
    final ro = context.findRenderObject();
    if (ro is RenderBox && ro.hasSize) {
      return ro.localToGlobal(ro.size.center(Offset.zero));
    }
    return const Offset(200.0, 200.0);
  }

  bool _handleGlobalTriggerKey(KeyEvent event) {
    if (!mounted || !widget.enabled) return false;
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey != widget.triggerKey) return false;
    if (_pieController?.isOpen ?? false) return false;

    final scope = BuiScope.read(context);
    if (scope.activeInlineEditorCount > 0 || scope.hasOpenPopups) {
      return false;
    }

    final hw = HardwareKeyboard.instance;
    if (hw.isControlPressed || hw.isMetaPressed || hw.isAltPressed) {
      return false;
    }

    _openPie(holdKey: widget.triggerKey);
    return true;
  }

  void _openPie({LogicalKeyboardKey? holdKey}) {
    if (!widget.enabled || (_pieController?.isOpen ?? false)) return;
    final origin = _resolveOriginGlobal();
    final ctrl = BuiPieMenu.show(
      context: context,
      origin: origin,
      items: widget.items,
      title: widget.title,
      holdKey: holdKey,
      onClosed: () {
        if (!_disposing && mounted) {
          setState(() => _pieController = null);
        } else {
          _pieController = null;
        }
      },
    );
    setState(() => _pieController = ctrl);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      hitTestBehavior: HitTestBehavior.translucent,
      onHover: (PointerHoverEvent ev) {
        _lastCursorGlobal = ev.position;
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (PointerDownEvent ev) {
          _lastCursorGlobal = ev.position;
        },
        onPointerMove: (PointerMoveEvent ev) {
          _lastCursorGlobal = ev.position;
          if (_pieController?.isOpen ?? false) {
            _pieController!.updateCursorGlobal(ev.position);
          }
        },
        child: widget.child,
      ),
    );
  }
}

class _BuiPieMenuOverlay extends StatefulWidget {
  const _BuiPieMenuOverlay({
    required this.controller,
    required this.scope,
    required this.originGlobal,
    required this.items,
    required this.title,
    required this.holdKey,
  });

  final BuiPieMenuController controller;
  final BuiScopeController scope;
  final Offset originGlobal;
  final List<BuiPieItem?> items;
  final String? title;
  final LogicalKeyboardKey? holdKey;

  @override
  State<_BuiPieMenuOverlay> createState() => _BuiPieMenuOverlayState();
}

class _BuiPieMenuOverlayState extends State<_BuiPieMenuOverlay> {
  final GlobalKey _stackKey = GlobalKey();
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiPieMenuOverlay');

  late List<BuiPieItem?> _slots;
  late Offset _cursorGlobal;
  int _activeSlot = -1;
  List<Rect?> _pillRectsOverlay = List<Rect?>.filled(8, null);

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
    _slots = _assignPieSlots(widget.items);
    _cursorGlobal = widget.originGlobal;
    HardwareKeyboard.instance.addHandler(_handleHardwareKey);
  }

  @override
  void didUpdateWidget(_BuiPieMenuOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items != oldWidget.items) {
      _slots = _assignPieSlots(widget.items);
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleHardwareKey);
    if (identical(widget.controller._state, this)) {
      widget.controller._state = null;
    }
    _focusNode.dispose();
    super.dispose();
  }

  Offset _globalToOverlay(Offset globalPoint) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return globalPoint;
    return box.globalToLocal(globalPoint);
  }

  bool _containsGlobalPoint(Offset globalPoint) {
    final local = _globalToOverlay(globalPoint);
    final originLocal = _globalToOverlay(widget.originGlobal);
    if ((local - originLocal).distance <=
        widget.scope.metrics.pieRadius + widget.scope.metrics.unit * 2.0) {
      return true;
    }
    for (final r in _pillRectsOverlay) {
      if (r != null && r.contains(local)) return true;
    }
    return false;
  }

  void _updateCursorGlobal(Offset globalPoint) {
    if (!mounted) return;
    final originLocal = _globalToOverlay(widget.originGlobal);
    final cursorLocal = _globalToOverlay(globalPoint);
    final pillRects = _computePiePillRects(
      origin: originLocal,
      slots: _slots,
      metrics: widget.scope.metrics,
    );
    final nextSlot = _resolvePieActiveSlot(
      origin: originLocal,
      cursor: cursorLocal,
      deadZone: widget.scope.metrics.pieDeadZone,
      slots: _slots,
      pillRects: pillRects,
    );
    setState(() {
      _cursorGlobal = globalPoint;
      _pillRectsOverlay = pillRects;
      _activeSlot = nextSlot;
    });
  }

  void _selectSlot(int slotIndex) {
    if (slotIndex < 0 || slotIndex >= 8) return;
    final item = _slots[slotIndex];
    if (item == null || !item.enabled) return;
    widget.controller.dismiss();
    item.onSelected?.call();
  }

  static int _digitSlotFromKey(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      return 0;
    }
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) {
      return 1;
    }
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) {
      return 2;
    }
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) {
      return 3;
    }
    if (key == LogicalKeyboardKey.digit5 || key == LogicalKeyboardKey.numpad5) {
      return 4;
    }
    if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6) {
      return 5;
    }
    if (key == LogicalKeyboardKey.digit7 || key == LogicalKeyboardKey.numpad7) {
      return 6;
    }
    if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8) {
      return 7;
    }
    return -1;
  }

  bool _handleHardwareKey(KeyEvent event) {
    if (!mounted || !widget.controller.isOpen) return false;
    if (event is KeyUpEvent &&
        widget.holdKey != null &&
        event.logicalKey == widget.holdKey) {
      // Press-hold-flick-release: if flicked outside dead-zone onto an active
      // slice, releasing the trigger key commits immediately! Otherwise keep
      // the pie menu open for tap-to-open click or 1-8 selection.
      if (_activeSlot >= 0 &&
          _slots[_activeSlot] != null &&
          _slots[_activeSlot]!.enabled) {
        _selectSlot(_activeSlot);
        return true;
      }
      return false;
    }
    return false;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      widget.controller.dismiss();
      return KeyEventResult.handled;
    }

    final digitSlot = _digitSlotFromKey(key);
    if (digitSlot >= 0) {
      if (_slots[digitSlot] != null && _slots[digitSlot]!.enabled) {
        _selectSlot(digitSlot);
      }
      return KeyEventResult.handled;
    }

    if ((key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter ||
            key == LogicalKeyboardKey.space) &&
        _activeSlot >= 0) {
      _selectSlot(_activeSlot);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.scope.theme;
    final metrics = widget.scope.metrics;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final maxW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 1920.0;
          final maxH = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 1080.0;

          final box =
              _stackKey.currentContext?.findRenderObject() as RenderBox?;
          final rawOrigin = box != null && box.hasSize
              ? box.globalToLocal(widget.originGlobal)
              : widget.originGlobal;
          final margin = metrics.pieRadius + metrics.unit * 2.2;
          final origin = Offset(
            rawOrigin.dx.clamp(
              math.min(margin, maxW * 0.5),
              math.max(margin, maxW - margin),
            ),
            rawOrigin.dy.clamp(
              math.min(margin, maxH * 0.5),
              math.max(margin, maxH - margin),
            ),
          );
          final cursorLocal = box != null && box.hasSize
              ? box.globalToLocal(_cursorGlobal)
              : _cursorGlobal;

          final pillRects = _computePiePillRects(
            origin: origin,
            slots: _slots,
            metrics: metrics,
          );
          _pillRectsOverlay = pillRects;

          return Semantics(
            namesRoute: true,
            scopesRoute: true,
            explicitChildNodes: true,
            label: widget.title ?? 'Pie menu',
            child: MouseRegion(
              onHover: (PointerHoverEvent ev) =>
                  _updateCursorGlobal(ev.position),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerMove: (PointerMoveEvent ev) =>
                    _updateCursorGlobal(ev.position),
                onPointerDown: (PointerDownEvent ev) {
                  if (ev.buttons == kSecondaryMouseButton) {
                    widget.controller.dismiss();
                    return;
                  }
                  _updateCursorGlobal(ev.position);
                },
                onPointerUp: (PointerUpEvent ev) {
                  _updateCursorGlobal(ev.position);
                  if (_activeSlot >= 0) {
                    _selectSlot(_activeSlot);
                  } else {
                    final dist = (cursorLocal - origin).distance;
                    if (dist > metrics.pieRadius + metrics.unit * 2.0) {
                      widget.controller.dismiss();
                    }
                  }
                },
                child: Stack(
                  key: _stackKey,
                  fit: StackFit.expand,
                  children: <Widget>[
                    Positioned.fill(
                      child: ListenableBuilder(
                        listenable: BuiIconCache.instance,
                        builder: (BuildContext context, _) {
                          return CustomPaint(
                            painter: _BuiPieMenuPainter(
                              origin: origin,
                              cursor: cursorLocal,
                              slots: _slots,
                              pillRects: pillRects,
                              activeSlot: _activeSlot,
                              title: widget.title,
                              theme: theme,
                              metrics: metrics,
                            ),
                          );
                        },
                      ),
                    ),
                    for (var i = 0; i < 8; i++)
                      if (_slots[i] != null && pillRects[i] != null)
                        Positioned.fromRect(
                          rect: pillRects[i]!,
                          child: Semantics(
                            button: true,
                            enabled: _slots[i]!.enabled,
                            selected: i == _activeSlot,
                            label: '${i + 1}: ${_slots[i]!.label}',
                            onTap: _slots[i]!.enabled
                                ? () => _selectSlot(i)
                                : null,
                            child: const SizedBox.expand(),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BuiPieMenuPainter extends CustomPainter {
  const _BuiPieMenuPainter({
    required this.origin,
    required this.cursor,
    required this.slots,
    required this.pillRects,
    required this.activeSlot,
    required this.title,
    required this.theme,
    required this.metrics,
  });

  final Offset origin;
  final Offset cursor;
  final List<BuiPieItem?> slots;
  final List<Rect?> pillRects;
  final int activeSlot;
  final String? title;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = metrics.scale;
    final rIn = metrics.pieDeadZone;
    final rOut = 19.0 * scale;

    // 1. Optional title badge above North slot (or above center ring).
    if (title != null && title!.isNotEmpty) {
      final titleW =
          BuiTypography.measureWidth(title!, metrics: metrics, bold: true) +
          metrics.padX * 2.4;
      final titleH = (1.15 * metrics.unit).roundToDouble();
      final northBottom =
          pillRects[BuiPieDirection.north.index]?.top ??
          (origin.dy - rOut - 8.0 * scale);
      final titleRect = Rect.fromCenter(
        center: Offset(origin.dx, northBottom - titleH * 0.7),
        width: titleW,
        height: titleH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(titleRect, Radius.circular(titleH * 0.5)),
        Paint()..color = const Color(0xAA181818),
      );
      BuiTypography.paintText(
        canvas,
        title!,
        titleRect,
        metrics: metrics,
        color: theme.textHi,
        align: TextAlign.center,
        bold: true,
        shadow: true,
      );
    }

    // 2. Central ring (`rIn = pieDeadZone`, `rOut = 19 * scale`) + wedge pointer.
    final ringPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: origin, radius: rOut))
      ..addOval(Rect.fromCircle(center: origin, radius: rIn));

    BuiWidgetPainter.paintPopupShadow(
      canvas,
      Rect.fromCircle(center: origin, radius: rOut),
      radius: rOut,
      theme: theme,
      metrics: metrics,
    );
    canvas.drawPath(ringPath, Paint()..color = theme.pieMenu.inner);

    final delta = cursor - origin;
    final dist = delta.distance;
    if (activeSlot >= 0) {
      final dirVec = BuiPieDirection.values[activeSlot].unitVector;
      final centerAngle = math.atan2(dirVec.dy, dirVec.dx);
      final hasDiagonals =
          slots[4] != null ||
          slots[5] != null ||
          slots[6] != null ||
          slots[7] != null;
      final sweep = hasDiagonals ? (math.pi / 4.0) : (math.pi / 2.0);
      final wedge = Path()
        ..arcTo(
          Rect.fromCircle(center: origin, radius: rOut),
          centerAngle - sweep * 0.5,
          sweep,
          true,
        )
        ..arcTo(
          Rect.fromCircle(center: origin, radius: rIn),
          centerAngle + sweep * 0.5,
          -sweep,
          false,
        )
        ..close();
      canvas.drawPath(wedge, Paint()..color = theme.pieMenu.innerSelected);
    }

    final ringStroke = Paint()
      ..color = theme.pieMenu.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = metrics.px;
    canvas.drawCircle(origin, rOut, ringStroke);
    canvas.drawCircle(origin, rIn, ringStroke);

    // Directional cursor dot on/inside the ring.
    if (dist > 1.0) {
      final clampedDist = dist.clamp(0.0, rOut + 6.0 * scale);
      final dotPos = origin + (delta / dist) * clampedDist;
      canvas.drawCircle(
        dotPos,
        3.2 * scale,
        Paint()..color = theme.pieMenu.textSelected,
      );
      canvas.drawCircle(
        dotPos,
        3.2 * scale,
        Paint()
          ..color = const Color(0x99000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = metrics.px,
      );
    }

    // 3. Up to 8 radial slice pills.
    for (var i = 0; i < 8; i++) {
      final item = slots[i];
      final rect = pillRects[i];
      if (item == null || rect == null) continue;

      final isSel = i == activeSlot && item.enabled;
      var state = isSel ? BuiWidgetState.selected : BuiWidgetState.none;
      if (!item.enabled) state |= BuiWidgetState.disabled;

      final rad = 0.45 * metrics.unit;
      BuiWidgetPainter.paintPopupShadow(
        canvas,
        rect,
        radius: rad,
        theme: theme,
        metrics: metrics,
      );
      final colors = BuiWidgetPainter.paintWidgetBase(
        canvas,
        rect,
        wcol: theme.pieMenu,
        theme: theme,
        metrics: metrics,
        state: state,
        roundnessOverride: 0.45,
      );

      // Shortcut number `1`–`8` on the left edge of the pill.
      final numW = 14.0 * scale;
      final numLeft = rect.left + metrics.padX * 0.85;
      BuiTypography.paintText(
        canvas,
        '${i + 1}',
        Rect.fromLTWH(numLeft, rect.top, numW, rect.height),
        metrics: metrics,
        color: colors.text.withValues(alpha: colors.text.a * 0.55),
      );

      var contentLeft = numLeft + numW + 2.0 * scale;
      final iconData = resolveBuiIcon(item.icon);
      if (iconData != null) {
        BuiIconPainter.paint(
          canvas,
          icon: iconData,
          center: Offset(contentLeft + metrics.iconSize * 0.5, rect.center.dy),
          size: metrics.iconSize,
          themeTextColor: colors.text,
          opacity: item.enabled ? 1.0 : 0.5,
        );
        contentLeft += metrics.iconSize + 5.0 * scale;
      }

      final contentRight = rect.right - metrics.padX;
      if (contentRight > contentLeft) {
        BuiTypography.paintText(
          canvas,
          item.label,
          Rect.fromLTWH(
            contentLeft,
            rect.top,
            contentRight - contentLeft,
            rect.height,
          ),
          metrics: metrics,
          color: colors.text,
          align: iconData == null ? TextAlign.center : TextAlign.left,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BuiPieMenuPainter oldDelegate) =>
      oldDelegate.origin != origin ||
      oldDelegate.cursor != cursor ||
      oldDelegate.slots != slots ||
      oldDelegate.activeSlot != activeSlot ||
      oldDelegate.title != title ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
