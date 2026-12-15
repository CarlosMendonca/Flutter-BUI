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

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

const MapEquality<BuiPanelCommand, String?> _kKeymapEq =
    MapEquality<BuiPanelCommand, String?>();
const ListEquality<String> _kListEq = ListEquality<String>();

/// Workspace keyboard commands (`Command` in `keymap.rs`).
enum BuiPanelCommand {
  navigationLeft('Panel to the left'),
  navigationRight('Panel to the right'),
  navigationUp('Panel above'),
  navigationDown('Panel below'),
  navigationOverview('Overview'),
  navigationBack('Back'),
  navigationForward('Forward'),
  navigationStepOut('Step out'),
  frameToggle('Frame panel'),
  panelNext('Next panel'),
  panelPrevious('Previous panel'),
  tabNext('Next tab'),
  tabPrevious('Previous tab'),
  viewClose('Close tab'),
  viewReopen('Reopen closed tab'),
  panelFloat('Float panel'),
  panelHide('Hide panel'),
  shortcutsToggle('Shortcuts');

  const BuiPanelCommand(this.label);

  final String label;
}

/// Modifier flags carried by a [BuiPanelKeystroke].
@immutable
class BuiKeyModifiers {
  const BuiKeyModifiers({
    this.control = false,
    this.alt = false,
    this.shift = false,
    this.meta = false,
  });

  static const BuiKeyModifiers none = BuiKeyModifiers();

  final bool control;
  final bool alt;
  final bool shift;
  final bool meta;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiKeyModifiers &&
          other.control == control &&
          other.alt == alt &&
          other.shift == shift &&
          other.meta == meta);

  @override
  int get hashCode => Object.hash(control, alt, shift, meta);
}

/// Platform-agnostic keystroke representation matching DOM and BUI key names.
@immutable
class BuiPanelKeystroke {
  const BuiPanelKeystroke({
    required this.key,
    this.modifiers = BuiKeyModifiers.none,
  });

  final String key;
  final BuiKeyModifiers modifiers;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelKeystroke &&
          other.key == key &&
          other.modifiers == modifiers);

  @override
  int get hashCode => Object.hash(key, modifiers);
}

const Map<String, String> _kKeyAliases = <String, String>{
  'arrowleft': 'left',
  'arrowright': 'right',
  'arrowup': 'up',
  'arrowdown': 'down',
  'return': 'enter',
  'kp_enter': 'enter',
  'numpad enter': 'enter',
  'iso_left_tab': 'tab',
  'esc': 'escape',
  ' ': 'space',
  'slash': '/',
  'question': '?',
  'plus': '+',
  'minus': '-',
  'shift_l': 'shift',
  'shift_r': 'shift',
  'control_l': 'control',
  'control_r': 'control',
  'alt_l': 'alt',
  'alt_r': 'alt',
  'super_l': 'meta',
  'super_r': 'meta',
  'meta_l': 'meta',
  'meta_r': 'meta',
};

/// Canonicalizes a key name across DOM (`ArrowLeft`, `Enter`) and BUI keysyms
/// (`Left`, `Return`, `ISO_Left_Tab`, `slash`).
String normalizePanelKey(String name) {
  final lower = name.toLowerCase();
  return _kKeyAliases[lower] ?? lower;
}

@immutable
class _ParsedCombo {
  const _ParsedCombo({
    required this.key,
    required this.modifier,
    required this.ctrl,
    required this.meta,
    required this.alt,
    required this.shift,
  });

  final String key;
  final bool modifier;
  final bool ctrl;
  final bool meta;
  final bool alt;
  final bool shift;

  bool matches(BuiPanelKeystroke keystroke, {required bool isMac}) {
    final m = keystroke.modifiers;
    final primaryCtrl = isMac ? ctrl : (ctrl || modifier);
    final primaryMeta = isMac ? (meta || modifier) : meta;
    // Also support BUI's convention where Cmd may arrive as control on macOS
    // if meta is false and the combo uses Mod.
    final modMatches = isMac
        ? ((m.meta == primaryMeta && m.control == primaryCtrl) ||
              (modifier && !ctrl && !meta && !m.meta && m.control))
        : (m.control == primaryCtrl && m.meta == primaryMeta);
    return modMatches &&
        m.alt == alt &&
        m.shift == shift &&
        normalizePanelKey(keystroke.key) == key;
  }
}

_ParsedCombo _parseCombo(String combo) {
  final rawParts = combo.split('+').map((String p) => p.trim()).toList();
  final last = rawParts.isEmpty ? '' : rawParts.removeLast();
  final key = last.isEmpty ? '+' : normalizePanelKey(last);
  bool has(String name) =>
      rawParts.any((String p) => p.toLowerCase() == name.toLowerCase());
  return _ParsedCombo(
    key: key,
    modifier: has('mod'),
    ctrl: has('ctrl') || has('control'),
    meta: has('meta') || has('cmd'),
    alt: has('alt') || has('option'),
    shift: has('shift'),
  );
}

