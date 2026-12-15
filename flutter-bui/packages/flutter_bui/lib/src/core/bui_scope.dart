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
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../search/bui_string_search.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_hover_registry.dart';
import 'bui_metrics.dart';
import 'bui_pointer_sweep_arena.dart';
import 'bui_undo_stack.dart';
import 'pointer_lock/bui_pointer_lock_delegate.dart';

/// Keyboard focus traversal behavior (`BuiScope.focusMode`).
enum BuiFocusMode {
  /// Default Blender desktop behavior: `Tab` cycles editable text/number fields;
  /// hover shortcuts handle controls without focus rings.
  blenderClassic,

  /// Full keyboard & screen-reader accessibility mode (auto-enabled when OS
  /// `MediaQuery.accessibleNavigationOf` is active): every interactive widget
  /// participates in `FocusTraversalGroup` with visible `#4772b3` focus rings.
  fullAccessible,
}

/// Touch adaptation configuration (`PointerDeviceKind.touch`).
@immutable
class BuiTouchConfig {
  const BuiTouchConfig({
    this.expandHitTargetsOnTouch = true,
    this.minTouchHitExtent = 36.0,
    this.longPressContextMenu = true,
  });

  final bool expandHitTargetsOnTouch;
  final double minTouchHitExtent;
  final bool longPressContextMenu;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiTouchConfig &&
          other.expandHitTargetsOnTouch == expandHitTargetsOnTouch &&
          other.minTouchHitExtent == minTouchHitExtent &&
          other.longPressContextMenu == longPressContextMenu);

  @override
  int get hashCode => Object.hash(
    expandHitTargetsOnTouch,
    minTouchHitExtent,
    longPressContextMenu,
  );
}

/// Handle representing an open floating popup (`BuiMenu`, `BuiPopover`,
/// `BuiColorPicker`, `BuiPieMenu`) in `BuiScope`'s LIFO popup stack.
class BuiPopupEntry {
  BuiPopupEntry({required this.dismiss, required this.containsGlobalPoint});

  final VoidCallback dismiss;
  final bool Function(Offset globalPoint) containsGlobalPoint;
}

/// Root coordinator for a Blender UI subtree (`BKContext` in `kit_core.c`).
///
/// Provides:
/// - Active [BuiThemeData] (`dark` / `light` / custom) & [BuiMetrics] (`scale`)
/// - 128-entry coalescing [BuiUndoStack] (`Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y`)
/// - [BuiHoverRegistry] (hover-first `Ctrl+C`/`V`, `Backspace`, `-`, `Ctrl+Wheel`)
/// - [BuiPointerSweepArena] (`2px` drag-toggle sweep & vertical multi-drag)
/// - [BuiPointerLockDelegate] (`dart:ffi` edge-wrap & slider release warp)
/// - LIFO popup dismissal stack (consuming outside clicks cleanly)
/// - Modal `RepaintBoundary` Eyedropper pixel sampler (for `BuiColorPicker`)
/// - Delayed `0.5s` Blender tooltip & right-click `Copy / Paste / Reset` menu.
class BuiScope extends StatefulWidget {
  const BuiScope({
    super.key,
    this.theme,
    this.scale = 1.0,
    this.focusMode = BuiFocusMode.blenderClassic,
    this.touchConfig = const BuiTouchConfig(),
    this.animationsEnabled = true,
    this.undoStack,
    this.pointerLockDelegate,
    this.recentSearchCache,
    required this.child,
  });

  final BuiThemeData? theme;
  final double scale;
  final BuiFocusMode focusMode;
  final BuiTouchConfig touchConfig;
  final bool animationsEnabled;
  final BuiUndoStack? undoStack;
  final BuiPointerLockDelegate? pointerLockDelegate;
  final BuiRecentSearchCache? recentSearchCache;
  final Widget child;

  /// Accesses the nearest [BuiScopeController] (subscribing to theme/scale/mode changes).
  static BuiScopeController of(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<_BuiScopeInherited>();
    if (inherited != null) {
      return inherited.controller;
    }
    return _BuiFallbackScopeController.instance;
  }

  /// Reads the nearest [BuiScopeController] without registering a rebuild dependency.
  static BuiScopeController read(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<_BuiScopeInherited>();
    final widget = element?.widget;
    if (widget is _BuiScopeInherited) {
      return widget.controller;
    }
    return _BuiFallbackScopeController.instance;
  }

  static BuiThemeData themeOf(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<_BuiScopeInherited>();
    final baseTheme = inherited?.theme ?? BuiThemeData.dark();
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    return highContrast ? baseTheme.withHighContrast() : baseTheme;
  }

  static BuiMetrics metricsOf(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<_BuiScopeInherited>();
    return inherited?.metrics ?? BuiMetrics();
  }

  static BuiFocusMode effectiveFocusModeOf(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<_BuiScopeInherited>();
    final configured = inherited?.focusMode ?? BuiFocusMode.blenderClassic;
    if (configured == BuiFocusMode.fullAccessible) {
      return BuiFocusMode.fullAccessible;
    }
    final a11yNav = MediaQuery.maybeAccessibleNavigationOf(context) ?? false;
    return a11yNav ? BuiFocusMode.fullAccessible : BuiFocusMode.blenderClassic;
  }

