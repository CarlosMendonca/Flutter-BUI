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
import 'package:flutter_bui/flutter_bui.dart';

enum _ModifierKind { subdivision, array, bevel, mirror, solidify, weld }

class _ModifierEntry {
  _ModifierEntry({
    required this.id,
    required this.kind,
    required this.name,
    this.showInEditMode = true,
    this.showInViewport = true,
    this.showInRender = true,
    this.subdivMode = 0,
    this.levelsViewport = 2,
    this.levelsRender = 3,
    this.optimalDisplay = true,
    this.arrayFitType = 0,
    this.arrayCount = 5,
    this.relativeOffset = true,
    List<double>? offsetFactor,
    this.arrayMerge = false,
    this.mergeDistance = 0.01,
    this.bevelAffect = 1,
    this.bevelWidthType = 0,
    this.bevelAmount = 0.025,
    this.bevelSegments = 3,
    this.bevelLimitMethod = 1,
    this.bevelShape = 0.5,
    this.clampOverlap = true,
    this.hardenNormals = false,
    this.mirrorAxisX = true,
    this.mirrorAxisY = false,
    this.mirrorAxisZ = false,
    this.mirrorBisect = false,
    this.solidifyThickness = 0.04,
    this.solidifyOffset = -1.0,
    this.evenThickness = true,
    this.weldDistance = 0.001,
  }) : offsetFactor = offsetFactor ?? <double>[1.15, 0.0, 0.0];

  final int id;
  final _ModifierKind kind;
  final String name;

  final bool showInEditMode;
  final bool showInViewport;
  final bool showInRender;

  // Subdivision Surface
  final int subdivMode;
  final int levelsViewport;
  final int levelsRender;
  final bool optimalDisplay;

  // Array
  final int arrayFitType;
  final int arrayCount;
  final bool relativeOffset;
  final List<double> offsetFactor;
  final bool arrayMerge;
  final double mergeDistance;

  // Bevel
  final int bevelAffect;
  final int bevelWidthType;
  final double bevelAmount;
  final int bevelSegments;
  final int bevelLimitMethod;
  final double bevelShape;
  final bool clampOverlap;
  final bool hardenNormals;

  // Mirror
  final bool mirrorAxisX;
  final bool mirrorAxisY;
  final bool mirrorAxisZ;
  final bool mirrorBisect;

  // Solidify
  final double solidifyThickness;
  final double solidifyOffset;
  final bool evenThickness;

  // Weld
  final double weldDistance;

  String get iconName {
    switch (kind) {
      case _ModifierKind.subdivision:
        return 'MOD_SUBSURF';
      case _ModifierKind.array:
        return 'MOD_ARRAY';
      case _ModifierKind.bevel:
        return 'MOD_BEVEL';
      case _ModifierKind.mirror:
        return 'MOD_MIRROR';
      case _ModifierKind.solidify:
        return 'MOD_SOLIDIFY';
      case _ModifierKind.weld:
        return 'AUTOMERGE_ON';
    }
  }

