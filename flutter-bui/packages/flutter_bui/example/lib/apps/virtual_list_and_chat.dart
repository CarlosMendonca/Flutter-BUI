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
import 'package:flutter_bui/flutter_bui.dart';

/// Two-tab ([BuiTabs]) Fenwick-tree virtualization showcase
/// (`site_shadcn_list.rs` & `site_chat.rs`):
/// - Tab 1: **10,000,000-row** variable-height [BuiVirtualList] with
///   [BuiVirtualListController] jump-to-index `0` / `5,000,000` / `9,999,999`
///   controls and a live scroll/anchor telemetry readout.
/// - Tab 2: **1,000,000-message** Studio Pipeline [BuiChatList] (`stickyBottom:
///   true`, variable-height multi-line messages, *"Jump to latest"* floating
///   pill when scrolled up, and live message composer appending new messages).
class VirtualListAndChatApp extends StatefulWidget {
  const VirtualListAndChatApp({super.key});

  @override
  State<VirtualListAndChatApp> createState() => _VirtualListAndChatAppState();
}

class _VirtualListAndChatAppState extends State<VirtualListAndChatApp> {
  static const int _tenMillionCount = 10000000;
  static const int _baseChatMessageCount = 1000000;

  static const List<String> _subsystems = <String>[
    'Cycles.BVH',
    'USD.Hydra',
    'EEVEE.Shader',
    'GeoNodes.Eval',
    'OpenColorIO',
    'AssetVault',
    'ClothSolver',
    'Compositor',
  ];

  static const List<String> _logSummaries = <String>[
    'Built 2-levelembree BVH acceleration structure for hero_robot_arm',
    'Compiled Metal/Vulkan glossy dielectric surface kernel in 14.2 ms',
    'Resolved layered USD sublayer override /World/Sets/StudioTurntable',
    'Baked 4096x4096 EXR tangent-space normal & curvature maps (16-bit half)',
    'Evaluated Geometry Nodes field graph (248,120 instances, 0 warnings)',
    'Applied AgX Base sRGB view transform with Medium High Contrast look',
    'Converged XPBD cloth substep #8 (max residual 1.4e-5 m)',
    'Flushed tiled cryptomatte & mist AOV buffers to studio cache',
  ];

  static const List<String> _extraDetailLines = <String>[
    '  ↳ Peak device residency: 6.42 GB VRAM · tile size 2048px · adaptive threshold 0.008',
    '  ↳ Dependency graph depsgraph_update_post completed in 0.84 ms on 16 worker threads',
    '  ↳ Cache digest sha256:9f4c…b201 verified against shared studio NAS volume',
    '  ↳ Motion blur shutter 0.50 (center-on-frame) · rolling shutter disabled',
  ];

  static const List<(String sender, String badge)> _pipelinePersonas =
      <(String, String)>[
        ('Cycles Farm Bot', 'FARM'),
        ('Maya Lin', 'LIGHTING'),
        ('Devon K.', 'RIGGING'),
        ('Hydra Validator', 'QA-BOT'),
        ('Sora Takahashi', 'LOOKDEV'),
        ('Tomasz W.', 'FX-TD'),
      ];

  static const List<String> _chatSnippets = <String>[
    'Frame batch 0100–0140 finished on US-West RTX-4090 pool (avg 16.8s/frame, 0 fireflies).',
    'Updated key-to-fill ratio on Shot 040 turntable:\n'
        '• Key rim bumped +0.6 EV (4800K)\n'
        '• Ground bounce card roughness raised to 0.42 so chrome claws stay readable.',
    'Gripper IK pole target no longer flips past 165° wrist roll.\n'
        'Pushed rig v14 to shared USD assembly and re-baked 240f animation cache.',
    'USD Stage Audit passed on /World/Chars/RobotArm:\n'
        '• 0孤立 prims · all UDIM textures 1001–1008 resolved\n'
        '• Subdivision crease weights validated within [0.0, 1.0].',
    'Switched anisotropic brushed-steel lobe rotation to UV tangent map;\n'
        'glint streak across the forearm bevel matches reference photography now.',
    'Ocean foam whitewater sim v07 cached (4.8M particles).\n'
        'Ready for overnight lighting slapcomp render!',
  ];

  int _activeTab = 0;

  // Tab 1: 10,000,000-row BuiVirtualList controller & state
  late final BuiVirtualListController _vlistController;
  double _customJumpIndex = 5000000.0;
  int _selectedLogIndex = 0;

  // Tab 2: 1,000,000-message BuiChatList controller & state
  late final BuiVirtualListController _chatController;
  final List<BuiChatMessage> _appendedMessages = <BuiChatMessage>[];
  String _composerText = '';
  int _botReplySeq = 1;

