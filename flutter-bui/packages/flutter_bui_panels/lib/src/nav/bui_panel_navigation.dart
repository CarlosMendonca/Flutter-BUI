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

import 'package:meta/meta.dart';

import '../model/bui_layout_document.dart';
import '../model/bui_layout_spatial.dart';
import '../model/bui_layout_tree.dart';
import '../model/bui_layout_types.dart';
import 'bui_panel_motion.dart';

/// Camera navigation mode (`Navigation` in `workspace.rs`).
enum BuiNavigationMode {
  /// Framing & camera navigation disabled; entire layout always fits viewport.
  off,

  /// Docked framing navigation (maximize/frame panels or groups, overview,
  /// back/forward history, step-out, and 2D directional navigation).
  docked,

  /// Full free-camera navigation (all [docked] features plus free pan, zoom,
  /// momentum swipe, and marquee-rect framing).
  free,
}

/// Target passed to `frame(...)` (`FrameTarget` in `nav.rs`).
@immutable
sealed class BuiFrameTarget {
  const BuiFrameTarget();

  const factory BuiFrameTarget.all() = BuiFrameAll;
  const factory BuiFrameTarget.stage() = BuiFrameStage;
  factory BuiFrameTarget.ids(List<String> ids) = BuiFrameIds;
}

/// Frames the entire root layout tree (overview mode).
@immutable
final class BuiFrameAll extends BuiFrameTarget {
  const BuiFrameAll();
}

/// Frames the central [BuiStageNode] (or falls back to overview if absent).
@immutable
final class BuiFrameStage extends BuiFrameTarget {
  const BuiFrameStage();
}

/// Frames the smallest layout region enclosing all node [ids].
@immutable
final class BuiFrameIds extends BuiFrameTarget {
  BuiFrameIds(List<String> ids) : ids = List<String>.unmodifiable(ids);

  final List<String> ids;
}

/// Active pointer drag gesture mode in [BuiNavigationMode.free].
enum BuiNavDragMode { pan, scale, rect }

const int _kMaxHistory = 100;
const double _kSwipeLockPx = 16.0;
const double _kSwipeHistoryMs = 150.0;
const double _kSwipeDeceleration = 0.997;
const double _kSwipeBand = 0.05;
const double _kZoomBand = 0.2;

class _AxisLock {
  double totalX = 0.0;
  double totalY = 0.0;
  BuiSplitAxis? axis;

  (BuiSplitAxis, double, bool)? feed(double dx, double dy) {
    final locked = axis;
    if (locked != null) {
      return (locked, locked == BuiSplitAxis.x ? dx : dy, false);
    }
    totalX += dx;
    totalY += dy;
    if (math.sqrt(totalX * totalX + totalY * totalY) < _kSwipeLockPx) {
      return null;
    }
    if (totalX.abs() > totalY.abs()) {
      axis = BuiSplitAxis.x;
      return (BuiSplitAxis.x, totalX, true);
    }
    axis = BuiSplitAxis.y;
    return (BuiSplitAxis.y, totalY, true);
  }
}

class _SwipeSession {
  final _AxisLock lock = _AxisLock();
  double raw = 0.0;
  final List<(double, double)> history = <(double, double)>[];
}

/// Pure-Dart spatial navigation and camera engine (`nav.rs`).
///
/// Manages framed nodes, maximize/restore sessions, back/forward history,
/// overview mode, 2D directional focus navigation, saved framings, and
/// free-camera pan/zoom/swipe physics with spring smoothing.
class BuiPanelNavigationEngine {
  BuiPanelNavigationEngine({
    this._mode = BuiNavigationMode.docked,
    this.reducedMotion = false,
  });

  BuiNavigationMode _mode;
  bool reducedMotion;

  BuiLayoutEntries _entries = BuiLayoutEntries();
  String? _framed;
  List<String> _framedLeaves = <String>[];
  List<BuiNavVisit> _visits = <BuiNavVisit>[
    BuiNavVisit(id: '', leaves: const <String>[]),
  ];
  int _visitIndex = 0;
  BuiMaximizeSession? _session;
  List<String>? _overviewReturn;
  final List<BuiFraming> _framings = <BuiFraming>[];