  _ModifierEntry copyWith({
    String? name,
    bool? showInEditMode,
    bool? showInViewport,
    bool? showInRender,
    int? subdivMode,
    int? levelsViewport,
    int? levelsRender,
    bool? optimalDisplay,
    int? arrayFitType,
    int? arrayCount,
    bool? relativeOffset,
    List<double>? offsetFactor,
    bool? arrayMerge,
    double? mergeDistance,
    int? bevelAffect,
    int? bevelWidthType,
    double? bevelAmount,
    int? bevelSegments,
    int? bevelLimitMethod,
    double? bevelShape,
    bool? clampOverlap,
    bool? hardenNormals,
    bool? mirrorAxisX,
    bool? mirrorAxisY,
    bool? mirrorAxisZ,
    bool? mirrorBisect,
    double? solidifyThickness,
    double? solidifyOffset,
    bool? evenThickness,
    double? weldDistance,
  }) {
    return _ModifierEntry(
      id: id,
      kind: kind,
      name: name ?? this.name,
      showInEditMode: showInEditMode ?? this.showInEditMode,
      showInViewport: showInViewport ?? this.showInViewport,
      showInRender: showInRender ?? this.showInRender,
      subdivMode: subdivMode ?? this.subdivMode,
      levelsViewport: levelsViewport ?? this.levelsViewport,
      levelsRender: levelsRender ?? this.levelsRender,
      optimalDisplay: optimalDisplay ?? this.optimalDisplay,
      arrayFitType: arrayFitType ?? this.arrayFitType,
      arrayCount: arrayCount ?? this.arrayCount,
      relativeOffset: relativeOffset ?? this.relativeOffset,
      offsetFactor: offsetFactor ?? List<double>.from(this.offsetFactor),
      arrayMerge: arrayMerge ?? this.arrayMerge,
      mergeDistance: mergeDistance ?? this.mergeDistance,
      bevelAffect: bevelAffect ?? this.bevelAffect,
      bevelWidthType: bevelWidthType ?? this.bevelWidthType,
      bevelAmount: bevelAmount ?? this.bevelAmount,
      bevelSegments: bevelSegments ?? this.bevelSegments,
      bevelLimitMethod: bevelLimitMethod ?? this.bevelLimitMethod,
      bevelShape: bevelShape ?? this.bevelShape,
      clampOverlap: clampOverlap ?? this.clampOverlap,
      hardenNormals: hardenNormals ?? this.hardenNormals,
      mirrorAxisX: mirrorAxisX ?? this.mirrorAxisX,
      mirrorAxisY: mirrorAxisY ?? this.mirrorAxisY,
      mirrorAxisZ: mirrorAxisZ ?? this.mirrorAxisZ,
      mirrorBisect: mirrorBisect ?? this.mirrorBisect,
      solidifyThickness: solidifyThickness ?? this.solidifyThickness,
      solidifyOffset: solidifyOffset ?? this.solidifyOffset,
      evenThickness: evenThickness ?? this.evenThickness,
      weldDistance: weldDistance ?? this.weldDistance,
    );
  }
}

/// Blender Modifiers stack showcase (`examples/site/kit_modifiers.c`).
class KitModifiersApp extends StatefulWidget {
  const KitModifiersApp({super.key});

  @override
  State<KitModifiersApp> createState() => _KitModifiersAppState();
}

class _KitModifiersAppState extends State<KitModifiersApp> {
  static const List<String> _fitTypes = <String>[
    'Fixed Count',
    'Fit Length',
    'Fit Curve',
  ];

  static const List<String> _widthTypes = <String>[
    'Offset',
    'Width',
    'Depth',
    'Percent',
    'Absolute',
  ];

  static const List<String> _limitMethods = <String>[
    'None',
    'Angle',
    'Weight',
    'Vertex Group',
  ];

  late List<_ModifierEntry> _modifiers;
  int _nextId = 4;
  int _baseFaces = 6;
  String _statusMessage = 'Drag panel grips to reorder modifiers';

  @override
  void initState() {
    super.initState();
    _modifiers = _buildDefaultStack();
  }

  static List<_ModifierEntry> _buildDefaultStack() {
    return <_ModifierEntry>[
      _ModifierEntry(
        id: 1,
        kind: _ModifierKind.subdivision,
        name: 'Subdivision',
      ),
      _ModifierEntry(id: 2, kind: _ModifierKind.array, name: 'Array'),
      _ModifierEntry(id: 3, kind: _ModifierKind.bevel, name: 'Bevel'),
    ];
  }

  void _commitStack(
    List<_ModifierEntry> nextStack, {
    required String undoLabel,
    String? status,
    Object? coalesceKey,
    int? nextBaseFaces,
  }) {
    final prevStack = List<_ModifierEntry>.from(_modifiers);
    final prevBaseFaces = _baseFaces;
    final resolvedFaces = nextBaseFaces ?? _baseFaces;

    setState(() {
      _modifiers = nextStack;
      _baseFaces = resolvedFaces;
      if (status != null) {
        _statusMessage = status;
      }
    });

    BuiScope.read(context).undoStack.push(
      BuiUndoCommand(
        label: undoLabel,
        coalesceKey: coalesceKey,
        undo: () {
          if (!mounted) return;
          setState(() {
            _modifiers = List<_ModifierEntry>.from(prevStack);
            _baseFaces = prevBaseFaces;
            _statusMessage = 'Undid: $undoLabel';
          });
        },
        redo: () {
          if (!mounted) return;
          setState(() {
            _modifiers = List<_ModifierEntry>.from(nextStack);
            _baseFaces = resolvedFaces;
            if (status != null) {
              _statusMessage = status;
            }
          });
        },
      ),
    );
  }