/// Rebindable command keymap (`Keymap` & `Bindings` in `keymap.rs`).
@immutable
class BuiPanelsKeymap {
  BuiPanelsKeymap(Map<BuiPanelCommand, String?> bindings)
    : _bindings = Map<BuiPanelCommand, String?>.unmodifiable(bindings);

  /// Default BUI Panels shortcuts matching upstream `default_keymap()`.
  factory BuiPanelsKeymap.defaults() => BuiPanelsKeymap(_defaultMap);

  static const Map<BuiPanelCommand, String?> _defaultMap =
      <BuiPanelCommand, String?>{
        BuiPanelCommand.frameToggle: 'Mod+Shift+Enter',
        BuiPanelCommand.navigationBack: 'Mod+Alt+ArrowLeft',
        BuiPanelCommand.navigationForward: 'Mod+Alt+ArrowRight',
        BuiPanelCommand.navigationOverview: 'Mod+Alt+ArrowUp,Mod+0',
        BuiPanelCommand.navigationStepOut: 'Escape',
        BuiPanelCommand.navigationLeft: 'Alt+Shift+ArrowLeft',
        BuiPanelCommand.navigationRight: 'Alt+Shift+ArrowRight',
        BuiPanelCommand.navigationUp: 'Alt+Shift+ArrowUp',
        BuiPanelCommand.navigationDown: 'Alt+Shift+ArrowDown',
        BuiPanelCommand.shortcutsToggle: 'Mod+Shift+/,Mod+?,Mod+Shift+?',
        BuiPanelCommand.panelNext: 'F6',
        BuiPanelCommand.panelPrevious: 'Shift+F6',
        BuiPanelCommand.tabNext: 'Mod+Tab',
        BuiPanelCommand.tabPrevious: 'Mod+Shift+Tab',
        BuiPanelCommand.viewClose: 'Mod+W',
        BuiPanelCommand.viewReopen: 'Mod+Shift+T',
        BuiPanelCommand.panelFloat: null,
        BuiPanelCommand.panelHide: null,
      };

  final Map<BuiPanelCommand, String?> _bindings;

  Map<BuiPanelCommand, String?> get bindings => _bindings;

  String? bindingFor(BuiPanelCommand command) => _bindings[command];

  /// Returns a new keymap merging [overrides] onto this keymap.
  BuiPanelsKeymap mergedWith(Map<BuiPanelCommand, String?> overrides) {
    final next = Map<BuiPanelCommand, String?>.of(_bindings)..addAll(overrides);
    return BuiPanelsKeymap(next);
  }

  /// Returns a new keymap rebinding [command] to [combo] (or `null` to unbind).
  BuiPanelsKeymap rebind(BuiPanelCommand command, String? combo) {
    final next = Map<BuiPanelCommand, String?>.of(_bindings);
    next[command] = combo;
    return BuiPanelsKeymap(next);
  }

  /// Returns a new keymap with [command] unbound.
  BuiPanelsKeymap unbind(BuiPanelCommand command) => rebind(command, null);

  /// Returns all commands matching [keystroke] in canonical command order.
  List<BuiPanelCommand> matchingCommands(
    BuiPanelKeystroke keystroke, {
    bool isMac = false,
  }) {
    final matches = <BuiPanelCommand>[];
    for (final BuiPanelCommand cmd in BuiPanelCommand.values) {
      final combo = _bindings[cmd];
      if (combo != null && matchesCombo(keystroke, combo, isMac: isMac)) {
        matches.add(cmd);
      }
    }
    return matches;
  }

  /// Tests whether [keystroke] matches a comma-separated shortcut [combo].
  static bool matchesCombo(
    BuiPanelKeystroke keystroke,
    String combo, {
    bool isMac = false,
  }) {
    for (final String part in combo.split(',')) {
      final trimmed = part.trim();
      if (trimmed.isNotEmpty &&
          _parseCombo(trimmed).matches(keystroke, isMac: isMac)) {
        return true;
      }
    }
    return false;
  }

  /// Formats [command]'s primary binding for display in menus or shortcut sheets.
  String? formatBinding(BuiPanelCommand command, {bool isMac = false}) {
    final combo = _bindings[command];
    if (combo == null || combo.isEmpty) {
      return null;
    }
    return formatCombo(combo, isMac: isMac);
  }