  static bool animationsEnabledOf(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<_BuiScopeInherited>();
    final scopeEnabled = inherited?.animationsEnabled ?? true;
    final osDisable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return scopeEnabled && !osDisable;
  }

  @override
  State<BuiScope> createState() => _BuiScopeState();
}

/// Imperative controller exposed by `BuiScope.of(context)` / `BuiScope.read(context)`.
abstract class BuiScopeController {
  /// Currently active Blender UI theme for this scope.
  BuiThemeData get theme;

  /// Computed DPI and unit layout metrics for this scope.
  BuiMetrics get metrics;

  /// Configured keyboard focus mode (`blenderClassic` vs. `fullAccessible`).
  BuiFocusMode get focusMode;

  /// Touch target and long-press adaptation settings for this scope.
  BuiTouchConfig get touchConfig;

  /// Whether motion and transition animations are enabled in this scope.
  bool get animationsEnabled;

  /// Shared 128-entry coalescing undo/redo history stack.
  BuiUndoStack get undoStack;

  /// Registry tracking the currently hovered value target for hover shortcuts.
  BuiHoverRegistry get hoverRegistry;

  /// Coordinator for drag-toggle sweeps and vertical multi-number scrubbing.
  BuiPointerSweepArena get sweepArena;

  /// Platform cursor query/warp delegate used during continuous scrubbing.
  BuiPointerLockDelegate get pointerLockDelegate;

  /// LRU cache of recent search queries shared across search fields.
  BuiRecentSearchCache get recentSearchCache;

  /// Whether the modal root-snapshot color eyedropper is currently active.
  bool get isEyedropperActive;

  /// Whether one or more floating popups are currently open in the LIFO stack.
  bool get hasOpenPopups;

  /// Replaces the active theme with [nextTheme] and notifies dependents.
  void setTheme(BuiThemeData nextTheme);

  /// Switches to a built-in theme preset by [presetName], returning `true` if matched.
  bool setThemeByName(String presetName);

  /// Updates the UI DPI scale factor to [nextScale] and recomputes [metrics].
  void setScale(double nextScale);

  /// Updates the scope's keyboard [focusMode].
  void setFocusMode(BuiFocusMode nextMode);

  /// Enables or disables animations within this scope.
  void setAnimationsEnabled(bool enabled);

  /// Number of inline `EditableText` controls currently owning keyboard input.
  int get activeInlineEditorCount;

  /// Increments [activeInlineEditorCount] so global hover shortcuts pause while typing.
  void beginInlineEdit();

  /// Decrements [activeInlineEditorCount] after an inline editor closes.
  void endInlineEdit();

  /// Pushes a floating popup [entry] onto the top of the LIFO popup stack.
  void pushPopup(BuiPopupEntry entry);

  /// Removes [entry] from the LIFO popup stack if present.
  void removePopup(BuiPopupEntry entry);

  /// Dismisses and clears all currently open popups in reverse LIFO order.
  void closeAllPopups();

  /// Shows Blender's standard right-click `Copy Value / Paste Value / Reset` menu.
  void showValueContextMenu({
    required BuildContext context,
    required Offset globalPosition,
    required BuiHoveredValueTarget target,
  });

  /// Schedules a delayed `0.5s` Blender tooltip anchored to [anchorGlobalRect].
  void scheduleTooltip({
    required Object owner,
    required Rect anchorGlobalRect,
    required String text,
    String? shortcut,
  });

  /// Cancels any pending or visible tooltip, optionally restricted to [owner].
  void cancelTooltip([Object? owner]);

  /// Starts modal Eyedropper pixel sampling from the root `RepaintBoundary`.
  void startEyedropper({
    required ValueChanged<Color> onSampleHover,
    required ValueChanged<Color> onSampleCommit,
    VoidCallback? onCancel,
  });

  /// Cancels an active or pending modal Eyedropper session.
  void cancelEyedropper();
}

class _BuiScopeState extends State<BuiScope> implements BuiScopeController {
  late BuiThemeData _theme;
  late BuiMetrics _metrics;
  late BuiFocusMode _focusMode;
  late bool _animationsEnabled;
  late BuiUndoStack _undoStack;
  bool _ownsUndoStack = false;
  late BuiPointerLockDelegate _pointerLockDelegate;
  late BuiRecentSearchCache _recentSearchCache;

  final BuiHoverRegistry _hoverRegistry = BuiHoverRegistry();
  final BuiPointerSweepArena _sweepArena = BuiPointerSweepArena();
  final List<BuiPopupEntry> _popupStack = <BuiPopupEntry>[];
  final GlobalKey _repaintBoundaryKey = GlobalKey();
  final GlobalKey _overlayStackKey = GlobalKey();

  int _inlineEditorCount = 0;

  // Trackpad momentum guard (`kit_window_cocoa.m` `ignoreMomentum`):
  // Prevents pressing `Ctrl` mid-coast from turning inertial scroll into zoom/step.
  DateTime? _lastScrollTime;
  bool _scrollStartedWithoutCtrl = false;

  // Tooltip state
  Timer? _tooltipTimer;
  Object? _tooltipOwner;
  Rect? _tooltipAnchor;
  String? _tooltipText;
  String? _tooltipShortcut;
  bool _tooltipVisible = false;

  // Value context menu state
  Offset? _valueMenuGlobalPos;
  BuiHoveredValueTarget? _valueMenuTarget;
  BuiPopupEntry? _valueMenuPopupEntry;