  final BuiRectSpring camera = BuiRectSpring(BuiPanelRect.unit);

  bool _gestureActive = false;
  BuiPanelRect? _snapPreview;
  BuiPanelRect? _marquee;
  (double, double, double)? _zoomRaw;
  _SwipeSession? _swipe;

  BuiNavigationMode get mode => _mode;
  bool get isEnabled => _mode != BuiNavigationMode.off;
  bool get isFree => _mode == BuiNavigationMode.free;
  BuiLayoutEntries get entries => _entries;
  String? get framed => _framed;
  List<String> get framedLeaves => List<String>.unmodifiable(_framedLeaves);
  bool get isOverview => _framed == null;
  bool get canGoBack => _visitIndex > 0;
  bool get canGoForward => _visitIndex + 1 < _visits.length;
  List<BuiFraming> get framings => List<BuiFraming>.unmodifiable(_framings);
  BuiPanelRect get cameraRect => camera.value;
  BuiPanelRect get targetCameraRect => camera.target;
  bool get isGestureActive => _gestureActive;
  BuiPanelRect? get snapPreview => _snapPreview;
  BuiPanelRect? get marquee => _marquee;

  void setMode(BuiNavigationMode nextMode, BuiLayoutNode? root) {
    if (_mode == nextMode) {
      return;
    }
    _mode = nextMode;
    if (_mode == BuiNavigationMode.off) {
      focusNode(null, root: root, record: false);
    } else if (_mode != BuiNavigationMode.free && _gestureActive) {
      cancelGesture();
    }
  }

  /// Synchronizes layout entries after a document or viewport change.
  void syncLayout(BuiLayoutNode? root, {BuiLayoutMetrics? metrics}) {
    _entries = computeFocusLayout(root, metrics: metrics);
    final current = _framed;
    if (current != null) {
      if (_entries.contains(current)) {
        _framedLeaves = _entries.leafIds(current);
      } else {
        final surviving = _framedLeaves.where(_entries.contains).toList();
        final next = surviving.isEmpty ? null : frameLeaves(root, surviving);
        final rootId = root?.id ?? '';
        _framed = (next != null && next != rootId) ? next : null;
        _framedLeaves = _framed == null
            ? <String>[]
            : _entries.leafIds(_framed!);
      }
    }
    if (_session != null && !_entries.contains(_session!.id)) {
      _session = null;
    }
    _retarget();
  }

  BuiPanelRect _rectOf(String? id) =>
      id == null ? BuiPanelRect.unit : (_entries.rect(id) ?? BuiPanelRect.unit);

  void _retarget() {
    final target = _rectOf(_framed);
    if (!camera.target.approxEquals(target, 1e-9)) {
      camera.target = target;
      if (reducedMotion) {
        camera.finish();
      }
    }
  }

  /// Frames [id] (or overview when `null`). Returns `true` if framed ID changed.
  bool focusNode(
    String? id, {
    required BuiLayoutNode? root,
    List<BuiFloatingPanel> floating = const <BuiFloatingPanel>[],
    bool record = true,
  }) {
    var resolved = isEnabled ? id : null;
    if (resolved != null &&
        floating.any((BuiFloatingPanel f) => f.panel.id == resolved)) {
      resolved = findStageNode(root)?.id;
    }
    if (resolved != null) {
      if (!_entries.contains(resolved)) {
        resolved = null;
      } else {
        resolved = navNode(_entries, resolved);
      }
    }
    final rootId = root?.id ?? '';
    if (resolved == rootId) {
      resolved = null;
    }
    if (_session != null && _session!.id != resolved) {
      _session = null;
    }
    if (record) {
      final leaves = resolved != null
          ? _entries.leafIds(resolved)
          : leafIdsOf(root);
      final visit = BuiNavVisit(id: resolved ?? rootId, leaves: leaves);
      final (nextVisits, nextIndex) = recordNavVisit(
        _visits,
        _visitIndex,
        visit,
      );
      _visits = nextVisits;
      _visitIndex = nextIndex;
      if (_visits.length > _kMaxHistory) {
        final excess = _visits.length - _kMaxHistory;
        _visits = _visits.sublist(excess);
        _visitIndex = _visits.length - 1;
      }
    }
    _endGestureState();
    final changed = _framed != resolved;
    _framedLeaves = resolved == null ? <String>[] : _entries.leafIds(resolved);
    _framed = resolved;
    _retarget();
    return changed;
  }

