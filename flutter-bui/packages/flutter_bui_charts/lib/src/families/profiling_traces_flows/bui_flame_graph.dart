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

import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';

import '../../core/core.dart';

const int _kNoneNode = -1;
const String _kRootLabel = 'total';
const double _kCollapseThreshold = 0.99;
const double _kRowHeight = 22.0;
const int _kMaxCallMatches = 50;
const double _kSplitWidth = 800.0;
const double _kStackedMin = 160.0;
const double _kMuteThreshold = 10.0;
const double _kHideThreshold = 0.5;
const double _kLabelThreshold = 20.0;
const double _kBarBorder = 0.5;
const double _kTextPadding = 4.0;
const double _kTextSize = 11.5;
const double _kStripWidth = 3.0;
const double _kStripMargin = 4.0;
const double _kStripTextOffset = 2.0;
const Color _kBarTextColor = Color(0xFF222222);
const Color _kStripColor = Color(0xFF666666);
const double _kAncestorLighten = 0.15;
const int _kDiffLegendSteps = 12;

/// Unit of profile sample values (`SampleUnit` in `flame_graph/options.rs`).
enum BuiFlameSampleUnit {
  count('Count'),
  nanoseconds('Time'),
  bytes('RAM');

  const BuiFlameSampleUnit(this.title);

  final String title;

  String format(double value) {
    switch (this) {
      case BuiFlameSampleUnit.count:
        return BuiChartFormat.short(value);
      case BuiFlameSampleUnit.nanoseconds:
        return BuiChartFormat.nanoseconds(value);
      case BuiFlameSampleUnit.bytes:
        return BuiChartFormat.bytes(value);
    }
  }
}

/// Frame color scheme (`FlameColors` in `flame_graph/options.rs`).
enum BuiFlameColors {
  byPackage('By package name'),
  byValue('By value'),
  diff('Default (green to red)'),
  diffColorBlind('Color blind (blue to red)');

  const BuiFlameColors(this.label);

  final String label;

  bool get isDiff =>
      this == BuiFlameColors.diff || this == BuiFlameColors.diffColorBlind;

  static BuiFlameColors defaultFor({required bool diff}) =>
      diff ? BuiFlameColors.diff : BuiFlameColors.byPackage;

  static List<BuiFlameColors> choicesFor({required bool diff}) => diff
      ? const <BuiFlameColors>[
          BuiFlameColors.diff,
          BuiFlameColors.diffColorBlind,
        ]
      : const <BuiFlameColors>[
          BuiFlameColors.byPackage,
          BuiFlameColors.byValue,
        ];
}

/// Frame text label alignment (`LabelAlign` in `flame_graph/options.rs`).
enum BuiFlameLabelAlign { left, right }

/// Available flame graph panes (`Pane` in `flame_graph/options.rs`).
enum BuiFlamePane {
  topTable('Top Table'),
  flameGraph('Flame Graph'),
  callTree('Call Tree');

  const BuiFlamePane(this.label);

  final String label;
}

/// Single or dual-pane flame graph layout (`PaneLayout` in `flame_graph/options.rs`).
@immutable
class BuiFlamePaneLayout {
  const BuiFlamePaneLayout.single(this.primary) : secondary = null;

  const BuiFlamePaneLayout.split(this.primary, BuiFlamePane this.secondary);

  static const BuiFlamePaneLayout defaultSplit = BuiFlamePaneLayout.split(
    BuiFlamePane.topTable,
    BuiFlamePane.flameGraph,
  );

  final BuiFlamePane primary;
  final BuiFlamePane? secondary;

  BuiFlamePaneLayout withSlot(int slot, BuiFlamePane pane) {
    if (secondary == null) {
      return BuiFlamePaneLayout.single(pane);
    }
    if (slot == 0) {
      return BuiFlamePaneLayout.split(pane, secondary!);
    }
    return BuiFlamePaneLayout.split(primary, pane);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuiFlamePaneLayout &&
          other.primary == primary &&
          other.secondary == secondary);

  @override
  int get hashCode => Object.hash(primary, secondary);
}

/// Selected frame metadata passed to [BuiFlameFrameAction] callbacks (`Selected`).
@immutable
class BuiFlameSelectedFrame {
  const BuiFlameSelectedFrame({
    required this.label,
    required this.total,
    required this.selfValue,
    required this.level,
  });

  final String label;
  final double total;
  final double selfValue;
  final int level;
}

/// Custom frame context-menu action (`FrameAction` in `flame_graph/options.rs`).
@immutable
class BuiFlameFrameAction {
  const BuiFlameFrameAction({required this.label, required this.onRun});

  final String label;
  final void Function(BuiFlameSelectedFrame selected) onRun;
}

@immutable
class _ProfileSample {
  const _ProfileSample({
    required this.labelId,
    required this.level,
    required this.value,
    required this.selfValue,
    required this.valueRight,
    required this.selfRight,
  });

  final int labelId;
  final int level;
  final double value;
  final double selfValue;
  final double valueRight;
  final double selfRight;
}

class _TrieNode {
  _TrieNode({required this.labelId});

  final int labelId;
  int first = _kNoneNode;
  int last = _kNoneNode;
  int next = _kNoneNode;
  double valueLeft = 0.0;
  double valueRight = 0.0;
  double selfLeft = 0.0;
  double selfRight = 0.0;
}

class _ProfileTrie {
  _ProfileTrie() {
    final rootId = _intern(_kRootLabel);
    _nodes.add(_TrieNode(labelId: rootId));
  }

  final List<String> _labels = <String>[];
  final Map<String, int> _labelIds = <String, int>{};
  final List<_TrieNode> _nodes = <_TrieNode>[];
  final Map<(int, int), int> _children = <(int, int), int>{};

  int _intern(String label) {
    final existing = _labelIds[label];
    if (existing != null) return existing;
    final id = _labels.length;
    _labels.add(label);
    _labelIds[label] = id;
    return id;
  }

  int _child(int parent, String label) {
    final labelId = _intern(label);
    final key = (parent, labelId);
    final existing = _children[key];
    if (existing != null) return existing;
    final id = _nodes.length;
    _nodes.add(_TrieNode(labelId: labelId));
    final parentNode = _nodes[parent];
    if (parentNode.last == _kNoneNode) {
      parentNode.first = id;
    } else {
      _nodes[parentNode.last].next = id;
    }
    parentNode.last = id;
    _children[key] = id;
    return id;
  }

  void addStack(Iterable<String> frames, double left, double right) {
    var node = 0;
    _nodes[0].valueLeft += left;
    _nodes[0].valueRight += right;
    for (final frame in frames) {
      node = _child(node, frame);
      _nodes[node].valueLeft += left;
      _nodes[node].valueRight += right;
    }
    _nodes[node].selfLeft += left;
    _nodes[node].selfRight += right;
  }

  void mergeProfile(BuiProfile profile, {required bool rightSide}) {
    final path = <int>[];
    for (final sample in profile._samples) {
      if (path.length > sample.level) {
        path.removeRange(sample.level, path.length);
      }
      final parent = path.isEmpty ? 0 : path.last;
      final label = profile._labels[sample.labelId];
      final node = (sample.level == 0 && label == _kRootLabel)
          ? 0
          : _child(parent, label);
      final entry = _nodes[node];
      if (rightSide) {
        entry.valueRight += sample.value;
        entry.selfRight += sample.selfValue;
      } else {
        entry.valueLeft += sample.value;
        entry.selfLeft += sample.selfValue;
      }
      path.add(node);
    }
  }

  BuiProfile toProfile({required bool diff}) {
    final samples = <_ProfileSample>[];
    final stack = <(int, int)>[(0, 0)];
    while (stack.isNotEmpty) {
      final (node, level) = stack.removeLast();
      final entry = _nodes[node];
      samples.add(
        _ProfileSample(
          labelId: entry.labelId,
          level: level,
          value: entry.valueLeft,
          selfValue: entry.selfLeft,
          valueRight: entry.valueRight,
          selfRight: entry.selfRight,
        ),
      );
      final childrenToPush = <int>[];
      var child = entry.first;
      while (child != _kNoneNode) {
        childrenToPush.add(child);
        child = _nodes[child].next;
      }
      for (var i = childrenToPush.length - 1; i >= 0; i--) {
        stack.add((childrenToPush[i], level + 1));
      }
    }
    return BuiProfile._(
      labels: List<String>.unmodifiable(_labels),
      samples: List<_ProfileSample>.unmodifiable(samples),
      isDiff: diff,
    );
  }
}

/// CPU, memory, wall-time, or differential call-stack profile (`Profile` in
/// `addons/bui-charts/src/flame_graph/profile.rs`).
@immutable
class BuiProfile {
  const BuiProfile._({
    required this._labels,
    required this._samples,
    required this.isDiff,
  });

  const BuiProfile.empty()
    : _labels = const <String>[],
      _samples = const <_ProfileSample>[],
      isDiff = false;

  /// Parses folded call stacks (`"main;parse;lex 42\n..."`).
  factory BuiProfile.fromFolded(String folded) {
    final trie = _ProfileTrie();
    var anyAdded = false;
    for (final rawLine in folded.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final wsMatch = RegExp(r'\s+(\S+)$').firstMatch(line);
      if (wsMatch == null) continue;
      final count = double.tryParse(wsMatch.group(1)!);
      if (count == null || !count.isFinite) continue;
      final stackPart = line.substring(0, wsMatch.start).trim();
      if (stackPart.isEmpty) continue;
      final frames = stackPart
          .split(';')
          .where((String f) => f.isNotEmpty)
          .toList(growable: false);
      if (frames.isEmpty) continue;
      trie.addStack(frames, count, 0.0);
      anyAdded = true;
    }
    if (!anyAdded) return const BuiProfile.empty();
    return trie.toProfile(diff: false);
  }

  /// Builds a profile from depth-first nested-set rows `(level, label, value, selfValue)`.
  factory BuiProfile.fromNestedSet(
    Iterable<(int, String, double, double)> rows,
  ) {
    return _collect(
      rows.map(
        ((int, String, double, double) r) => (r.$1, r.$2, r.$3, r.$4, 0.0, 0.0),
      ),
      diff: false,
    );
  }

  /// Builds a differential profile from `(level, label, valueLeft, selfLeft, valueRight, selfRight)`.
  factory BuiProfile.diffFromNestedSet(
    Iterable<(int, String, double, double, double, double)> rows,
  ) {
    return _collect(rows, diff: true);
  }

  /// Merges [baseline] and [comparison] into a differential profile (`Profile::diff`).
  factory BuiProfile.diff(BuiProfile baseline, BuiProfile comparison) {
    if (baseline.isEmpty && comparison.isEmpty) {
      return const BuiProfile.empty();
    }
    final trie = _ProfileTrie()
      ..mergeProfile(baseline, rightSide: false)
      ..mergeProfile(comparison, rightSide: true);
    return trie.toProfile(diff: true);
  }

  static BuiProfile _collect(
    Iterable<(int, String, double, double, double, double)> rows, {
    required bool diff,
  }) {
    final labels = <String>[];
    final ids = <String, int>{};
    int intern(String name) => ids.putIfAbsent(name, () {
      labels.add(name);
      return labels.length - 1;
    });

    final samples = <_ProfileSample>[];
    for (final r in rows) {
      samples.add(
        _ProfileSample(
          labelId: intern(r.$2),
          level: math.max(0, r.$1),
          value: r.$3,
          selfValue: r.$4,
          valueRight: r.$5,
          selfRight: r.$6,
        ),
      );
    }
    return BuiProfile._(
      labels: List<String>.unmodifiable(labels),
      samples: List<_ProfileSample>.unmodifiable(samples),
      isDiff: diff,
    );
  }

