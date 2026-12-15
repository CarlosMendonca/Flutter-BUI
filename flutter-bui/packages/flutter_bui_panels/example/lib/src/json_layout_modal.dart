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

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

/// Modal dialog for inspecting, copying, importing, and resetting the live
/// [BuiLayoutDocument] JSON (`layout.json` schema v1).
class JsonLayoutModal extends StatefulWidget {
  const JsonLayoutModal({
    super.key,
    required this.controller,
    required this.onResetPreset,
    required this.onClose,
  });

  final BuiPanelWorkspaceController controller;
  final VoidCallback onResetPreset;
  final VoidCallback onClose;

  @override
  State<JsonLayoutModal> createState() => _JsonLayoutModalState();
}

class _JsonLayoutModalState extends State<JsonLayoutModal> {
  late final TextEditingController _textController;
  final FocusNode _editorFocus = FocusNode(debugLabel: 'JsonLayoutModalEditor');
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: _formatCurrentJson());
  }

  @override
  void dispose() {
    _textController.dispose();
    _editorFocus.dispose();
    super.dispose();
  }

  String _formatCurrentJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(widget.controller.document.toJson());
  }

  Future<void> _copyJson() async {
    await Clipboard.setData(ClipboardData(text: _textController.text));
    if (!mounted) return;
    setState(() {
      _statusMessage = 'Copied layout JSON to clipboard';
      _isError = false;
    });
  }

  void _importJson() {
    try {
      final parsed = BuiLayoutDocument.fromJsonString(_textController.text);
      widget.controller.setDocument(parsed);
      setState(() {
        _textController.text = _formatCurrentJson();
        _statusMessage =
            'Imported layout (${parsed.views.length} views, '
            '${parsed.floating.length} floating)';
        _isError = false;
      });
    } on Object catch (err) {
      setState(() {
        _statusMessage = 'Invalid layout JSON: $err';
        _isError = true;
      });
    }
  }

  void _resetLayout() {
    widget.onResetPreset();
    setState(() {
      _textController.text = _formatCurrentJson();
      _statusMessage = 'Reset layout to preset default';
      _isError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onClose,
          child: const ColoredBox(color: Color(0x99000000)),
        ),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 680.0 * scale,
              maxHeight: 520.0 * scale,
            ),
            child: Container(
              margin: EdgeInsets.all(20.0 * scale),
              decoration: BoxDecoration(
                color: palette.panel,
                borderRadius: BorderRadius.circular(8.0 * scale),
                border: Border.all(
                  color: palette.borderFocused,
                  width: metrics.px,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 24.0,
                    offset: const Offset(0.0, 10.0),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.0 * scale,
                      vertical: 8.0 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: palette.tabbar,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(7.0 * scale),
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: palette.border,
                          width: metrics.px,
                        ),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        BuiIcon(
                          BuiIcons.fileScript,
                          size: 14.0 * scale,
                          color: palette.accent,
                        ),
                        SizedBox(width: 8.0 * scale),
                        Text(
                          'Layout Document JSON (layout.json · schema v1)',
                          style: BuiTypography.style(
                            metrics: metrics,
                            color: palette.isDark
                                ? palette.textHi
                                : palette.text,
                            bold: true,
                            fontSizeOverride: 11.5 * scale,
                          ),
                        ),
                        const Spacer(),
                        Semantics(
                          button: true,
                          label: 'Close JSON Modal',
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: widget.onClose,
                              child: Padding(
                                padding: EdgeInsets.all(4.0 * scale),
                                child: BuiIcon(
                                  BuiIcons.x,
                                  size: 13.0 * scale,
                                  color: palette.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(12.0 * scale),
                      child: Container(
                        padding: EdgeInsets.all(10.0 * scale),
                        decoration: BoxDecoration(
                          color: palette.isDark
                              ? const Color(0xFF141518)
                              : const Color(0xFFF6F7F9),
                          borderRadius: BorderRadius.circular(5.0 * scale),
                          border: Border.all(
                            color: palette.border,
                            width: metrics.px,
                          ),
                        ),
                        child: SingleChildScrollView(
                          child: EditableText(
                            controller: _textController,
                            focusNode: _editorFocus,
                            maxLines: null,
                            style: BuiTypography.style(
                              metrics: metrics,
                              color: palette.isDark
                                  ? palette.textHi
                                  : palette.text,
                              fontSizeOverride: 11.0 * scale,
                            ),
                            cursorColor: palette.accent,
                            backgroundCursorColor: palette.tabHover,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_statusMessage != null)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.0 * scale),
                      child: Text(
                        _statusMessage!,
                        style: BuiTypography.style(
                          metrics: metrics,
                          color: _isError ? palette.danger : palette.accent,
                          bold: true,
                          fontSizeOverride: 10.5 * scale,
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.all(12.0 * scale),
                    child: Row(
                      children: <Widget>[
                        _ModalActionButton(
                          label: 'Copy JSON',
                          icon: BuiIcons.exportIcon,
                          onTap: _copyJson,
                        ),
                        SizedBox(width: 6.0 * scale),
                        _ModalActionButton(
                          label: 'Import JSON',
                          icon: BuiIcons.importIcon,
                          primary: true,
                          onTap: _importJson,
                        ),
                        SizedBox(width: 6.0 * scale),
                        _ModalActionButton(
                          label: 'Reset Preset',
                          icon: BuiIcons.fileRefresh,
                          onTap: _resetLayout,
                        ),
                        const Spacer(),
                        _ModalActionButton(
                          label: 'Done',
                          onTap: widget.onClose,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModalActionButton extends StatelessWidget {
  const _ModalActionButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final BuiIconData? icon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final metrics = BuiScope.metricsOf(context);
    final scale = metrics.scale;
    return Semantics(
      button: true,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10.0 * scale,
              vertical: 5.5 * scale,
            ),
            decoration: BoxDecoration(
              color: primary ? palette.accent : palette.tabbar,
              borderRadius: BorderRadius.circular(4.0 * scale),
              border: Border.all(
                color: primary ? palette.accent : palette.border,
                width: metrics.px,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  BuiIcon(
                    icon!,
                    size: 12.0 * scale,
                    color: primary ? palette.accentContrast : palette.text,
                  ),
                  SizedBox(width: 5.0 * scale),
                ],
                Text(
                  label,
                  style: BuiTypography.style(
                    metrics: metrics,
                    color: primary
                        ? palette.accentContrast
                        : (palette.isDark ? palette.textHi : palette.text),
                    bold: primary,
                    fontSizeOverride: 10.5 * scale,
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