  void _updateModifier(
    int id,
    _ModifierEntry Function(_ModifierEntry current) updater, {
    required String label,
    Object? coalesceKey,
  }) {
    final idx = _modifiers.indexWhere((m) => m.id == id);
    if (idx < 0) return;
    final updated = updater(_modifiers[idx]);
    final next = List<_ModifierEntry>.from(_modifiers)..[idx] = updated;
    _commitStack(
      next,
      undoLabel: label,
      status: '$label (${updated.name})',
      coalesceKey: coalesceKey,
    );
  }

  void _addModifier(_ModifierKind kind, String baseTitle) {
    final existingNames = _modifiers.map((m) => m.name).toList(growable: false);
    final uniqueName = existingNames.contains(baseTitle)
        ? BuiIdSelector.nextDuplicateName(baseTitle, existingNames)
        : baseTitle;
    final entry = _ModifierEntry(id: _nextId++, kind: kind, name: uniqueName);
    final next = List<_ModifierEntry>.from(_modifiers)..add(entry);
    _commitStack(
      next,
      undoLabel: 'Add Modifier: $uniqueName',
      status: 'Added $uniqueName modifier',
    );
  }

  void _removeModifier(int id) {
    final target = _modifiers.where((m) => m.id == id).firstOrNull;
    if (target == null) return;
    final next = _modifiers.where((m) => m.id != id).toList();
    _commitStack(
      next,
      undoLabel: 'Remove Modifier: ${target.name}',
      status: 'Removed ${target.name}',
    );
  }

