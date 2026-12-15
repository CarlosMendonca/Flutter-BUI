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

import 'package:flutter/foundation.dart';

/// One reversible edit recorded in `BuiScope`'s Tier-2 undo history (`BK_undo` / `BK_redo`).
class BuiUndoCommand {
  BuiUndoCommand({
    required this.label,
    required this.undo,
    required this.redo,
    this.coalesceKey,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  final String label;
  final VoidCallback undo;
  final VoidCallback redo;

  /// Optional key used to coalesce typing bursts or continuous drags on the same
  /// control within [BuiUndoStack.coalesceWindow].
  final Object? coalesceKey;
  final DateTime timestamp;
}

/// 128-entry coalescing undo/redo ring buffer (`kit_core.c` undo stack).
class BuiUndoStack extends ChangeNotifier {
  BuiUndoStack({
    this.capacity = 128,
    this.coalesceWindow = const Duration(milliseconds: 500),
  });

  final int capacity;
  final Duration coalesceWindow;

  final List<BuiUndoCommand> _undoList = <BuiUndoCommand>[];
  final List<BuiUndoCommand> _redoList = <BuiUndoCommand>[];
  bool _isExecuting = false;

  bool get canUndo => _undoList.isNotEmpty;
  bool get canRedo => _redoList.isNotEmpty;
  int get undoCount => _undoList.length;
  int get redoCount => _redoList.length;
  String? get lastUndoLabel => _undoList.isEmpty ? null : _undoList.last.label;
  String? get lastRedoLabel => _redoList.isEmpty ? null : _redoList.last.label;

  List<String> get historyLabels =>
      _undoList.map((e) => e.label).toList(growable: false);

  /// Records a new command, coalescing with the top entry when [BuiUndoCommand.coalesceKey]
  /// matches within [coalesceWindow]. Ignored if triggered recursively during undo/redo.
  void push(BuiUndoCommand command) {
    if (_isExecuting) return;
    _redoList.clear();

    if (command.coalesceKey != null && _undoList.isNotEmpty) {
      final prev = _undoList.last;
      if (prev.coalesceKey == command.coalesceKey &&
          command.timestamp.difference(prev.timestamp) <= coalesceWindow) {
        _undoList[_undoList.length - 1] = BuiUndoCommand(
          label: command.label,
          undo: prev.undo,
          redo: command.redo,
          coalesceKey: command.coalesceKey,
          timestamp: command.timestamp,
        );
        notifyListeners();
        return;
      }
    }

    if (_undoList.length >= capacity) {
      _undoList.removeAt(0);
    }
    _undoList.add(command);
    notifyListeners();
  }

  /// Convenience helper recording `(before -> after)` transitions on a single value.
  void recordChange<T>({
    required String label,
    required T before,
    required T after,
    required ValueChanged<T> apply,
    Object? coalesceKey,
  }) {
    if (before == after || _isExecuting) return;
    push(
      BuiUndoCommand(
        label: label,
        coalesceKey: coalesceKey,
        undo: () => apply(before),
        redo: () => apply(after),
      ),
    );
  }

  bool undo() {
    if (_undoList.isEmpty || _isExecuting) return false;
    final cmd = _undoList.removeLast();
    _isExecuting = true;
    try {
      cmd.undo();
      _redoList.add(cmd);
    } finally {
      _isExecuting = false;
    }
    notifyListeners();
    return true;
  }

  bool redo() {
    if (_redoList.isEmpty || _isExecuting) return false;
    final cmd = _redoList.removeLast();
    _isExecuting = true;
    try {
      cmd.redo();
      _undoList.add(cmd);
    } finally {
      _isExecuting = false;
    }
    notifyListeners();
    return true;
  }

  void clear() {
    _undoList.clear();
    _redoList.clear();
    notifyListeners();
  }
}