  /// Frames [target] (`All`, `Stage`, or specific node/view IDs).
  bool frame(
    BuiFrameTarget target, {
    required BuiLayoutNode? root,
    List<BuiFloatingPanel> floating = const <BuiFloatingPanel>[],
  }) {
    switch (target) {
      case BuiFrameAll():
        return focusNode(null, root: root, floating: floating);
      case BuiFrameStage():
        return frameStage(root, floating: floating);
      case BuiFrameIds(:final ids):
        final leaves = <String>[];
        for (final String id in ids) {
          if (_entries.contains(id)) {
            leaves.addAll(_entries.leafIds(id));
          } else {
            final panelId = _panelIdContainingView(root, id);
            if (panelId != null) {
              leaves.add(panelId);
            }
          }
        }
        if (leaves.isEmpty) {
          return false;
        }
        final next = frameLeaves(root, leaves);
        return focusNode(next, root: root, floating: floating);
    }
  }

  String? _panelIdContainingView(BuiLayoutNode? root, String viewId) {
    for (final BuiPanelNode panel in panelsOf(root)) {
      if (panel.views.contains(viewId)) {
        return panel.id;
      }
    }
    return null;
  }

  /// Frames the stage node if present.
  bool frameStage(
    BuiLayoutNode? root, {
    List<BuiFloatingPanel> floating = const <BuiFloatingPanel>[],
  }) {
    final stageId = findStageNode(root)?.id;
    return focusNode(stageId, root: root, floating: floating);
  }

  /// Toggles maximize on [id], remembering the return path so toggling again
  /// restores the prior framing.
  bool toggleMaximize(
    String id, {
    required BuiLayoutNode? root,
    List<BuiFloatingPanel> floating = const <BuiFloatingPanel>[],
  }) {
    if (!isEnabled) {
      return false;
    }
    for (final BuiFloatingPanel f in floating) {
      if (f.panel.id == id) {
        if (f.layer != BuiFloatingLayer.stage) {
          return false;
        }
        frameStage(root, floating: floating);
        return true;
      }
    }
    if (!_entries.contains(id)) {
      return false;
    }
    final rootId = root?.id ?? '';
    final focused = _framed ?? rootId;
    final node = navNode(_entries, id);
    final (destination, nextSession) = maximizeTransition(
      entries: _entries,
      rootId: rootId,
      focused: focused,
      id: node,
      session: _session,
    );
    focusNode(destination, root: root, floating: floating);
    _session = nextSession;
    return true;
  }

  /// Steps out one level in the split hierarchy (`nav_step_out`).
  bool stepOut(BuiLayoutNode? root) {
    final current = _framed;
    if (current == null) {
      return false;
    }
    final parent = navParent(_entries, current);
    return focusNode(parent, root: root);
  }

  /// Steps into a child of the currently framed split containing [worldPoint].
  bool stepIn(BuiLayoutNode? root, (double, double) worldPoint) {
    if (!isEnabled || root == null) {
      return false;
    }
    final from = _framed ?? root.id;
    final next = hierarchyStep(
      _entries,
      from,
      BuiHierarchyStep.stepIn,
      worldPoint,
    );
    return focusNode(next, root: root);
  }

  bool _goHistory(int delta, BuiLayoutNode? root) {
    final nextIndex = _visitIndex + delta;
    if (nextIndex < 0 || nextIndex >= _visits.length) {
      return false;
    }
    _visitIndex = nextIndex;
    _session = null;
    final destination = savedFrameDestination(root, _visits[nextIndex].leaves);
    final fallback = destination ?? findStageNode(root)?.id;
    return focusNode(fallback, root: root, record: false);
  }