  final List<String> _labels;
  final List<_ProfileSample> _samples;
  final bool isDiff;

  bool get isEmpty => _samples.isEmpty;
  int get length => _samples.length;
}

// ============================================================================
// Color & Murmur3 helpers (`flame_graph/colors.rs`)
// ============================================================================

abstract final class _FlameColorEngine {
  static const List<(double, double, double)> _hslPalette =
      <(double, double, double)>[
        (24.0, 0.69, 0.60),
        (34.0, 0.65, 0.65),
        (194.0, 0.52, 0.61),
        (163.0, 0.45, 0.55),
        (211.0, 0.48, 0.60),
        (246.0, 0.40, 0.65),
        (305.0, 0.63, 0.79),
        (47.0, 1.00, 0.73),
      ];

  static const List<int> _rgbPalette = <int>[
    0xFFB7DBAB,
    0xFFF4D598,
    0xFF4E92F9,
    0xFFF9BA8F,
    0xFFF29191,
    0xFF82B5D8,
    0xFFE5A8E2,
    0xFFAEA2E0,
    0xFF9AC48A,
    0xFFF2C96D,
    0xFF65C5DB,
    0xFFF9934E,
    0xFFEA6460,
    0xFF5195CE,
    0xFFD683CE,
    0xFF806EB7,
  ];

  static const List<Color> colorBlindScale = <Color>[
    Color(0xFF1A85FF),
    Color(0xFF948E8E),
    Color(0xFFDC3220),
  ];

  static final List<RegExp> _packagePatterns = <RegExp>[
    RegExp(r'^(?<p>([^/]*/)*)(.*\.php+)(.*)$'),
    RegExp(r'^(?<p>([^/]*/)*)(.*\.py+)(.*)$'),
    RegExp(r'^(?<p>([^/]*/)*)(.*\.rb+)(.*)$'),
    RegExp(r'^(\./node_modules/)?(?<p>[^/]*)(.*\.?(jsx?|tsx?)?):(.*):(.*)$'),
    RegExp(r'^(?<p>.*?/.*?\.|.*?\.|.+)(.*)$'),
    RegExp(r'^(?<p>.+/)(.+\.)(.+)$'),
    RegExp(r'^(?<p>.+)\.(.+)\.(.+)\(.*\)$'),
    RegExp(r'^(?<p>.+?):.*$'),
    RegExp(r'^(?<p>[^:]+)'),
    RegExp(r'^(?<p>.+)$'),
  ];

  static int get paletteSize => _hslPalette.length + _rgbPalette.length;

  static Color paletteAt(int index) {
    final normalized = index % paletteSize;
    if (normalized < _hslPalette.length) {
      final (h, s, l) = _hslPalette[normalized];
      return HSLColor.fromAHSL(1.0, h, s, l).toColor();
    }
    return Color(_rgbPalette[normalized - _hslPalette.length]);
  }

  static String packageName(String label) {
    for (final pattern in _packagePatterns) {
      final m = pattern.firstMatch(label);
      final pkg = m?.namedGroup('p');
      if (pkg != null) return pkg;
    }
    return label;
  }

  static Color packageColor(String label, {required bool light}) {
    final hash = murmur3(packageName(label));
    final color = paletteAt(hash % paletteSize);
    if (!light) return color;
    return Color.from(
      alpha: color.a,
      red: (color.r + 0.15).clamp(0.0, 1.0),
      green: (color.g + 0.15).clamp(0.0, 1.0),
      blue: (color.b + 0.15).clamp(0.0, 1.0),
    );
  }

  static Color valueColor(double value, double total, (double, double) range) {
    final span = math.max(1e-9, range.$2 - range.$1);
    final intensity = total > 0.0
        ? (value / total / span).clamp(0.0, 1.0)
        : 0.0;
    final hue = (50.0 - 50.0 * intensity).clamp(0.0, 360.0);
    final light = ((65.0 + 7.0 * intensity) / 100.0).clamp(0.0, 1.0);
    return HSLColor.fromAHSL(1.0, hue, 1.0, light).toColor();
  }

  static Color diffColor(
    double left,
    double right,
    (double, double) totals,
    List<Color> scale,
  ) {
    final (totalLeft, totalRight) = totals;
    if (totalLeft <= 0.0 || totalRight <= 0.0) return scale[1];
    final before = _percent(left, totalLeft);
    final after = _percent(right, totalRight);
    final rawChange = before == 0.0
        ? (after == 0.0 ? 0.0 : 100.0)
        : ((after - before) / before * 100.0);
    final clamped = rawChange.clamp(-100.0, 100.0);
    if (clamped < 0.0) {
      return BuiChartColorMath.mix(scale[1], scale[0], -clamped / 100.0);
    }
    return BuiChartColorMath.mix(scale[1], scale[2], clamped / 100.0);
  }

  static Color lighten(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  static int _mul32(int a, int b) {
    final aLo = a & 0xFFFF;
    final aHi = (a >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final lo = aLo * bLo;
    final mid = ((aHi * bLo) + (aLo * bHi)) & 0xFFFF;
    return (lo + (mid << 16)) & 0xFFFFFFFF;
  }

  static int _rotl32(int v, int shift) =>
      ((v << shift) | ((v & 0xFFFFFFFF) >>> (32 - shift))) & 0xFFFFFFFF;

  static int murmur3(String key) {
    const c1 = 0xcc9e2d51;
    const c2 = 0x1b873593;
    int scramble(int k) => _mul32(_rotl32(_mul32(k, c1), 15), c2);

    var hash = 0;
    var length = 0;
    var block = 0;
    var filled = 0;
    for (final unit in key.codeUnits) {
      block |= (unit & 0xFF) << (8 * filled);
      filled++;
      length++;
      if (filled == 4) {
        hash =
            (_mul32(_rotl32(hash ^ scramble(block), 13), 5) + 0xe6546b64) &
            0xFFFFFFFF;
        block = 0;
        filled = 0;
      }
    }
    if (filled > 0) {
      hash = (hash ^ scramble(block)) & 0xFFFFFFFF;
    }
    hash = (hash ^ length) & 0xFFFFFFFF;
    hash ^= hash >>> 16;
    hash = _mul32(hash, 0x85ebca6b);
    hash ^= hash >>> 13;
    hash = _mul32(hash, 0xc2b2ae35);
    return (hash ^ (hash >>> 16)) & 0xFFFFFFFF;
  }
}

double _percent(double ticks, double total) {
  if (total == 0.0) return 0.0;
  return (10000.0 * ticks / total).roundToDouble() / 100.0;
}

double _change(double before, double after) {
  if (before == 0.0) {
    return after == 0.0 ? 0.0 : double.infinity;
  }
  return (after - before) / before * 100.0;
}

String _percentText(double value) {
  if (!value.isFinite) return value > 0 ? '+∞%' : '0%';
  return '${BuiChartFormat.trimmed(value)}%';
}

// ============================================================================
// Tree & Sandwich Engine (`flame_graph/tree.rs` & `model.rs`)
// ============================================================================

@immutable
class _TreeNode {
  const _TreeNode({
    required this.start,
    required this.value,
    required this.right,
    required this.level,
    required this.labelId,
    required this.parent,
    required this.end,
    required this.itemsStart,
    required this.itemsLen,
  });

  final double start;
  final double value;
  final double right;
  final int level;
  final int labelId;
  final int parent;
  final int end;
  final int itemsStart;
  final int itemsLen;

  bool contains(double ticks) => start <= ticks && ticks < start + value;

  _TreeNode copyWith({int? parent, int? end, int? level}) => _TreeNode(
    start: start,
    value: value,
    right: right,
    level: level ?? this.level,
    labelId: labelId,
    parent: parent ?? this.parent,
    end: end ?? this.end,
    itemsStart: itemsStart,
    itemsLen: itemsLen,
  );
}

class _FlameTree {
  const _FlameTree({
    required this.nodes,
    required this.sharedItems,
    required this.depth,
  });

  const _FlameTree.empty()
    : nodes = const <_TreeNode>[],
      sharedItems = const <int>[],
      depth = 0;

  factory _FlameTree.fromProfile(BuiProfile profile) {
    final samples = profile._samples;
    if (samples.isEmpty) return const _FlameTree.empty();
    final rawNodes = <_TreeNode>[];
    var depth = 0;
    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      var parent = i - 1;
      var sibling = _kNoneNode;
      while (parent != _kNoneNode && rawNodes[parent].level >= sample.level) {
        final node = rawNodes[parent];
        if (node.level == sample.level) {
          sibling = parent;
        }
        parent = node.parent;
      }
      final double start;
      if (sibling == _kNoneNode && parent == _kNoneNode) {
        start = 0.0;
      } else if (sibling == _kNoneNode) {
        start = rawNodes[parent].start;
      } else {
        start = rawNodes[sibling].start + rawNodes[sibling].value;
      }
      if (sample.level + 1 > depth) depth = sample.level + 1;
      rawNodes.add(
        _TreeNode(
          start: start,
          value: sample.value + sample.valueRight,
          right: sample.valueRight,
          level: sample.level,
          labelId: sample.labelId,
          parent: parent,
          end: _kNoneNode,
          itemsStart: i,
          itemsLen: 1,
        ),
      );
    }
    _closeSubtrees(rawNodes);
    return _FlameTree(
      nodes: List<_TreeNode>.unmodifiable(rawNodes),
      sharedItems: const <int>[],
      depth: depth,
    );
  }

  final List<_TreeNode> nodes;
  final List<int> sharedItems;
  final int depth;

  double get total => nodes.isEmpty ? 0.0 : nodes.first.value;

  Iterable<int> items(int id) sync* {
    final node = nodes[id];
    if (sharedItems.isNotEmpty) {
      for (var i = node.itemsStart; i < node.itemsStart + node.itemsLen; i++) {
        yield sharedItems[i];
      }
    } else {
      yield node.itemsStart;
    }
  }

  Iterable<int> children(int id) sync* {
    final end = nodes[id].end;
    var child = id + 1;
    while (child < end && child < nodes.length) {
      yield child;
      child = nodes[child].end;
    }
  }

  (double, double) selfValues(int id, BuiProfile profile) {
    var own = 0.0;
    var right = 0.0;
    for (final idx in items(id)) {
      final s = profile._samples[idx];
      own += s.selfValue;
      right += s.selfRight;
    }
    return (own, right);
  }

  int? hit(int row, double ticks, int? Function(int id) rowOf) {
    if (nodes.isEmpty) return null;
    var node = 0;
    while (node < nodes.length) {
      final current = nodes[node];
      if (!current.contains(ticks)) return null;
      if (rowOf(node) == row) return node;
      int? foundChild;
      for (final child in children(node)) {
        if (nodes[child].contains(ticks)) {
          foundChild = child;
          break;
        }
      }
      if (foundChild == null) return null;
      node = foundChild;
    }
    return null;
  }

  List<int> computeGroups() {
    final heads = List<int>.filled(nodes.length, _kNoneNode);
    for (var index = 0; index < nodes.length; index++) {
      final node = nodes[index];
      if (node.parent < 0 || node.parent >= nodes.length) continue;
      final parent = nodes[node.parent];
      final onlyChild = index == node.parent + 1 && node.end == parent.end;
      if (onlyChild && node.value > parent.value * _kCollapseThreshold) {
        final head = heads[node.parent] == _kNoneNode
            ? node.parent
            : heads[node.parent];
        heads[node.parent] = head;
        heads[index] = head;
      }
    }
    return heads;
  }

  _FlameTree buildSandwich(int labelId, {required bool callers}) {
    final roots = <(int, double, double)>[];
    for (var i = 0; i < nodes.length; i++) {
      if (nodes[i].labelId == labelId) {
        roots.add((i, nodes[i].value, nodes[i].right));
      }
    }
    if (roots.isEmpty) return const _FlameTree.empty();

    final pool = List<(int, double, double)>.of(roots);
    final queue = <(int, int, int, int)>[(_kNoneNode, 0, pool.length, 0)];
    final built = <_TreeNode>[];
    final mergedItems = <int>[];
    final ends = <double>[];
    var cursor = 0;

    while (cursor < queue.length) {
      final (parent, from, to, level) = queue[cursor++];
      if (from == to) continue;
      final id = built.length;
      var value = 0.0;
      var right = 0.0;
      final firstItem = mergedItems.length;
      for (var k = from; k < to; k++) {
        final entry = pool[k];
        value += entry.$2;
        right += entry.$3;
        mergedItems.addAll(items(entry.$1));
      }
      final double start;
      if (parent == _kNoneNode) {
        start = 0.0;
      } else {
        start = ends[parent];
        ends[parent] += value;
      }
      built.add(
        _TreeNode(
          start: start,
          value: value,
          right: right,
          level: level,
          labelId: nodes[pool[from].$1].labelId,
          parent: parent,
          end: _kNoneNode,
          itemsStart: firstItem,
          itemsLen: mergedItems.length - firstItem,
        ),
      );
      ends.add(start);

      final next = <(int, double, double)>[];
      for (var k = from; k < to; k++) {
        final (nodeIdx, v, r) = pool[k];
        if (callers) {
          final p = nodes[nodeIdx].parent;
          if (p != _kNoneNode) {
            next.add((p, v, r));
          }
        } else {
          for (final child in children(nodeIdx)) {
            final cNode = nodes[child];
            next.add((child, cNode.value, cNode.right));
          }
        }
      }
      final order = <int, int>{};
      for (var pos = 0; pos < next.length; pos++) {
        order.putIfAbsent(nodes[next[pos].$1].labelId, () => pos);
      }
      next.sort(
        ((int, double, double) a, (int, double, double) b) =>
            order[nodes[a.$1].labelId]!.compareTo(order[nodes[b.$1].labelId]!),
      );
      var s = 0;
      while (s < next.length) {
        final curLabel = nodes[next[s].$1].labelId;
        var e = s + 1;
        while (e < next.length && nodes[next[e].$1].labelId == curLabel) {
          e++;
        }
        final offset = pool.length;
        pool.addAll(next.getRange(s, e));
        queue.add((id, offset, pool.length, level + 1));
        s = e;
      }
    }

    return _depthFirst(built, mergedItems, reverseLevels: callers);
  }

  static void _closeSubtrees(List<_TreeNode> rawNodes) {
    final len = rawNodes.length;
    for (var id = 0; id < len; id++) {
      var open = id - 1;
      while (open != _kNoneNode && rawNodes[open].level >= rawNodes[id].level) {
        rawNodes[open] = rawNodes[open].copyWith(end: id);
        open = rawNodes[open].parent;
      }
    }
    var open = len - 1;
    while (open != _kNoneNode && open >= 0) {
      rawNodes[open] = rawNodes[open].copyWith(end: len);
      open = rawNodes[open].parent;
    }
  }

  static _FlameTree _depthFirst(
    List<_TreeNode> built,
    List<int> items, {
    required bool reverseLevels,
  }) {
    final len = built.length;
    if (len == 0) return const _FlameTree.empty();
    final firstChild = List<int>.filled(len, _kNoneNode);
    final lastChild = List<int>.filled(len, _kNoneNode);
    for (var id = len - 1; id >= 0; id--) {
      final p = built[id].parent;
      if (p != _kNoneNode) {
        firstChild[p] = id;
        if (lastChild[p] == _kNoneNode) lastChild[p] = id;
      }
    }
    final mapped = List<int>.filled(len, _kNoneNode);
    final out = <_TreeNode>[];
    final stack = <int>[0];
    while (stack.isNotEmpty) {
      final old = stack.removeLast();
      mapped[old] = out.length;
      final node = built[old];
      out.add(
        node.copyWith(
          parent: node.parent == _kNoneNode ? _kNoneNode : mapped[node.parent],
        ),
      );
      final first = firstChild[old];
      final last = lastChild[old];
      if (first != _kNoneNode) {
        for (var c = last; c >= first; c--) {
          if (built[c].parent == old) stack.add(c);
        }
      }
    }
    _closeSubtrees(out);
    var depth = 0;
    for (final n in out) {
      if (n.level + 1 > depth) depth = n.level + 1;
    }
    if (reverseLevels) {
      for (var i = 0; i < out.length; i++) {
        out[i] = out[i].copyWith(level: depth - 1 - out[i].level);
      }
    }
    return _FlameTree(
      nodes: List<_TreeNode>.unmodifiable(out),
      sharedItems: List<int>.unmodifiable(items),
      depth: depth,
    );
  }
}

enum _WhichCanvas { main, callers, callees }

enum _FlameColumn { symbol, own, total, baseline, comparison, diff }

@immutable
class _FlameSort {
  const _FlameSort({required this.column, required this.desc});