  @override
  void initState() {
    super.initState();
    _vlistController = BuiVirtualListController();
    _chatController = BuiVirtualListController();
  }

  @override
  void dispose() {
    _vlistController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  static int _hash(int i) {
    var h = (i ^ 0x45D9F3B) & 0x7FFFFFFF;
    h = ((h ^ (h >> 16)) * 0x119DE1F3) & 0x7FFFFFFF;
    return (h ^ (h >> 15)) & 0x7FFFFFFF;
  }

  static String _formatIntWithCommas(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _sendChatMessage([String? overrideText]) {
    final text = (overrideText ?? _composerText).trim();
    if (text.isEmpty) return;
    final nextNumber = _baseChatMessageCount + _appendedMessages.length + 1;
    setState(() {
      _appendedMessages.add(
        BuiChatMessage(
          id: 'live_$nextNumber',
          sender: 'You (Pipeline Lead)',
          badge: 'LIVE',
          isUser: true,
          content: text,
          timestamp: DateTime(
            2026,
            11,
            7,
            14,
            30 + (_appendedMessages.length % 29),
          ),
        ),
      );
      if (overrideText == null) {
        _composerText = '';
      }
    });
  }

  void _simulateFarmIncomingAlert() {
    final seq = _botReplySeq++;
    final nextNumber = _baseChatMessageCount + _appendedMessages.length + 1;
    setState(() {
      _appendedMessages.add(
        BuiChatMessage(
          id: 'bot_$nextNumber',
          sender: 'Cycles Farm Bot',
          badge: 'ALERT #$seq',
          content:
              'Completed progressive denoise pass #$seq on hero_shot_040 '
              '(OIDN GPU 2.3 · 1920x1080 · 11.4 ms).\n'
              'Output written to //renders/shot_040/frame_${100 + seq}.exr',
          timestamp: DateTime(2026, 11, 7, 15, seq % 60),
        ),
      );
    });
  }

  BuiChatMessage _proceduralChatMessage(int index) {
    if (index >= _baseChatMessageCount) {
      return _appendedMessages[index - _baseChatMessageCount];
    }
    final h = _hash(index);
    final (sender, badge) = _pipelinePersonas[index % _pipelinePersonas.length];
    final baseBody = _chatSnippets[h % _chatSnippets.length];
    final extraNote = (index % 5 == 0)
        ? '\nRef: shot_${(index % 90) + 10}.blend · rev #${1000 + (h % 8999)}'
        : '';
    final hour = 8 + ((index ~/ 120) % 12);
    final minute = index % 60;
    return BuiChatMessage(
      id: 'msg_$index',
      sender: '$sender · #${_formatIntWithCommas(index)}',
      badge: badge,
      isUser: index % 9 == 8,
      content: '$baseBody$extraNote',
      timestamp: DateTime(2026, 11, 7, hour, minute),
    );
  }

  Widget _buildVirtualLogItem(
    BuildContext context,
    int index,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final h = _hash(index);
    final subsystem = _subsystems[index & 7];
    final summary = _logSummaries[h & 7];
    final detailLineCount =
        index % 4; // 0, 1, 2, or 3 extra lines -> variable height!
    final isWarn = (h % 17) == 0;
    final isSelected = _selectedLogIndex == index;

    final badgeColor = isWarn
        ? const Color(0xFFD69E2E)
        : const Color(0xFF4772B3);

    final bgColor = isSelected
        ? theme.listItem.innerSelected
        : (index.isOdd ? theme.fileRowAlternate : theme.regionBg);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedLogIndex = index),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.panelBodyInset,
          vertical: 5.0 * metrics.scale,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(
            bottom: BorderSide(
              color: theme.panelOutline.withValues(alpha: 0.45),
              width: 1.0,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 5.0 * metrics.scale,
                    vertical: 1.0 * metrics.scale,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(3.0 * metrics.scale),
                  ),
                  child: Text(
                    '#${_formatIntWithCommas(index)}',
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: theme.textHi,
                      bold: true,
                      fontSizeOverride: 10.0 * metrics.scale,
                    ),
                  ),
                ),
                SizedBox(width: metrics.spaceX * 1.5),
                Text(
                  '[$subsystem]',
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: isWarn
                        ? const Color(0xFFE6A23C)
                        : const Color(0xFF7CA6E8),
                    bold: true,
                  ),
                ),
                SizedBox(width: metrics.spaceX * 1.5),
                Expanded(
                  child: Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BuiTypography.style(
                      metrics: metrics,
                      color: isSelected ? theme.textHi : theme.text,
                    ),
                  ),
                ),
              ],
            ),
            for (var d = 0; d < detailLineCount; d++)
              Padding(
                padding: EdgeInsets.only(top: 2.0 * metrics.scale),
                child: Text(
                  _extraDetailLines[(h + d) & 3],
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: (isSelected ? theme.textHi : theme.text).withValues(
                      alpha: 0.68,
                    ),
                    fontSizeOverride: 10.2 * metrics.scale,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubbleCard(
    BuiChatMessage msg,
    BuiThemeData theme,
    BuiMetrics metrics,
  ) {
    final bgColor = msg.isUser
        ? theme.radio.innerSelected.withValues(alpha: 0.28)
        : theme.box.inner;
    final borderColor = msg.isUser
        ? theme.radio.innerSelected.withValues(alpha: 0.72)
        : theme.box.outline;
    final hh = (msg.timestamp?.hour ?? 12).toString().padLeft(2, '0');
    final mm = (msg.timestamp?.minute ?? 0).toString().padLeft(2, '0');

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3.0 * metrics.scale),
      child: Align(
        alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 620.0 * metrics.scale),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * metrics.scale,
              vertical: 7.0 * metrics.scale,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(5.0 * metrics.scale),
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        msg.sender,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: theme.textHi,
                          bold: true,
                        ),
                      ),
                    ),
                    if (msg.badge != null) ...<Widget>[
                      SizedBox(width: metrics.spaceX * 1.5),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4.5 * metrics.scale,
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
                            color: theme.text.withValues(alpha: 0.85),
                            fontSizeOverride: 9.5 * metrics.scale,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      '$hh:$mm',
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
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: theme.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTenMillionListTab(BuiThemeData theme, BuiMetrics metrics) {
    return Padding(
      padding: EdgeInsets.all(metrics.panelBodyInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiRow(
            spacing: metrics.columnSpace,
            children: <Widget>[
              const BuiWeighted(
                weight: 0,
                child: BuiLabel(
                  text: 'Jump to Row:',
                  icon: BuiIcons.console,
                  bold: true,
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiRow(
                  align: true,
                  children: <Widget>[
                    BuiButton(
                      text: '0',
                      onPressed: () => _vlistController.jumpToIndex(0),
                      tooltip: 'Jump immediately to index 0',
                    ),
                    BuiButton(
                      text: '5,000,000',
                      onPressed: () => _vlistController.jumpToIndex(5000000),
                      tooltip: 'Jump immediately to index 5,000,000',
                    ),
                    BuiButton(
                      text: '9,999,999',
                      onPressed: () => _vlistController.jumpToIndex(9999999),
                      tooltip: 'Jump immediately to index 9,999,999',
                    ),
                  ],
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: SizedBox(
                  width: 168.0 * metrics.scale,
                  child: BuiNumberField(
                    label: 'Index',
                    value: _customJumpIndex,
                    min: 0.0,
                    max: (_tenMillionCount - 1).toDouble(),
                    step: 1000.0,
                    isInt: true,
                    onChanged: (double v) =>
                        setState(() => _customJumpIndex = v),
                  ),
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiButton(
                  text: 'Go',
                  icon: BuiIcons.forward,
                  activeDefault: true,
                  onPressed: () =>
                      _vlistController.jumpToIndex(_customJumpIndex.round()),
                ),
              ),
              const BuiWeighted(
                weight: 1,
                child: BuiLabel(
                  text:
                      'Sparse 2-Level Fenwick Tree (~78 KB base RAM for 10M rows)',
                  align: TextAlign.right,
                  dim: true,
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.spaceY * 1.5),
          Expanded(
            child: BuiBox(
              padding: EdgeInsets.zero,
              children: <Widget>[
                Expanded(
                  child: BuiVirtualList(
                    controller: _vlistController,
                    itemCount: _tenMillionCount,
                    estimatedItemHeight: 48.0 * metrics.scale,
                    semanticLabel:
                        '10,000,000-Row Variable-Height Virtual List',
                    itemBuilder: (BuildContext ctx, int index) =>
                        _buildVirtualLogItem(ctx, index, theme, metrics),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: metrics.spaceY * 1.2),
          ListenableBuilder(
            listenable: _vlistController,
            builder: (BuildContext ctx, _) {
              final (anchorIdx, anchorSubPx) = _vlistController.anchor;
              final scrollPx = _vlistController.scrollOffset;
              final maxPx = _vlistController.maxScrollExtent;
              final pct = maxPx > 0.0
                  ? ((scrollPx / maxPx) * 100.0).clamp(0.0, 100.0)
                  : 0.0;
              return BuiRow(
                children: <Widget>[
                  BuiWeighted(
                    weight: 1,
                    child: BuiLabel(
                      text:
                          'Live Anchor: #${_formatIntWithCommas(anchorIdx)} '
                          '(+${anchorSubPx.toStringAsFixed(1)} px) · '
                          'Offset: ${scrollPx.toStringAsFixed(0)} / '
                          '${maxPx.toStringAsFixed(0)} px (${pct.toStringAsFixed(2)}%)',
                      icon: BuiIcons.graph,
                      bold: true,
                    ),
                  ),
                  BuiWeighted(
                    weight: 0,
                    child: BuiLabel(
                      text: _vlistController.isAtBottom
                          ? 'Pinned at Bottom (9,999,999)'
                          : 'Selected Row: #${_formatIntWithCommas(_selectedLogIndex)}',
                      dim: true,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMillionMessageChatTab(BuiThemeData theme, BuiMetrics metrics) {
    final totalMessages = _baseChatMessageCount + _appendedMessages.length;

    return Padding(
      padding: EdgeInsets.all(metrics.panelBodyInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BuiRow(
            spacing: metrics.columnSpace,
            children: <Widget>[
              BuiWeighted(
                weight: 1,
                child: BuiLabel(
                  text:
                      'Studio Shot #040 Pipeline Channel — '
                      '${_formatIntWithCommas(totalMessages)} messages '
                      '(${_appendedMessages.length} live appended)',
                  icon: BuiIcons.text,
                  bold: true,
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiRow(
                  align: true,
                  children: <Widget>[
                    BuiButton(
                      text: 'History #0',
                      onPressed: () => _chatController.jumpToIndex(0),
                      tooltip:
                          'Scroll to message #0 (surfaces Jump to latest pill)',
                    ),
                    BuiButton(
                      text: 'History #500k',
                      onPressed: () => _chatController.jumpToIndex(500000),
                      tooltip: 'Inspect message #500,000 in channel history',
                    ),
                    BuiButton(
                      text: 'History #999,940',
                      onPressed: () => _chatController.jumpToIndex(999940),
                      tooltip: 'Jump 60 messages above latest',
                    ),
                  ],
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiButton(
                  text: '+ Farm Alert',
                  icon: BuiIcons.renderStill,
                  onPressed: _simulateFarmIncomingAlert,
                  tooltip:
                      'Simulate incoming farm bot message (auto-follows at bottom or increments unseen pill)',
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.spaceY * 1.5),
          Expanded(
            child: BuiBox(
              padding: EdgeInsets.zero,
              children: <Widget>[
                Expanded(
                  child: BuiChatList(
                    controller: _chatController,
                    itemCount: totalMessages,
                    stickyBottom: true,
                    estimatedItemHeight: 74.0,
                    jumpToLatestLabel: 'Jump to latest',
                    semanticLabel: '1,000,000-Message Studio Pipeline Chat',
                    itemBuilder: (BuildContext ctx, int index) {
                      final msg = _proceduralChatMessage(index);
                      return _buildChatBubbleCard(msg, theme, metrics);
                    },
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: metrics.spaceY * 1.5),
          BuiRow(
            spacing: metrics.spaceX * 1.5,
            children: <Widget>[
              BuiWeighted(
                weight: 1,
                child: BuiTextField(
                  value: _composerText,
                  placeholder:
                      'Post note to #shot-040-pipeline (press Enter to send)…',
                  icon: BuiIcons.console,
                  live: true,
                  clearable: true,
                  onChanged: (String v) => setState(() => _composerText = v),
                  onSubmitted: (String v) => _sendChatMessage(v),
                ),
              ),
              BuiWeighted(
                weight: 0,
                child: BuiButton(
                  text: 'Send Message',
                  icon: BuiIcons.forward,
                  activeDefault: true,
                  enabled: _composerText.trim().isNotEmpty,
                  onPressed: _sendChatMessage,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = BuiScope.themeOf(context);
    final metrics = BuiScope.metricsOf(context);

    return ColoredBox(
      color: theme.regionBg,
      child: BuiTabs(
        current: _activeTab,
        onChanged: (int idx) => setState(() => _activeTab = idx),
        tabs: <BuiTab>[
          BuiTab(
            label: '10,000,000-Row Virtual List',
            icon: BuiIcons.outliner,
            content: _buildTenMillionListTab(theme, metrics),
          ),
          BuiTab(
            label: '1,000,000-Message Pipeline Chat',
            icon: BuiIcons.console,
            content: _buildMillionMessageChatTab(theme, metrics),
          ),
        ],
      ),
    );
  }
}
