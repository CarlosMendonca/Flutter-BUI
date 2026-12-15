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

import 'package:flutter/widgets.dart';

import '../core/bui_metrics.dart';
import '../core/bui_scope.dart';
import '../icons/bui_icon.dart';
import '../icons/bui_icons_data.g.dart';
import '../painting/bui_widget_painter.dart';
import '../theme/bui_theme_data.dart';
import '../typography/bui_typography.dart';
import 'bui_virtual_list.dart';

/// Immutable message model for [BuiChatList] (`site_chat.rs` / `blenderui-vlist/chat.rs`).
@immutable
class BuiChatMessage {
  const BuiChatMessage({
    required this.id,
    required this.sender,
    required this.content,
    this.timestamp,
    this.isUser = false,
    this.isStreaming = false,
    this.badge,
  });

  final String id;
  final String sender;
  final String content;
  final DateTime? timestamp;
  final bool isUser;
  final bool isStreaming;
  final String? badge;

  BuiChatMessage copyWith({
    String? id,
    String? sender,
    String? content,
    DateTime? timestamp,
    bool? isUser,
    bool? isStreaming,
    String? badge,
  }) {
    return BuiChatMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isUser: isUser ?? this.isUser,
      isStreaming: isStreaming ?? this.isStreaming,
      badge: badge ?? this.badge,
    );
  }
}

/// Variable-height Fenwick-virtualized chat & AI streaming transcript view
/// (`blenderui-vlist/src/chat.rs` parity).
///
/// Built on [BuiVirtualList] with `stickyBottom = true`:
/// - Automatically follows incoming & streaming messages while pinned at the
///   bottom.
/// - Pauses auto-scroll when the user scrolls up to inspect history and
///   surfaces a floating Blender *"Jump to latest"* pill button.
/// - Supports either a [messages] list OR a procedural `[itemCount] +
///   [itemBuilder]` pair for 10,000,000+ message virtualized feeds.
class BuiChatList extends StatefulWidget {
  const BuiChatList({
    super.key,
    this.messages = const <BuiChatMessage>[],
    this.messageBuilder,
    this.itemCount,
    this.itemBuilder,
    this.controller,
    this.stickyBottom = true,
    this.estimatedItemHeight = 68.0,
    this.jumpToLatestLabel = 'Jump to latest',
    this.padding = const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
    this.semanticLabel,
  });

  final List<BuiChatMessage> messages;
  final Widget Function(
    BuildContext context,
    int index,
    BuiChatMessage message,
  )?
  messageBuilder;

  /// Optional procedural item count overriding `messages.length` for massive
  /// 10M-row synthetic/database feeds.
  final int? itemCount;
  final IndexedWidgetBuilder? itemBuilder;

  final BuiVirtualListController? controller;
  final bool stickyBottom;
  final double estimatedItemHeight;
  final String jumpToLatestLabel;
  final EdgeInsets padding;
  final String? semanticLabel;

  @override
  State<BuiChatList> createState() => _BuiChatListState();
}

class _BuiChatListState extends State<BuiChatList> {
  BuiVirtualListController? _ownedController;
  bool _isAtBottom = true;
  int _unseenMessages = 0;

  BuiVirtualListController get _ctrl => widget.controller ?? _ownedController!;