  final _FlameColumn column;
  final bool desc;

  _FlameSort toggled(_FlameColumn next) {
    if (column == next) {
      return _FlameSort(column: next, desc: !desc);
    }
    return _FlameSort(column: next, desc: true);
  }
}

enum _CallRootKind { all, callers, callees }

@immutable
class _LabelTotals {
  const _LabelTotals({
    this.own = 0.0,
    this.total = 0.0,
    this.ownRight = 0.0,
    this.totalRight = 0.0,
  });

  final double own;
  final double total;
  final double ownRight;
  final double totalRight;
}

List<_LabelTotals> _computeTotals(BuiProfile profile) {
  final count = profile._labels.length;
  final own = List<double>.filled(count, 0.0);
  final total = List<double>.filled(count, 0.0);
  final ownR = List<double>.filled(count, 0.0);
  final totalR = List<double>.filled(count, 0.0);
  final stack = <int>[];

  for (final sample in profile._samples) {
    if (stack.length > sample.level) {
      stack.removeRange(sample.level, stack.length);
    }
    final recursive = stack.contains(sample.labelId);
    own[sample.labelId] += sample.selfValue;
    ownR[sample.labelId] += sample.selfRight;
    if (!recursive) {
      total[sample.labelId] += sample.value;
      totalR[sample.labelId] += sample.valueRight;
    }
    stack.add(sample.labelId);
  }

  return List<_LabelTotals>.generate(
    count,
    (int i) => _LabelTotals(
      own: own[i],
      total: total[i],
      ownRight: ownR[i],
      totalRight: totalR[i],
    ),
    growable: false,
  );
}

List<bool> _markSearchMatches(String query, List<String> labels) {
  final found = List<bool>.filled(labels.length, false);
  if (query.trim().isEmpty) return found;
  for (final rawTerm in query.split(',')) {
    final term = rawTerm.trim();
    if (term.isEmpty) continue;
    var regexMatchedAny = false;
    try {
      final re = RegExp(term, caseSensitive: false);
      for (var i = 0; i < labels.length; i++) {
        if (re.hasMatch(labels[i])) {
          found[i] = true;
          regexMatchedAny = true;
        }
      }
    } on FormatException {
      // Fallback to fuzzy subsequence match below.
    }
    if (regexMatchedAny) continue;

    final needle = term.toLowerCase();
    for (var i = 0; i < labels.length; i++) {
      if (_fuzzySubsequence(labels[i].toLowerCase(), needle)) {
        found[i] = true;
      }
    }
  }
  return found;
}

bool _fuzzySubsequence(String haystack, String needle) {
  if (needle.isEmpty) return true;
  var j = 0;
  for (var i = 0; i < haystack.length && j < needle.length; i++) {
    if (haystack.codeUnitAt(i) == needle.codeUnitAt(j)) {
      j++;
    }
  }
  return j == needle.length;
}

// ============================================================================
// BuiFlameGraph Widget (`#6` `flame-graph`)
// ============================================================================

/// Interactive CPU, memory, time, and differential Flame Graph widget ported
/// 1:1 from `addons/bui-charts/src/flame_graph/`.
class BuiFlameGraph extends StatefulWidget {
  /// Creates an interactive flame graph widget for [data] or [listenableData].
  const BuiFlameGraph({
    super.key,
    this.data,
    this.listenableData,
    this.unit = BuiFlameSampleUnit.count,
    this.format,
    this.decimals,
    this.layout = BuiFlamePaneLayout.defaultSplit,
    this.header = true,
    this.colorScheme,
    this.textAlign = BuiFlameLabelAlign.left,
    this.collapsing = true,
    this.vertical = false,
    this.keepFocusOnDataChange = false,
    this.actions = const <BuiFlameFrameAction>[],
    this.semanticLabel = 'Flame Graph',
  });

  /// Static hierarchical call-stack profile to render.
  final BuiProfile? data;

  /// Reactive profile source that updates the flame graph when notified.
  final ValueListenable<BuiProfile>? listenableData;

  /// Measurement unit (`count`, `nanoseconds`, `bytes`, etc.) for sample totals.
  final BuiFlameSampleUnit unit;

  /// Optional custom formatter overriding [unit] for frame values and tooltips.
  final String Function(double value)? format;

  /// Fixed decimal precision applied when formatting numeric sample values.
  final int? decimals;

  /// Pane layout selecting flame graph, top table, call tree, or split view.
  final BuiFlamePaneLayout layout;

  /// Shows the top toolbar with search, view toggles, and reset controls.
  final bool header;

  /// Coloring mode for stack frames (by package, value intensity, or diff).
  final BuiFlameColors? colorScheme;

  /// Alignment (`left` or `right`) of frame labels inside clipped bars.
  final BuiFlameLabelAlign textAlign;

  /// Collapses long single-child chains into expandable summary groups.
  final bool collapsing;

  /// Renders the flame graph in vertical icicle orientation when `true`.
  final bool vertical;

  /// Preserves the currently focused frame when [data] or [listenableData] updates.
  final bool keepFocusOnDataChange;

  /// Custom context-menu actions displayed when right-clicking a frame bar.
  final List<BuiFlameFrameAction> actions;

  /// Screen-reader label announced for the flame graph widget.
  final String semanticLabel;

  @override
  State<BuiFlameGraph> createState() => _BuiFlameGraphState();
}

class _BuiFlameGraphState extends State<BuiFlameGraph> {
  late BuiFlamePaneLayout _layout = widget.layout;
  late BuiFlameColors? _colorSchemeOverride = widget.colorScheme;
  late BuiFlameLabelAlign _labelAlign = widget.textAlign;

  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final TextEditingController _callSearchCtrl = TextEditingController();
  final FocusNode _callSearchFocus = FocusNode();

  String _searchQuery = '';
  int? _highlightLabel;
  (_WhichCanvas, int)? _focusNode;
  int? _sandwichLabel;
  final SplayTreeSet<int> _expandedGroups = SplayTreeSet<int>();

  (_WhichCanvas, int, Offset, Size)? _hoverState;
  (_WhichCanvas, int, Offset, Size)? _menuState;

