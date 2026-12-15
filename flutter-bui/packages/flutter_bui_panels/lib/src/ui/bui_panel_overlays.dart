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

import '../controller/bui_panel_workspace_controller.dart';
import '../controller/bui_workspace_events.dart';
import '../model/bui_layout_types.dart';
import '../nav/bui_panel_navigation.dart';
import '../nav/bui_panels_keymap.dart';
import 'bui_panel_drag.dart';
import 'bui_panel_theme.dart';

/// Translucent drop-target highlight and ghost card preview drawn during
/// drag-and-drop (`slot_layers` in `render.rs`).
class BuiPanelDropPreviewOverlay extends StatelessWidget {
  const BuiPanelDropPreviewOverlay({
    super.key,
    required this.session,
    required this.controller,
    required this.palette,
    required this.viewport,
  });

  final BuiPanelDragSession session;
  final BuiPanelWorkspaceController controller;
  final BuiPanelPalette palette;
  final Size viewport;

  @override
  Widget build(BuildContext context) {
    final target = session.target;
    final liftedTitle = controller.titleOf(
      session.movingViewId ?? session.sourcePanel.selected,
    );
    final liftedIcon = controller.iconOf(
      session.movingViewId ?? session.sourcePanel.selected,
    );

    BuiPanelRect? slotRect;
    String slotLabel = '';
    switch (target) {
      case BuiDropTargetDock(:final previewRect, :final label):
        slotRect = previewRect;
        slotLabel = label;
      case BuiDropTargetTab(:final previewRect):
        slotRect = previewRect;
        slotLabel = 'Add as Tab';
      case BuiDropTargetStage(:final previewRect):
        slotRect = previewRect;
        slotLabel = 'Dock in Stage';
      case BuiDropTargetFloat(:final previewRect):
        slotRect = previewRect;
        slotLabel = 'Float Panel';
      case null:
        slotRect = null;
    }

    final ghostWidth = math.min(220.0, math.max(140.0, viewport.width * 0.22));
    const ghostHeight = 36.0;
    final ghostLeft = (session.currentLocal.dx - ghostWidth * 0.4)
        .clamp(4.0, math.max(4.0, viewport.width - ghostWidth - 4.0))
        .toDouble();
    final ghostTop = (session.currentLocal.dy - 18.0)
        .clamp(4.0, math.max(4.0, viewport.height - ghostHeight - 4.0))
        .toDouble();

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (slotRect != null && slotRect.w > 8.0 && slotRect.h > 8.0)
            Positioned(
              left: slotRect.x,
              top: slotRect.y,
              width: slotRect.w,
              height: slotRect.h,
              child: Container(
                key: BuiPanelKeys.dropSlot,
                decoration: BoxDecoration(
                  color: palette.slotFill,
                  borderRadius: BorderRadius.circular(palette.panelRadius),
                  border: Border.all(color: palette.slotBorder, width: 2.0),
                ),
                child: slotLabel.isEmpty
                    ? null
                    : Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.0,
                            vertical: 5.0,
                          ),
                          decoration: BoxDecoration(
                            color: palette.toastBackground,
                            borderRadius: BorderRadius.circular(999.0),
                            border: Border.all(
                              color: palette.accent.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Text(
                            slotLabel,
                            style: TextStyle(
                              color: palette.toastText,
                              fontSize: 11.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          Positioned(
            left: ghostLeft,
            top: ghostTop,
            width: ghostWidth,
            height: ghostHeight,
            child: Opacity(
              opacity: 0.9,
              child: Container(
                key: BuiPanelKeys.liftedPreview,
                padding: const EdgeInsets.symmetric(horizontal: 10.0),
                decoration: BoxDecoration(
                  color: palette.panel,
                  borderRadius: BorderRadius.circular(palette.panelRadius),
                  border: Border.all(color: palette.accent, width: 1.5),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 18.0,
                      offset: const Offset(0.0, 8.0),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    if (liftedIcon != null) ...<Widget>[
                      BuiIcon(liftedIcon, size: 14.0, color: palette.text),
                      const SizedBox(width: 6.0),
                    ],
                    Expanded(
                      child: Text(
                        liftedTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Undo toast overlay shown after closing a tab (`zopra-undo-toast` in `render.rs`).
class BuiPanelUndoToast extends StatelessWidget {
  const BuiPanelUndoToast({
    super.key,
    required this.toast,
    required this.palette,
    required this.shortcutHint,
    required this.onUndo,
    required this.onDismiss,
  });

  final BuiUndoToastState toast;
  final BuiPanelPalette palette;
  final String? shortcutHint;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scale = BuiScope.metricsOf(context).scale;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(bottom: 18.0 * scale),
        child: Semantics(
          liveRegion: true,
          label: 'Closed ${toast.title}. Undo available.',
          child: Container(
            key: BuiPanelKeys.undoToast,
            padding: EdgeInsets.only(
              left: 14.0 * scale,
              right: 6.0 * scale,
              top: 5.0 * scale,
              bottom: 5.0 * scale,
            ),
            decoration: BoxDecoration(
              color: palette.toastBackground,
              borderRadius: BorderRadius.circular(999.0),
              border: Border.all(color: const Color(0x22FFFFFF)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 16.0,
                  offset: const Offset(0.0, 6.0),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Closed "${toast.title}"',
                  style: TextStyle(
                    color: palette.toastText,
                    fontSize: 12.0 * scale,
                  ),
                ),
                SizedBox(width: 10.0 * scale),
                Semantics(
                  button: true,
                  label: 'Undo close ${toast.title}',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: BuiPanelKeys.undoButton,
                      onTap: onUndo,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.0 * scale,
                          vertical: 4.0 * scale,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(999.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            BuiIcon(
                              BuiIcons.undo,
                              size: 12.0 * scale,
                              color: palette.accentContrast,
                            ),
                            SizedBox(width: 4.0 * scale),
                            Text(
                              'Undo',
                              style: TextStyle(
                                color: palette.accentContrast,
                                fontSize: 11.5 * scale,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (shortcutHint != null) ...<Widget>[
                              SizedBox(width: 6.0 * scale),
                              Text(
                                shortcutHint!,
                                style: TextStyle(
                                  color: palette.accentContrast.withValues(
                                    alpha: 0.78,
                                  ),
                                  fontSize: 10.5 * scale,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 4.0 * scale),
                Semantics(
                  button: true,
                  label: 'Dismiss undo notification',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onDismiss,
                      child: Padding(
                        padding: EdgeInsets.all(4.0 * scale),
                        child: BuiIcon(
                          BuiIcons.x,
                          size: 11.0 * scale,
                          color: palette.toastText.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact restore tray shown when one or more panels are hidden.
class BuiHiddenPanelsTray extends StatelessWidget {
  const BuiHiddenPanelsTray({
    super.key,
    required this.controller,
    required this.palette,
  });

  final BuiPanelWorkspaceController controller;
  final BuiPanelPalette palette;

  @override
  Widget build(BuildContext context) {
    final hidden = controller.hiddenPanels;
    if (hidden.isEmpty) {
      return const SizedBox.shrink();
    }
    final scale = BuiScope.metricsOf(context).scale;
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: EdgeInsets.all(10.0 * scale),
        child: Semantics(
          container: true,
          label: 'Hidden panels tray',
          child: Container(
            key: BuiPanelKeys.hiddenTray,
            padding: EdgeInsets.symmetric(
              horizontal: 8.0 * scale,
              vertical: 4.0 * scale,
            ),
            decoration: BoxDecoration(
              color: palette.menuBack.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(8.0 * scale),
              border: Border.all(color: palette.menuBorder),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 12.0,
                  offset: const Offset(0.0, 4.0),
                ),
              ],
            ),
            child: Wrap(
              spacing: 6.0 * scale,
              runSpacing: 4.0 * scale,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                BuiIcon(
                  BuiIcons.hideOn,
                  size: 12.0 * scale,
                  color: palette.textMuted,
                ),
                Text(
                  'Hidden:',
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 11.0 * scale,
                  ),
                ),
                for (final BuiHiddenPanel h in hidden)
                  _HiddenPanelChip(
                    panel: h.panel,
                    title: controller.titleOf(h.panel.selected),
                    icon: controller.iconOf(h.panel.selected),
                    palette: palette,
                    scale: scale,
                    onRestore: () => controller.restorePanel(h.panel.id),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HiddenPanelChip extends StatefulWidget {
  const _HiddenPanelChip({
    required this.panel,
    required this.title,
    required this.icon,
    required this.palette,
    required this.scale,
    required this.onRestore,
  });

  final BuiPanelNode panel;
  final String title;
  final BuiIconData? icon;
  final BuiPanelPalette palette;
  final double scale;
  final VoidCallback onRestore;

  @override
  State<_HiddenPanelChip> createState() => _HiddenPanelChipState();
}

class _HiddenPanelChipState extends State<_HiddenPanelChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final s = widget.scale;
    return Semantics(
      button: true,
      label: 'Restore hidden panel ${widget.title}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: BuiPanelKeys.hiddenRestore(widget.panel.id),
          onTap: widget.onRestore,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 8.0 * s,
              vertical: 3.0 * s,
            ),
            decoration: BoxDecoration(
              color: _hovered ? p.accent : p.tabbar,
              borderRadius: BorderRadius.circular(5.0 * s),
              border: Border.all(color: _hovered ? p.accent : p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                BuiIcon(
                  widget.icon ?? BuiIcons.hideOff,
                  size: 11.5 * s,
                  color: _hovered ? p.accentContrast : p.text,
                ),
                SizedBox(width: 4.0 * s),
                Text(
                  widget.title,
                  style: TextStyle(
                    color: _hovered ? p.accentContrast : p.text,
                    fontSize: 11.0 * s,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Modal cheat-sheet of active workspace keyboard shortcuts and free-camera
/// gestures (`shortcuts_layer` in `render.rs`).
class BuiPanelShortcutsOverlay extends StatelessWidget {
  const BuiPanelShortcutsOverlay({
    super.key,
    required this.controller,
    required this.palette,
    required this.onDismiss,
  });

  final BuiPanelWorkspaceController controller;
  final BuiPanelPalette palette;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scale = BuiScope.metricsOf(context).scale;
    final isMac = controller.options.isMac;
    final rows = <(String, String)>[
      for (final BuiPanelCommand cmd in BuiPanelCommand.values)
        if (controller.keymap.formatBinding(cmd, isMac: isMac)
            case final String combo)
          (cmd.label, combo),
    ];

    final gestures = <(String, String)>[
      if (controller.navigationMode ==
          BuiNavigationMode.free) ...const <(String, String)>[
        ('Pan camera', 'Middle drag / Space+drag'),
        ('Zoom camera', 'Ctrl+Scroll / Pinch'),
        ('Frame marquee', 'Ctrl+Shift+drag'),
        ('Snap divider', 'Shift+drag divider'),
        ('Equalize split', 'Double-click divider'),
      ] else ...const <(String, String)>[
        ('Snap divider', 'Shift+drag divider'),
        ('Equalize split', 'Double-click divider'),
        ('Frame / Maximize', 'Double-click tab bar'),
      ],
    ];

    return GestureDetector(
      key: BuiPanelKeys.shortcutsOverlay,
      behavior: HitTestBehavior.opaque,
      onTap: onDismiss,
      child: Container(
        color: const Color(0x66000000),
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {},
          child: Semantics(
            label: 'Workspace keyboard shortcuts',
            container: true,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: 620.0 * scale,
                maxHeight: 520.0 * scale,
              ),
              padding: EdgeInsets.all(20.0 * scale),
              decoration: BoxDecoration(
                color: palette.panel,
                borderRadius: BorderRadius.circular(10.0 * scale),
                border: Border.all(color: palette.border),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 24.0,
                    offset: const Offset(0.0, 10.0),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 28.0 * scale,
                  runSpacing: 16.0 * scale,
                  children: <Widget>[
                    _buildSection('Keyboard', rows, scale),
                    _buildSection('Pointer & Camera', gestures, scale),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(
    String title,
    List<(String, String)> rows,
    double scale,
  ) {
    return SizedBox(
      width: 256.0 * scale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 11.0 * scale,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8.0 * scale),
          for (final (String label, String combo) in rows)
            Padding(
              padding: EdgeInsets.only(bottom: 5.0 * scale),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 12.0 * scale,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.0 * scale),
                  Flexible(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.0 * scale,
                        vertical: 2.0 * scale,
                      ),
                      decoration: BoxDecoration(
                        color: palette.tabbar,
                        borderRadius: BorderRadius.circular(4.0 * scale),
                        border: Border.all(color: palette.border),
                      ),
                      child: Text(
                        combo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.textMuted,
                          fontSize: 10.5 * scale,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Visual marquee selection box and snap-preview frame during free-camera
/// gestures (`overlay_layers` in `render.rs`).
class BuiFreeNavGestureOverlay extends StatelessWidget {
  const BuiFreeNavGestureOverlay({
    super.key,
    required this.marquee,
    required this.snapPreview,
    required this.palette,
  });

  final BuiPanelRect? marquee;
  final BuiPanelRect? snapPreview;
  final BuiPanelPalette palette;

  @override
  Widget build(BuildContext context) {
    if (marquee == null && snapPreview == null) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (snapPreview != null)
            Positioned(
              left: snapPreview!.x,
              top: snapPreview!.y,
              width: math.max(0.0, snapPreview!.w),
              height: math.max(0.0, snapPreview!.h),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    palette.panelRadius + 2.0,
                  ),
                  border: Border.all(
                    color: palette.accent.withValues(alpha: 0.8),
                    width: 2.0,
                  ),
                ),
              ),
            ),
          if (marquee != null)
            Positioned(
              left: marquee!.x,
              top: marquee!.y,
              width: math.max(0.0, marquee!.w),
              height: math.max(0.0, marquee!.h),
              child: Container(
                key: BuiPanelKeys.marquee,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(4.0),
                  border: Border.all(color: palette.accent, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
