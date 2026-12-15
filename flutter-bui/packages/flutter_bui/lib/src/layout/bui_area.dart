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

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icon_data.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_weight.dart';

/// Official 4 columns in Blender's Editor Type selector (`space_type_menu`).
enum BuiEditorCategory {
  general('General'),
  animation('Animation'),
  scripting('Scripting'),
  data('Data');

  const BuiEditorCategory(this.label);

  final String label;
}

/// All 23 official Blender `EDITOR_TYPES` grouped across the 4 [BuiEditorCategory]
/// columns (`ED_area_type_hud` / `space_type_menu`).
enum BuiEditorType {
  // General (9)
  view3d('3D Viewport', 'VIEW3D', BuiEditorCategory.general),
  imageEditor('Image Editor', 'IMAGE', BuiEditorCategory.general),
  uvEditor('UV Editor', 'UV', BuiEditorCategory.general),
  compositor('Compositor', 'NODE_COMPOSITING', BuiEditorCategory.general),
  textureNode('Texture Node Editor', 'NODE_TEXTURE', BuiEditorCategory.general),
  geometryNodes(
    'Geometry Node Editor',
    'GEOMETRY_NODES',
    BuiEditorCategory.general,
  ),
  shaderEditor('Shader Editor', 'NODE_MATERIAL', BuiEditorCategory.general),
  sequencer('Video Sequencer', 'SEQUENCE', BuiEditorCategory.general),
  clipEditor('Movie Clip Editor', 'TRACKER', BuiEditorCategory.general),

  // Animation (5)
  dopeSheet('Dope Sheet', 'ACTION', BuiEditorCategory.animation),
  timeline('Timeline', 'TIME', BuiEditorCategory.animation),
  graphEditor('Graph Editor', 'GRAPH', BuiEditorCategory.animation),
  drivers('Drivers', 'DRIVER', BuiEditorCategory.animation),
  nlaEditor('Nonlinear Animation', 'NLA', BuiEditorCategory.animation),

  // Scripting (3)
  textEditor('Text Editor', 'TEXT', BuiEditorCategory.scripting),
  pythonConsole('Python Console', 'CONSOLE', BuiEditorCategory.scripting),
  info('Info', 'INFO', BuiEditorCategory.scripting),

  // Data (6)
  outliner('Outliner', 'OUTLINER', BuiEditorCategory.data),
  properties('Properties', 'PROPERTIES', BuiEditorCategory.data),
  fileBrowser('File Browser', 'FILEBROWSER', BuiEditorCategory.data),
  assetBrowser('Asset Browser', 'ASSET_MANAGER', BuiEditorCategory.data),
  spreadsheet('Spreadsheet', 'SPREADSHEET', BuiEditorCategory.data),
  preferences('Preferences', 'PREFERENCES', BuiEditorCategory.data);

  const BuiEditorType(this.label, this.iconName, this.category);

  final String label;
  final String iconName;
  final BuiEditorCategory category;

  /// Resolves the Blender icon in [BuiIcons], falling back safely if needed.
  BuiIconData get iconData =>
      BuiIcons.byName(iconName) ??
      resolveBuiIcon(iconName) ??
      BuiIcons.question;

  /// Returns all editor types belonging to [category] in official Blender order.
  static List<BuiEditorType> ofCategory(BuiEditorCategory category) =>
      <BuiEditorType>[
        for (final editor in values)
          if (editor.category == category) editor,
      ];

  /// Looks up a [BuiEditorType] by its display [label] (case-insensitive).
  static BuiEditorType? byLabel(String label) {
    final target = label.trim().toLowerCase();
    for (final editor in values) {
      if (editor.label.toLowerCase() == target) {
        return editor;
      }
    }
    return null;
  }
}

/// Blender editor region header bar (`ED_region_header_layout` /
/// `bk_cls_areaheader` in `kit_regions.c`).
///
/// Renders a `26px * scale` (`metrics.areaHeaderHeight`) horizontal bar filled
/// with `backgroundColor ?? theme.areaHeader`, `4px` (`metrics.spaceX`) spacing
/// between items, and support for flexible spacers ([Spacer], [Expanded],
/// [Flexible], or `BuiWeighted(weight > 0)`).
class BuiAreaHeader extends StatelessWidget {
  const BuiAreaHeader({
    super.key,
    required this.children,
    this.backgroundColor,
    this.padding,
  });