  int get _effectiveCount => widget.itemCount ?? widget.messages.length;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownedController = BuiVirtualListController();
    }
  }

  @override
  void didUpdateWidget(BuiChatList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (widget.controller != null) {
        _ownedController?.dispose();
        _ownedController = null;
      } else {
        _ownedController ??= BuiVirtualListController();
      }
    }

    final oldCount = oldWidget.itemCount ?? oldWidget.messages.length;
    final newCount = _effectiveCount;
    if (newCount > oldCount && !_isAtBottom) {
      _unseenMessages += newCount - oldCount;
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Widget _buildDefaultMessageBubble(
    BuildContext context,
    BuiChatMessage msg,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final rad = (6.0 * metrics.scale).roundToDouble();
    final bubbleColor = msg.isUser
        ? theme.radio.innerSelected.withValues(alpha: 0.24)
        : theme.box.inner;
    final borderColor = msg.isUser
        ? theme.radio.innerSelected.withValues(alpha: 0.65)
        : theme.box.outline;

    return Padding(
      padding: EdgeInsets.only(bottom: (6.0 * metrics.scale).roundToDouble()),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(rad),
          border: Border.all(color: borderColor, width: metrics.px),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: (10.0 * metrics.scale).roundToDouble(),
            vertical: (7.0 * metrics.scale).roundToDouble(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    msg.sender,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: msg.isUser
                          ? const Color(0xFF8AB4F8)
                          : theme.textHi,
                      bold: true,
                    ),
                  ),
                  if (msg.badge != null) ...<Widget>[
                    SizedBox(width: metrics.spaceX * 1.5),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.0 * metrics.scale,
                        vertical: 1.0 * metrics.scale,
                      ),
                      decoration: BoxDecoration(
                        color: theme.panelHeader,
                        borderRadius: BorderRadius.circular(
                          3.0 * metrics.scale,
                        ),
                      ),
                      child: Text(
                        msg.badge!,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: theme.text.withValues(alpha: 0.8),
                          fontSizeOverride: 9.5 * metrics.scale,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (msg.isStreaming) ...<Widget>[
                    Text(
                      '● generating',
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: const Color(0xFFE68A2E),
                        fontSizeOverride: 9.5 * metrics.scale,
                      ),
                    ),
                    SizedBox(width: metrics.spaceX * 1.5),
                  ],
                  if (msg.timestamp != null)
                    Text(
                      _formatTime(msg.timestamp!),
                      style: BuiTypography.style(
                        metrics: metrics,
                        color: theme.text.withValues(alpha: 0.55),
                        fontSizeOverride: 9.5 * metrics.scale,
                      ),
                    ),
                ],
              ),
              SizedBox(height: 3.0 * metrics.scale),
              Text(
                msg.content,
                style: BuiTypography.style(metrics: metrics, color: theme.text),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final count = _effectiveCount;

    final pillLabel = _unseenMessages > 0
        ? '${widget.jumpToLatestLabel} ($_unseenMessages)'
        : widget.jumpToLatestLabel;

    return ColoredBox(
      color: theme.regionBg,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: BuiVirtualList(
              controller: _ctrl,
              itemCount: count,
              estimatedItemHeight: widget.estimatedItemHeight * metrics.scale,
              stickyBottom: widget.stickyBottom,
              padding: widget.padding,
              semanticLabel: widget.semanticLabel ?? 'Chat Message List',
              onAtBottomChanged: (bool atBottom) {
                if (_isAtBottom != atBottom) {
                  setState(() {
                    _isAtBottom = atBottom;
                    if (atBottom) {
                      _unseenMessages = 0;
                    }
                  });
                }
              },
              itemBuilder: (BuildContext ctx, int index) {
                if (widget.itemBuilder != null) {
                  return widget.itemBuilder!(ctx, index);
                }
                final msg = widget.messages[index];
                if (widget.messageBuilder != null) {
                  return widget.messageBuilder!(ctx, index, msg);
                }
                return _buildDefaultMessageBubble(ctx, msg, theme, metrics);
              },
            ),
          ),
          if (!_isAtBottom && count > 0)
            Positioned(
              bottom: (12.0 * metrics.scale).roundToDouble(),
              left: 0,
              right: 0,
              child: Center(
                child: _JumpToLatestPillButton(
                  label: pillLabel,
                  onPressed: () {
                    setState(() {
                      _isAtBottom = true;
                      _unseenMessages = 0;
                    });
                    _ctrl.jumpToBottom();
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _JumpToLatestPillButton extends StatefulWidget {
  const _JumpToLatestPillButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  State<_JumpToLatestPillButton> createState() =>
      _JumpToLatestPillButtonState();
}

class _JumpToLatestPillButtonState extends State<_JumpToLatestPillButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);
    final h = (24.0 * metrics.scale).roundToDouble();
    final rad = h * 0.5;
    final textW = BuiTypography.measureWidth(
      widget.label,
      metrics: metrics,
      bold: true,
    );
    final w = (textW + metrics.iconSize + metrics.padX * 2.8).roundToDouble();

    var state = BuiWidgetState.selected;
    if (_hovered) state |= BuiWidgetState.hovered;
    if (_pressed) state |= BuiWidgetState.suppressBottomEmboss;

    return Semantics(
      button: true,
      label: widget.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) {
            setState(() => _pressed = false);
            widget.onPressed();
          },
          child: SizedBox(
            width: w,
            height: h,
            child: CustomPaint(
              painter: _JumpPillPainter(
                radius: rad,
                state: state,
                theme: theme,
                metrics: metrics,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: metrics.padX * 1.1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    BuiIcon(
                      BuiIcons.triaDown,
                      size: metrics.iconSize * 0.85,
                      color: theme.textHi,
                    ),
                    SizedBox(width: metrics.spaceX),
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: theme.textHi,
                          bold: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JumpPillPainter extends CustomPainter {
  const _JumpPillPainter({
    required this.radius,
    required this.state,
    required this.theme,
    required this.metrics,
  });

  final double radius;
  final int state;
  final BuiThemeData theme;
  final BuiMetrics metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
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
      wcol: theme.radio,
      theme: theme,
      metrics: metrics,
      state: state,
      roundnessOverride: 0.5,
    );
  }

  @override
  bool shouldRepaint(_JumpPillPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.theme != theme ||
      oldDelegate.metrics != metrics;
}
