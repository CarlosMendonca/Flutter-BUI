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

import 'bui_undo_stack.dart';

/// Registration entry for controls supporting Blender's `2px`-interpolated
/// drag-toggle sweep (`Checkbox`, `Toggle`, `Decorator`, `Panel` header,
/// `TreeView` restriction column).
abstract class BuiSweepToggleTarget {
  /// Group category (`'checkbox'`, `'panel'`, `'tree_col_0'`, etc.) so sweeping
  /// checkboxes only toggles checkboxes and not unrelated panels.
  String get sweepGroup;

  /// Global screen/overlay bounding box of the control.
  Rect? get globalSweepBounds;

  /// Current boolean state.
  bool get sweepValue;

  /// Applies [newValue] during a sweep gesture (without pushing separate undo entries).
  void applySweepValue(bool newValue);
}

/// Registration entry for `NumberField` / `NumberSlider` participating in
/// Blender's vertical multi-drag (`dragmode 2 -> 3` in `kit_core.c`).
abstract class BuiMultiNumberTarget {
  Rect? get globalBounds;
  double get currentNumericValue;
  bool get isMultiSelected;
  set isMultiSelected(bool value);

  /// Scrubs relative to [baseValue] given horizontal pixel delta [dx],
  /// `shiftPressed`, and `ctrlPressed`.
  void applyMultiScrub({
    required double baseValue,
    required double dx,
    required bool shiftPressed,
    required bool ctrlPressed,
  });

  /// Directly restores [value] (used on `Esc` cancel or grouped `Ctrl+Z` undo).
  void restoreMultiValue(double value);
}

/// Coordinates `2px`-sampled drag-toggle sweeps and up-to-32-widget vertical
/// multi-number drags (`kit_core.c`).
class BuiPointerSweepArena {
  final Set<BuiSweepToggleTarget> _toggleTargets = <BuiSweepToggleTarget>{};
  final Set<BuiMultiNumberTarget> _numberTargets = <BuiMultiNumberTarget>{};

  // Active toggle sweep state
  bool _isToggleSweeping = false;
  String? _activeSweepGroup;
  bool _targetSweepBool = false;
  Offset? _lastSweepPos;
  final Map<BuiSweepToggleTarget, bool> _sweepInitialValues =
      <BuiSweepToggleTarget, bool>{};

  // Active vertical multi-number drag state
  static const int maxMultiNumberTargets = 32;
  bool _isCollectingMultiNumbers = false;
  bool _isScrubbingMultiNumbers = false;
  Offset _multiOriginPos = Offset.zero;
  Offset _multiScrubAnchorPos = Offset.zero;
  bool _lastMultiShift = false;
  final Map<BuiMultiNumberTarget, double> _multiInitialValues =
      <BuiMultiNumberTarget, double>{};
  final Map<BuiMultiNumberTarget, double> _multiAnchorValues =
      <BuiMultiNumberTarget, double>{};

  bool get isToggleSweeping => _isToggleSweeping;
  bool get isMultiNumberActive =>
      _isCollectingMultiNumbers || _isScrubbingMultiNumbers;

  void registerToggleTarget(BuiSweepToggleTarget target) {
    _toggleTargets.add(target);
  }

  void unregisterToggleTarget(BuiSweepToggleTarget target) {
    _toggleTargets.remove(target);
  }

  void registerNumberTarget(BuiMultiNumberTarget target) {
    _numberTargets.add(target);
  }

  void unregisterNumberTarget(BuiMultiNumberTarget target) {
    if (target.isMultiSelected) target.isMultiSelected = false;
    _numberTargets.remove(target);
  }

  // ---------------------------------------------------------------------------
  // 2px-Interpolated Toggle Sweep
  // ---------------------------------------------------------------------------

  void beginToggleSweep({
    required BuiSweepToggleTarget initiator,
    required bool newState,
    required Offset globalPosition,
  }) {
    _isToggleSweeping = true;
    _activeSweepGroup = initiator.sweepGroup;
    _targetSweepBool = newState;
    _lastSweepPos = globalPosition;
    _sweepInitialValues.clear();
    _sweepInitialValues[initiator] = !newState;
    initiator.applySweepValue(newState);
  }

  void updateToggleSweep(Offset globalPosition) {
    if (!_isToggleSweeping || _lastSweepPos == null) return;
    final from = _lastSweepPos!;
    final to = globalPosition;
    _lastSweepPos = to;

    final dist = (to - from).distance;
    final steps = math.max(1, (dist / 2.0).ceil());
    for (var s = 1; s <= steps; s++) {
      final t = s / steps;
      final sample = Offset.lerp(from, to, t)!;
      for (final target in _toggleTargets) {
        if (target.sweepGroup != _activeSweepGroup) continue;
        final rect = target.globalSweepBounds;
        if (rect != null && rect.contains(sample)) {
          if (!_sweepInitialValues.containsKey(target)) {
            _sweepInitialValues[target] = target.sweepValue;
          }
          if (target.sweepValue != _targetSweepBool) {
            target.applySweepValue(_targetSweepBool);
          }
        }
      }
    }
  }