  /// Navigates back in the framing history stack.
  bool goBack(BuiLayoutNode? root) => _goHistory(-1, root);

  /// Navigates forward in the framing history stack.
  bool goForward(BuiLayoutNode? root) => _goHistory(1, root);

  /// Switches to overview (showing the entire workspace) and remembers the
  /// framed leaves so [toggleOverview] can return.
  bool overview(BuiLayoutNode? root) {
    if (_framed != null) {
      _overviewReturn = List<String>.of(_framedLeaves);
    }
    return focusNode(null, root: root);
  }

  /// Toggles between overview and the previously framed panels.
  bool toggleOverview(BuiLayoutNode? root) {
    if (_framed == null) {
      final prev = _overviewReturn;
      _overviewReturn = null;
      if (prev != null) {
        final destination = savedFrameDestination(root, prev);
        return focusNode(destination, root: root);
      }
      return false;
    }
    _overviewReturn = List<String>.of(_framedLeaves);
    return focusNode(null, root: root);
  }

  /// 2D geometric directional navigation (`nav_neighbor`).
  ///
  /// When currently framed, jumps to the nearest geometric neighbor in `(dx, dy)`.
  /// Returns the target node ID if a neighbor was found.
  String? navigateDirection(
    double dx,
    double dy, {
    required BuiLayoutNode? root,
    String? fallbackFromId,
  }) {
    final fromId = _framed ?? fallbackFromId;
    if (fromId == null) {
      return null;
    }
    final fromRect = _entries.rect(fromId);
    if (fromRect == null) {
      return null;
    }
    final targetId = findNeighborNode(_entries, fromRect, dx, dy);
    if (targetId == null) {
      return null;
    }
    if (_framed != null && isEnabled) {
      focusNode(targetId, root: root);
    }
    return targetId;
  }

  /// Ensures [panelId] is visible within the current camera frame, widening the
  /// frame to include it if necessary (`nav_ensure_visible`).
  bool ensureVisible(String panelId, BuiLayoutDocument doc) {
    final current = _framed;
    if (current == null || !_entries.contains(current)) {
      return false;
    }
    for (final BuiFloatingPanel f in doc.floating) {
      if (f.panel.id == panelId) {
        if (f.layer == BuiFloatingLayer.overlay) {
          return false;
        }
        final stageId = findStageNode(doc.root)?.id;
        if (stageId != null &&
            (_framedLeaves.contains(stageId) ||
                _entries.containsNode(current, stageId))) {
          return false;
        }
        return focusNode(stageId, root: doc.root, floating: doc.floating);
      }
    }
    if (_entries.containsNode(current, panelId)) {
      return false;
    }
    final ids = <String>[..._framedLeaves, panelId];
    final next = frameLeaves(doc.root, ids);
    return focusNode(next, root: doc.root, floating: doc.floating);
  }

  /// Widens the current frame to include [ids] (`nav_include`).
  bool includeNodes(List<String> ids, BuiLayoutNode? root) {
    if (_framed == null) {
      return false;
    }
    final all = <String>[..._framedLeaves.where(_entries.contains), ...ids];
    final next = frameLeaves(root, all);
    return focusNode(next, root: root);
  }

