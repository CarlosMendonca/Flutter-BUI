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
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_corners.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_view_scrollbar.dart';

/// Tile model for [BuiGridView] (Blender Asset Browser / Thumbnail Preview Grid,
/// `bk_cls_gridview` in `kit_views.c`).
@immutable
class BuiGridItem {
  const BuiGridItem({
    required this.label,
    this.icon,
    this.previewColor,
    this.image,
    this.subtitle,
    this.data,
  });

  final String label;

  /// Optional Blender icon (`BuiIconData` or uppercase string name).
  final Object? icon;

  /// Optional RGBA swatch preview (rendered with Blender alpha checkerboard when `a < 1.0`).
  final Color? previewColor;

  /// Optional bitmap thumbnail image provider.
  final ImageProvider<Object>? image;

  /// Optional secondary metadata line rendered below [label].
  final String? subtitle;

  /// Optional arbitrary payload associated with this tile.
  final Object? data;
}

/// Blender Asset Browser / Thumbnail Preview Grid (`bk_cls_gridview` in `kit_views.c`).
///
/// Renders a responsive multi-column grid of square preview cards inside a
/// recessed `theme.box` backdrop with:
/// - `theme.listItem.innerSelected` fill & outline highlight on the active tile
/// - Image thumbnail, RGBA color swatch, or large vector [BuiIconPainter] preview
/// - Truncated centered bottom label (and optional [BuiGridItem.subtitle])
/// - View2D proximity-expanding right scrollbar (`5px` idle -> `9px` hover)
/// - 2D `Left` / `Right` / `Up` / `Down` / `Home` / `End` keyboard navigation
/// - Double-click or `Enter` activation firing [onActivate]
/// - Full per-tile [Semantics].
class BuiGridView extends StatefulWidget {
  const BuiGridView({
    super.key,
    required this.items,
    this.selectedIndex = -1,
    this.onSelected,
    this.onActivate,
    this.tileUnits = 4.2,
    this.rows = 3.0,
    this.enabled = true,
    this.semanticLabel,
  });

  final List<BuiGridItem> items;
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  final ValueChanged<int>? onActivate;
  final double tileUnits;
  final double rows;
  final bool enabled;
  final String? semanticLabel;

  @override
  State<BuiGridView> createState() => _BuiGridViewState();
}