  final List<Widget> children;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;

  static bool _isFlexibleSpacer(Widget widget) {
    if (widget is Spacer || widget is Flexible) return true;
    if (widget is BuiWeighted) return widget.weight > 0.0;
    if (widget is BuiLayoutWeightHint) {
      return (widget.defaultRowWeight ?? 0.0) > 0.0;
    }
    return false;
  }

  static Widget _adaptChild(Widget child, {required bool boundedWidth}) {
    if (child is BuiWeighted) {
      if (child.weight > 0.0 && boundedWidth) {
        return Expanded(
          flex: math.max(1, (child.weight * 1000).round()),
          child: child.child,
        );
      }
      return child.child;
    }
    if (child is BuiLayoutWeightHint) {
      final w = child.defaultRowWeight;
      if (w != null && w > 0.0) {
        if (!boundedWidth) {
          return const SizedBox.shrink();
        }
        return Expanded(
          flex: math.max(1, (w * 1000).round()),
          child: const SizedBox.shrink(),
        );
      }
    }
    if (!boundedWidth) {
      if (child is Spacer) {
        return const SizedBox.shrink();
      }
      if (child is Flexible) {
        return child.child;
      }
    }
    return child;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final headerHeight = metrics.areaHeaderHeight;
    final horizontalInset = (8.0 * metrics.scale).roundToDouble();
    final effectivePadding =
        padding ?? EdgeInsets.symmetric(horizontal: horizontalInset);
    final gap = metrics.spaceX;

    return ColoredBox(
      color: backgroundColor ?? theme.areaHeader,
      child: SizedBox(
        height: headerHeight,
        child: Padding(
          padding: effectivePadding,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final boundedWidth = constraints.hasBoundedWidth;
              final rowChildren = <Widget>[];
              for (var i = 0; i < children.length; i++) {
                final curr = children[i];
                if (i > 0) {
                  final prev = children[i - 1];
                  if (!_isFlexibleSpacer(prev) && !_isFlexibleSpacer(curr)) {
                    rowChildren.add(SizedBox(width: gap));
                  }
                }
                rowChildren.add(_adaptChild(curr, boundedWidth: boundedWidth));
              }

              return Row(
                mainAxisSize: boundedWidth
                    ? MainAxisSize.max
                    : MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: rowChildren,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Complete Blender workspace area (`Area` in BUI / `ScrArea` in Blender):
/// combines a [BuiAreaHeader] with the leading Editor Type icon-dropdown button
/// (which opens the 4-column Blender Editor Type popover menu), optional
/// [headerWidgets], and the active editor's [body] (or [editorBuilders] entry).
class BuiArea extends StatefulWidget {
  const BuiArea({
    super.key,
    this.editor = BuiEditorType.view3d,
    this.defaultEditor,
    this.onEditorChanged,
    this.headerWidgets = const <Widget>[],
    this.body,
    this.editorBuilders,
    this.headerBackgroundColor,
    this.enabled = true,
  });

  /// Active editor type (controlled when [onEditorChanged] is provided, or
  /// initial value if [defaultEditor] is omitted).
  final BuiEditorType editor;

  /// Optional initial editor type when used in stateful uncontrolled mode.
  final BuiEditorType? defaultEditor;

  /// Callback invoked when the user picks a different [BuiEditorType].
  final ValueChanged<BuiEditorType>? onEditorChanged;

  /// Additional widgets placed in the [BuiAreaHeader] after the Editor Type
  /// selector button (e.g. mode dropdowns, view menus, gizmo toggles, spacers).
  final List<Widget> headerWidgets;

  /// Fallback content widget rendered below the header when [editorBuilders]
  /// does not provide a builder for the active editor.
  final Widget? body;

  /// Optional per-editor builder map (`editorBuilders[activeEditor]`).
  final Map<BuiEditorType, WidgetBuilder>? editorBuilders;

  /// Optional override for the header background color.
  final Color? headerBackgroundColor;

  final bool enabled;

  @override
  State<BuiArea> createState() => _BuiAreaState();
}

class _BuiAreaState extends State<BuiArea> {
  late BuiEditorType _internalEditor;

  BuiEditorType get _activeEditor =>
      widget.onEditorChanged != null ? widget.editor : _internalEditor;

  @override
  void initState() {
    super.initState();
    _internalEditor = widget.defaultEditor ?? widget.editor;
  }

  @override
  void didUpdateWidget(BuiArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.editor != oldWidget.editor) {
      _internalEditor = widget.editor;
    }
  }

  void _selectEditor(BuiEditorType next) {
    if (next == _activeEditor) return;
    if (widget.onEditorChanged == null) {
      setState(() => _internalEditor = next);
    }
    widget.onEditorChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final parentEnabled = BuiDisabledScope.isEnabled(context);
    final isInteractive = widget.enabled && parentEnabled;
    final active = _activeEditor;

    final resolvedBody =
        widget.editorBuilders?[active]?.call(context) ??
        widget.body ??
        ColoredBox(color: theme.regionBg, child: const SizedBox.expand());

    final header = BuiAreaHeader(
      backgroundColor: widget.headerBackgroundColor,
      children: <Widget>[
        _BuiEditorTypeSelectorButton(
          editor: active,
          enabled: isInteractive,
          onSelected: _selectEditor,
        ),
        ...widget.headerWidgets,
      ],
    );

    final areaColumn = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.hasBoundedHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              header,
              Expanded(
                child: ColoredBox(color: theme.regionBg, child: resolvedBody),
              ),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header,
            ColoredBox(color: theme.regionBg, child: resolvedBody),
          ],
        );
      },
    );

    return BuiDisabledScope.wrap(
      context: context,
      enabled: widget.enabled,
      child: areaColumn,
    );
  }
}

class _BuiEditorTypeSelectorButton extends StatefulWidget {
  const _BuiEditorTypeSelectorButton({
    required this.editor,
    required this.enabled,
    required this.onSelected,
  });

