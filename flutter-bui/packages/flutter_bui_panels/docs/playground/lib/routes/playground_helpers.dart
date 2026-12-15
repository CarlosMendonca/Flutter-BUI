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
import 'package:flutter_bui_panels/flutter_bui_panels.dart';

export 'package:bui_playground_shared/bui_playground_shared.dart'
    show PlaygroundRouteSpec;

/// Compact Blender-styled interactive toolbar pill button.
class PgChip extends StatefulWidget {
  const PgChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.active = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onTap;
  final BuiIconData? icon;
  final bool active;
  final bool danger;

  @override
  State<PgChip> createState() => _PgChipState();
}

class _PgChipState extends State<PgChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    final enabled = widget.onTap != null;
    final Color bg;
    final Color border;
    final Color fg;

    if (widget.active) {
      bg = palette.accent;
      border = palette.accent;
      fg = palette.accentContrast;
    } else if (widget.danger && _hovered && enabled) {
      bg = palette.danger.withValues(alpha: 0.18);
      border = palette.danger;
      fg = palette.danger;
    } else if (_hovered && enabled) {
      bg = palette.tabHover;
      border = palette.borderFocused;
      fg = palette.textHi;
    } else {
      bg = palette.tabbar;
      border = palette.border;
      fg = widget.danger ? palette.danger : palette.text;
    }

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(5.0),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (widget.icon != null) ...<Widget>[
                  BuiIcon(widget.icon!, size: 12.0, color: fg),
                  const SizedBox(width: 4.0),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 11.5,
                      fontWeight: widget.active
                          ? FontWeight.w600
                          : FontWeight.w500,
                      height: 1.15,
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

/// Top control strip used by playground demos.
class PgToolbar extends StatelessWidget {
  const PgToolbar({super.key, required this.items, this.trailing});

  final List<Widget> items;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: palette.tabbar,
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (var i = 0; i < items.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 5.0),
                    items[i],
                  ],
                ],
              ),
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8.0),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Small muted status badge rendered in toolbars or view headers.
class PgStatusPill extends StatelessWidget {
  const PgStatusPill({super.key, required this.text, this.accent = false});

  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.5),
      decoration: BoxDecoration(
        color: accent
            ? palette.accent.withValues(alpha: 0.18)
            : palette.panel.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999.0),
        border: Border.all(
          color: accent
              ? palette.accent.withValues(alpha: 0.7)
              : palette.border,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: accent ? palette.accent : palette.textMuted,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Reusable Blender-styled body for sample panel views.
class PgPanelContent extends StatelessWidget {
  const PgPanelContent({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.lines = const <String>[],
    this.footer,
  });

  final String title;
  final String subtitle;
  final BuiIconData? icon;
  final List<String> lines;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final palette = BuiPanelPalette.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icon != null) ...<Widget>[
                BuiIcon(icon!, size: 14.0, color: palette.accent),
                const SizedBox(width: 6.0),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textHi,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            subtitle,
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 11.0,
              height: 1.35,
            ),
          ),
          if (lines.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8.0),
            for (final String line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 3.0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: palette.tabbar.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(4.0),
                    border: Border.all(
                      color: palette.border.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 11.0,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
          ],
          if (footer != null) ...<Widget>[const SizedBox(height: 8.0), footer!],
        ],
      ),
    );
  }
}