class _BuiGridViewState extends State<BuiGridView> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'BuiGridView');

  double _scrollOffset = 0.0;
  int _hoveredTileIndex = -1;
  bool _focused = false;
  int _lastCols = 1;
  double _lastViewportH = 100.0;

  int? _lastClickedIndex;
  DateTime? _lastClickTime;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  double _tileSize(BuiMetrics metrics) =>
      ((widget.tileUnits > 0 ? widget.tileUnits : 4.2) * metrics.unit)
          .roundToDouble();

  int _computeCols(double innerWidth, double tileSize, double pad) =>
      math.max(1, ((innerWidth - pad) / (tileSize + pad)).floor());

  Rect _tileRect({
    required int index,
    required int cols,
    required double innerWidth,
    required double tileSize,
    required double pad,
    required double scrollOffset,
  }) {
    final gap = math.max(
      pad * 0.5,
      (innerWidth - cols * tileSize) / (cols + 1),
    );
    final r = index ~/ cols;
    final c = index % cols;
    final left = (gap + c * (tileSize + gap)).roundToDouble();
    final top = pad + r * (tileSize + pad) - scrollOffset;
    return Rect.fromLTWH(left, top, tileSize, tileSize);
  }

  int _hitTestTile({
    required Offset localPos,
    required int cols,
    required double innerWidth,
    required double tileSize,
    required double pad,
    required double scrollOffset,
  }) {
    for (var i = 0; i < widget.items.length; i++) {
      final rect = _tileRect(
        index: i,
        cols: cols,
        innerWidth: innerWidth,
        tileSize: tileSize,
        pad: pad,
        scrollOffset: scrollOffset,
      );
      if (rect.contains(localPos)) return i;
    }
    return -1;
  }

  void _selectTile(int index, BuiMetrics metrics) {
    if (!widget.enabled || index < 0 || index >= widget.items.length) return;
    if (index != widget.selectedIndex) {
      widget.onSelected?.call(index);
    }
    _scrollTileIntoView(index, metrics);
  }

  void _scrollTileIntoView(int index, BuiMetrics metrics) {
    if (index < 0 || index >= widget.items.length) return;
    final tileSz = _tileSize(metrics);
    final pad = metrics.padX;
    final cols = math.max(1, _lastCols);
    final totalRows = (widget.items.length + cols - 1) ~/ cols;
    final contentH = totalRows > 0 ? pad + totalRows * (tileSz + pad) : 0.0;
    final maxScroll = math.max(0.0, contentH - _lastViewportH);

    final row = index ~/ cols;
    final rowTop = pad + row * (tileSz + pad);
    final rowBottom = rowTop + tileSz + pad;
    var next = _scrollOffset;
    if (rowTop < next) {
      next = math.max(0.0, rowTop - pad);
    } else if (rowBottom > next + _lastViewportH) {
      next = rowBottom - _lastViewportH;
    }
    next = next.clamp(0.0, maxScroll);
    if (next != _scrollOffset) {
      setState(() => _scrollOffset = next);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enabled || widget.items.isEmpty) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final metrics = BuiScope.read(context).metrics;
    final key = event.logicalKey;
    final cols = math.max(1, _lastCols);
    final cur = widget.selectedIndex;

    int? nextIndex;
    if (key == LogicalKeyboardKey.arrowLeft) {
      nextIndex = cur >= 0 ? math.max(0, cur - 1) : 0;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      nextIndex = cur >= 0 ? math.min(widget.items.length - 1, cur + 1) : 0;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      nextIndex = cur >= 0 ? math.max(0, cur - cols) : 0;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      nextIndex = cur >= 0 ? math.min(widget.items.length - 1, cur + cols) : 0;
    } else if (key == LogicalKeyboardKey.home) {
      nextIndex = 0;
    } else if (key == LogicalKeyboardKey.end) {
      nextIndex = widget.items.length - 1;
    }

    if (nextIndex != null) {
      _selectTile(nextIndex, metrics);
      return KeyEventResult.handled;
    }

    if ((key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) &&
        event is KeyDownEvent &&
        cur >= 0 &&
        cur < widget.items.length &&
        widget.onActivate != null) {
      widget.onActivate!.call(cur);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _handlePointerSignal(
    PointerSignalEvent event,
    BuiMetrics metrics,
    double maxScroll,
  ) {
    if (!widget.enabled || event is! PointerScrollEvent) return;
    final hw = HardwareKeyboard.instance;
    final ctrlHeld = hw.isControlPressed || hw.isMetaPressed;

    if (ctrlHeld && widget.items.isNotEmpty && event.scrollDelta.dy != 0) {
      GestureBinding.instance.pointerSignalResolver.register(event, (_) {
        final delta = event.scrollDelta.dy > 0 ? 1 : -1;
        final next = widget.selectedIndex >= 0
            ? (widget.selectedIndex + delta).clamp(0, widget.items.length - 1)
            : 0;
        _selectTile(next, metrics);
      });
      return;
    }

    if (maxScroll <= 0.0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      final next = (_scrollOffset + event.scrollDelta.dy).clamp(0.0, maxScroll);
      if (next != _scrollOffset && mounted) {
        setState(() => _scrollOffset = next);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final focusMode = BuiScope.effectiveFocusModeOf(context);
    final stitchCorners = BuiStitchScope.cornersOf(context);

    final tileSz = _tileSize(metrics);
    final pad = metrics.padX;
    final defaultHeight = (widget.rows * (tileSz + pad) + pad).roundToDouble();

    return Semantics(
      container: true,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? 'Asset Grid View',
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus:
            widget.enabled && focusMode == BuiFocusMode.fullAccessible,
        onKeyEvent: _handleKeyEvent,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final boxHeight = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : defaultHeight;
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : tileSz * 3.0 + pad * 4.0;

            final prelimCols = _computeCols(width, tileSz, pad);
            final prelimRows =
                (widget.items.length + prelimCols - 1) ~/ prelimCols;
            final prelimContentH = prelimRows > 0
                ? pad + prelimRows * (tileSz + pad)
                : 0.0;
            final hasScrollbar = prelimContentH > boxHeight + 0.5;
            final rightGutter = hasScrollbar
                ? BuiViewScrollbar.reservedGutter(metrics)
                : 0.0;
            final innerWidth = math.max(tileSz, width - rightGutter);

            final cols = _computeCols(innerWidth, tileSz, pad);
            final totalRows = (widget.items.length + cols - 1) ~/ cols;
            final contentH = totalRows > 0
                ? pad + totalRows * (tileSz + pad)
                : 0.0;
            final maxScroll = math.max(0.0, contentH - boxHeight);
            final clampedScroll = _scrollOffset.clamp(0.0, maxScroll);

            _lastCols = cols;
            _lastViewportH = boxHeight;

            final visibleTileOverlays = <Widget>[];
            for (var i = 0; i < widget.items.length; i++) {
              final rect = _tileRect(
                index: i,
                cols: cols,
                innerWidth: innerWidth,
                tileSize: tileSz,
                pad: pad,
                scrollOffset: clampedScroll,
              );
              if (rect.bottom < 0 || rect.top > boxHeight) continue;
              final item = widget.items[i];

              // Image thumbnail widget when item.image is provided
              if (item.image != null) {
                final innerPad = (0.32 * metrics.unit).roundToDouble();
                final labelReserve =
                    (item.subtitle != null ? 1.65 : 1.15) * metrics.unitDouble;
                final imgW = math.max(0.0, rect.width - innerPad * 2.0);
                final imgH = math.max(
                  0.0,
                  rect.height - innerPad - labelReserve,
                );
                if (imgW > 0 && imgH > 0) {
                  visibleTileOverlays.add(
                    Positioned(
                      left: rect.left + innerPad,
                      top: rect.top + innerPad,
                      width: imgW,
                      height: imgH,
                      child: IgnorePointer(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            0.2 * metrics.unitDouble,
                          ),
                          child: Image(
                            image: item.image!,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                            opacity: AlwaysStoppedAnimation<double>(
                              widget.enabled ? 1.0 : 0.5,
                            ),
                            errorBuilder: (BuildContext context, Object _, _) {
                              return Center(
                                child: BuiIcon(
                                  item.icon ?? BuiIcons.notFound,
                                  size: math.min(imgW, imgH) * 0.6,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                }
              }

              // Per-tile Semantics
              final semLabel =
                  item.subtitle != null && item.subtitle!.isNotEmpty
                  ? '${item.label}, ${item.subtitle}'
                  : item.label;
              final customActions = <CustomSemanticsAction, VoidCallback>{
                if (widget.enabled && widget.onActivate != null)
                  const CustomSemanticsAction(label: 'Activate'): () {
                    _selectTile(i, metrics);
                    widget.onActivate!.call(i);
                  },
              };

              visibleTileOverlays.add(
                Positioned.fromRect(
                  rect: rect,
                  child: Semantics(
                    button: true,
                    selected: i == widget.selectedIndex,
                    enabled: widget.enabled,
                    label: semLabel,
                    onTap: widget.enabled
                        ? () => _selectTile(i, metrics)
                        : null,
                    customSemanticsActions: customActions,
                    child: const SizedBox.expand(),
                  ),
                ),
              );
            }

            return SizedBox(
              width: width,
              height: boxHeight,
              child: Listener(
                onPointerSignal: (PointerSignalEvent ev) =>
                    _handlePointerSignal(ev, metrics, maxScroll),
                onPointerDown: (PointerDownEvent ev) {
                  if (!widget.enabled || ev.buttons != kPrimaryMouseButton) {
                    return;
                  }
                  if (hasScrollbar &&
                      ev.localPosition.dx >=
                          width - BuiViewScrollbar.hitZoneWidth(metrics)) {
                    return;
                  }
                  _focusNode.requestFocus();
                  final hit = _hitTestTile(
                    localPos: ev.localPosition,
                    cols: cols,
                    innerWidth: innerWidth,
                    tileSize: tileSz,
                    pad: pad,
                    scrollOffset: clampedScroll,
                  );
                  if (hit < 0) return;

                  final now = DateTime.now();
                  final isDoubleClick =
                      _lastClickedIndex == hit &&
                      _lastClickTime != null &&
                      now.difference(_lastClickTime!) <=
                          const Duration(milliseconds: 350);
                  _lastClickedIndex = hit;
                  _lastClickTime = now;

                  _selectTile(hit, metrics);
                  if (isDoubleClick) {
                    widget.onActivate?.call(hit);
                  }
                },
                child: MouseRegion(
                  onHover: (PointerHoverEvent ev) {
                    if (!widget.enabled) return;
                    final hit = _hitTestTile(
                      localPos: ev.localPosition,
                      cols: cols,
                      innerWidth: innerWidth,
                      tileSize: tileSz,
                      pad: pad,
                      scrollOffset: clampedScroll,
                    );
                    if (hit != _hoveredTileIndex) {
                      setState(() => _hoveredTileIndex = hit);
                    }
                  },
                  onExit: (PointerExitEvent _) {
                    if (_hoveredTileIndex != -1) {
                      setState(() => _hoveredTileIndex = -1);
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: <Widget>[
                      Positioned.fill(
                        child: ListenableBuilder(
                          listenable: BuiIconCache.instance,
                          builder: (BuildContext context, _) {
                            return CustomPaint(
                              painter: _BuiGridCanvasPainter(
                                theme: theme,
                                metrics: metrics,
                                items: widget.items,
                                selectedIndex: widget.selectedIndex,
                                hoveredIndex: _hoveredTileIndex,
                                cols: cols,
                                innerWidth: innerWidth,
                                tileSize: tileSz,
                                pad: pad,
                                scrollOffset: clampedScroll,
                                enabled: widget.enabled,
                                corners: stitchCorners,
                                showFocusRing:
                                    _focused &&
                                    focusMode == BuiFocusMode.fullAccessible,
                              ),
                            );
                          },
                        ),
                      ),
                      ...visibleTileOverlays,
                      BuiViewScrollbar(
                        scrollOffset: clampedScroll,
                        viewportExtent: boxHeight,
                        contentExtent: contentH,
                        topInset: metrics.px * 2.0,
                        bottomInset: metrics.px * 2.0,
                        onScrollChanged: (double next) {
                          setState(() => _scrollOffset = next);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BuiGridCanvasPainter extends CustomPainter {
  const _BuiGridCanvasPainter({
    required this.theme,
    required this.metrics,
    required this.items,
    required this.selectedIndex,
    required this.hoveredIndex,
    required this.cols,
    required this.innerWidth,
    required this.tileSize,
    required this.pad,
    required this.scrollOffset,
    required this.enabled,
    required this.corners,
    required this.showFocusRing,
  });

  final BuiThemeData theme;
  final BuiMetrics metrics;
  final List<BuiGridItem> items;
  final int selectedIndex;
  final int hoveredIndex;
  final int cols;
  final double innerWidth;
  final double tileSize;
  final double pad;
  final double scrollOffset;
  final bool enabled;
  final int corners;
  final bool showFocusRing;

  @override
  void paint(Canvas canvas, Size size) {
    final boxRect = Offset.zero & size;
    BuiWidgetPainter.paintWidgetBase(
      canvas,
      boxRect,
      wcol: theme.box,
      theme: theme,
      metrics: metrics,
      state: enabled ? BuiWidgetState.none : BuiWidgetState.disabled,
      corners: corners,
    );

    final clipRect = boxRect.deflate(metrics.px);
    if (clipRect.width <= 0 || clipRect.height <= 0) return;

    canvas.save();
    canvas.clipRect(clipRect);

    final gap = math.max(
      pad * 0.5,
      (innerWidth - cols * tileSize) / (cols + 1),
    );
    final u = metrics.unitDouble;
    final tileRad = theme.listItem.roundness * u;
    final innerPad = (0.32 * u).roundToDouble();

    for (var i = 0; i < items.length; i++) {
      final r = i ~/ cols;
      final c = i % cols;
      final left = (gap + c * (tileSize + gap)).roundToDouble();
      final top = pad + r * (tileSize + pad) - scrollOffset;
      final tileRect = Rect.fromLTWH(left, top, tileSize, tileSize);

      if (tileRect.bottom < 0 || tileRect.top > size.height) continue;

      final item = items[i];
      final isSelected = i == selectedIndex;
      final isHovered = i == hoveredIndex && enabled;

      // 1. Tile card backdrop & selection highlight (`kit_views.c` lines 1234-1241)
      if (isSelected) {
        var st = BuiWidgetState.selected | BuiWidgetState.suppressBottomEmboss;
        if (isHovered) st |= BuiWidgetState.hovered;
        if (!enabled) st |= BuiWidgetState.disabled;
        BuiWidgetPainter.paintWidgetBase(
          canvas,
          tileRect,
          wcol: theme.listItem,
          theme: theme,
          metrics: metrics,
          state: st,
          corners: BuiCorners.all,
        );
      } else {
        final alpha = isHovered ? (28.0 / 255.0) : (11.0 / 255.0);
        final cardColor = theme.text.withValues(
          alpha: enabled ? alpha : alpha * 0.5,
        );
        canvas.drawRRect(
          BuiCorners.toRRect(tileRect, BuiCorners.all, tileRad),
          Paint()..color = cardColor,
        );
      }

      // 2. Preview area (image is drawn by overlay Image widget; draw color swatch or icon here)
      final hasSubtitle = item.subtitle != null && item.subtitle!.isNotEmpty;
      final labelReserve = (hasSubtitle ? 1.65 : 1.15) * u;
      final previewW = math.max(0.0, tileSize - innerPad * 2.0);
      final previewH = math.max(0.0, tileSize - innerPad - labelReserve);
      final previewRect = Rect.fromLTWH(
        tileRect.left + innerPad,
        tileRect.top + innerPad,
        previewW,
        previewH,
      );

      if (item.image == null && previewW > 0 && previewH > 0) {
        if (item.previewColor != null) {
          final swatchRRect = BuiCorners.toRRect(
            previewRect,
            BuiCorners.all,
            0.2 * u,
          );
          final col = enabled
              ? item.previewColor!
              : item.previewColor!.withValues(
                  alpha: item.previewColor!.a * 0.5,
                );
          if (col.a < 1.0) {
            canvas.save();
            canvas.clipRRect(swatchRRect);
            BuiWidgetPainter.paintCheckerboard(
              canvas,
              previewRect,
              metrics.scale,
            );
            canvas.restore();
          }
          canvas.drawRRect(swatchRRect, Paint()..color = col);
        } else {
          final resolvedIcon = resolveBuiIcon(item.icon) ?? BuiIcons.brushesAll;
          BuiIconPainter.paint(
            canvas,
            icon: resolvedIcon,
            center: previewRect.center,
            size: math.min(previewW, previewH) * 0.62,
            themeTextColor: isSelected
                ? theme.listItem.textSelected
                : theme.listItem.text,
            opacity: enabled ? 1.0 : 0.5,
          );
        }
      }

      // 3. Bottom label & optional subtitle
      final baseTextColor = isSelected
          ? theme.listItem.textSelected
          : theme.listItem.text;
      final effectiveTextColor = enabled
          ? baseTextColor
          : baseTextColor.withValues(alpha: baseTextColor.a * 0.5);

      if (hasSubtitle) {
        final labelRect = Rect.fromLTWH(
          tileRect.left + 4.0,
          tileRect.bottom - 1.65 * u,
          math.max(0.0, tileSize - 8.0),
          0.88 * u,
        );
        final subRect = Rect.fromLTWH(
          tileRect.left + 4.0,
          tileRect.bottom - 0.82 * u,
          math.max(0.0, tileSize - 8.0),
          0.75 * u,
        );
        BuiTypography.paintText(
          canvas,
          item.label,
          labelRect,
          metrics: metrics,
          color: effectiveTextColor,
          align: TextAlign.center,
        );
        BuiTypography.paintText(
          canvas,
          item.subtitle!,
          subRect,
          metrics: metrics,
          color: effectiveTextColor.withValues(
            alpha: effectiveTextColor.a * 0.62,
          ),
          align: TextAlign.center,
          fontSizeOverride: metrics.fontSize * 0.88,
        );
      } else {
        final labelRect = Rect.fromLTWH(
          tileRect.left + 4.0,
          tileRect.bottom - 1.15 * u,
          math.max(0.0, tileSize - 8.0),
          u,
        );
        BuiTypography.paintText(
          canvas,
          item.label,
          labelRect,
          metrics: metrics,
          color: effectiveTextColor,
          align: TextAlign.center,
        );
      }
    }

    canvas.restore();

    if (showFocusRing) {
      BuiWidgetPainter.paintFocusRing(
        canvas,
        boxRect,
        corners: corners,
        radius: theme.box.roundness * metrics.unit,
        theme: theme,
        metrics: metrics,
      );
    }
  }

  @override
  bool shouldRepaint(_BuiGridCanvasPainter oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics ||
      oldDelegate.items != items ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.hoveredIndex != hoveredIndex ||
      oldDelegate.cols != cols ||
      oldDelegate.innerWidth != innerWidth ||
      oldDelegate.tileSize != tileSize ||
      oldDelegate.scrollOffset != scrollOffset ||
      oldDelegate.enabled != enabled ||
      oldDelegate.showFocusRing != showFocusRing;
}
