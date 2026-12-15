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

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Interface implemented by Blender value controls (`NumberField`, `NumberSlider`,
/// `VectorField`, `Checkbox`, `Toggle`, `Dropdown`, `EnumRow`, `ColorSwatch`,
/// `TextField`) so hover-first keyboard shortcuts (`Ctrl+C`, `Ctrl+V`,
/// `Ctrl+Alt+C`, `Ctrl+Alt+V`, `Backspace`, `-`, `Ctrl+Wheel`, right-click)
/// work immediately without clicking to focus (`kit_core.c`).
abstract class BuiHoveredValueTarget {
  /// Returns serialized clipboard string for `Ctrl+C`, or `null` if copying is
  /// disallowed (e.g. `password: true`).
  String? onHoverCopy();

  /// Applies pasted clipboard text for `Ctrl+V`. Returns `true` if handled.
  bool onHoverPaste(String text);

  /// Optional vector tuple copy (`Ctrl+Alt+C`), e.g. `"[1.0, 2.0, 3.0]"`.
  String? onHoverCopyVector() => null;

  /// Optional vector tuple paste (`Ctrl+Alt+V`).
  bool onHoverPasteVector(String text) => false;

  /// Resets to `defaultValue` on `Backspace`. Returns `true` if handled.
  bool onHoverResetToDefault() => false;

  /// Negates numeric value on `-` / `NumpadSubtract`. Returns `true` if handled.
  bool onHoverNegate() => false;

  /// Steps value/enum/tab on `Ctrl+Wheel` (`steps`: `+1` up / `-1` down).
  bool onHoverWheelStep(int steps) => false;

  /// Whether `Reset to Default Value` should appear enabled in right-click menu.
  bool get canResetToDefault => false;
}

/// Registry routing Blender's hover-first shortcuts and safe clipboard operations.
class BuiHoverRegistry {
  static const int maxClipboardChars = 65536;

  BuiHoveredValueTarget? _current;

  /// Optional in-memory clipboard override for deterministic unit/widget tests.
  String? debugClipboardOverride;

  BuiHoveredValueTarget? get current => _current;

  void enter(BuiHoveredValueTarget target) {
    _current = target;
  }

  void exit(BuiHoveredValueTarget target) {
    if (identical(_current, target)) {
      _current = null;
    }
  }

  Future<String?> readClipboardSafe() async {
    if (debugClipboardOverride != null) {
      return _sanitizeClipboard(debugClipboardOverride!);
    }
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final raw = data?.text;
      if (raw == null) return null;
      return _sanitizeClipboard(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeClipboardSafe(String text) async {
    final clean = _sanitizeClipboard(text);
    if (clean == null) return;
    if (debugClipboardOverride != null) {
      debugClipboardOverride = clean;
      return;
    }
    try {
      await Clipboard.setData(ClipboardData(text: clean));
    } catch (_) {
      // Ignore platform clipboard unavailability.
    }
  }

  static String? _sanitizeClipboard(String input) {
    if (input.isEmpty) return null;
    final truncated = input.length > maxClipboardChars
        ? input.substring(0, maxClipboardChars)
        : input;
    // Strip null bytes and unpaired surrogates.
    final sanitized = String.fromCharCodes(
      truncated.runes.where((r) => r != 0),
    );
    return sanitized.isEmpty ? null : sanitized;
  }

  /// Dispatches a key press to [_current] when no inline text editor holds focus.
  KeyEventResult handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final target = _current;
    if (target == null) return KeyEventResult.ignored;

    final hw = HardwareKeyboard.instance;
    final ctrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    final alt = hw.isAltPressed;
    final shift = hw.isShiftPressed;
    final key = event.logicalKey;

    if (ctrlOrMeta && alt && !shift && key == LogicalKeyboardKey.keyC) {
      final vec = target.onHoverCopyVector() ?? target.onHoverCopy();
      if (vec != null) {
        unawaited(writeClipboardSafe(vec));
        return KeyEventResult.handled;
      }
    }

    if (ctrlOrMeta && alt && !shift && key == LogicalKeyboardKey.keyV) {
      unawaited(() async {
        final clip = await readClipboardSafe();
        if (clip != null && identical(_current, target)) {
          if (!target.onHoverPasteVector(clip)) {
            target.onHoverPaste(clip);
          }
        }
      }());
      return KeyEventResult.handled;
    }

    if (ctrlOrMeta && !alt && !shift && key == LogicalKeyboardKey.keyC) {
      final copied = target.onHoverCopy();
      if (copied != null) {
        unawaited(writeClipboardSafe(copied));
        return KeyEventResult.handled;
      }
    }

    if (ctrlOrMeta && !alt && !shift && key == LogicalKeyboardKey.keyV) {
      unawaited(() async {
        final clip = await readClipboardSafe();
        if (clip != null && identical(_current, target)) {
          target.onHoverPaste(clip);
        }
      }());
      return KeyEventResult.handled;
    }

    if (!ctrlOrMeta && !alt && !shift && key == LogicalKeyboardKey.backspace) {
      if (target.onHoverResetToDefault()) {
        return KeyEventResult.handled;
      }
    }

    if (!ctrlOrMeta &&
        !alt &&
        !shift &&
        (key == LogicalKeyboardKey.minus ||
            key == LogicalKeyboardKey.numpadSubtract)) {
      if (target.onHoverNegate()) {
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }
}