  /// Saves the current framing under [name].
  BuiFraming? saveFraming(String name, BuiLayoutNode? root) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final frame = _framed != null
        ? List<String>.of(_framedLeaves)
        : leafIdsOf(root);
    final framing = BuiFraming(
      id: generatePanelUid('framing'),
      name: trimmed,
      frame: frame,
    );
    _framings.add(framing);
    return framing;
  }

  /// Jumps to saved framing [id].
  bool goFraming(String id, BuiLayoutNode? root) {
    for (final BuiFraming f in _framings) {
      if (f.id == id) {
        final destination = savedFrameDestination(root, f.frame);
        return focusNode(destination, root: root);
      }
    }
    return false;
  }

  /// Deletes saved framing [id].
  bool removeFraming(String id) {
    final before = _framings.length;
    _framings.removeWhere((BuiFraming f) => f.id == id);
    return _framings.length != before;
  }

  /// Serializes framed leaves and saved framings into [BuiNavigationState].
  BuiNavigationState serializeState() => BuiNavigationState(
    frame: _framed != null ? _framedLeaves : const <String>[],
    framings: _framings,
  );

  /// Restores framing presets and active frame from [state].
  void restoreState(BuiNavigationState? state, BuiLayoutNode? root) {
    final nav = state ?? BuiNavigationState();
    _framings
      ..clear()
      ..addAll(nav.framings);
    final destination = nav.frame.isEmpty
        ? null
        : savedFrameDestination(root, nav.frame);
    _visits = <BuiNavVisit>[
      BuiNavVisit(id: root?.id ?? '', leaves: leafIdsOf(root)),
    ];
    _visitIndex = 0;
    _session = null;
    _overviewReturn = null;
    _framed = null;
    _framedLeaves = <String>[];
    if (destination != null && isEnabled) {
      focusNode(destination, root: root);
    } else {
      _retarget();
    }
  }

  // ---------------------------------------------------------------------------
  // Free-camera transforms (pan, zoom, swipe, marquee) & coordinate mapping
  // ---------------------------------------------------------------------------

  /// Maps normalized world rect [worldRect] into viewport pixel coordinates.
  BuiPanelRect worldToScreen(
    BuiPanelRect worldRect, {
    required (double, double) viewport,
    double gap = 6.0,
    BuiPanelRect? cameraOverride,
  }) {
    final c = cameraOverride ?? camera.value;
    final p = gap / 2.0;
    final w = math.max(1.0, viewport.$1 - p * 2.0);
    final h = math.max(1.0, viewport.$2 - p * 2.0);
    return BuiPanelRect(
      x: p + (worldRect.x - c.x) / c.w * w,
      y: p + (worldRect.y - c.y) / c.h * h,
      w: worldRect.w / c.w * w,
      h: worldRect.h / c.h * h,
    );
  }

  /// Maps a panel's world rect into screen coordinates inset by half-gap.
  BuiPanelRect panelScreenRect(
    BuiPanelRect worldRect, {
    required (double, double) viewport,
    double gap = 6.0,
  }) => worldToScreen(worldRect, viewport: viewport, gap: gap).inset(gap / 2.0);

  /// Maps a viewport pixel point `(x, y)` into normalized world coordinates.
  (double, double) screenToWorld(
    double x,
    double y, {
    required (double, double) viewport,
    double gap = 6.0,
  }) {
    final c = camera.value;
    final q = gap / 2.0;
    final w = math.max(1.0, viewport.$1 - q * 2.0);
    final h = math.max(1.0, viewport.$2 - q * 2.0);
    return (c.x + (x - q) / w * c.w, c.y + (y - q) / h * c.h);
  }

  /// Pans the free camera by pixel delta `(dx, dy)` inside [viewport].
  bool panBy(
    double dx,
    double dy, {
    required (double, double) viewport,
    double gap = 6.0,
  }) {
    if (!isFree) {
      return false;
    }
    return zoomAt(
      1.0,
      viewport.$1 / 2.0,
      viewport.$2 / 2.0,
      viewport: viewport,
      panX: dx,
      panY: dy,
      gap: gap,
    );
  }

  /// Zooms the free camera by [factor] anchored at pixel `(x, y)` with optional
  /// pan `(panX, panY)` and rubber-band clamping (`nav_zoom_with` in `nav.rs`).
  bool zoomAt(
    double factor,
    double x,
    double y, {
    required (double, double) viewport,
    double panX = 0.0,
    double panY = 0.0,
    bool banded = false,
    double gap = 6.0,
  }) {
    if (!isFree ||
        _entries.isEmpty ||
        viewport.$1 <= 0.0 ||
        viewport.$2 <= 0.0) {
      return false;
    }
    final (bw, bh) = viewport;
    final c = camera.value;
    var minEntry = double.infinity;
    for (final BuiLayoutEntry e in _entries.values) {
      minEntry = math.min(minEntry, math.min(e.rect.w, e.rect.h));
    }
    final minExtent = (minEntry.isFinite ? minEntry : 0.1) * 0.65;

    if (banded) {
      final (z0, w0, h0) = _zoomRaw ?? (0.0, c.w, c.h);
      final zNext = z0 + math.log(factor);
      _zoomRaw = (zNext, w0, h0);
      final zBanded = rubberBand(
        zNext,
        math.log(minExtent / math.min(w0, h0)),
        double.infinity,
        _kZoomBand,
      );
      double sizeFor(double s0) => math.exp(
        rubberBand(
          math.log(s0) + zBanded,
          double.negativeInfinity,
          0.0,
          _kZoomBand,
        ),
      );
      double place(double at, double oldLen, double newLen, double anchor) {
        if (newLen <= 1.0) {
          return (at + anchor * (oldLen - newLen)).clamp(0.0, 1.0 - newLen);
        }
        return (1.0 - newLen) / 2.0;
      }

      final w = sizeFor(w0);
      final h = sizeFor(h0);
      _setCameraDirect(
        BuiPanelRect(
          x: place(c.x, c.w, w, x / bw),
          y: place(c.y, c.h, h, y / bh),
          w: w,
          h: h,
        ),
        viewport: viewport,
        gap: gap,
      );
      return true;
    }

    final clampedFactor = math.max(
      minExtent / math.min(c.w, c.h),
      math.min(factor, 1.35 / math.max(c.w, c.h)),
    );
    final nextW = c.w * clampedFactor;
    final nextH = c.h * clampedFactor;
    var nextX = c.x + c.w * (x / bw) * (1.0 - clampedFactor) - panX / bw * c.w;
    var nextY = c.y + c.h * (y / bh) * (1.0 - clampedFactor) - panY / bh * c.h;
    nextX = math.max(-nextW * 0.3, math.min(1.0 - nextW * 0.7, nextX));
    nextY = math.max(-nextH * 0.3, math.min(1.0 - nextH * 0.7, nextY));
    _setCameraDirect(
      BuiPanelRect(x: nextX, y: nextY, w: nextW, h: nextH),
      viewport: viewport,
      gap: gap,
    );
    return true;
  }

  /// Processes an axis-locked trackpad/touch swipe delta `(dx, dy)` in free mode
  /// (`nav_swipe` in `nav.rs`).
  bool swipeMove(
    double dx,
    double dy, {
    required (double, double) viewport,
    required double nowMs,
    double gap = 6.0,
  }) {
    if (!isFree ||
        _entries.isEmpty ||
        viewport.$1 <= 0.0 ||
        viewport.$2 <= 0.0) {
      return false;
    }
    final c = camera.value;
    final swipe = _swipe ??= _SwipeSession();
    final fed = swipe.lock.feed(dx, dy);
    if (fed == null) {
      return false;
    }
    final (axis, delta, first) = fed;
    if (first) {
      swipe.raw = axis == BuiSplitAxis.x ? c.x : c.y;
    }
    final screen = axis == BuiSplitAxis.x ? viewport.$1 : viewport.$2;
    final world = -delta / math.max(1.0, screen) * c.len(axis);
    swipe.raw += world;
    swipe.history.add((nowMs, world));
    swipe.history.removeWhere(
      ((double, double) e) => nowMs - e.$1 > _kSwipeHistoryMs,
    );

    final (lo, hi) = _swipeBounds(axis);
    final banded = rubberBand(swipe.raw, lo, hi, _kSwipeBand * c.len(axis));
    final next = axis == BuiSplitAxis.x
        ? c.copyWith(x: banded)
        : c.copyWith(y: banded);
    _setCameraDirect(next, viewport: viewport, gap: gap);
    return true;
  }

  /// Completes a swipe gesture with momentum projection onto the best-fitting
  /// layout node (`nav_swipe_end` in `nav.rs`).
  bool swipeEnd({
    required BuiLayoutNode? root,
    required double nowMs,
    bool idle = false,
  }) {
    final swipe = _swipe;
    _swipe = null;
    if (swipe == null) {
      return false;
    }
    final axis = swipe.lock.axis;
    if (axis == null) {
      return false;
    }
    final tNow = (idle && swipe.history.isNotEmpty)
        ? swipe.history.last.$1
        : nowMs;
    final (lo, hi) = _swipeBounds(axis);
    var velocity = 0.0;
    if (swipe.raw >= lo && swipe.raw <= hi) {
      (double, double)? first;
      for (final (double, double) item in swipe.history) {
        if (tNow - item.$1 <= _kSwipeHistoryMs) {
          first = item;
          break;
        }
      }
      if (first != null) {
        var moved = 0.0;
        for (final (double, double) item in swipe.history) {
          if (item.$1 >= first.$1) {
            moved += item.$2;
          }
        }
        velocity = moved / math.max(16.0, tNow - first.$1) * 1000.0;
      }
    }
    final projected =
        (swipe.raw.clamp(lo, hi) -
                velocity / (1000.0 * math.log(_kSwipeDeceleration)))
            .clamp(lo, hi);
    final target = axis == BuiSplitAxis.x
        ? camera.value.copyWith(x: projected)
        : camera.value.copyWith(y: projected);
    final best = bestFitNode(target, _entries);
    final changed = focusNode(best, root: root);
    if (axis == BuiSplitAxis.x) {
      camera.velocity = camera.velocity.copyWith(x: velocity);
    } else {
      camera.velocity = camera.velocity.copyWith(y: velocity);
    }
    return changed;
  }

  (double, double) _swipeBounds(BuiSplitAxis axis) {
    final len = camera.value.len(axis);
    return (math.min(1.0 - len, 0.0), math.max(1.0 - len, 0.0));
  }

  /// Updates marquee selection preview in free mode.
  String? updateMarquee(
    (double, double) startPx,
    (double, double) currentPx, {
    required (double, double) viewport,
    required BuiPanelRect startCamera,
    double gap = 6.0,
  }) {
    if (!isFree) {
      return null;
    }
    final vpRect = BuiPanelRect(x: 0.0, y: 0.0, w: viewport.$1, h: viewport.$2);
    final world = rectangleCamera(startPx, currentPx, vpRect, startCamera);
    final screen = worldToScreen(world, viewport: viewport, gap: gap);
    _marquee = screen;
    if (screen.w >= 8.0 && screen.h >= 8.0) {
      final candidate = bestFitNode(world, _entries);
      _snapPreview = candidate == null
          ? null
          : _entries
                .rect(candidate)
                ?.let(
                  (BuiPanelRect r) =>
                      panelScreenRect(r, viewport: viewport, gap: gap),
                );
      return candidate;
    }
    _snapPreview = null;
    return null;
  }

  /// Snaps the active free-camera gesture onto the best-fitting panel/group.
  bool finishGesture(BuiLayoutNode? root) {
    if (!_gestureActive) {
      _marquee = null;
      _snapPreview = null;
      return false;
    }
    final best = bestFitNode(camera.value, _entries);
    return focusNode(best, root: root);
  }

  /// Cancels an active free-camera gesture and eases back to the framed node.
  void cancelGesture() {
    _endGestureState();
    _retarget();
  }

  /// Advances the camera spring by [dtSeconds]. Returns `true` while moving.
  bool stepSpring(double dtSeconds) {
    if (_gestureActive || !camera.isMoving) {
      return false;
    }
    if (reducedMotion) {
      camera.finish();
      return false;
    }
    return camera.step(dtSeconds);
  }

  void _setCameraDirect(
    BuiPanelRect next, {
    required (double, double) viewport,
    required double gap,
  }) {
    _gestureActive = true;
    camera.velocity = BuiPanelRect.zero;
    camera.jump(next);
    final best = bestFitNode(camera.value, _entries);
    final bestRect = best == null ? null : _entries.rect(best);
    _snapPreview = bestRect == null
        ? null
        : panelScreenRect(bestRect, viewport: viewport, gap: gap);
  }

  void _endGestureState() {
    _gestureActive = false;
    _snapPreview = null;
    _marquee = null;
    _zoomRaw = null;
    _swipe = null;
  }
}

extension _NavLetExt<T> on T {
  R let<R>(R Function(T value) fn) => fn(this);
}