/// Builds a standard set of reusable IDE view types (`files`, `editor`,
/// `inspector`, `console`, `outline`, `viewport`).
Map<String, BuiPanelViewType> buildStandardPlaygroundTypes({
  BuiPanelWorkspaceController Function()? getController,
}) {
  return <String, BuiPanelViewType>{
    'files': BuiPanelViewType(
      type: 'files',
      title: 'Files',
      icon: BuiIcons.fileFolder,
      rules: const BuiViewRules(allow: BuiPanelAllow(stage: false)),
      builder: (BuildContext context, BuiPanelViewHandle handle) {
        final ctrl =
            getController?.call() ?? BuiPanelWorkspaceScope.maybeOf(context);
        return PgPanelContent(
          title: 'Project Explorer',
          subtitle: 'Click a file to open or focus it in the central stage.',
          icon: BuiIcons.fileFolder,
          footer: Wrap(
            spacing: 5.0,
            runSpacing: 5.0,
            children: <Widget>[
              for (final String file in const <String>[
                'main.dart',
                'layout.dart',
                'shader.glsl',
              ])
                PgChip(
                  label: file,
                  icon: BuiIcons.fileText,
                  onTap: ctrl == null
                      ? null
                      : () => ctrl.openView(
                          'editor',
                          options: BuiOpenViewOptions(
                            id: file,
                            title: file,
                            params: <String, Object?>{'file': file},
                            placement: const BuiPanelPlacement.stage(),
                            reuse: BuiViewReuse.params,
                          ),
                        ),
                ),
            ],
          ),
        );
      },
    ),
    'editor': BuiPanelViewType(
      type: 'editor',
      title: 'Editor',
      icon: BuiIcons.fileText,
      titleBuilder: (Object? params) {
        if (params is Map<Object?, Object?> && params['file'] is String) {
          return params['file']! as String;
        }
        return 'untitled.dart';
      },
      rules: const BuiViewRules(placement: BuiPanelPlacement.stage()),
      builder: (BuildContext context, BuiPanelViewHandle handle) => PgPanelContent(
        title: handle.title,
        subtitle:
            'Drag this tab onto another panel edge to split, or double-click the tab bar to frame.',
        icon: BuiIcons.fileText,
        lines: <String>[
          '// ${handle.title}',
          'final workspace = BuiPanelWorkspace(',
          '  controller: controller,',
          ');',
        ],
      ),
    ),
    'inspector': BuiPanelViewType(
      type: 'inspector',
      title: 'Inspector',
      icon: BuiIcons.properties,
      rules: const BuiViewRules(singleton: true),
      builder: (BuildContext context, BuiPanelViewHandle handle) =>
          PgPanelContent(
            title: 'Properties',
            subtitle: 'Singleton inspector view (${handle.viewId}).',
            icon: BuiIcons.properties,
            lines: const <String>[
              'gap: 6.0 px',
              'tabbarHeight: 34.0 px',
              'panelMinWidth: 80.0 px',
            ],
          ),
    ),
    'console': BuiPanelViewType(
      type: 'console',
      title: 'Console',
      icon: BuiIcons.console,
      builder: (BuildContext context, BuiPanelViewHandle handle) =>
          const PgPanelContent(
            title: 'Output Console',
            subtitle: 'Live workspace diagnostic log.',
            icon: BuiIcons.console,
            lines: <String>[
              '[ok] schema v1 layout loaded',
              '[info] Shift+drag divider to snap',
              '[info] double-click divider to equalize',
            ],
          ),
    ),
    'outline': BuiPanelViewType(
      type: 'outline',
      title: 'Outline',
      icon: BuiIcons.outliner,
      builder: (BuildContext context, BuiPanelViewHandle handle) =>
          const PgPanelContent(
            title: 'Symbol Outline',
            subtitle: 'Active document hierarchy.',
            icon: BuiIcons.outliner,
            lines: <String>[
              'class BuiPanelWorkspace',
              'class BuiPanelWorkspaceController',
              'class BuiLayoutDocument',
            ],
          ),
    ),
    'viewport': BuiPanelViewType(
      type: 'viewport',
      title: 'Viewport',
      icon: BuiIcons.view3d,
      builder: (BuildContext context, BuiPanelViewHandle handle) =>
          const PgPanelContent(
            title: '3D Viewport',
            subtitle: 'Spatial preview surface.',
            icon: BuiIcons.view3d,
            lines: <String>[
              'Camera: Perspective 50mm',
              'Shading: Solid Workbench',
            ],
          ),
    ),
  };
}

/// Builds a standard 3-pane IDE document with stage, console, and optional float.
BuiLayoutDocument buildStandardIdeDocument({
  bool includeFloat = false,
  String? version,
}) {
  return BuiLayoutBuilder.createDocument(
    version: version,
    root: BuiLayoutBuilder.row(
      id: 'root-row',
      weights: const <double>[1.0, 2.4, 1.1],
      children: <BuiLayoutSpec>[
        BuiLayoutBuilder.panel(
          id: 'left-pane',
          views: <BuiViewSpec>[
            BuiLayoutBuilder.view('files', id: 'files'),
            BuiLayoutBuilder.view('outline', id: 'outline'),
          ],
        ),
        BuiLayoutBuilder.column(
          id: 'center-col',
          weights: const <double>[2.6, 1.1],
          children: <BuiLayoutSpec>[
            BuiLayoutBuilder.stage(
              id: 'stage',
              child: BuiLayoutBuilder.panel(
                id: 'stage-docs',
                views: <BuiViewSpec>[
                  BuiLayoutBuilder.view(
                    'editor',
                    id: 'main.dart',
                    title: 'main.dart',
                    params: const <String, Object?>{'file': 'main.dart'},
                  ),
                  BuiLayoutBuilder.view(
                    'editor',
                    id: 'layout.dart',
                    title: 'layout.dart',
                    params: const <String, Object?>{'file': 'layout.dart'},
                  ),
                ],
              ),
            ),
            BuiLayoutBuilder.panel(
              id: 'bottom-pane',
              views: <BuiViewSpec>[
                BuiLayoutBuilder.view('console', id: 'console'),
              ],
            ),
          ],
        ),
        BuiLayoutBuilder.panel(
          id: 'right-pane',
          views: <BuiViewSpec>[
            BuiLayoutBuilder.view('inspector', id: 'inspector'),
          ],
        ),
      ],
    ),
    floating: includeFloat
        ? <BuiFloatSpec>[
            BuiLayoutBuilder.float(
              rect: const BuiPanelRect(x: 0.56, y: 0.14, w: 0.36, h: 0.52),
              panel: BuiLayoutBuilder.panel(
                id: 'float-viewport',
                views: <BuiViewSpec>[
                  BuiLayoutBuilder.view('viewport', id: 'viewport'),
                ],
              ),
            ),
          ]
        : const <BuiFloatSpec>[],
  );
}