  _FlameSort _tableSort = const _FlameSort(
    column: _FlameColumn.own,
    desc: true,
  );
  _CallRootKind _callRootKind = _CallRootKind.all;
  int? _callRootLabel;
  final SplayTreeSet<int> _callExpanded = SplayTreeSet<int>()..add(0);
  _FlameSort _callSort = const _FlameSort(
    column: _FlameColumn.total,
    desc: true,
  );
  String _callQuery = '';
  int _callMatchIndex = 0;

  BuiProfile? _cachedProfile;
  _FlameTree _mainTree = const _FlameTree.empty();
  List<int> _heads = const <int>[];
  List<_LabelTotals> _totals = const <_LabelTotals>[];
  bool? _cachedLight;
  List<Color> _packageColors = const <Color>[];

  BuiProfile get _effectiveProfile =>
      widget.listenableData?.value ?? widget.data ?? const BuiProfile.empty();

  @override
  void initState() {
    super.initState();
    widget.listenableData?.addListener(_onListenableChanged);
  }

  @override
  void didUpdateWidget(BuiFlameGraph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenableData != widget.listenableData) {
      oldWidget.listenableData?.removeListener(_onListenableChanged);
      widget.listenableData?.addListener(_onListenableChanged);
    }
    if (oldWidget.layout != widget.layout) {
      _layout = widget.layout;
    }
    if (oldWidget.colorScheme != widget.colorScheme) {
      _colorSchemeOverride = widget.colorScheme;
    }
    if (oldWidget.textAlign != widget.textAlign) {
      _labelAlign = widget.textAlign;
    }
  }

  @override
  void dispose() {
    widget.listenableData?.removeListener(_onListenableChanged);
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _callSearchCtrl.dispose();
    _callSearchFocus.dispose();
    super.dispose();
  }

  void _onListenableChanged() {
    if (!mounted) return;
    setState(() {
      if (!widget.keepFocusOnDataChange) {
        _focusNode = null;
        _sandwichLabel = null;
        _expandedGroups.clear();
        _hoverState = null;
        _menuState = null;
      }
    });
  }

  void _ensureProfileCache(BuiProfile profile, {required bool isLight}) {
    if (!identical(_cachedProfile, profile)) {
      final hadPrevious = _cachedProfile != null;
      _cachedProfile = profile;
      _mainTree = _FlameTree.fromProfile(profile);
      _heads = _mainTree.computeGroups();
      _totals = _computeTotals(profile);
      _cachedLight = null;
      if (hadPrevious && !widget.keepFocusOnDataChange) {
        _focusNode = null;
        _sandwichLabel = null;
        _expandedGroups.clear();
        _hoverState = null;
        _menuState = null;
        _callRootKind = _CallRootKind.all;
        _callRootLabel = null;
        _callExpanded
          ..clear()
          ..add(0);
      }
    }
    if (_cachedLight != isLight ||
        _packageColors.length != profile._labels.length) {
      _cachedLight = isLight;
      _packageColors = <Color>[
        for (final label in profile._labels)
          _FlameColorEngine.packageColor(label, light: isLight),
      ];
    }
  }

  String _formatVal(double value) {
    if (widget.format != null) return widget.format!(value);
    if (widget.decimals != null) {
      return BuiChartFormat.fixed(value, widget.decimals!);
    }
    return widget.unit.format(value);
  }

  bool _isNodeHidden(int node) {
    if (!widget.collapsing || node < 0 || node >= _heads.length) return false;
    final head = _heads[node];
    return head != _kNoneNode &&
        head != node &&
        !_expandedGroups.contains(head);
  }

  int _groupSize(int head) {
    var count = 1;
    for (var i = head + 1; i < _heads.length && _heads[i] == head; i++) {
      count++;
    }
    return count;
  }

  (List<int>, int) _computeMainRows() {
    final nodes = _mainTree.nodes;
    final rows = List<int>.filled(nodes.length, 0);
    var maxDepth = 0;
    for (var id = 0; id < nodes.length; id++) {
      final node = nodes[id];
      var shift = 0;
      if (node.parent >= 0 && node.parent < nodes.length) {
        final parent = nodes[node.parent];
        final hiddenOffset = _isNodeHidden(node.parent) ? 1 : 0;
        shift = parent.level - rows[node.parent] + hiddenOffset;
      }
      final row = math.max(0, node.level - shift);
      rows[id] = row;
      if (!_isNodeHidden(id) && row + 1 > maxDepth) {
        maxDepth = row + 1;
      }
    }
    return (rows, maxDepth);
  }

  BuiFlameColors _effectiveScheme(BuiProfile profile) {
    final raw =
        _colorSchemeOverride ?? BuiFlameColors.defaultFor(diff: profile.isDiff);
    return raw.isDiff == profile.isDiff
        ? raw
        : BuiFlameColors.defaultFor(diff: profile.isDiff);
  }

  List<Color> _diffScale(BuiFlameColors scheme, BuiChartColors chartColors) {
    if (scheme == BuiFlameColors.diffColorBlind) {
      return _FlameColorEngine.colorBlindScale;
    }
    return <Color>[chartColors.good, chartColors.neutral, chartColors.bad];
  }