  // Eyedropper state
  bool _disposing = false;
  bool _eyedropperActive = false;
  bool _eyedropperPending = false;
  int _eyedropperRequestId = 0;
  ByteData? _eyedropperRgbaBytes;
  int _eyedropperImgWidth = 0;
  int _eyedropperImgHeight = 0;
  double _eyedropperPixelRatio = 1.0;
  Color? _eyedropperInitialColor;
  Color? _eyedropperLastSample;
  ValueChanged<Color>? _onEyedropperHover;
  ValueChanged<Color>? _onEyedropperCommit;
  VoidCallback? _onEyedropperCancel;

  @override
  void initState() {
    super.initState();
    _theme = widget.theme ?? BuiThemeData.dark();
    _metrics = BuiMetrics(scale: widget.scale);
    _focusMode = widget.focusMode;
    _animationsEnabled = widget.animationsEnabled;
    if (widget.undoStack != null) {
      _undoStack = widget.undoStack!;
    } else {
      _undoStack = BuiUndoStack();
      _ownsUndoStack = true;
    }
    _pointerLockDelegate =
        widget.pointerLockDelegate ?? BuiPointerLockDelegate.platformDefault();
    _recentSearchCache = widget.recentSearchCache ?? BuiRecentSearchCache();
    unawaited(BuiIconCache.instance.ensureLoaded());
  }

