---
title: Icons & Utilities
weight: 3
description: "Beyond its 66 widgets, flutter_bui ships four core pure-Dart utilities ported directly from Blender and upstream BUI."
---

Beyond its 66 widgets, `flutter_bui` ships four core pure-Dart utilities ported directly from Blender and upstream BUI.

## 787 Vector Icons (`BuiIcons`)

All **787** Blender 5.x & BUI vector icons are pre-compiled into `assets/icons/bui_icons.bin` (`vector_graphics` bytecode) and exposed as typed `BuiIconData` constants on `BuiIcons` (e.g. `BuiIcons.meshCube`, `BuiIcons.sceneData`, `BuiIcons.fileFolder`, `BuiIcons.nodeMaterial`).

Every widget accepting an `icon` parameter supports both typed `BuiIconData` constants and upstream Blender string names (`'MESH_CUBE'`, `'MATERIAL'`):

```dart
BuiRow(
  children: <Widget>[
    const BuiIcon(BuiIcons.meshCube),
    const BuiIcon('SCENE_DATA', size: 18),
    BuiButton(
      text: 'Render',
      icon: BuiIcons.renderStill,
      onPressed: () {},
    ),
  ],
)
```

Use `BuiIcons.byName('MESH_CUBE')` to resolve string identifiers dynamically at runtime.

## Inline Math Evaluator (`BuiExprEvaluator`)

`BuiExprEvaluator` is a sandboxed pure-Dart port of Blender's `BLI_expr_pylike_eval` (`expr_pylike_eval.cc`). It powers inline editing in `BuiNumberField`, `BuiNumberSlider`, `BuiVectorField`, and hover `Ctrl+V` paste.

- Supports `+`, `-`, `*`, `/`, `//`, `%`, `**`, parentheses, unary minus, Python-like math functions (`sin`, `cos`, `tan`, `sqrt`, `abs`, `min`, `max`, `pow`, `round`, `floor`, `ceil`, `radians`, `degrees`, `log`, `exp`, `atan2`, etc.), and constants (`pi`, `e`, `tau`, `True`, `False`).
- Strips common Blender unit suffixes (`mm`, `cm`, `m`, `km`, `px`, `ms`, `s`, `g`, `kg`, `deg`, `rad`, `°`, `%`).
- Enforces strict DoS limits (`maxInputLength = 2048`, `maxTokens = 512`, `maxDepth = 64`) with zero reflection or arbitrary code execution.

```dart
final double? halfTurn = BuiExprEvaluator.tryEvaluate('360° / 2'); // 180.0
final double? scaled = BuiExprEvaluator.tryEvaluate(
  'x * 1.5 + pi',
  parameters: <String, double>{'x': 2.0},
); // ~6.14159
```

## Fuzzy String Search (`BuiStringSearch`)

`BuiStringSearch<T>` is a pure-Dart port of Blender's `BLI_string_search` (`string_search.cc`), backing live type-to-search inside `BuiDropdown` and `BuiMenu`.

- Word-prefix matching and multi-word initials (`"ad cu"` → `"Add Cube"`, `"msfv"` → `"Mark Sharp from Vertices"`).
- Bounded Damerau–Levenshtein typo tolerance (`"cylnder"` → `"Add Cylinder"`).
- Submenu group priority (`"Mesh ▸ Add Cube"` using `kBuiMenuArrowSep` (`▸`) and `BuiSearchWordsHeuristic.lastGroup`).
- 64-entry MRU ranking boost via `BuiRecentSearchCache`.

```dart
final cache = BuiRecentSearchCache();
final search = BuiStringSearch<String>(
  heuristic: BuiSearchWordsHeuristic.lastGroup,
  recentCache: cache,
);
search.add('Mesh $kBuiMenuArrowSep Add Cube', 'add_cube');
search.add('Mesh $kBuiMenuArrowSep Add Cylinder', 'add_cylinder');

final List<String> matches = search.query('cylnder'); // ['add_cylinder']
```

## Unprefixed `components.dart` Barrel

By default, `package:flutter_bui/flutter_bui.dart` exports `Bui*`-prefixed symbols (`BuiColumn`, `BuiRow`, `BuiButton`, `BuiIcon`) so it never collides with `package:flutter/widgets.dart` or `material.dart`.

When writing standalone BUI screens—or when porting Python/C/Rust BUI code directly—import `package:flutter_bui/components.dart` (optionally with an alias) to use upstream unprefixed names (`App`, `Column`, `Row`, `Panel`, `NumberSlider`, `PieMenu`, `NodeEditor`, `FileBrowser`, `DataTable`, etc.):

```dart
import 'package:flutter/widgets.dart' hide Column, Icon, Image, Row;
import 'package:flutter_bui/components.dart' as bui;

Widget buildInspector() {
  return bui.Panel(
    title: 'Transform',
    children: <Widget>[
      bui.VectorField(
        label: 'Location',
        values: const <double>[0.0, 1.5, 2.0],
        suffix: ' m',
      ),
    ],
  );
}
```