  void endToggleSweep(BuiUndoStack undoStack, {bool cancel = false}) {
    if (!_isToggleSweeping) return;
    final snapshotBefore = Map<BuiSweepToggleTarget, bool>.of(
      _sweepInitialValues,
    );
    final desired = _targetSweepBool;

    _isToggleSweeping = false;
    _activeSweepGroup = null;
    _lastSweepPos = null;
    _sweepInitialValues.clear();

    if (cancel) {
      for (final entry in snapshotBefore.entries) {
        entry.key.applySweepValue(entry.value);
      }
      return;
    }

    if (snapshotBefore.isNotEmpty) {
      undoStack.push(
        BuiUndoCommand(
          label: 'Toggle Sweep (${snapshotBefore.length})',
          undo: () {
            for (final e in snapshotBefore.entries) {
              e.key.applySweepValue(e.value);
            }
          },
          redo: () {
            for (final e in snapshotBefore.entries) {
              e.key.applySweepValue(desired);
            }
          },
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Vertical Multi-Number Drag (`dragmode 2 -> 3`)
  // ---------------------------------------------------------------------------

  void beginMultiNumberCollection({
    required BuiMultiNumberTarget initiator,
    required Offset globalPosition,
  }) {
    _clearMultiSelection();
    _isCollectingMultiNumbers = true;
    _isScrubbingMultiNumbers = false;
    _multiOriginPos = globalPosition;
    _multiInitialValues[initiator] = initiator.currentNumericValue;
    initiator.isMultiSelected = true;
  }

  void updateMultiNumberDrag(
    Offset globalPosition, {
    required bool shiftPressed,
    required bool ctrlPressed,
    required double unitSize,
  }) {
    if (_isCollectingMultiNumbers) {
      // Sample along vertical sweep from origin to current position to collect stacked fields.
      final dist = (globalPosition - _multiOriginPos).distance;
      final steps = math.max(1, (dist / 2.0).ceil());
      for (var s = 1; s <= steps; s++) {
        final sample = Offset.lerp(_multiOriginPos, globalPosition, s / steps)!;
        for (final target in _numberTargets) {
          if (_multiInitialValues.length >= maxMultiNumberTargets) break;
          if (_multiInitialValues.containsKey(target)) continue;
          final rect = target.globalBounds;
          if (rect != null && rect.contains(sample)) {
            _multiInitialValues[target] = target.currentNumericValue;
            target.isMultiSelected = true;
          }
        }
      }

      // Transition from vertical collection (`dragmode 2`) to horizontal multi-scrub (`dragmode 3`)
      // as soon as horizontal motion exceeds `0.25 * unit` once >1 fields are collected (or horizontal turn).
      final dxFromOrigin = (globalPosition.dx - _multiOriginPos.dx).abs();
      if (_multiInitialValues.length >= 2 && dxFromOrigin >= unitSize * 0.25) {
        _isCollectingMultiNumbers = false;
        _isScrubbingMultiNumbers = true;
        _multiScrubAnchorPos = globalPosition;
        _lastMultiShift = shiftPressed;
        _multiAnchorValues
          ..clear()
          ..addAll(_multiInitialValues);
      }
    }

    if (_isScrubbingMultiNumbers) {
      if (shiftPressed != _lastMultiShift) {
        // Re-anchor mid-drag so toggling Shift never jumps values!
        _lastMultiShift = shiftPressed;
        _multiScrubAnchorPos = globalPosition;
        for (final t in _multiInitialValues.keys) {
          _multiAnchorValues[t] = t.currentNumericValue;
        }
      }
      final dx = globalPosition.dx - _multiScrubAnchorPos.dx;
      for (final entry in _multiAnchorValues.entries) {
        entry.key.applyMultiScrub(
          baseValue: entry.value,
          dx: dx,
          shiftPressed: shiftPressed,
          ctrlPressed: ctrlPressed,
        );
      }
    }
  }

  void endMultiNumberDrag(BuiUndoStack undoStack, {bool cancel = false}) {
    if (!isMultiNumberActive) return;
    final before = Map<BuiMultiNumberTarget, double>.of(_multiInitialValues);
    final after = <BuiMultiNumberTarget, double>{
      for (final t in before.keys) t: t.currentNumericValue,
    };

    _clearMultiSelection();

    if (cancel) {
      for (final e in before.entries) {
        e.key.restoreMultiValue(e.value);
      }
      return;
    }

    final anyChanged = before.entries.any((e) => after[e.key] != e.value);
    if (anyChanged) {
      undoStack.push(
        BuiUndoCommand(
          label: 'Multi-Field Edit (${before.length})',
          undo: () {
            for (final e in before.entries) {
              e.key.restoreMultiValue(e.value);
            }
          },
          redo: () {
            for (final e in after.entries) {
              e.key.restoreMultiValue(e.value);
            }
          },
        ),
      );
    }
  }

  void _clearMultiSelection() {
    for (final t in _multiInitialValues.keys) {
      t.isMultiSelected = false;
    }
    _isCollectingMultiNumbers = false;
    _isScrubbingMultiNumbers = false;
    _multiInitialValues.clear();
    _multiAnchorValues.clear();
  }
}