  @override
  void didUpdateWidget(BuiScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.theme != null && widget.theme != oldWidget.theme) {
      _theme = widget.theme!;
    }
    if (widget.scale != oldWidget.scale) {
      _metrics = BuiMetrics(scale: widget.scale);
    }
    if (widget.focusMode != oldWidget.focusMode) {
      _focusMode = widget.focusMode;
    }
    if (widget.animationsEnabled != oldWidget.animationsEnabled) {
      _animationsEnabled = widget.animationsEnabled;
    }
    if (widget.pointerLockDelegate != null &&
        widget.pointerLockDelegate != oldWidget.pointerLockDelegate) {
      _pointerLockDelegate = widget.pointerLockDelegate!;
    }
    if (widget.undoStack != oldWidget.undoStack) {
      if (_ownsUndoStack) _undoStack.dispose();
      if (widget.undoStack != null) {
        _undoStack = widget.undoStack!;
        _ownsUndoStack = false;
      } else {
        _undoStack = BuiUndoStack();
        _ownsUndoStack = true;
      }
    }
    if (widget.recentSearchCache != oldWidget.recentSearchCache) {
      _recentSearchCache = widget.recentSearchCache ?? BuiRecentSearchCache();
    }
  }

  @override
  void dispose() {
    _disposing = true;
    _tooltipTimer?.cancel();
    _eyedropperRequestId++;
    _eyedropperPending = false;
    _eyedropperActive = false;
    _eyedropperRgbaBytes = null;
    closeAllPopups();
    if (_ownsUndoStack) {
      _undoStack.dispose();
    }
    super.dispose();
  }

  @override
  BuiThemeData get theme => _theme;

  @override
  BuiMetrics get metrics => _metrics;

  @override
  BuiFocusMode get focusMode => _focusMode;

  @override
  BuiTouchConfig get touchConfig => widget.touchConfig;

  @override
  bool get animationsEnabled => _animationsEnabled;

  @override
  BuiUndoStack get undoStack => _undoStack;

  @override
  BuiHoverRegistry get hoverRegistry => _hoverRegistry;

  @override
  BuiPointerSweepArena get sweepArena => _sweepArena;

  @override
  BuiPointerLockDelegate get pointerLockDelegate => _pointerLockDelegate;

  @override
  BuiRecentSearchCache get recentSearchCache => _recentSearchCache;

  @override
  bool get isEyedropperActive => _eyedropperActive;

  @override
  bool get hasOpenPopups => _popupStack.isNotEmpty;

  @override
  int get activeInlineEditorCount => _inlineEditorCount;

  @override
  void beginInlineEdit() {
    _inlineEditorCount++;
    cancelTooltip();
  }

  @override
  void endInlineEdit() {
    if (_inlineEditorCount > 0) _inlineEditorCount--;
  }

  @override
  void setTheme(BuiThemeData nextTheme) {
    if (_theme == nextTheme) return;
    setState(() => _theme = nextTheme);
  }

  @override
  bool setThemeByName(String presetName) {
    final resolved = BuiThemeData.byName(presetName);
    if (resolved == null) return false;
    setTheme(resolved);
    return true;
  }

  @override
  void setScale(double nextScale) {
    final next = BuiMetrics(scale: nextScale);
    if (_metrics == next) return;
    setState(() => _metrics = next);
  }

  @override
  void setFocusMode(BuiFocusMode nextMode) {
    if (_focusMode == nextMode) return;
    setState(() => _focusMode = nextMode);
  }

  @override
  void setAnimationsEnabled(bool enabled) {
    if (_animationsEnabled == enabled) return;
    setState(() => _animationsEnabled = enabled);
  }

  // ---------------------------------------------------------------------------
  // Popup Stack & Outside-Click Consumption
  // ---------------------------------------------------------------------------

  @override
  void pushPopup(BuiPopupEntry entry) {
    cancelTooltip();
    setState(() {
      _popupStack.remove(entry);
      _popupStack.add(entry);
    });
  }

  @override
  void removePopup(BuiPopupEntry entry) {
    if (_popupStack.remove(entry) && mounted && !_disposing) {
      setState(() {});
    }
  }

  @override
  void closeAllPopups() {
    if (_popupStack.isEmpty) return;
    final copy = List<BuiPopupEntry>.of(_popupStack.reversed);
    _popupStack.clear();
    for (final p in copy) {
      p.dismiss();
    }
    if (mounted && !_disposing) setState(() {});
  }

  // ---------------------------------------------------------------------------
  // Value Context Menu (`Copy Value / Paste Value / Reset to Default Value`)
  // ---------------------------------------------------------------------------

  @override
  void showValueContextMenu({
    required BuildContext context,
    required Offset globalPosition,
    required BuiHoveredValueTarget target,
  }) {
    _dismissValueMenuOnly();
    cancelTooltip();
    final entry = BuiPopupEntry(
      dismiss: _dismissValueMenuOnly,
      containsGlobalPoint: (pt) {
        final menuPos = _valueMenuGlobalPos;
        if (menuPos == null) return false;
        final box =
            _overlayStackKey.currentContext?.findRenderObject() as RenderBox?;
        final localPt = box != null ? box.globalToLocal(pt) : pt;
        final menuRect = _computeValueMenuRect(menuPos);
        return menuRect.contains(localPt);
      },
    );
    _valueMenuPopupEntry = entry;
    setState(() {
      _valueMenuGlobalPos = globalPosition;
      _valueMenuTarget = target;
      _popupStack.add(entry);
    });
  }

  void _dismissValueMenuOnly() {
    final entry = _valueMenuPopupEntry;
    _valueMenuPopupEntry = null;
    if (entry != null) _popupStack.remove(entry);
    if (_valueMenuTarget != null) {
      if (mounted && !_disposing) {
        setState(() {
          _valueMenuGlobalPos = null;
          _valueMenuTarget = null;
        });
      } else {
        _valueMenuGlobalPos = null;
        _valueMenuTarget = null;
      }
    }
  }

  Rect _computeValueMenuRect(Offset globalOrigin) {
    final box =
        _overlayStackKey.currentContext?.findRenderObject() as RenderBox?;
    final localOrigin = box != null
        ? box.globalToLocal(globalOrigin)
        : globalOrigin;
    final w = _metrics.menuMinWidth;
    final h = _metrics.unit * 3.0 + _metrics.menuPadding * 2.0;
    final maxW = box?.size.width ?? 1920.0;
    final maxH = box?.size.height ?? 1080.0;
    final left = localOrigin.dx.clamp(4.0, (maxW - w - 4.0).clamp(4.0, maxW));
    final top = localOrigin.dy.clamp(4.0, (maxH - h - 4.0).clamp(4.0, maxH));
    return Rect.fromLTWH(left, top, w, h);
  }

  // ---------------------------------------------------------------------------
  // Delayed 0.5s Blender Tooltip
  // ---------------------------------------------------------------------------

  @override
  void scheduleTooltip({
    required Object owner,
    required Rect anchorGlobalRect,
    required String text,
    String? shortcut,
  }) {
    if (text.isEmpty || hasOpenPopups || _inlineEditorCount > 0) return;
    if (_tooltipOwner == owner && _tooltipVisible) return;
    _tooltipTimer?.cancel();
    _tooltipOwner = owner;
    _tooltipAnchor = anchorGlobalRect;
    _tooltipText = text;
    _tooltipShortcut = shortcut;
    _tooltipTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted && !hasOpenPopups && _inlineEditorCount == 0) {
        setState(() => _tooltipVisible = true);
      }
    });
  }

  @override
  void cancelTooltip([Object? owner]) {
    if (owner != null && _tooltipOwner != owner) return;
    _tooltipTimer?.cancel();
    _tooltipTimer = null;
    _tooltipOwner = null;
    if (_tooltipVisible && mounted) {
      setState(() => _tooltipVisible = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Modal Eyedropper (`RepaintBoundary` Pixel Sampler)
  // ---------------------------------------------------------------------------

  @override
  void startEyedropper({
    required ValueChanged<Color> onSampleHover,
    required ValueChanged<Color> onSampleCommit,
    VoidCallback? onCancel,
  }) {
    cancelTooltip();
    _onEyedropperHover = onSampleHover;
    _onEyedropperCommit = onSampleCommit;
    _onEyedropperCancel = onCancel;
    _eyedropperInitialColor = null;
    _eyedropperLastSample = null;
    _eyedropperRequestId++;
    _eyedropperPending = true;

    unawaited(_captureRootSnapshotAndActivate(_eyedropperRequestId));
  }

  Future<void> _captureRootSnapshotAndActivate(int requestId) async {
    ui.Image? img;
    try {
      final ro = _repaintBoundaryKey.currentContext?.findRenderObject();
      if (ro is RenderRepaintBoundary) {
        final dpr = View.maybeOf(context)?.devicePixelRatio ?? 1.0;
        img = await ro.toImage(pixelRatio: dpr);
        if (_eyedropperRequestId != requestId || !mounted || _disposing) {
          return;
        }
        final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (_eyedropperRequestId != requestId || !mounted || _disposing) {
          return;
        }
        _eyedropperRgbaBytes = bd;
        _eyedropperImgWidth = img.width;
        _eyedropperImgHeight = img.height;
        _eyedropperPixelRatio = dpr;
      }
    } catch (_) {
      if (_eyedropperRequestId == requestId) {
        _eyedropperRgbaBytes = null;
        _eyedropperImgWidth = 0;
        _eyedropperImgHeight = 0;
      }
    } finally {
      img?.dispose();
    }
    if (_eyedropperRequestId != requestId || !mounted || _disposing) {
      return;
    }
    _eyedropperPending = false;
    setState(() => _eyedropperActive = true);
  }

  Color? _sampleEyedropperAtGlobal(Offset globalPos) {
    final bd = _eyedropperRgbaBytes;
    final ro =
        _repaintBoundaryKey.currentContext?.findRenderObject() as RenderBox?;
    if (bd == null ||
        ro == null ||
        _eyedropperImgWidth <= 0 ||
        _eyedropperImgHeight <= 0) {
      return null;
    }
    final local = ro.globalToLocal(globalPos);
    final px = (local.dx * _eyedropperPixelRatio).floor().clamp(
      0,
      _eyedropperImgWidth - 1,
    );
    final py = (local.dy * _eyedropperPixelRatio).floor().clamp(
      0,
      _eyedropperImgHeight - 1,
    );
    final byteOffset = (py * _eyedropperImgWidth + px) * 4;
    if (byteOffset < 0 || byteOffset + 4 > bd.lengthInBytes) return null;
    final r = bd.getUint8(byteOffset);
    final g = bd.getUint8(byteOffset + 1);
    final b = bd.getUint8(byteOffset + 2);
    final a = bd.getUint8(byteOffset + 3);
    return Color.fromARGB(a, r, g, b);
  }

  @override
  void cancelEyedropper() {
    if (!_eyedropperActive && !_eyedropperPending) return;
    _eyedropperRequestId++;
    _eyedropperPending = false;
    final cb = _onEyedropperCancel;
    if (mounted && !_disposing) {
      setState(() {
        _eyedropperActive = false;
        _eyedropperRgbaBytes = null;
        _eyedropperImgWidth = 0;
        _eyedropperImgHeight = 0;
      });
    } else {
      _eyedropperActive = false;
      _eyedropperRgbaBytes = null;
      _eyedropperImgWidth = 0;
      _eyedropperImgHeight = 0;
    }
    cb?.call();
  }

  void _commitEyedropper(Offset globalPos) {
    final sampled =
        _sampleEyedropperAtGlobal(globalPos) ?? _eyedropperLastSample;
    _eyedropperRequestId++;
    _eyedropperPending = false;
    final cb = _onEyedropperCommit;
    if (mounted && !_disposing) {
      setState(() {
        _eyedropperActive = false;
        _eyedropperRgbaBytes = null;
        _eyedropperImgWidth = 0;
        _eyedropperImgHeight = 0;
      });
    }
    if (sampled != null) {
      cb?.call(sampled);
    }
  }

  // ---------------------------------------------------------------------------
  // Global Keyboard & Pointer Routing
  // ---------------------------------------------------------------------------

  KeyEventResult _handleGlobalKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;

    if (_eyedropperActive && key == LogicalKeyboardKey.escape) {
      cancelEyedropper();
      return KeyEventResult.handled;
    }

    if (_sweepArena.isToggleSweeping && key == LogicalKeyboardKey.escape) {
      _sweepArena.endToggleSweep(_undoStack, cancel: true);
      return KeyEventResult.handled;
    }

    if (_sweepArena.isMultiNumberActive && key == LogicalKeyboardKey.escape) {
      _sweepArena.endMultiNumberDrag(_undoStack, cancel: true);
      return KeyEventResult.handled;
    }

    if (hasOpenPopups && key == LogicalKeyboardKey.escape) {
      final top = _popupStack.removeLast();
      top.dismiss();
      setState(() {});
      return KeyEventResult.handled;
    }

    // Do not intercept shortcuts while an inline EditableText is focused!
    if (_inlineEditorCount > 0) {
      return KeyEventResult.ignored;
    }

    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    final shift = hw.isShiftPressed;
    final alt = hw.isAltPressed;

    // Tier-2 Undo / Redo (`Ctrl+Z`, `Ctrl+Shift+Z`, `Ctrl+Y`)
    if (ctrlOrMeta && !alt && key == LogicalKeyboardKey.keyZ) {
      if (shift) {
        if (_undoStack.redo()) return KeyEventResult.handled;
      } else {
        if (_undoStack.undo()) return KeyEventResult.handled;
      }
    }
    if (ctrlOrMeta && !alt && !shift && key == LogicalKeyboardKey.keyY) {
      if (_undoStack.redo()) return KeyEventResult.handled;
    }

    // Context Menu key on hovered value widget
    if (key == LogicalKeyboardKey.contextMenu &&
        _hoverRegistry.current != null) {
      final ro =
          _overlayStackKey.currentContext?.findRenderObject() as RenderBox?;
      final center = ro != null
          ? ro.localToGlobal(ro.size.center(Offset.zero))
          : const Offset(200, 200);
      showValueContextMenu(
        context: context,
        globalPosition: center,
        target: _hoverRegistry.current!,
      );
      return KeyEventResult.handled;
    }

    // Hover-first value widget shortcuts
    return _hoverRegistry.handleKeyEvent(event);
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final now = DateTime.now();
      final hw = HardwareKeyboard.instance;
      final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;

      final isBurstContinuation =
          _lastScrollTime != null &&
          now.difference(_lastScrollTime!) < const Duration(milliseconds: 140);
      _lastScrollTime = now;

      if (!isBurstContinuation) {
        _scrollStartedWithoutCtrl = !ctrlHeld;
      }

      // Trackpad momentum guard: if scroll gesture started without Ctrl, ignore Ctrl+Wheel!
      if (ctrlHeld && !_scrollStartedWithoutCtrl && _inlineEditorCount == 0) {
        final hovered = _hoverRegistry.current;
        if (hovered != null && event.scrollDelta.dy != 0) {
          final step = event.scrollDelta.dy < 0 ? 1 : -1;
          GestureBinding.instance.pointerSignalResolver.register(event, (_) {
            hovered.onHoverWheelStep(step);
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveFocusMode =
        (_focusMode == BuiFocusMode.fullAccessible ||
            (MediaQuery.maybeAccessibleNavigationOf(context) ?? false))
        ? BuiFocusMode.fullAccessible
        : BuiFocusMode.blenderClassic;

    Widget content = RepaintBoundary(
      key: _repaintBoundaryKey,
      child: widget.child,
    );

    // Dismiss open popups and consume outside clicks before underlying widgets receive them!
    if (_popupStack.isNotEmpty) {
      final topPopup = _popupStack.last;
      content = Stack(
        key: _overlayStackKey,
        fit: StackFit.passthrough,
        children: <Widget>[
          content,
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (PointerDownEvent ev) {
                if (!topPopup.containsGlobalPoint(ev.position)) {
                  // Consume outside click by covering with an opaque barrier tap:
                  closeAllPopups();
                }
              },
            ),
          ),
          if (_valueMenuGlobalPos != null && _valueMenuTarget != null)
            _buildValueContextMenuOverlay(),
        ],
      );
    } else {
      content = Stack(
        key: _overlayStackKey,
        fit: StackFit.passthrough,
        children: <Widget>[
          content,
          if (_tooltipVisible && _tooltipAnchor != null && _tooltipText != null)
            _buildTooltipOverlay(),
        ],
      );
    }

    // Modal Eyedropper overlay
    if (_eyedropperActive) {
      content = Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          content,
          Positioned.fill(
            child: MouseRegion(
              cursor: SystemMouseCursors.precise,
              onHover: (PointerHoverEvent ev) {
                final col = _sampleEyedropperAtGlobal(ev.position);
                if (col != null) {
                  _eyedropperInitialColor ??= col;
                  _eyedropperLastSample = col;
                  _onEyedropperHover?.call(col);
                }
              },
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (PointerDownEvent ev) {
                  if (ev.buttons == kSecondaryMouseButton) {
                    cancelEyedropper();
                  } else {
                    _commitEyedropper(ev.position);
                  }
                },
              ),
            ),
          ),
        ],
      );
    }

    return _BuiScopeInherited(
      controller: this,
      theme: _theme,
      metrics: _metrics,
      focusMode: effectiveFocusMode,
      touchConfig: widget.touchConfig,
      animationsEnabled: _animationsEnabled,
      child: Focus(
        autofocus: true,
        canRequestFocus: true,
        skipTraversal: true,
        onKeyEvent: _handleGlobalKey,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerSignal: _handlePointerSignal,
          onPointerDown: (_) => cancelTooltip(),
          onPointerMove: (PointerMoveEvent ev) {
            if (_sweepArena.isToggleSweeping) {
              _sweepArena.updateToggleSweep(ev.position);
            }
          },
          onPointerUp: (_) {
            if (_sweepArena.isToggleSweeping) {
              _sweepArena.endToggleSweep(_undoStack);
            }
          },
          onPointerCancel: (_) {
            if (_sweepArena.isToggleSweeping) {
              _sweepArena.endToggleSweep(_undoStack, cancel: true);
            }
          },
          child: DefaultTextStyle(
            style: BuiTypography.style(metrics: _metrics, color: _theme.text),
            child: content,
          ),
        ),
      ),
    );
  }

  Widget _buildTooltipOverlay() {
    final box =
        _overlayStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return const SizedBox.shrink();
    final localTopLeft = box.globalToLocal(_tooltipAnchor!.bottomLeft);
    final pad = _metrics.padX;
    final label = _tooltipText!;
    final shortcut = _tooltipShortcut;

    final textW = BuiTypography.measureWidth(label, metrics: _metrics);
    final scW = shortcut != null
        ? BuiTypography.measureWidth(shortcut, metrics: _metrics) + pad * 1.5
        : 0.0;
    final w = (textW + scW + pad * 2.0).clamp(48.0, 360.0);
    final h = _metrics.unit * 1.15;

    final left = localTopLeft.dx.clamp(
      4.0,
      (box.size.width - w - 4.0).clamp(4.0, 9999.0),
    );
    final top = (localTopLeft.dy + 4.0).clamp(
      4.0,
      (box.size.height - h - 4.0).clamp(4.0, 9999.0),
    );

    return Positioned(
      left: left,
      top: top,
      width: w,
      height: h,
      child: IgnorePointer(
        child: CustomPaint(
          painter: _BuiTooltipPainter(
            theme: _theme,
            metrics: _metrics,
            text: label,
            shortcut: shortcut,
          ),
        ),
      ),
    );
  }

  Widget _buildValueContextMenuOverlay() {
    final target = _valueMenuTarget!;
    final box =
        _overlayStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return const SizedBox.shrink();

    final rect = _computeValueMenuRect(_valueMenuGlobalPos!);
    return Positioned.fromRect(
      rect: rect,
      child: _BuiValueContextMenuWidget(
        theme: _theme,
        metrics: _metrics,
        canCopy: target.onHoverCopy() != null,
        canReset: target.canResetToDefault,
        onCopy: () {
          final v = target.onHoverCopy();
          _dismissValueMenuOnly();
          if (v != null) {
            unawaited(_hoverRegistry.writeClipboardSafe(v));
          }
        },
        onPaste: () {
          _dismissValueMenuOnly();
          unawaited(() async {
            final clip = await _hoverRegistry.readClipboardSafe();
            if (clip != null) {
              target.onHoverPaste(clip);
            }
          }());
        },
        onReset: () {
          _dismissValueMenuOnly();
          target.onHoverResetToDefault();
        },
      ),
    );
  }
}