  final BuiEditorType editor;
  final bool enabled;
  final ValueChanged<BuiEditorType> onSelected;

  @override
  State<_BuiEditorTypeSelectorButton> createState() =>
      _BuiEditorTypeSelectorButtonState();
}

class _BuiEditorTypeSelectorButtonState
    extends State<_BuiEditorTypeSelectorButton> {
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _buttonKey = GlobalKey();
  final GlobalKey _popoverCardKey = GlobalKey();
  final FocusNode _buttonFocusNode = FocusNode(
    debugLabel: 'BuiEditorTypeButton',
  );

  BuiPopupEntry? _popupEntry;
  BuiScopeController? _registeredScope;
  bool _hovered = false;
  bool _focused = false;

  bool get _isOpen => _portalController.isShowing;

  @override
  void dispose() {
    _cleanupPopupRegistration(hidePortal: false);
    _buttonFocusNode.dispose();
    super.dispose();
  }

  void _openPopover() {
    if (!widget.enabled || _isOpen) return;
    if (Overlay.maybeOf(context) == null) return;

    final scope = BuiScope.read(context);
    scope.cancelTooltip(this);

    final entry = BuiPopupEntry(
      dismiss: () {
        _popupEntry = null;
        if (_portalController.isShowing && mounted) {
          setState(() {
            _portalController.hide();
          });
        }
      },
      containsGlobalPoint: (Offset globalPt) {
        final ro =
            _popoverCardKey.currentContext?.findRenderObject() as RenderBox?;
        if (ro == null || !ro.hasSize) return false;
        final topLeft = ro.localToGlobal(Offset.zero);
        return (topLeft & ro.size).contains(globalPt);
      },
    );

    _popupEntry = entry;
    _registeredScope = scope;
    scope.pushPopup(entry);
    setState(() {
      _portalController.show();
    });
  }

  void _closePopover() {
    _cleanupPopupRegistration(hidePortal: true);
    if (mounted) {
      setState(() {});
    }
  }

  void _cleanupPopupRegistration({required bool hidePortal}) {
    final entry = _popupEntry;
    final scope = _registeredScope;
    _popupEntry = null;
    _registeredScope = null;
    if (entry != null && scope != null) {
      scope.removePopup(entry);
    }
    scope?.cancelTooltip(this);
    if (hidePortal && _portalController.isShowing) {
      _portalController.hide();
    }
  }

  void _scheduleTooltip() {
    if (_isOpen) return;
    final ro = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    if (ro == null || !ro.hasSize) return;
    final anchorRect = ro.localToGlobal(Offset.zero) & ro.size;
    BuiScope.read(context).scheduleTooltip(
      owner: this,
      anchorGlobalRect: anchorRect,
      text: 'Editor Type (${widget.editor.label})',
    );
  }

  void _handleWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    final hw = HardwareKeyboard.instance;
    if (!hw.isControlPressed && !hw.isMetaPressed) return;

    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      const all = BuiEditorType.values;
      final idx = all.indexOf(widget.editor);
      final step = event.scrollDelta.dy > 0 ? 1 : -1;
      final next = all[(idx + step + all.length) % all.length];
      widget.onSelected(next);
    });
  }

  KeyEventResult _handleButtonKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowDown) {
      if (_isOpen) {
        _closePopover();
      } else {
        _openPopover();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);

    final btnWidth = (1.9 * metrics.unit).roundToDouble();
    final btnHeight = metrics.unitDouble;

    return OverlayPortal(
      controller: _portalController,
      overlayChildBuilder: (BuildContext overlayContext) {
        return _BuiEditorTypePopoverOverlay(
          anchorKey: _buttonKey,
          cardKey: _popoverCardKey,
          activeEditor: widget.editor,
          theme: theme,
          metrics: metrics,
          onSelect: (BuiEditorType chosen) {
            _closePopover();
            widget.onSelected(chosen);
          },
          onDismiss: _closePopover,
        );
      },
      child: Semantics(
        container: true,
        button: true,
        enabled: widget.enabled,
        expanded: _isOpen,
        label: 'Editor Type',
        value: widget.editor.label,
        onTap: widget.enabled
            ? () {
                if (_isOpen) {
                  _closePopover();
                } else {
                  _openPopover();
                }
              }
            : null,
        child: Listener(
          onPointerSignal: widget.enabled ? _handleWheel : null,
          child: Focus(
            focusNode: _buttonFocusNode,
            canRequestFocus:
                widget.enabled && focusMode == BuiFocusMode.fullAccessible,
            onFocusChange: (bool f) => setState(() => _focused = f),
            onKeyEvent: widget.enabled ? _handleButtonKey : null,
            child: MouseRegion(
              cursor: SystemMouseCursors.basic,
              onEnter: widget.enabled
                  ? (_) {
                      setState(() => _hovered = true);
                      _scheduleTooltip();
                    }
                  : null,
              onExit: widget.enabled
                  ? (_) {
                      setState(() => _hovered = false);
                      BuiScope.read(context).cancelTooltip(this);
                    }
                  : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: widget.enabled
                    ? (_) {
                        if (_isOpen) {
                          _closePopover();
                        } else {
                          _openPopover();
                        }
                      }
                    : null,
                child: ListenableBuilder(
                  listenable: BuiIconCache.instance,
                  builder: (BuildContext context, _) {
                    return CustomPaint(
                      key: _buttonKey,
                      size: Size(btnWidth, btnHeight),
                      painter: _BuiEditorTypeButtonPainter(
                        icon: widget.editor.iconData,
                        theme: theme,
                        metrics: metrics,
                        hovered: _hovered,
                        open: _isOpen,
                        enabled: widget.enabled,
                        focused:
                            _focused &&
                            focusMode == BuiFocusMode.fullAccessible,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BuiEditorTypeButtonPainter extends CustomPainter {
  const _BuiEditorTypeButtonPainter({
    required this.icon,
    required this.theme,
    required this.metrics,
    required this.hovered,
    required this.open,
    required this.enabled,
    required this.focused,
  });

  final BuiIconData icon;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final bool hovered;
  final bool open;
  final bool enabled;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final state =
        (open ? BuiWidgetState.selected : BuiWidgetState.none) |
        (hovered && !open ? BuiWidgetState.hovered : BuiWidgetState.none) |
        (!enabled ? BuiWidgetState.disabled : BuiWidgetState.none);

    final resolved = BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.menu,
      theme: theme,
      metrics: metrics,
      state: state,
      corners: BuiCorners.all,
    );

    final iconSize = metrics.iconSize;
    final iconCenter = Offset(
      (rect.left + metrics.unitDouble * 0.52).roundToDouble(),
      rect.center.dy,
    );
    BuiIconPainter.paint(
      canvas,
      icon: icon,
      center: iconCenter,
      size: iconSize,
      themeTextColor: resolved.text,
      opacity: enabled ? 1.0 : 0.5,
    );

    final chevronCenter = Offset(
      rect.right - metrics.unitDouble * 0.38,
      rect.center.dy,
    );
    BuiWidgetPainter.paintDropdownChevron(
      canvas,
      chevronCenter,
      iconSize * 0.78,
      resolved.item.withValues(alpha: resolved.text.a * 0.85),
    );

    if (focused) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        rect,
        corners: BuiCorners.all,
        radius: theme.menu.roundness * metrics.unitDouble,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiEditorTypeButtonPainter oldDelegate) =>
      oldDelegate.icon != icon ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.hovered != hovered ||
      oldDelegate.open != open ||
      oldDelegate.enabled != enabled ||
      oldDelegate.focused != focused;
}

class _BuiEditorTypePopoverOverlay extends StatefulWidget {
  const _BuiEditorTypePopoverOverlay({
    required this.anchorKey,
    required this.cardKey,
    required this.activeEditor,
    required this.theme,
    required this.metrics,
    required this.onSelect,
    required this.onDismiss,
  });

  final GlobalKey anchorKey;
  final GlobalKey cardKey;
  final BuiEditorType activeEditor;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final ValueChanged<BuiEditorType> onSelect;
  final VoidCallback onDismiss;

  @override
  State<_BuiEditorTypePopoverOverlay> createState() =>
      _BuiEditorTypePopoverOverlayState();
}

class _BuiEditorTypePopoverOverlayState
    extends State<_BuiEditorTypePopoverOverlay> {
  final FocusNode _menuFocusNode = FocusNode(
    debugLabel: 'BuiEditorTypePopover',
  );
  BuiEditorType? _highlightedEditor;

  late final List<List<BuiEditorType>> _columns = <List<BuiEditorType>>[
    for (final cat in BuiEditorCategory.values) BuiEditorType.ofCategory(cat),
  ];

  @override
  void initState() {
    super.initState();
    _highlightedEditor = widget.activeEditor;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _menuFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _menuFocusNode.dispose();
    super.dispose();
  }

  (int, int) _findGridCoords(BuiEditorType target) {
    for (var c = 0; c < _columns.length; c++) {
      final col = _columns[c];
      final r = col.indexOf(target);
      if (r >= 0) return (c, r);
    }
    return (0, 0);
  }

  KeyEventResult _handleMenuKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }

    final current = _highlightedEditor ?? widget.activeEditor;
    final (colIdx, rowIdx) = _findGridCoords(current);

    if (key == LogicalKeyboardKey.arrowDown) {
      final col = _columns[colIdx];
      final nextRow = (rowIdx + 1) % col.length;
      setState(() => _highlightedEditor = col[nextRow]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      final col = _columns[colIdx];
      final nextRow = (rowIdx - 1 + col.length) % col.length;
      setState(() => _highlightedEditor = col[nextRow]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      final nextColIdx = (colIdx + 1) % _columns.length;
      final nextCol = _columns[nextColIdx];
      final nextRow = math.min(rowIdx, nextCol.length - 1);
      setState(() => _highlightedEditor = nextCol[nextRow]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      final nextColIdx = (colIdx - 1 + _columns.length) % _columns.length;
      final nextCol = _columns[nextColIdx];
      final nextRow = math.min(rowIdx, nextCol.length - 1);
      setState(() => _highlightedEditor = nextCol[nextRow]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      widget.onSelect(current);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  List<double> _measureColumnWidths(BuiMetrics metrics) {
    final iconSpace = metrics.iconSize + (14.0 * metrics.scale).roundToDouble();
    final minColW = (6.8 * metrics.unit).roundToDouble();
    return <double>[
      for (var c = 0; c < BuiEditorCategory.values.length; c++)
        () {
          final cat = BuiEditorCategory.values[c];
          var maxW = math.max(
            minColW,
            BuiTypography.measureWidth(cat.label, metrics: metrics) +
                metrics.padX * 2,
          );
          for (final item in _columns[c]) {
            final itemW =
                iconSpace +
                BuiTypography.measureWidth(item.label, metrics: metrics) +
                metrics.padX;
            if (itemW > maxW) {
              maxW = itemW;
            }
          }
          return maxW.ceilToDouble();
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.metrics;
    final theme = widget.theme;
    final outerPad = metrics.popoverPadding;
    final colGap = (8.0 * metrics.scale).roundToDouble();
    final itemHeight = metrics.unitDouble;
    final headerHeight = (metrics.unitDouble * 0.95).roundToDouble();
    final sepSpace = (5.0 * metrics.scale).roundToDouble();

    final colWidths = _measureColumnWidths(metrics);
    var maxItems = 0;
    for (final col in _columns) {
      if (col.length > maxItems) maxItems = col.length;
    }

    final totalWidth =
        outerPad * 2 +
        colWidths.fold<double>(0.0, (double a, double b) => a + b) +
        colGap * (_columns.length - 1);
    final totalHeight =
        outerPad * 2 + headerHeight + sepSpace + maxItems * itemHeight;

    final overlayBox =
        Overlay.maybeOf(context)?.context.findRenderObject() as RenderBox?;
    final anchorBox =
        widget.anchorKey.currentContext?.findRenderObject() as RenderBox?;

    Offset overlayOrigin = const Offset(8.0, 34.0);
    final overlaySize = overlayBox?.size ?? const Size(1280.0, 800.0);

    if (anchorBox != null && anchorBox.hasSize && overlayBox != null) {
      final anchorTopLeft = overlayBox.globalToLocal(
        anchorBox.localToGlobal(Offset.zero),
      );
      final anchorBottomLeft = Offset(
        anchorTopLeft.dx,
        anchorTopLeft.dy + anchorBox.size.height + 2.0 * metrics.px,
      );

      var dx = anchorBottomLeft.dx;
      var dy = anchorBottomLeft.dy;

      if (dx + totalWidth > overlaySize.width - 4.0) {
        dx = math.max(4.0, overlaySize.width - totalWidth - 4.0);
      }
      if (dy + totalHeight > overlaySize.height - 4.0) {
        final aboveY = anchorTopLeft.dy - totalHeight - 2.0 * metrics.px;
        if (aboveY >= 4.0) {
          dy = aboveY;
        } else {
          dy = math.max(4.0, overlaySize.height - totalHeight - 4.0);
        }
      }
      overlayOrigin = Offset(dx.roundToDouble(), dy.roundToDouble());
    }

    final columnWidgets = <Widget>[];
    for (var c = 0; c < BuiEditorCategory.values.length; c++) {
      if (c > 0) {
        columnWidgets.add(SizedBox(width: colGap));
      }
      final category = BuiEditorCategory.values[c];
      final items = _columns[c];
      final colWidth = colWidths[c];

      columnWidgets.add(
        SizedBox(
          width: colWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              CustomPaint(
                size: Size(colWidth, headerHeight),
                painter: _BuiEditorCategoryHeaderPainter(
                  title: category.label,
                  theme: theme,
                  metrics: metrics,
                ),
              ),
              SizedBox(
                height: sepSpace,
                child: Center(
                  child: ColoredBox(
                    color: theme.menuBack.outline,
                    child: SizedBox(width: colWidth, height: metrics.px),
                  ),
                ),
              ),
              for (final item in items)
                _BuiEditorMenuItemTile(
                  editor: item,
                  width: colWidth,
                  height: itemHeight,
                  selected: item == widget.activeEditor,
                  highlighted: item == _highlightedEditor,
                  theme: theme,
                  metrics: metrics,
                  onHover: () {
                    if (_highlightedEditor != item) {
                      setState(() => _highlightedEditor = item);
                    }
                  },
                  onTap: () => widget.onSelect(item),
                ),
            ],
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // Opaque outside-click dismissal barrier so clicking outside closes
        // the popover without activating underlying widgets.
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => widget.onDismiss(),
          ),
        ),
        Positioned(
          left: overlayOrigin.dx,
          top: overlayOrigin.dy,
          child: Focus(
            focusNode: _menuFocusNode,
            onKeyEvent: _handleMenuKey,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: 'Editor Type Menu',
              child: ListenableBuilder(
                listenable: BuiIconCache.instance,
                builder: (BuildContext context, Widget? child) {
                  return CustomPaint(
                    key: widget.cardKey,
                    painter: _BuiPopoverCardPainter(
                      theme: theme,
                      metrics: metrics,
                    ),
                    child: child,
                  );
                },
                child: Padding(
                  padding: EdgeInsets.all(outerPad),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: columnWidgets,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BuiPopoverCardPainter extends CustomPainter {
  const _BuiPopoverCardPainter({required this.theme, required this.metrics});

  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = theme.menuBack.roundness * metrics.unitDouble;
    BuiWidgetPainter.paintPopupShadow(
      canvas,
      rect,
      radius: radius,
      theme: theme,
      metrics: metrics,
    );
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      rect,
      wcol: theme.menuBack,
      theme: theme,
      metrics: metrics,
      state: BuiWidgetState.suppressBottomEmboss,
      corners: BuiCorners.all,
    );
  }

  @override
  bool shouldRepaint(_BuiPopoverCardPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.metrics != metrics;
}

class _BuiEditorCategoryHeaderPainter extends CustomPainter {
  const _BuiEditorCategoryHeaderPainter({
    required this.title,
    required this.theme,
    required this.metrics,
  });

  final String title;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final padX = (4.0 * metrics.scale).roundToDouble();
    final bounds = Rect.fromLTWH(
      padX,
      0,
      math.max(0.0, size.width - padX * 2),
      size.height,
    );
    BuiTypography.paintText(
      canvas,
      title,
      bounds,
      metrics: metrics,
      color: theme.menuBack.text,
    );
  }

  @override
  bool shouldRepaint(_BuiEditorCategoryHeaderPainter oldDelegate) =>
      oldDelegate.title != title ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}

class _BuiEditorMenuItemTile extends StatelessWidget {
  const _BuiEditorMenuItemTile({
    required this.editor,
    required this.width,
    required this.height,
    required this.selected,
    required this.highlighted,
    required this.theme,
    required this.metrics,
    required this.onHover,
    required this.onTap,
  });

  final BuiEditorType editor;
  final double width;
  final double height;
  final bool selected;
  final bool highlighted;
  final BuiThemeData theme;
  final BuiMetrics metrics;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: editor.label,
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.basic,
        onEnter: (_) => onHover(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: CustomPaint(
            size: Size(width, height),
            painter: _BuiEditorMenuItemPainter(
              editor: editor,
              selected: selected,
              highlighted: highlighted,
              theme: theme,
              metrics: metrics,
            ),
          ),
        ),
      ),
    );
  }
}

class _BuiEditorMenuItemPainter extends CustomPainter {
  const _BuiEditorMenuItemPainter({
    required this.editor,
    required this.selected,
    required this.highlighted,
    required this.theme,
    required this.metrics,
  });

  final BuiEditorType editor;
  final bool selected;
  final bool highlighted;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rad = theme.menuItem.roundness * metrics.unitDouble;

    Color textColor = theme.menuItem.text;
    if (highlighted) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rad)),
        Paint()..color = theme.menuItem.innerSelected,
      );
      textColor = theme.menuItem.textSelected;
    } else if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rad)),
        Paint()..color = theme.menuItem.innerSelected.withValues(alpha: 0.28),
      );
      textColor = theme.menuItem.textSelected;
    }

    final iconSize = metrics.iconSize;
    final padLeft = (4.0 * metrics.scale).roundToDouble();
    final iconCenter = Offset(padLeft + iconSize * 0.5, rect.center.dy);
    BuiIconPainter.paint(
      canvas,
      icon: editor.iconData,
      center: iconCenter,
      size: iconSize,
      themeTextColor: textColor,
    );

    final textLeft = padLeft + iconSize + (6.0 * metrics.scale).roundToDouble();
    final textBounds = Rect.fromLTRB(
      textLeft,
      0,
      math.max(textLeft, rect.right - padLeft),
      rect.height,
    );
    BuiTypography.paintText(
      canvas,
      editor.label,
      textBounds,
      metrics: metrics,
      color: textColor,
    );
  }

  @override
  bool shouldRepaint(_BuiEditorMenuItemPainter oldDelegate) =>
      oldDelegate.editor != editor ||
      oldDelegate.selected != selected ||
      oldDelegate.highlighted != highlighted ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