  void _reorderModifiers(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= _modifiers.length ||
        newIndex < 0 ||
        newIndex >= _modifiers.length ||
        oldIndex == newIndex) {
      return;
    }
    final next = List<_ModifierEntry>.from(_modifiers);
    final moved = next.removeAt(oldIndex);
    next.insert(newIndex, moved);
    _commitStack(
      next,
      undoLabel: 'Move Modifier: ${moved.name}',
      status: 'Moved ${moved.name} to slot ${newIndex + 1}',
    );
  }

  int _estimateViewportFaces() {
    var faces = _baseFaces;
    for (final mod in _modifiers) {
      if (!mod.showInViewport) continue;
      switch (mod.kind) {
        case _ModifierKind.subdivision:
          final factor = math.pow(4, mod.levelsViewport).toInt();
          faces = math.min(2500000, faces * factor);
        case _ModifierKind.array:
          faces = math.min(2500000, faces * math.max(1, mod.arrayCount));
        case _ModifierKind.bevel:
          faces = math.min(2500000, faces + faces * mod.bevelSegments);
        case _ModifierKind.mirror:
          var mult = 1;
          if (mod.mirrorAxisX) mult *= 2;
          if (mod.mirrorAxisY) mult *= 2;
          if (mod.mirrorAxisZ) mult *= 2;
          faces = math.min(2500000, faces * mult);
        case _ModifierKind.solidify:
          faces = math.min(2500000, faces * 2 + 12);
        case _ModifierKind.weld:
          faces = math.max(4, (faces * 0.96).round());
      }
    }
    return faces;
  }

  static String _formatCount(int value) {
    final raw = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(raw[i]);
    }
    return buf.toString();
  }

  Widget _buildModifierPanel(_ModifierEntry mod) {
    return BuiPanel(
      key: ValueKey<int>(mod.id),
      title: mod.name,
      icon: mod.iconName,
      showGrip: true,
      headerWidgets: <Widget>[
        BuiToggle(
          label: '',
          value: mod.showInEditMode,
          icon: 'EDITMODE_HLT',
          emboss: false,
          tooltip: 'Display modifier in Edit mode',
          onChanged: (bool next) => _updateModifier(
            mod.id,
            (m) => m.copyWith(showInEditMode: next),
            label: 'Toggle Edit Cage',
          ),
        ),
        BuiToggle(
          label: '',
          value: mod.showInViewport,
          icon: mod.showInViewport ? 'RESTRICT_VIEW_OFF' : 'RESTRICT_VIEW_ON',
          emboss: false,
          tooltip: 'Realtime display in viewport',
          onChanged: (bool next) => _updateModifier(
            mod.id,
            (m) => m.copyWith(showInViewport: next),
            label: 'Toggle Viewport Visibility',
          ),
        ),
        BuiToggle(
          label: '',
          value: mod.showInRender,
          icon: mod.showInRender ? 'RESTRICT_RENDER_OFF' : 'RESTRICT_RENDER_ON',
          emboss: false,
          tooltip: 'Use modifier during render',
          onChanged: (bool next) => _updateModifier(
            mod.id,
            (m) => m.copyWith(showInRender: next),
            label: 'Toggle Render Visibility',
          ),
        ),
        BuiIconButton(
          icon: 'X',
          tooltip: 'Remove ${mod.name}',
          onPressed: () => _removeModifier(mod.id),
        ),
      ],
      children: _buildModifierBody(mod),
    );
  }

  List<Widget> _buildModifierBody(_ModifierEntry mod) {
    switch (mod.kind) {
      case _ModifierKind.subdivision:
        return <Widget>[
          BuiEnumRow(
            items: const <String>['Catmull-Clark', 'Simple'],
            value: mod.subdivMode,
            onChanged: (int v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(subdivMode: v),
              label: 'Subdivision Algorithm',
            ),
          ),
          BuiColumn(
            align: true,
            children: <Widget>[
              BuiSplit(
                factor: 0.42,
                left: const BuiLabel(
                  text: 'Levels Viewport',
                  align: TextAlign.right,
                ),
                right: BuiNumberField(
                  value: mod.levelsViewport.toDouble(),
                  min: 0,
                  max: 6,
                  isInt: true,
                  defaultValue: 2,
                  onChanged: (double v) => _updateModifier(
                    mod.id,
                    (m) => m.copyWith(levelsViewport: v.round()),
                    label: 'Levels Viewport',
                    coalesceKey: 'subdiv_vp_${mod.id}',
                  ),
                ),
              ),
              BuiSplit(
                factor: 0.42,
                left: const BuiLabel(text: 'Render', align: TextAlign.right),
                right: BuiNumberField(
                  value: mod.levelsRender.toDouble(),
                  min: 0,
                  max: 6,
                  isInt: true,
                  defaultValue: 3,
                  onChanged: (double v) => _updateModifier(
                    mod.id,
                    (m) => m.copyWith(levelsRender: v.round()),
                    label: 'Levels Render',
                    coalesceKey: 'subdiv_ren_${mod.id}',
                  ),
                ),
              ),
            ],
          ),
          BuiCheckbox(
            label: 'Optimal Display',
            value: mod.optimalDisplay,
            defaultValue: true,
            onChanged: (bool v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(optimalDisplay: v),
              label: 'Optimal Display',
            ),
          ),
        ];

      case _ModifierKind.array:
        return <Widget>[
          BuiSplit(
            factor: 0.38,
            left: const BuiLabel(text: 'Fit Type', align: TextAlign.right),
            right: BuiDropdown(
              items: _fitTypes,
              value: mod.arrayFitType,
              onChanged: (int v) => _updateModifier(
                mod.id,
                (m) => m.copyWith(arrayFitType: v),
                label: 'Array Fit Type',
              ),
            ),
          ),
          BuiSplit(
            factor: 0.38,
            left: const BuiLabel(text: 'Count', align: TextAlign.right),
            right: BuiNumberField(
              value: mod.arrayCount.toDouble(),
              min: 1,
              max: 64,
              isInt: true,
              defaultValue: 5,
              onChanged: (double v) => _updateModifier(
                mod.id,
                (m) => m.copyWith(arrayCount: v.round()),
                label: 'Array Count',
                coalesceKey: 'arr_count_${mod.id}',
              ),
            ),
          ),
          BuiCheckbox(
            label: 'Relative Offset',
            value: mod.relativeOffset,
            defaultValue: true,
            onChanged: (bool v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(relativeOffset: v),
              label: 'Relative Offset',
            ),
          ),
          if (mod.relativeOffset)
            BuiVectorField(
              label: 'Factor',
              axes: 'XYZ',
              values: mod.offsetFactor,
              step: 5.0,
              precision: 2,
              defaultValues: const <double>[1.15, 0.0, 0.0],
              onChanged: (List<double> vals) => _updateModifier(
                mod.id,
                (m) => m.copyWith(offsetFactor: vals),
                label: 'Array Offset Factor',
                coalesceKey: 'arr_factor_${mod.id}',
              ),
            ),
          BuiCheckbox(
            label: 'Merge',
            value: mod.arrayMerge,
            onChanged: (bool v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(arrayMerge: v),
              label: 'Array Merge',
            ),
          ),
          if (mod.arrayMerge)
            BuiSplit(
              factor: 0.38,
              left: const BuiLabel(text: 'Distance', align: TextAlign.right),
              right: BuiNumberField(
                value: mod.mergeDistance,
                min: 0.0,
                max: 1.0,
                step: 0.1,
                precision: 4,
                suffix: ' m',
                defaultValue: 0.01,
                onChanged: (double v) => _updateModifier(
                  mod.id,
                  (m) => m.copyWith(mergeDistance: v),
                  label: 'Merge Distance',
                  coalesceKey: 'arr_merge_${mod.id}',
                ),
              ),
            ),
        ];

      case _ModifierKind.bevel:
        return <Widget>[
          BuiEnumRow(
            items: const <String>['Vertices', 'Edges'],
            value: mod.bevelAffect,
            defaultValue: 1,
            onChanged: (int v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(bevelAffect: v),
              label: 'Bevel Affect',
            ),
          ),
          BuiSplit(
            factor: 0.38,
            left: const BuiLabel(text: 'Width Type', align: TextAlign.right),
            right: BuiDropdown(
              items: _widthTypes,
              value: mod.bevelWidthType,
              onChanged: (int v) => _updateModifier(
                mod.id,
                (m) => m.copyWith(bevelWidthType: v),
                label: 'Bevel Width Type',
              ),
            ),
          ),
          BuiColumn(
            align: true,
            children: <Widget>[
              BuiSplit(
                factor: 0.38,
                left: const BuiLabel(text: 'Amount', align: TextAlign.right),
                right: BuiNumberField(
                  value: mod.bevelAmount,
                  min: 0.0,
                  max: 1.0,
                  step: 0.25,
                  precision: 3,
                  suffix: ' m',
                  defaultValue: 0.025,
                  onChanged: (double v) => _updateModifier(
                    mod.id,
                    (m) => m.copyWith(bevelAmount: v),
                    label: 'Bevel Amount',
                    coalesceKey: 'bev_amt_${mod.id}',
                  ),
                ),
              ),
              BuiSplit(
                factor: 0.38,
                left: const BuiLabel(text: 'Segments', align: TextAlign.right),
                right: BuiNumberField(
                  value: mod.bevelSegments.toDouble(),
                  min: 1,
                  max: 16,
                  isInt: true,
                  defaultValue: 3,
                  onChanged: (double v) => _updateModifier(
                    mod.id,
                    (m) => m.copyWith(bevelSegments: v.round()),
                    label: 'Bevel Segments',
                    coalesceKey: 'bev_seg_${mod.id}',
                  ),
                ),
              ),
            ],
          ),
          BuiSplit(
            factor: 0.38,
            left: const BuiLabel(text: 'Limit Method', align: TextAlign.right),
            right: BuiDropdown(
              items: _limitMethods,
              value: mod.bevelLimitMethod,
              defaultValue: 1,
              onChanged: (int v) => _updateModifier(
                mod.id,
                (m) => m.copyWith(bevelLimitMethod: v),
                label: 'Bevel Limit Method',
              ),
            ),
          ),
          BuiNumberSlider(
            label: 'Shape',
            value: mod.bevelShape,
            min: 0.0,
            max: 1.0,
            precision: 2,
            defaultValue: 0.5,
            onChanged: (double v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(bevelShape: v),
              label: 'Bevel Shape',
              coalesceKey: 'bev_shape_${mod.id}',
            ),
          ),
          BuiRow(
            children: <Widget>[
              BuiCheckbox(
                label: 'Clamp Overlap',
                value: mod.clampOverlap,
                defaultValue: true,
                onChanged: (bool v) => _updateModifier(
                  mod.id,
                  (m) => m.copyWith(clampOverlap: v),
                  label: 'Clamp Overlap',
                ),
              ),
              BuiCheckbox(
                label: 'Harden Normals',
                value: mod.hardenNormals,
                onChanged: (bool v) => _updateModifier(
                  mod.id,
                  (m) => m.copyWith(hardenNormals: v),
                  label: 'Harden Normals',
                ),
              ),
            ],
          ),
        ];

      case _ModifierKind.mirror:
        return <Widget>[
          BuiSplit(
            factor: 0.32,
            left: const BuiLabel(text: 'Axis', align: TextAlign.right),
            right: BuiRow(
              align: true,
              children: <Widget>[
                BuiToggle(
                  label: 'X',
                  value: mod.mirrorAxisX,
                  defaultValue: true,
                  onChanged: (bool v) => _updateModifier(
                    mod.id,
                    (m) => m.copyWith(mirrorAxisX: v),
                    label: 'Mirror X',
                  ),
                ),
                BuiToggle(
                  label: 'Y',
                  value: mod.mirrorAxisY,
                  onChanged: (bool v) => _updateModifier(
                    mod.id,
                    (m) => m.copyWith(mirrorAxisY: v),
                    label: 'Mirror Y',
                  ),
                ),
                BuiToggle(
                  label: 'Z',
                  value: mod.mirrorAxisZ,
                  onChanged: (bool v) => _updateModifier(
                    mod.id,
                    (m) => m.copyWith(mirrorAxisZ: v),
                    label: 'Mirror Z',
                  ),
                ),
              ],
            ),
          ),
          BuiCheckbox(
            label: 'Bisect Across Mirror Plane',
            value: mod.mirrorBisect,
            onChanged: (bool v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(mirrorBisect: v),
              label: 'Mirror Bisect',
            ),
          ),
        ];

      case _ModifierKind.solidify:
        return <Widget>[
          BuiNumberSlider(
            label: 'Thickness',
            value: mod.solidifyThickness,
            min: 0.0,
            max: 0.5,
            precision: 3,
            suffix: ' m',
            defaultValue: 0.04,
            onChanged: (double v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(solidifyThickness: v),
              label: 'Solidify Thickness',
              coalesceKey: 'sol_thick_${mod.id}',
            ),
          ),
          BuiNumberSlider(
            label: 'Offset',
            value: mod.solidifyOffset,
            min: -1.0,
            max: 1.0,
            precision: 2,
            defaultValue: -1.0,
            onChanged: (double v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(solidifyOffset: v),
              label: 'Solidify Offset',
              coalesceKey: 'sol_off_${mod.id}',
            ),
          ),
          BuiCheckbox(
            label: 'Even Thickness',
            value: mod.evenThickness,
            defaultValue: true,
            onChanged: (bool v) => _updateModifier(
              mod.id,
              (m) => m.copyWith(evenThickness: v),
              label: 'Even Thickness',
            ),
          ),
        ];

      case _ModifierKind.weld:
        return <Widget>[
          BuiSplit(
            factor: 0.38,
            left: const BuiLabel(text: 'Distance', align: TextAlign.right),
            right: BuiNumberField(
              value: mod.weldDistance,
              min: 0.0,
              max: 0.25,
              step: 0.05,
              precision: 4,
              suffix: ' m',
              defaultValue: 0.001,
              onChanged: (double v) => _updateModifier(
                mod.id,
                (m) => m.copyWith(weldDistance: v),
                label: 'Weld Distance',
                coalesceKey: 'weld_dist_${mod.id}',
              ),
            ),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final estimatedFaces = _estimateViewportFaces();

    return BuiArea(
      editor: BuiEditorType.properties,
      headerWidgets: <Widget>[
        const BuiLabel(text: 'Cube · Modifiers', icon: 'MODIFIER', bold: true),
        const BuiSpacer(),
        BuiLabel(
          text:
              '${_modifiers.length} active · ${_formatCount(estimatedFaces)} faces',
          dim: true,
        ),
      ],
      body: BuiScrollView(
        padding: const EdgeInsets.all(10),
        child: BuiColumn(
          spacing: 8,
          children: <Widget>[
            BuiRow(
              spacing: 6,
              children: <Widget>[
                BuiMenuButton(
                  text: 'Add Modifier',
                  icon: 'ADD',
                  menuTitle: 'Generate Modifiers',
                  items: <BuiMenuItem>[
                    const BuiMenuItem.section('Generate'),
                    BuiMenuItem(
                      label: 'Array',
                      icon: 'MOD_ARRAY',
                      onSelected: () =>
                          _addModifier(_ModifierKind.array, 'Array'),
                    ),
                    BuiMenuItem(
                      label: 'Bevel',
                      icon: 'MOD_BEVEL',
                      onSelected: () =>
                          _addModifier(_ModifierKind.bevel, 'Bevel'),
                    ),
                    BuiMenuItem(
                      label: 'Mirror',
                      icon: 'MOD_MIRROR',
                      onSelected: () =>
                          _addModifier(_ModifierKind.mirror, 'Mirror'),
                    ),
                    BuiMenuItem(
                      label: 'Solidify',
                      icon: 'MOD_SOLIDIFY',
                      onSelected: () =>
                          _addModifier(_ModifierKind.solidify, 'Solidify'),
                    ),
                    BuiMenuItem(
                      label: 'Subdivision Surface',
                      icon: 'MOD_SUBSURF',
                      onSelected: () => _addModifier(
                        _ModifierKind.subdivision,
                        'Subdivision',
                      ),
                    ),
                    const BuiMenuItem.separator(),
                    BuiMenuItem(
                      label: 'Weld',
                      icon: 'AUTOMERGE_ON',
                      onSelected: () =>
                          _addModifier(_ModifierKind.weld, 'Weld'),
                    ),
                  ],
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiButton(
                    text: 'Apply All',
                    icon: 'CHECKMARK',
                    enabled: _modifiers.isNotEmpty,
                    tooltip: 'Bake modifier stack into base mesh',
                    onPressed: () {
                      final baked = _estimateViewportFaces();
                      _commitStack(
                        const <_ModifierEntry>[],
                        undoLabel: 'Apply All Modifiers',
                        nextBaseFaces: baked,
                        status:
                            'Applied ${_modifiers.length} modifiers (${_formatCount(baked)} base faces)',
                      );
                    },
                  ),
                ),
                BuiWeighted(
                  weight: 0,
                  child: BuiButton(
                    text: 'Reset Stack',
                    icon: 'LOOP_BACK',
                    tooltip:
                        'Restore default Subdivision + Array + Bevel stack',
                    onPressed: () {
                      _commitStack(
                        _buildDefaultStack(),
                        undoLabel: 'Reset Modifier Stack',
                        nextBaseFaces: 6,
                        status: 'Restored default 3-modifier stack',
                      );
                    },
                  ),
                ),
              ],
            ),
            if (_modifiers.isEmpty)
              const BuiBox(
                padding: EdgeInsets.all(14),
                child: BuiLabel(
                  text:
                      'No active modifiers on Cube. Click "Add Modifier" above to append procedural mesh operators.',
                  icon: 'INFO',
                  dim: true,
                ),
              )
            else
              BuiPanelGroup(
                spacing: 6,
                onReorder: _reorderModifiers,
                children: <Widget>[
                  for (final mod in _modifiers) _buildModifierPanel(mod),
                ],
              ),
            BuiBox(
              child: BuiRow(
                children: <Widget>[
                  BuiLabel(text: _statusMessage, icon: 'MODIFIER', dim: true),
                  BuiWeighted(
                    weight: 0,
                    child: BuiLabel(
                      text: 'Base: ${_formatCount(_baseFaces)} faces',
                      dim: true,
                    ),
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