class _BuiTooltipPainter extends CustomPainter {
  const _BuiTooltipPainter({
    required this.theme,
    required this.metrics,
    required this.text,
    this.shortcut,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final String text;
  final String? shortcut;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rad = theme.tooltip.roundness * metrics.unit;
    BuiWidgetPainter.paintPopupShadow(
      canvas,
      rect,
      radius: rad,
      theme: theme,
      metrics: metrics,
    );
    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.tooltip,
      theme: theme,
      metrics: metrics,
    );
    final pad = metrics.padX;
    BuiTypography.paintText(
      canvas,
      text,
      Rect.fromLTWH(pad, 0, size.width - pad * 2, size.height),
      metrics: metrics,
      color: resolved.text,
    );
    if (shortcut != null && shortcut!.isNotEmpty) {
      BuiTypography.paintText(
        canvas,
        shortcut!,
        Rect.fromLTWH(pad, 0, size.width - pad * 2, size.height),
        metrics: metrics,
        color: resolved.text.withValues(alpha: 0.6),
        align: TextAlign.right,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiTooltipPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.shortcut != shortcut ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiValueContextMenuWidget extends StatefulWidget {
  const _BuiValueContextMenuWidget({
    required this.theme,
    required this.metrics,
    required this.canCopy,
    required this.canReset,
    required this.onCopy,
    required this.onPaste,
    required this.onReset,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool canCopy;
  final bool canReset;
  final VoidCallback onCopy;
  final VoidCallback onPaste;
  final VoidCallback onReset;

  @override
  State<_BuiValueContextMenuWidget> createState() =>
      _BuiValueContextMenuWidgetState();
}

class _BuiValueContextMenuWidgetState
    extends State<_BuiValueContextMenuWidget> {
  int _hoverIdx = -1;

  @override
  Widget build(BuildContext context) {
    final m = widget.metrics;
    final t = widget.theme;
    final items =
        <
          ({
            String label,
            String shortcut,
            Object icon,
            bool enabled,
            VoidCallback onTap,
          })
        >[
          (
            label: 'Copy Value',
            shortcut: 'Ctrl C',
            icon: BuiIcons.copydown,
            enabled: widget.canCopy,
            onTap: widget.onCopy,
          ),
          (
            label: 'Paste Value',
            shortcut: 'Ctrl V',
            icon: BuiIcons.pastedown,
            enabled: true,
            onTap: widget.onPaste,
          ),
          (
            label: 'Reset to Default Value',
            shortcut: 'Backspace',
            icon: BuiIcons.loopBack,
            enabled: widget.canReset,
            onTap: widget.onReset,
          ),
        ];

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Value Context Menu',
      child: CustomPaint(
        painter: _BuiMenuBackPainter(theme: t, metrics: m),
        child: Padding(
          padding: EdgeInsets.all(m.menuPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var i = 0; i < items.length; i++)
                Semantics(
                  container: true,
                  button: true,
                  enabled: items[i].enabled,
                  label: items[i].label,
                  onTap: items[i].enabled ? items[i].onTap : null,
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _hoverIdx = i),
                    onExit: (_) => setState(() {
                      if (_hoverIdx == i) _hoverIdx = -1;
                    }),
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerUp: (_) {
                        if (items[i].enabled) {
                          items[i].onTap();
                        }
                      },
                      child: SizedBox(
                        height: m.unitDouble,
                        child: CustomPaint(
                          painter: _BuiValueMenuRowPainter(
                            theme: t,
                            metrics: m,
                            label: items[i].label,
                            shortcut: items[i].shortcut,
                            icon: items[i].icon,
                            hovered: _hoverIdx == i && items[i].enabled,
                            enabled: items[i].enabled,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuiMenuBackPainter extends CustomPainter {
  const _BuiMenuBackPainter({required this.theme, required this.metrics});
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rad = theme.menuBack.roundness * metrics.unit;
    BuiWidgetPainter.paintPopupShadow(
      canvas,
      rect,
      radius: rad,
      theme: theme,
      metrics: metrics,
    );
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.menuBack,
      theme: theme,
      metrics: metrics,
    );
  }

  @override
  bool shouldRepaint(_BuiMenuBackPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.metrics != metrics;
}

class _BuiValueMenuRowPainter extends CustomPainter {
  const _BuiValueMenuRowPainter({
    required this.theme,
    required this.metrics,
    required this.label,
    required this.shortcut,
    required this.icon,
    required this.hovered,
    required this.enabled,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final String label;
  final String shortcut;
  final Object icon;
  final bool hovered;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (hovered) {
      final rad = theme.menuItem.roundness * metrics.unit;
      canvas.drawRRect(
        BuiCorners.toRRect(rect, BuiCorners.all, rad),
        Paint()..color = theme.menuItem.innerSelected,
      );
    }

    final textColor = !enabled
        ? theme.menuItem.text.withValues(alpha: 0.45)
        : (hovered ? theme.menuItem.textSelected : theme.menuItem.text);

    final iconData = resolveBuiIcon(icon);
    final iconSpace = metrics.unitDouble * 1.1;
    if (iconData != null) {
      BuiIconPainter.paint(
        canvas,
        icon: iconData,
        center: Offset(iconSpace * 0.5, size.height * 0.5),
        size: metrics.iconSize * 0.9,
        themeTextColor: textColor,
        colorOverride: textColor,
      );
    }

    BuiTypography.paintText(
      canvas,
      label,
      Rect.fromLTWH(
        iconSpace,
        0,
        size.width - iconSpace - metrics.padX,
        size.height,
      ),
      metrics: metrics,
      color: textColor,
    );
    BuiTypography.paintText(
      canvas,
      shortcut,
      Rect.fromLTWH(
        iconSpace,
        0,
        size.width - iconSpace - metrics.padX,
        size.height,
      ),
      metrics: metrics,
      color: textColor.withValues(alpha: textColor.a * 0.55),
      align: TextAlign.right,
    );
  }

  @override
  bool shouldRepaint(_BuiValueMenuRowPainter oldDelegate) =>
      oldDelegate.hovered != hovered ||
      oldDelegate.enabled != enabled ||
      oldDelegate.theme != theme;
}

class _BuiScopeInherited extends InheritedWidget {
  const _BuiScopeInherited({
    required this.controller,
    required this.theme,
    required this.metrics,
    required this.focusMode,
    required this.touchConfig,
    required this.animationsEnabled,
    required super.child,
  });

  final BuiScopeController controller;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final BuiFocusMode focusMode;
  final BuiTouchConfig touchConfig;
  final bool animationsEnabled;

  @override
  bool updateShouldNotify(_BuiScopeInherited oldWidget) =>
      oldWidget.theme != theme ||
      oldWidget.metrics != metrics ||
      oldWidget.focusMode != focusMode ||
      oldWidget.touchConfig != touchConfig ||
      oldWidget.animationsEnabled != animationsEnabled;
}

class _BuiFallbackScopeController implements BuiScopeController {
  _BuiFallbackScopeController._();
  static final _BuiFallbackScopeController instance =
      _BuiFallbackScopeController._();

  @override
  final BuiThemeData theme = BuiThemeData.dark();

  @override
  final BuiMetrics metrics = BuiMetrics();

  @override
  final BuiFocusMode focusMode = BuiFocusMode.blenderClassic;

  @override
  final BuiTouchConfig touchConfig = const BuiTouchConfig();

  @override
  final bool animationsEnabled = true;

  @override
  final BuiUndoStack undoStack = BuiUndoStack();

  @override
  final BuiHoverRegistry hoverRegistry = BuiHoverRegistry();

  @override
  final BuiPointerSweepArena sweepArena = BuiPointerSweepArena();

  @override
  final BuiPointerLockDelegate pointerLockDelegate =
      const BuiFallbackPointerLockDelegate();

  @override
  final BuiRecentSearchCache recentSearchCache = BuiRecentSearchCache();

  @override
  bool get isEyedropperActive => false;

  @override
  bool get hasOpenPopups => false;

  @override
  int get activeInlineEditorCount => 0;

  @override
  void beginInlineEdit() {}

  @override
  void endInlineEdit() {}

  @override
  void setTheme(BuiThemeData nextTheme) {}

  @override
  bool setThemeByName(String presetName) => false;

  @override
  void setScale(double nextScale) {}

  @override
  void setFocusMode(BuiFocusMode nextMode) {}

  @override
  void setAnimationsEnabled(bool enabled) {}

  @override
  void pushPopup(BuiPopupEntry entry) {}

  @override
  void removePopup(BuiPopupEntry entry) {}

  @override
  void closeAllPopups() {}

  @override
  void showValueContextMenu({
    required BuildContext context,
    required Offset globalPosition,
    required BuiHoveredValueTarget target,
  }) {}

  @override
  void scheduleTooltip({
    required Object owner,
    required Rect anchorGlobalRect,
    required String text,
    String? shortcut,
  }) {}

  @override
  void cancelTooltip([Object? owner]) {}

  @override
  void startEyedropper({
    required ValueChanged<Color> onSampleHover,
    required ValueChanged<Color> onSampleCommit,
    VoidCallback? onCancel,
  }) {}

  @override
  void cancelEyedropper() {}
}