  void _resetAll() {
    setState(() {
      _searchQuery = '';
      _searchCtrl.clear();
      _highlightLabel = null;
      _focusNode = null;
      _sandwichLabel = null;
      _hoverState = null;
      _menuState = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = _effectiveProfile;
    if (profile.isEmpty) {
      return BuiChartSemantics.wrapChart(
        context: context,
        chartLabel: widget.semanticLabel,
        summaryValue: 'Empty profile',
        child: const BuiChartEmptyState(message: 'No profile samples'),
      );
    }

    final chartTheme = BuiChartTheme.of(context);
    _ensureProfileCache(profile, isLight: !chartTheme.isDark);
    final matches = _markSearchMatches(_searchQuery, profile._labels);

    return BuiChartSemantics.wrapChart(
      context: context,
      chartLabel: widget.semanticLabel,
      summaryValue:
          '${profile.length} frames, total ${_formatVal(_mainTree.total)}',
      onResetZoom: _focusNode != null
          ? () => setState(() => _focusNode = null)
          : null,
      onKeyEvent: (FocusNode _, KeyEvent event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          if (_menuState != null || _focusNode != null || _hoverState != null) {
            setState(() {
              _menuState = null;
              _hoverState = null;
              _focusNode = null;
            });
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final availW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 800.0;
          final availH = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 400.0;
          final canSplit =
              (widget.vertical && availH >= _kStackedMin * 2.2) ||
              (!widget.vertical && availW >= _kSplitWidth);
          final primaryPane = _layout.primary;
          final secondaryPane = canSplit ? _layout.secondary : null;

          Widget buildPane(BuiFlamePane kind) {
            switch (kind) {
              case BuiFlamePane.flameGraph:
                return _buildFlamePane(profile, chartTheme, matches);
              case BuiFlamePane.topTable:
                return _buildTopTablePane(profile, chartTheme, matches);
              case BuiFlamePane.callTree:
                return _buildCallTreePane(profile, chartTheme, availW);
            }
          }

          final Widget body;
          if (secondaryPane == null) {
            body = buildPane(primaryPane);
          } else if (widget.vertical) {
            body = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: _kStackedMin),
                    child: buildPane(primaryPane),
                  ),
                ),
                Container(height: 1.0, color: chartTheme.frame.border),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: _kStackedMin),
                    child: buildPane(secondaryPane),
                  ),
                ),
              ],
            );
          } else {
            body = Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(child: buildPane(primaryPane)),
                Container(width: 1.0, color: chartTheme.frame.border),
                Expanded(child: buildPane(secondaryPane)),
              ],
            );
          }

          return DecoratedBox(
            decoration: BoxDecoration(color: chartTheme.frame.background),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.header && availH >= 130.0)
                  _buildHeaderBar(chartTheme, canSplit: canSplit),
                Expanded(child: body),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderBar(BuiChartTheme chartTheme, {required bool canSplit}) {
    final scale = chartTheme.metrics.scale;
    final resettable =
        _searchQuery.isNotEmpty || _focusNode != null || _sandwichLabel != null;
    final secondary = canSplit ? _layout.secondary : null;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8.0 * scale,
        vertical: 6.0 * scale,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: chartTheme.frame.border)),
      ),
      child: Wrap(
        spacing: 6.0 * scale,
        runSpacing: 4.0 * scale,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 180.0 * scale,
            height: 24.0 * scale,
            child: _CompactSearchBox(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              placeholder: 'Search…',
              chartTheme: chartTheme,
              onChanged: (String value) {
                setState(() {
                  _highlightLabel = null;
                  _searchQuery = value;
                });
              },
            ),
          ),
          if (_searchQuery.isNotEmpty)
            _SmallToolbarButton(
              label: 'Clear',
              chartTheme: chartTheme,
              onTap: () => setState(() {
                _searchCtrl.clear();
                _searchQuery = '';
                _highlightLabel = null;
              }),
            ),
          if (resettable)
            _SmallToolbarButton(
              label: 'Reset',
              chartTheme: chartTheme,
              onTap: _resetAll,
            ),
          if (canSplit) ...<Widget>[
            _SmallToolbarButton(
              label: 'Single',
              active: secondary == null,
              chartTheme: chartTheme,
              onTap: () => setState(() {
                _layout = BuiFlamePaneLayout.single(_layout.primary);
              }),
            ),
            _SmallToolbarButton(
              label: 'Split',
              active: secondary != null,
              chartTheme: chartTheme,
              onTap: () => setState(() {
                final other = _layout.primary == BuiFlamePane.flameGraph
                    ? BuiFlamePane.topTable
                    : BuiFlamePane.flameGraph;
                _layout = BuiFlamePaneLayout.split(
                  _layout.primary,
                  _layout.secondary ?? other,
                );
              }),
            ),
          ],
          for (final choice in BuiFlamePane.values)
            _SmallToolbarButton(
              label: choice.label,
              active: _layout.primary == choice,
              chartTheme: chartTheme,
              onTap: () => setState(() {
                _layout = _layout.withSlot(0, choice);
              }),
            ),
          if (secondary != null) ...<Widget>[
            _SmallIconButton(
              tooltip: 'Swap panes',
              icon: BuiChartControlIconName.arrowRight,
              chartTheme: chartTheme,
              onTap: () => setState(() {
                _layout = BuiFlamePaneLayout.split(secondary, _layout.primary);
              }),
            ),
            for (final choice in BuiFlamePane.values)
              _SmallToolbarButton(
                label: choice.label,
                active: secondary == choice,
                chartTheme: chartTheme,
                onTap: () => setState(() {
                  _layout = _layout.withSlot(1, choice);
                }),
              ),
          ],
          _SmallToolbarButton(
            label: 'Left',
            active: _labelAlign == BuiFlameLabelAlign.left,
            chartTheme: chartTheme,
            onTap: () => setState(() => _labelAlign = BuiFlameLabelAlign.left),
          ),
          _SmallToolbarButton(
            label: 'Right',
            active: _labelAlign == BuiFlameLabelAlign.right,
            chartTheme: chartTheme,
            onTap: () => setState(() => _labelAlign = BuiFlameLabelAlign.right),
          ),
        ],
      ),
    );
  }

  Widget _buildFlamePane(
    BuiProfile profile,
    BuiChartTheme chartTheme,
    List<bool> matches,
  ) {
    final scale = chartTheme.metrics.scale;
    final (mainRows, mainDepth) = _computeMainRows();
    final total = _mainTree.total;
    final scheme = _effectiveScheme(profile);
    final diffScale = _diffScale(scheme, chartTheme.colors);
    final hasGroups =
        widget.collapsing && _heads.any((int h) => h != _kNoneNode);

    final callersTree = _sandwichLabel != null
        ? _mainTree.buildSandwich(_sandwichLabel!, callers: true)
        : const _FlameTree.empty();
    final calleesTree = _sandwichLabel != null
        ? _mainTree.buildSandwich(_sandwichLabel!, callers: false)
        : const _FlameTree.empty();

    double? focusShare;
    if (_focusNode != null) {
      final (which, idx) = _focusNode!;
      final tree = switch (which) {
        _WhichCanvas.main => _mainTree,
        _WhichCanvas.callers => callersTree,
        _WhichCanvas.callees => calleesTree,
      };
      if (idx >= 0 && idx < tree.nodes.length) {
        focusShare = _percent(tree.nodes[idx].value, tree.total);
      }
    }

    final String? sandwichShortName;
    if (_sandwichLabel != null &&
        _sandwichLabel! >= 0 &&
        _sandwichLabel! < profile._labels.length) {
      final full = profile._labels[_sandwichLabel!];
      sandwichShortName = full.split('/').last;
    } else {
      sandwichShortName = null;
    }

    final metaText =
        '${_formatVal(total)} | ${BuiChartFormat.short(total)} samples (${widget.unit.title})';

    Widget buildCanvas(_WhichCanvas which, _FlameTree tree, int rowCount) {
      final canvasH = math.max(1.0, rowCount * _kRowHeight * scale);
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final canvasW = math.max(1.0, box.maxWidth);
          final canvasSize = Size(canvasW, canvasH);

          int? hitTest(Offset localPos) {
            if (localPos.dx < 0 ||
                localPos.dy < 0 ||
                localPos.dx > canvasW ||
                tree.total <= 0) {
              return null;
            }
            final focused =
                (_focusNode != null &&
                    _focusNode!.$1 == which &&
                    _focusNode!.$2 < tree.nodes.length)
                ? tree.nodes[_focusNode!.$2]
                : null;
            final r0 = focused != null ? focused.start / tree.total : 0.0;
            final r1 = focused != null
                ? (focused.start + focused.value) / tree.total
                : 1.0;
            final perTick = canvasW / (tree.total * math.max(1e-9, r1 - r0));
            final row = (localPos.dy / (_kRowHeight * scale)).floor();
            final ticks = tree.total * r0 + localPos.dx / perTick;
            return tree.hit(
              row,
              ticks,
              (int id) => which == _WhichCanvas.main
                  ? (_isNodeHidden(id) ? null : mainRows[id])
                  : tree.nodes[id].level,
            );
          }

          return MouseRegion(
            cursor: SystemMouseCursors.click,
            onHover: (PointerHoverEvent e) {
              if (_menuState != null) return;
              final hit = hitTest(e.localPosition);
              if (hit != null) {
                if (_hoverState?.$1 != which || _hoverState?.$2 != hit) {
                  setState(() {
                    _hoverState = (which, hit, e.localPosition, canvasSize);
                  });
                }
              } else if (_hoverState?.$1 == which) {
                setState(() => _hoverState = null);
              }
            },
            onExit: (_) {
              if (_hoverState?.$1 == which) {
                setState(() => _hoverState = null);
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (TapUpDetails d) {
                final hit = hitTest(d.localPosition);
                setState(() {
                  _hoverState = null;
                  if (hit != null) {
                    _menuState = (which, hit, d.localPosition, canvasSize);
                  } else {
                    _menuState = null;
                  }
                });
              },
              onDoubleTap: () {
                if (_focusNode != null) {
                  setState(() => _focusNode = null);
                }
              },
              child: CustomPaint(
                size: canvasSize,
                painter: _FlameBarsPainter(
                  which: which,
                  tree: tree,
                  profile: profile,
                  mainRows: mainRows,
                  heads: _heads,
                  collapsing: widget.collapsing,
                  expandedGroups: Set<int>.unmodifiable(_expandedGroups),
                  packageColors: _packageColors,
                  matches: matches,
                  searching: _searchQuery.trim().isNotEmpty,
                  scheme: scheme,
                  diffScale: diffScale,
                  labelAlign: _labelAlign,
                  focusNode: _focusNode?.$1 == which ? _focusNode?.$2 : null,
                  formatValue: _formatVal,
                  chartTheme: chartTheme,
                ),
              ),
            ),
          );
        },
      );
    }

    final Widget scrollContent;
    if (_sandwichLabel != null) {
      scrollContent = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(vertical: 2.0 * scale),
            child: Row(
              children: <Widget>[
                Text(
                  'Callers',
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: chartTheme.frame.mutedForeground,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
                SizedBox(width: 4.0 * scale),
                BuiChartControlIcon(
                  name: BuiChartControlIconName.arrowDown,
                  color: chartTheme.frame.mutedForeground,
                  size: 12.0 * scale,
                ),
              ],
            ),
          ),
          buildCanvas(_WhichCanvas.callers, callersTree, callersTree.depth),
          SizedBox(height: 6.0 * scale),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 2.0 * scale),
            child: Row(
              children: <Widget>[
                Text(
                  'Callees',
                  style: BuiTypography.style(
                    metrics: chartTheme.metrics,
                    color: chartTheme.frame.mutedForeground,
                    fontSizeOverride: 11.0 * scale,
                  ),
                ),
                SizedBox(width: 4.0 * scale),
                BuiChartControlIcon(
                  name: BuiChartControlIconName.arrowUp,
                  color: chartTheme.frame.mutedForeground,
                  size: 12.0 * scale,
                ),
              ],
            ),
          ),
          buildCanvas(_WhichCanvas.callees, calleesTree, calleesTree.depth),
        ],
      );
    } else {
      scrollContent = buildCanvas(_WhichCanvas.main, _mainTree, mainDepth);
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.all(6.0 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 6.0 * scale,
                runSpacing: 4.0 * scale,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    metaText,
                    style: BuiTypography.style(
                      metrics: chartTheme.metrics,
                      color: chartTheme.frame.mutedForeground,
                      fontSizeOverride: 11.0 * scale,
                    ),
                  ),
                  if (focusShare != null)
                    _RemovablePill(
                      label: '$focusShare% of total',
                      chartTheme: chartTheme,
                      onClear: () => setState(() => _focusNode = null),
                    ),
                  if (sandwichShortName != null)
                    _RemovablePill(
                      label: sandwichShortName,
                      chartTheme: chartTheme,
                      onClear: () => setState(() => _sandwichLabel = null),
                    ),
                  if (hasGroups) ...<Widget>[
                    _SmallToolbarButton(
                      label: 'Expand all',
                      chartTheme: chartTheme,
                      onTap: () => setState(() {
                        for (final h in _heads) {
                          if (h != _kNoneNode) _expandedGroups.add(h);
                        }
                      }),
                    ),
                    _SmallToolbarButton(
                      label: 'Collapse all',
                      chartTheme: chartTheme,
                      onTap: () => setState(_expandedGroups.clear),
                    ),
                  ],
                  for (final choice in BuiFlameColors.choicesFor(
                    diff: profile.isDiff,
                  ))
                    _SmallToolbarButton(
                      label: choice.label,
                      active: scheme == choice,
                      chartTheme: chartTheme,
                      onTap: () =>
                          setState(() => _colorSchemeOverride = choice),
                    ),
                ],
              ),
              if (scheme.isDiff) ...<Widget>[
                SizedBox(height: 4.0 * scale),
                _buildDiffLegend(diffScale, chartTheme),
              ],
              SizedBox(height: 6.0 * scale),
              Expanded(child: SingleChildScrollView(child: scrollContent)),
            ],
          ),
        ),
        if (_menuState == null && _hoverState != null)
          _buildFlameHoverTooltip(
            _hoverState!,
            profile: profile,
            callersTree: callersTree,
            calleesTree: calleesTree,
            chartTheme: chartTheme,
          ),
        if (_menuState != null) ...<Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => setState(() => _menuState = null),
              child: const SizedBox.expand(),
            ),
          ),
          _buildFlameContextMenu(
            _menuState!,
            profile: profile,
            callersTree: callersTree,
            calleesTree: calleesTree,
            chartTheme: chartTheme,
          ),
        ],
      ],
    );
  }

  Widget _buildDiffLegend(List<Color> scaleColors, BuiChartTheme chartTheme) {
    final s = chartTheme.metrics.scale;
    final style = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.mutedForeground,
      fontSizeOverride: 10.5 * s,
    );
    return Row(
      children: <Widget>[
        Text('-100% (removed)', style: style),
        SizedBox(width: 6.0 * s),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4.0 * s),
            child: SizedBox(
              height: 7.0 * s,
              child: Row(
                children: <Widget>[
                  for (var i = 0; i < _kDiffLegendSteps; i++)
                    Expanded(
                      child: ColoredBox(
                        color: BuiChartColorMath.mix(
                          scaleColors[0],
                          scaleColors[1],
                          (i + 0.5) / _kDiffLegendSteps,
                        ),
                      ),
                    ),
                  for (var i = 0; i < _kDiffLegendSteps; i++)
                    Expanded(
                      child: ColoredBox(
                        color: BuiChartColorMath.mix(
                          scaleColors[1],
                          scaleColors[2],
                          (i + 0.5) / _kDiffLegendSteps,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 6.0 * s),
        Text('+100% (added)', style: style),
      ],
    );
  }

  Widget _buildFlameHoverTooltip(
    (_WhichCanvas, int, Offset, Size) hover, {
    required BuiProfile profile,
    required _FlameTree callersTree,
    required _FlameTree calleesTree,
    required BuiChartTheme chartTheme,
  }) {
    final (which, nodeIdx, localPos, area) = hover;
    final tree = switch (which) {
      _WhichCanvas.main => _mainTree,
      _WhichCanvas.callers => callersTree,
      _WhichCanvas.callees => calleesTree,
    };
    if (nodeIdx < 0 || nodeIdx >= tree.nodes.length) {
      return const SizedBox.shrink();
    }
    final node = tree.nodes[nodeIdx];
    final (own, _) = tree.selfValues(nodeIdx, profile);
    var title = profile._labels[node.labelId];
    if (which == _WhichCanvas.main &&
        widget.collapsing &&
        _heads[nodeIdx] == nodeIdx &&
        !_expandedGroups.contains(nodeIdx)) {
      title = '$title and ${_groupSize(nodeIdx) - 1} similar items';
    }

    final rows = <BuiTooltipRow>[];
    if (profile.isDiff && _mainTree.nodes.isNotEmpty) {
      final root = _mainTree.nodes.first;
      final left = node.value - node.right;
      final right = node.right;
      final totalLeft = root.value - root.right;
      final totalRight = root.right;
      final before = _percent(left, totalLeft);
      final after = _percent(right, totalRight);
      rows.addAll(<BuiTooltipRow>[
        BuiTooltipRow(
          label: 'Baseline',
          value: '${_formatVal(left)} (${_percentText(before)})',
        ),
        BuiTooltipRow(
          label: 'Comparison',
          value: '${_formatVal(right)} (${_percentText(after)})',
        ),
        BuiTooltipRow(
          label: 'Diff',
          value: _percentText(_change(before, after)),
        ),
      ]);
    } else {
      rows.addAll(<BuiTooltipRow>[
        BuiTooltipRow(
          label: 'Total (${widget.unit.title})',
          value:
              '${_formatVal(node.value)} (${_percentText(_percent(node.value, tree.total))})',
        ),
        BuiTooltipRow(
          label: 'Self',
          value:
              '${_formatVal(own)} (${_percentText(_percent(own, tree.total))})',
        ),
        BuiTooltipRow(
          label: 'Samples',
          value: BuiChartFormat.grouped(node.value),
        ),
      ]);
    }

    final scale = chartTheme.metrics.scale;
    final placeLeft = localPos.dx > area.width * 0.5;
    final placeAbove = localPos.dy > area.height * 0.5;
    final style = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.popoverForeground,
      fontSizeOverride: 11.0 * scale,
    );

    return Positioned(
      left: placeLeft ? null : localPos.dx + 14.0 * scale,
      right: placeLeft ? math.max(4.0, area.width - localPos.dx + 8.0) : null,
      top: placeAbove ? null : localPos.dy + 28.0 * scale,
      bottom: placeAbove
          ? math.max(4.0, area.height - localPos.dy + 8.0)
          : null,
      child: IgnorePointer(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 340.0 * scale),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: chartTheme.frame.popover,
              borderRadius: BorderRadius.circular(5.0 * scale),
              border: Border.all(color: chartTheme.frame.border),
            ),
            child: Padding(
              padding: EdgeInsets.all(8.0 * scale),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 4.0 * scale),
                  for (final r in rows)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 1.0 * scale),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            '${r.label}: ',
                            style: style.copyWith(
                              color: chartTheme.frame.popoverMuted,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              r.value,
                              overflow: TextOverflow.ellipsis,
                              style: style,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFlameContextMenu(
    (_WhichCanvas, int, Offset, Size) target, {
    required BuiProfile profile,
    required _FlameTree callersTree,
    required _FlameTree calleesTree,
    required BuiChartTheme chartTheme,
  }) {
    final (which, nodeIdx, localPos, area) = target;
    final tree = switch (which) {
      _WhichCanvas.main => _mainTree,
      _WhichCanvas.callers => callersTree,
      _WhichCanvas.callees => calleesTree,
    };
    if (nodeIdx < 0 || nodeIdx >= tree.nodes.length) {
      return const SizedBox.shrink();
    }
    final node = tree.nodes[nodeIdx];
    final label = profile._labels[node.labelId];
    final (own, _) = tree.selfValues(nodeIdx, profile);
    final head = (which == _WhichCanvas.main && widget.collapsing)
        ? _heads[nodeIdx]
        : _kNoneNode;
    final isGroupExpanded =
        head != _kNoneNode && _expandedGroups.contains(head);
    final scale = chartTheme.metrics.scale;
    final placeLeft = localPos.dx > area.width * 0.6;

    Widget item(String text, VoidCallback onSelect) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onSelect,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 10.0 * scale,
            vertical: 5.0 * scale,
          ),
          child: Text(
            text,
            style: BuiTypography.style(
              metrics: chartTheme.metrics,
              color: chartTheme.frame.popoverForeground,
              fontSizeOverride: 11.5 * scale,
            ),
          ),
        ),
      );
    }

    return Positioned(
      left: placeLeft ? null : localPos.dx + 8.0 * scale,
      right: placeLeft ? math.max(6.0, area.width - localPos.dx) : null,
      top: math.min(
        localPos.dy + 20.0 * scale,
        math.max(8.0, area.height - 140.0),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: chartTheme.frame.popover,
          borderRadius: BorderRadius.circular(5.0 * scale),
          border: Border.all(color: chartTheme.frame.border),
        ),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              item('Focus block', () {
                setState(() {
                  _focusNode = (which, nodeIdx);
                  _menuState = null;
                });
              }),
              item('Copy function name', () {
                Clipboard.setData(ClipboardData(text: label));
                setState(() => _menuState = null);
              }),
              item('Sandwich view', () {
                setState(() {
                  _focusNode = null;
                  _sandwichLabel = node.labelId;
                  _menuState = null;
                });
              }),
              for (final action in widget.actions)
                item(action.label, () {
                  action.onRun(
                    BuiFlameSelectedFrame(
                      label: label,
                      total: node.value,
                      selfValue: own,
                      level: node.level,
                    ),
                  );
                  setState(() => _menuState = null);
                }),
              if (head != _kNoneNode)
                item(isGroupExpanded ? 'Collapse group' : 'Expand group', () {
                  setState(() {
                    if (!_expandedGroups.remove(head)) {
                      _expandedGroups.add(head);
                    }
                    _menuState = null;
                  });
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopTablePane(
    BuiProfile profile,
    BuiChartTheme chartTheme,
    List<bool> matches,
  ) {
    final scale = chartTheme.metrics.scale;
    final searching = _searchQuery.trim().isNotEmpty;
    final root = _mainTree.nodes.isEmpty ? null : _mainTree.nodes.first;
    final leftTotal = root != null ? root.value - root.right : 0.0;
    final rightTotal = root != null ? root.right : 0.0;

    final rows = <int>[
      for (var id = 0; id < _totals.length; id++)
        if ((_totals[id].total + _totals[id].totalRight) > 0.0 &&
            (!searching || matches[id]))
          id,
    ];

    double colVal(_FlameColumn col, _LabelTotals t) {
      switch (col) {
        case _FlameColumn.symbol:
          return 0.0;
        case _FlameColumn.own:
          return t.own;
        case _FlameColumn.total:
          return t.total;
        case _FlameColumn.baseline:
          return _percent(t.total, leftTotal);
        case _FlameColumn.comparison:
          return _percent(t.totalRight, rightTotal);
        case _FlameColumn.diff:
          return _change(
            _percent(t.total, leftTotal),
            _percent(t.totalRight, rightTotal),
          );
      }
    }

    rows.sort((int a, int b) {
      final int cmp;
      if (_tableSort.column == _FlameColumn.symbol) {
        cmp = profile._labels[a].compareTo(profile._labels[b]);
      } else {
        cmp = colVal(
          _tableSort.column,
          _totals[a],
        ).compareTo(colVal(_tableSort.column, _totals[b]));
      }
      return _tableSort.desc ? -cmp : cmp;
    });

    final columns = profile.isDiff
        ? const <(String, _FlameColumn)>[
            ('Symbol', _FlameColumn.symbol),
            ('Baseline', _FlameColumn.baseline),
            ('Comparison', _FlameColumn.comparison),
            ('Diff', _FlameColumn.diff),
          ]
        : const <(String, _FlameColumn)>[
            ('Symbol', _FlameColumn.symbol),
            ('Self', _FlameColumn.own),
            ('Total', _FlameColumn.total),
          ];

    final textStyle = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.foreground,
      fontSizeOverride: 11.0 * scale,
    );
    final mutedStyle = textStyle.copyWith(
      color: chartTheme.frame.mutedForeground,
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final availW = box.maxWidth.isFinite ? box.maxWidth : 600.0;
        final numCols = math.max(1, columns.length - 1);
        final numColW = math.min(
          84.0 * scale,
          math.max(42.0 * scale, (availW - 88.0 * scale) / numCols),
        );
        return Padding(
          padding: EdgeInsets.all(6.0 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                height: 24.0 * scale,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: chartTheme.frame.border),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(width: 46.0 * scale),
                    for (final (colTitle, col) in columns)
                      if (col == _FlameColumn.symbol)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(
                              () => _tableSort = _tableSort.toggled(col),
                            ),
                            child: Row(
                              children: <Widget>[
                                Flexible(
                                  child: Text(
                                    colTitle,
                                    overflow: TextOverflow.ellipsis,
                                    style: mutedStyle,
                                  ),
                                ),
                                if (_tableSort.column == col)
                                  BuiChartControlIcon(
                                    name: _tableSort.desc
                                        ? BuiChartControlIconName.arrowDown
                                        : BuiChartControlIconName.arrowUp,
                                    color: chartTheme.frame.mutedForeground,
                                    size: 11.0 * scale,
                                  ),
                              ],
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          width: numColW,
                          child: GestureDetector(
                            onTap: () => setState(
                              () => _tableSort = _tableSort.toggled(col),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: <Widget>[
                                Flexible(
                                  child: Text(
                                    colTitle,
                                    overflow: TextOverflow.ellipsis,
                                    style: mutedStyle,
                                  ),
                                ),
                                if (_tableSort.column == col)
                                  BuiChartControlIcon(
                                    name: _tableSort.desc
                                        ? BuiChartControlIconName.arrowDown
                                        : BuiChartControlIconName.arrowUp,
                                    color: chartTheme.frame.mutedForeground,
                                    size: 11.0 * scale,
                                  ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: rows.length,
                  itemExtent: 26.0 * scale,
                  itemBuilder: (BuildContext context, int idx) {
                    final labelId = rows[idx];
                    final t = _totals[labelId];
                    final name = profile._labels[labelId];
                    final searched = _highlightLabel == labelId;
                    final sandwiched = _sandwichLabel == labelId;

                    final cells = <(String, Color)>[];
                    if (profile.isDiff) {
                      final before = _percent(t.total, leftTotal);
                      final after = _percent(t.totalRight, rightTotal);
                      cells.add((
                        _percentText(before),
                        chartTheme.frame.foreground,
                      ));
                      cells.add((
                        _percentText(after),
                        chartTheme.frame.foreground,
                      ));
                      cells.add(_diffBadge(before, after, chartTheme));
                    } else {
                      cells.add((
                        _formatVal(t.own),
                        chartTheme.frame.foreground,
                      ));
                      cells.add((
                        _formatVal(t.total),
                        chartTheme.frame.foreground,
                      ));
                    }

                    return ColoredBox(
                      color: searched
                          ? chartTheme.frame.accent
                          : const Color(0x00000000),
                      child: Row(
                        children: <Widget>[
                          SizedBox(
                            width: 46.0 * scale,
                            child: Row(
                              children: <Widget>[
                                _SmallIconButton(
                                  tooltip: 'Search symbol',
                                  icon: BuiChartControlIconName.search,
                                  active: searched,
                                  chartTheme: chartTheme,
                                  onTap: () => setState(() {
                                    if (_highlightLabel == labelId) {
                                      _highlightLabel = null;
                                      _searchQuery = '';
                                      _searchCtrl.clear();
                                    } else {
                                      _highlightLabel = labelId;
                                      final escaped = RegExp.escape(name);
                                      _searchQuery = '^$escaped\$';
                                      _searchCtrl.text = _searchQuery;
                                    }
                                  }),
                                ),
                                SizedBox(width: 2.0 * scale),
                                _SmallIconButton(
                                  tooltip: 'Sandwich view',
                                  icon: BuiChartControlIconName.chevronsUpDown,
                                  active: sandwiched,
                                  chartTheme: chartTheme,
                                  onTap: () => setState(() {
                                    _focusNode = null;
                                    _sandwichLabel = sandwiched
                                        ? null
                                        : labelId;
                                  }),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textStyle,
                            ),
                          ),
                          for (final cell in cells)
                            SizedBox(
                              width: numColW,
                              child: Text(
                                cell.$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: textStyle.copyWith(color: cell.$2),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCallTreePane(
    BuiProfile profile,
    BuiChartTheme chartTheme,
    double viewportWidth,
  ) {
    final scale = chartTheme.metrics.scale;
    final tree = switch (_callRootKind) {
      _CallRootKind.all => _mainTree,
      _CallRootKind.callers =>
        _callRootLabel != null
            ? _mainTree.buildSandwich(_callRootLabel!, callers: true)
            : const _FlameTree.empty(),
      _CallRootKind.callees =>
        _callRootLabel != null
            ? _mainTree.buildSandwich(_callRootLabel!, callers: false)
            : const _FlameTree.empty(),
    };

    final callRows = <(int, int)>[];
    if (tree.nodes.isNotEmpty) {
      final stack = <(int, int)>[(0, 0)];
      while (stack.isNotEmpty) {
        final (node, depth) = stack.removeLast();
        callRows.add((node, depth));
        if (!_callExpanded.contains(node)) continue;
        final kids = tree.children(node).toList();
        kids.sort((int a, int b) {
          final int cmp;
          if (_callSort.column == _FlameColumn.symbol) {
            cmp = profile._labels[tree.nodes[a].labelId].compareTo(
              profile._labels[tree.nodes[b].labelId],
            );
          } else if (_callSort.column == _FlameColumn.own) {
            cmp = tree
                .selfValues(a, profile)
                .$1
                .compareTo(tree.selfValues(b, profile).$1);
          } else {
            cmp = tree.nodes[a].value.compareTo(tree.nodes[b].value);
          }
          return _callSort.desc ? -cmp : cmp;
        });
        for (var i = kids.length - 1; i >= 0; i--) {
          stack.add((kids[i], depth + 1));
        }
      }
    }

    final callMatches = <int>[];
    var callRegexInvalid = false;
    if (_callQuery.trim().isNotEmpty) {
      try {
        final re = RegExp(_callQuery.trim(), caseSensitive: false);
        for (var id = 0; id < tree.nodes.length; id++) {
          if (re.hasMatch(profile._labels[tree.nodes[id].labelId])) {
            callMatches.add(id);
          }
        }
        callMatches.sort(
          (int a, int b) => tree.nodes[b].value.compareTo(tree.nodes[a].value),
        );
        if (callMatches.length > _kMaxCallMatches) {
          callMatches.removeRange(_kMaxCallMatches, callMatches.length);
        }
      } on FormatException {
        callRegexInvalid = true;
      }
    }

    final activeMatchNode =
        (callMatches.isNotEmpty && _callMatchIndex < callMatches.length)
        ? callMatches[_callMatchIndex]
        : null;

    void revealMatch(int matchIdx) {
      if (callMatches.isEmpty) return;
      final clamped = matchIdx % callMatches.length;
      final targetNode =
          callMatches[clamped < 0 ? clamped + callMatches.length : clamped];
      setState(() {
        _callMatchIndex = clamped < 0 ? clamped + callMatches.length : clamped;
        var cur = targetNode;
        while (cur >= 0 && cur < tree.nodes.length) {
          final p = tree.nodes[cur].parent;
          if (p == _kNoneNode) break;
          _callExpanded.add(p);
          cur = p;
        }
      });
    }

    final root = _mainTree.nodes.isEmpty ? null : _mainTree.nodes.first;
    final leftTotal = root != null ? root.value - root.right : 0.0;
    final rightTotal = root != null ? root.right : 0.0;
    final showShareBar = viewportWidth >= 1000.0;

    final textStyle = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.foreground,
      fontSizeOverride: 11.0 * scale,
    );
    final mutedStyle = textStyle.copyWith(
      color: chartTheme.frame.mutedForeground,
    );

    final String? statusLabel;
    if (_callQuery.trim().isEmpty) {
      statusLabel = null;
    } else if (callRegexInvalid) {
      statusLabel = 'Invalid regex';
    } else if (callMatches.isEmpty) {
      statusLabel = 'No matches';
    } else {
      final plus = callMatches.length >= _kMaxCallMatches ? '+' : '';
      statusLabel = '${_callMatchIndex + 1} of ${callMatches.length}$plus';
    }

    return Padding(
      padding: EdgeInsets.all(6.0 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: SizedBox(
                  height: 24.0 * scale,
                  child: _CompactSearchBox(
                    controller: _callSearchCtrl,
                    focusNode: _callSearchFocus,
                    placeholder: 'Search functions…',
                    chartTheme: chartTheme,
                    onChanged: (String v) {
                      setState(() {
                        _callQuery = v;
                        _callMatchIndex = 0;
                      });
                    },
                  ),
                ),
              ),
              if (statusLabel != null) ...<Widget>[
                SizedBox(width: 6.0 * scale),
                Text(statusLabel, style: mutedStyle),
              ],
              if (callMatches.isNotEmpty) ...<Widget>[
                SizedBox(width: 4.0 * scale),
                _SmallIconButton(
                  tooltip: 'Previous match',
                  icon: BuiChartControlIconName.chevronUp,
                  chartTheme: chartTheme,
                  onTap: () => revealMatch(_callMatchIndex - 1),
                ),
                SizedBox(width: 2.0 * scale),
                _SmallIconButton(
                  tooltip: 'Next match',
                  icon: BuiChartControlIconName.chevronDown,
                  chartTheme: chartTheme,
                  onTap: () => revealMatch(_callMatchIndex + 1),
                ),
              ],
              if (_callRootKind != _CallRootKind.all) ...<Widget>[
                SizedBox(width: 6.0 * scale),
                _RemovablePill(
                  label: _callRootKind == _CallRootKind.callers
                      ? 'Clear callers view'
                      : 'Clear callees view',
                  chartTheme: chartTheme,
                  onClear: () => setState(() {
                    _callRootKind = _CallRootKind.all;
                    _callRootLabel = null;
                    _callExpanded
                      ..clear()
                      ..add(0);
                  }),
                ),
              ],
            ],
          ),
          SizedBox(height: 4.0 * scale),
          Container(
            height: 24.0 * scale,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: chartTheme.frame.border),
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(
                      () => _callSort = _callSort.toggled(_FlameColumn.symbol),
                    ),
                    child: Text('Function', style: mutedStyle),
                  ),
                ),
                SizedBox(
                  width: 96.0 * scale,
                  child: Text(
                    profile.isDiff ? 'Baseline' : 'Self',
                    textAlign: TextAlign.right,
                    style: mutedStyle,
                  ),
                ),
                SizedBox(
                  width: 96.0 * scale,
                  child: Text(
                    profile.isDiff ? 'Comparison' : 'Total',
                    textAlign: TextAlign.right,
                    style: mutedStyle,
                  ),
                ),
                if (profile.isDiff)
                  SizedBox(
                    width: 72.0 * scale,
                    child: Text(
                      'Diff %',
                      textAlign: TextAlign.right,
                      style: mutedStyle,
                    ),
                  ),
                if (showShareBar) SizedBox(width: 110.0 * scale),
                SizedBox(width: 44.0 * scale),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: callRows.length,
              itemExtent: 26.0 * scale,
              itemBuilder: (BuildContext context, int idx) {
                final (nodeId, depth) = callRows[idx];
                final entry = tree.nodes[nodeId];
                final (own, _) = tree.selfValues(nodeId, profile);
                final name = profile._labels[entry.labelId];
                final expandable = entry.end > nodeId + 1;
                final expanded = _callExpanded.contains(nodeId);
                final share = tree.total > 0
                    ? (entry.value / tree.total).clamp(0.0, 1.0)
                    : 0.0;
                final pkgColor = _packageColors[entry.labelId];

                return ColoredBox(
                  color: activeMatchNode == nodeId
                      ? chartTheme.frame.accent
                      : const Color(0x00000000),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: depth * 12.0 * scale),
                          child: Row(
                            children: <Widget>[
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: expandable
                                    ? () => setState(() {
                                        if (!_callExpanded.remove(nodeId)) {
                                          _callExpanded.add(nodeId);
                                        }
                                      })
                                    : null,
                                child: SizedBox(
                                  width: 16.0 * scale,
                                  child: expandable
                                      ? BuiChartControlIcon(
                                          name: expanded
                                              ? BuiChartControlIconName
                                                    .chevronDown
                                              : BuiChartControlIconName
                                                    .chevronRight,
                                          color:
                                              chartTheme.frame.mutedForeground,
                                          size: 12.0 * scale,
                                        )
                                      : null,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textStyle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (profile.isDiff) ...<Widget>[
                        SizedBox(
                          width: 96.0 * scale,
                          child: Text(
                            _percentText(
                              _percent(entry.value - entry.right, leftTotal),
                            ),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle,
                          ),
                        ),
                        SizedBox(
                          width: 96.0 * scale,
                          child: Text(
                            _percentText(_percent(entry.right, rightTotal)),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle,
                          ),
                        ),
                        () {
                          final badge = _diffBadge(
                            _percent(entry.value - entry.right, leftTotal),
                            _percent(entry.right, rightTotal),
                            chartTheme,
                          );
                          return SizedBox(
                            width: 72.0 * scale,
                            child: Text(
                              badge.$1,
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textStyle.copyWith(color: badge.$2),
                            ),
                          );
                        }(),
                      ] else ...<Widget>[
                        SizedBox(
                          width: 96.0 * scale,
                          child: Text(
                            '${_formatVal(own)} (${_percentText(_percent(own, tree.total))})',
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle,
                          ),
                        ),
                        SizedBox(
                          width: 96.0 * scale,
                          child: Text(
                            '${_formatVal(entry.value)} (${_percentText(_percent(entry.value, tree.total))})',
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle,
                          ),
                        ),
                      ],
                      if (showShareBar)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.0 * scale,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3.0 * scale),
                            child: Container(
                              width: 98.0 * scale,
                              height: 6.0 * scale,
                              color: chartTheme.frame.border,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: share,
                                child: ColoredBox(
                                  color: pkgColor,
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      SizedBox(
                        width: 44.0 * scale,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            _SmallIconButton(
                              tooltip: 'Callers',
                              icon: BuiChartControlIconName.arrowUp,
                              chartTheme: chartTheme,
                              onTap: () => setState(() {
                                _callRootKind = _CallRootKind.callers;
                                _callRootLabel = entry.labelId;
                                _callExpanded
                                  ..clear()
                                  ..add(0);
                              }),
                            ),
                            SizedBox(width: 2.0 * scale),
                            _SmallIconButton(
                              tooltip: 'Callees',
                              icon: BuiChartControlIconName.arrowDown,
                              chartTheme: chartTheme,
                              onTap: () => setState(() {
                                _callRootKind = _CallRootKind.callees;
                                _callRootLabel = entry.labelId;
                                _callExpanded
                                  ..clear()
                                  ..add(0);
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static (String, Color) _diffBadge(
    double before,
    double after,
    BuiChartTheme chartTheme,
  ) {
    final delta = _change(before, after);
    if (delta.isInfinite) return ('new', chartTheme.colors.bad);
    if ((delta + 100.0).abs() < 1e-9) {
      return ('removed', chartTheme.colors.good);
    }
    if (delta >= 0.0) return (_percentText(delta), chartTheme.colors.bad);
    if (delta < 0.0) return (_percentText(delta), chartTheme.colors.good);
    return ('', chartTheme.frame.mutedForeground);
  }
}

class _FlameBarsPainter extends CustomPainter {
  const _FlameBarsPainter({
    required this.which,
    required this.tree,
    required this.profile,
    required this.mainRows,
    required this.heads,
    required this.collapsing,
    required this.expandedGroups,
    required this.packageColors,
    required this.matches,
    required this.searching,
    required this.scheme,
    required this.diffScale,
    required this.labelAlign,
    required this.focusNode,
    required this.formatValue,
    required this.chartTheme,
  });

  final _WhichCanvas which;
  final _FlameTree tree;
  final BuiProfile profile;
  final List<int> mainRows;
  final List<int> heads;
  final bool collapsing;
  final Set<int> expandedGroups;
  final List<Color> packageColors;
  final List<bool> matches;
  final bool searching;
  final BuiFlameColors scheme;
  final List<Color> diffScale;
  final BuiFlameLabelAlign labelAlign;
  final int? focusNode;
  final String Function(double value) formatValue;
  final BuiChartTheme chartTheme;

  bool _hidden(int id) {
    if (which != _WhichCanvas.main || !collapsing || id >= heads.length) {
      return false;
    }
    final head = heads[id];
    return head != _kNoneNode && head != id && !expandedGroups.contains(head);
  }

  int _groupSize(int head) {
    var count = 1;
    for (var i = head + 1; i < heads.length && heads[i] == head; i++) {
      count++;
    }
    return count;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final total = tree.total;
    if (total <= 0.0 || tree.nodes.isEmpty || size.width <= 0.0) return;

    final scale = chartTheme.metrics.scale;
    final rowH = _kRowHeight * scale;
    final focused =
        (focusNode != null && focusNode! >= 0 && focusNode! < tree.nodes.length)
        ? tree.nodes[focusNode!]
        : null;
    final range = focused != null
        ? (focused.start / total, (focused.start + focused.value) / total)
        : (0.0, 1.0);
    final focusLevel = focused?.level ?? 0;
    final perTick = size.width / (total * math.max(1e-9, range.$2 - range.$1));
    if (!perTick.isFinite) return;

    final fontSize = _kTextSize * scale * chartTheme.metrics.textScale;
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final stripPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = _kStripColor;

    var id = 0;
    final len = tree.nodes.length;
    while (id < len) {
      if (_hidden(id)) {
        id++;
        continue;
      }
      final node = tree.nodes[id];
      final width = node.value * perTick;
      final x = (node.start - total * range.$1) * perTick;
      if (width < _kHideThreshold || x > size.width || x + width < 0.0) {
        id = node.end;
        continue;
      }
      final muted = width <= _kMuteThreshold * scale;
      final inner = math.max(0.5, width - (muted ? 0.0 : _kBarBorder * 2.0));
      final row = which == _WhichCanvas.main ? mainRows[id] : node.level;
      final y = row * rowH;
      final rect = Rect.fromLTWH(x + _kBarBorder, y, inner, rowH - 1.0);

      fillPaint.color = _resolveBarColor(node, muted, range, focusLevel);
      canvas.drawRect(rect, fillPaint);

      final head =
          (which == _WhichCanvas.main && collapsing && id < heads.length)
          ? heads[id]
          : _kNoneNode;
      final collapsed = head == id && !expandedGroups.contains(head);
      if (head != _kNoneNode) {
        int? firstChild;
        for (final c in tree.children(id)) {
          firstChild = c;
          break;
        }
        final isTail = firstChild == null || heads[firstChild] != head;
        final double topOff;
        final double spanH;
        if (collapsed) {
          topOff = rect.height * 0.25;
          spanH = rect.height * 0.5;
        } else if (id == head) {
          topOff = rect.height * 0.5;
          spanH = rect.height * 0.5;
        } else if (isTail) {
          topOff = 0.0;
          spanH = rect.height * 0.5;
        } else {
          topOff = 0.0;
          spanH = rect.height;
        }
        canvas.drawRect(
          Rect.fromLTWH(
            rect.left + _kStripMargin * scale,
            rect.top + topOff,
            _kStripWidth * scale,
            spanH,
          ),
          stripPaint,
        );
      }

      if (!muted && inner >= _kLabelThreshold * scale) {
        final rawLabel = profile._labels[node.labelId];
        final fullText = '$rawLabel (${formatValue(node.value)})';
        final text = collapsed ? '(${_groupSize(head)}) $fullText' : fullText;
        final stripOffset = head == _kNoneNode
            ? 0.0
            : (_kStripMargin + _kStripTextOffset + _kStripWidth) * scale;
        final availSpace = inner - _kTextPadding * scale - stripOffset;
        final textY = y + (rowH - fontSize) * 0.5 - 1.0;

        final measured = BuiTypography.measureWidth(
          text,
          metrics: chartTheme.metrics,
          fontSizeOverride: fontSize,
        );
        final clippedRect = rect.intersect(Offset.zero & size);
        if (clippedRect.width > 2.0 && clippedRect.height > 2.0) {
          canvas
            ..save()
            ..clipRect(clippedRect);
          if (measured > availSpace && labelAlign == BuiFlameLabelAlign.right) {
            BuiAxesAndGridPainter.paintChartText(
              canvas,
              rawLabel,
              Offset(rect.right - _kTextPadding * scale, textY),
              metrics: chartTheme.metrics,
              color: _kBarTextColor,
              fontSize: fontSize,
              align: TextAlign.right,
            );
          } else {
            final leftAnchor =
                math.max(rect.left, 0.0) + _kTextPadding * scale + stripOffset;
            BuiAxesAndGridPainter.paintChartText(
              canvas,
              text,
              Offset(leftAnchor, textY),
              metrics: chartTheme.metrics,
              color: _kBarTextColor,
              fontSize: fontSize,
            );
          }
          canvas.restore();
        }
      }
      id++;
    }
  }

  Color _resolveBarColor(
    _TreeNode node,
    bool muted,
    (double, double) range,
    int focusLevel,
  ) {
    if (muted && !searching) return chartTheme.frame.muteBar;
    final Color base;
    switch (scheme) {
      case BuiFlameColors.byValue:
        base = _FlameColorEngine.valueColor(node.value, tree.total, range);
      case BuiFlameColors.byPackage:
        base = packageColors[node.labelId];
      case BuiFlameColors.diff:
      case BuiFlameColors.diffColorBlind:
        final root = tree.nodes.first;
        base = _FlameColorEngine.diffColor(
          node.value - node.right,
          node.right,
          (root.value - root.right, root.right),
          diffScale,
        );
    }
    if (searching) {
      return matches[node.labelId] ? base : chartTheme.frame.muteBar;
    }
    if (node.level < focusLevel && which == _WhichCanvas.main) {
      return _FlameColorEngine.lighten(base, _kAncestorLighten);
    }
    return base;
  }

  @override
  bool shouldRepaint(_FlameBarsPainter oldDelegate) =>
      oldDelegate.which != which ||
      oldDelegate.tree != tree ||
      oldDelegate.profile != profile ||
      !listEquals(oldDelegate.mainRows, mainRows) ||
      !listEquals(oldDelegate.heads, heads) ||
      oldDelegate.collapsing != collapsing ||
      !setEquals(oldDelegate.expandedGroups, expandedGroups) ||
      !listEquals(oldDelegate.packageColors, packageColors) ||
      !listEquals(oldDelegate.matches, matches) ||
      oldDelegate.searching != searching ||
      oldDelegate.scheme != scheme ||
      !listEquals(oldDelegate.diffScale, diffScale) ||
      oldDelegate.labelAlign != labelAlign ||
      oldDelegate.focusNode != focusNode ||
      oldDelegate.formatValue != formatValue ||
      oldDelegate.chartTheme != chartTheme;
}

// ============================================================================
// BuiIcicle Widget (`#55` `icicle`)
// ============================================================================

/// Top-down Icicle hierarchy & profile chart ported 1:1 from `icicle` in
/// `addons/bui-charts/src/derived/flow.rs`.
class BuiIcicle extends StatelessWidget {
  const BuiIcicle({
    super.key,
    this.data,
    this.listenableData,
    this.header = false,
    this.unit = BuiFlameSampleUnit.count,
    this.colorScheme,
    this.collapsing = true,
    this.format,
    this.semanticLabel = 'Icicle',
  });

  final BuiProfile? data;
  final ValueListenable<BuiProfile>? listenableData;
  final bool header;
  final BuiFlameSampleUnit unit;
  final BuiFlameColors? colorScheme;
  final bool collapsing;
  final String Function(double value)? format;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return BuiFlameGraph(
      data: data,
      listenableData: listenableData,
      header: header,
      layout: const BuiFlamePaneLayout.single(BuiFlamePane.flameGraph),
      unit: unit,
      colorScheme: colorScheme,
      collapsing: collapsing,
      format: format,
      semanticLabel: semanticLabel,
    );
  }
}

// ============================================================================
// Shared Compact Blender UI Controls for FlameGraph
// ============================================================================

class _CompactSearchBox extends StatelessWidget {
  const _CompactSearchBox({
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    required this.chartTheme,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String placeholder;
  final BuiChartTheme chartTheme;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    final style = BuiTypography.style(
      metrics: chartTheme.metrics,
      color: chartTheme.frame.foreground,
      fontSizeOverride: 11.0 * scale,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: chartTheme.frame.secondary,
        borderRadius: BorderRadius.circular(4.0 * scale),
        border: Border.all(color: chartTheme.frame.border),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 6.0 * scale),
        child: Row(
          children: <Widget>[
            BuiChartControlIcon(
              name: BuiChartControlIconName.search,
              color: chartTheme.frame.mutedForeground,
              size: 12.0 * scale,
            ),
            SizedBox(width: 5.0 * scale),
            Expanded(
              child: Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (BuildContext context, TextEditingValue val, _) {
                      if (val.text.isNotEmpty) return const SizedBox.shrink();
                      return IgnorePointer(
                        child: Text(
                          placeholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style.copyWith(
                            color: chartTheme.frame.mutedForeground,
                          ),
                        ),
                      );
                    },
                  ),
                  EditableText(
                    controller: controller,
                    focusNode: focusNode,
                    style: style,
                    cursorColor: chartTheme.frame.primary,
                    backgroundCursorColor: chartTheme.frame.muted,
                    onChanged: onChanged,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallToolbarButton extends StatelessWidget {
  const _SmallToolbarButton({
    required this.label,
    required this.chartTheme,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 7.0 * scale,
              vertical: 3.5 * scale,
            ),
            decoration: BoxDecoration(
              color: active
                  ? chartTheme.frame.primary.withValues(alpha: 0.24)
                  : chartTheme.frame.secondary,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: active
                    ? chartTheme.frame.primary
                    : chartTheme.frame.border,
              ),
            ),
            child: Text(
              label,
              style: BuiTypography.style(
                metrics: chartTheme.metrics,
                color: chartTheme.frame.foreground,
                fontSizeOverride: 10.5 * scale,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallIconButton extends StatelessWidget {
  const _SmallIconButton({
    required this.tooltip,
    required this.icon,
    required this.chartTheme,
    required this.onTap,
    this.active = false,
  });

  final String tooltip;
  final BuiChartControlIconName icon;
  final BuiChartTheme chartTheme;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return Semantics(
      button: true,
      label: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 20.0 * scale,
            height: 20.0 * scale,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? chartTheme.frame.accent : const Color(0x00000000),
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(color: chartTheme.frame.border),
            ),
            child: BuiChartControlIcon(
              name: icon,
              color: chartTheme.frame.foreground,
              size: 11.5 * scale,
            ),
          ),
        ),
      ),
    );
  }
}

class _RemovablePill extends StatelessWidget {
  const _RemovablePill({
    required this.label,
    required this.chartTheme,
    required this.onClear,
  });

  final String label;
  final BuiChartTheme chartTheme;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scale = chartTheme.metrics.scale;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClear,
        child: Container(
          height: 20.0 * scale,
          padding: EdgeInsets.symmetric(horizontal: 6.0 * scale),
          decoration: BoxDecoration(
            color: chartTheme.frame.secondary,
            borderRadius: BorderRadius.circular(10.0 * scale),
            border: Border.all(color: chartTheme.frame.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: BuiTypography.style(
                  metrics: chartTheme.metrics,
                  color: chartTheme.frame.foreground,
                  fontSizeOverride: 10.5 * scale,
                ),
              ),
              SizedBox(width: 4.0 * scale),
              BuiChartControlIcon(
                name: BuiChartControlIconName.close,
                color: chartTheme.frame.mutedForeground,
                size: 10.0 * scale,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