  /// Formats the first shortcut in [combo] for display (`format_combo` in `keymap.rs`).
  static String formatCombo(String combo, {bool isMac = false}) {
    final first = combo.split(',').first.trim();
    final c = _parseCombo(first);
    final key = switch (c.key) {
      'left' => '←',
      'right' => '→',
      'up' => '↑',
      'down' => '↓',
      'enter' => isMac ? '↩' : 'Enter',
      final String k when k.length == 1 => k.toUpperCase(),
      final String k => k,
    };
    if (isMac) {
      return '${c.ctrl ? '⌃' : ''}'
          '${c.alt ? '⌥' : ''}'
          '${c.shift ? '⇧' : ''}'
          '${(c.modifier || c.meta) ? '⌘' : ''}$key';
    }
    final parts = <String>[
      if (c.modifier || c.ctrl) 'Ctrl',
      if (c.meta) 'Meta',
      if (c.alt) 'Alt',
      if (c.shift) 'Shift',
      key,
    ];
    return parts.join('+');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiPanelsKeymap &&
          _kKeymapEq.equals(_bindings, other._bindings));

  @override
  int get hashCode => _kKeymapEq.hash(_bindings);
}

/// Modifier/key chords controlling free-camera gestures (`GestureKeys` in `keymap.rs`).
@immutable
class BuiGestureKeys {
  BuiGestureKeys({
    List<String> pan = const <String>[],
    List<String> scale = const <String>['space'],
    List<String> rect = const <String>['Mod+Alt+Shift', 'Mod+Shift'],
    List<String> step = const <String>['Mod+Alt'],
    List<String> touchScale = const <String>['Ctrl'],
  }) : pan = List<String>.unmodifiable(pan),
       scale = List<String>.unmodifiable(scale),
       rect = List<String>.unmodifiable(rect),
       step = List<String>.unmodifiable(step),
       touchScale = List<String>.unmodifiable(touchScale);

  factory BuiGestureKeys.defaults() => BuiGestureKeys();

  final List<String> pan;
  final List<String> scale;
  final List<String> rect;
  final List<String> step;
  final List<String> touchScale;

  /// Checks whether [modifiers] and currently [heldKeys] satisfy any chord in [combos].
  static bool matchesChord(
    BuiKeyModifiers modifiers,
    List<String> combos,
    Set<String> heldKeys, {
    bool isMac = false,
  }) {
    for (final String combo in combos) {
      var ctrl = false;
      var meta = false;
      var alt = false;
      var shift = false;
      final keys = <String>[];
      for (final String raw in combo.split('+')) {
        final part = raw.trim();
        if (part.isEmpty) {
          continue;
        }
        switch (part.toLowerCase()) {
          case 'mod':
            if (isMac) {
              meta = true;
            } else {
              ctrl = true;
            }
          case 'ctrl' || 'control':
            ctrl = true;
          case 'meta' || 'cmd':
            meta = true;
          case 'alt' || 'option':
            alt = true;
          case 'shift':
            shift = true;
          default:
            keys.add(normalizePanelKey(part));
        }
      }
      final modOk = isMac
          ? ((modifiers.meta == meta && modifiers.control == ctrl) ||
                (meta && !ctrl && !modifiers.meta && modifiers.control))
          : (modifiers.control == ctrl && modifiers.meta == meta);
      if (modOk &&
          modifiers.alt == alt &&
          modifiers.shift == shift &&
          keys.every(heldKeys.contains)) {
        return true;
      }
    }
    return false;
  }

  /// Whether [key] is a non-modifier chord key referenced by pan/scale/rect.
  bool isChordKey(String key) {
    final normalized = normalizePanelKey(key);
    for (final List<String> list in <List<String>>[pan, scale, rect]) {
      for (final String combo in list) {
        for (final String raw in combo.split('+')) {
          final part = raw.trim().toLowerCase();
          if (part.isEmpty ||
              part == 'mod' ||
              part == 'ctrl' ||
              part == 'control' ||
              part == 'meta' ||
              part == 'cmd' ||
              part == 'alt' ||
              part == 'option' ||
              part == 'shift') {
            continue;
          }
          if (normalizePanelKey(part) == normalized) {
            return true;
          }
        }
      }
    }
    return false;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiGestureKeys &&
          _kListEq.equals(other.pan, pan) &&
          _kListEq.equals(other.scale, scale) &&
          _kListEq.equals(other.rect, rect) &&
          _kListEq.equals(other.step, step) &&
          _kListEq.equals(other.touchScale, touchScale));

  @override
  int get hashCode => Object.hash(
    _kListEq.hash(pan),
    _kListEq.hash(scale),
    _kListEq.hash(rect),
    _kListEq.hash(step),
    _kListEq.hash(touchScale),
  );
}
