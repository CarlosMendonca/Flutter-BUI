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

import 'playground_bridge.dart';
import 'playground_config.dart';

/// Custom builder for playgrounds with dynamic/parametric routing
/// (for example `flutter_bui_charts`).
typedef PlaygroundDynamicRouteBuilder =
    Widget Function(
      BuildContext context,
      String route,
      bool isDark,
      bool embedded,
      VoidCallback toggleTheme,
    );

/// Unified standalone & iframe-embeddable Flutter Web playground shell.
///
/// Supports two usage patterns:
/// 1. **Static route catalog** (`routes` non-empty): renders a frameless route
///    surface when `embedded` is `true`, and a searchable catalog shell with
///    theme toggle and `BuiSplitter` sidebar when standalone.
/// 2. **Dynamic route builder** (`routeBuilder` provided): delegates rendering
///    to [routeBuilder] while sharing full [PlaygroundBridge] lifecycle,
///    `bui-theme` / `bui-navigate` / `bui-ready` handshake, and `BuiApp` theme
///    management.
class BuiPlaygroundApp extends StatefulWidget {
  /// Creates a playground app backed by either [routes] or [routeBuilder].
  const BuiPlaygroundApp({
    super.key,
    required this.title,
    this.routes = const <PlaygroundRouteSpec>[],
    this.routeBuilder,
    this.shellWrapper,
    this.initialRoute,
    this.initialDarkTheme,
    this.embedded,
    this.bridge,
    this.headerIcon = BuiIcons.blender,
    this.sidebarRatio = 0.28,
    this.searchPlaceholder = 'Filter routes…',
  }) : assert(
         routes.length > 0 || routeBuilder != null,
         'Provide at least one route in `routes` or a custom `routeBuilder`.',
       );

  /// Application title shown in browser tab and standalone header.
  final String title;

  /// Static route specs for the searchable catalog mode.
  final List<PlaygroundRouteSpec> routes;

  /// Optional dynamic route builder for parametric playgrounds.
  final PlaygroundDynamicRouteBuilder? routeBuilder;

  /// Optional wrapper applied around the home widget (for example a theme scope).
  final Widget Function(BuildContext context, Widget child)? shellWrapper;

  /// Optional override for the initial route (defaults to [PlaygroundBridge]).
  final String? initialRoute;

  /// Optional override for dark theme state (defaults to [PlaygroundBridge]).
  final bool? initialDarkTheme;

  /// Optional override for embedded iframe mode (defaults to [PlaygroundBridge]).
  final bool? embedded;

  /// Optional injected [PlaygroundBridge] (for testing).
  final PlaygroundBridge? bridge;

  /// Icon displayed in the standalone header bar.
  final BuiIconData headerIcon;

  /// Initial width fraction of the catalog sidebar in standalone mode.
  final double sidebarRatio;

  /// Placeholder text in the standalone route search field.
  final String searchPlaceholder;

  @override
  State<BuiPlaygroundApp> createState() => _BuiPlaygroundAppState();
}

class _BuiPlaygroundAppState extends State<BuiPlaygroundApp> {
  late final PlaygroundBridge _bridge;
  late final bool _ownsBridge;
  late Map<String, PlaygroundRouteSpec> _routeMap;
  late String _route;
  late bool _isDark;
  late bool _embedded;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _ownsBridge = widget.bridge == null;
    _bridge = widget.bridge ?? PlaygroundBridge();
    _rebuildRouteMap();

    final launch = _bridge.initialConfig;
    _route = widget.initialRoute != null
        ? normalizePlaygroundRoute(widget.initialRoute)
        : launch.route;
    _isDark = widget.initialDarkTheme ?? launch.isDark;
    _embedded = widget.embedded ?? launch.embedded;

    _bridge.attach(
      onThemeChanged: (bool isDark) {
        if (!mounted || isDark == _isDark) return;
        setState(() => _isDark = isDark);
      },
      onRouteChanged: (String nextRoute) {
        final normalized = normalizePlaygroundRoute(nextRoute);
        if (!mounted || normalized == _route) return;
        setState(() => _route = normalized);
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _bridge.notifyReady();
      }
    });
  }

  @override
  void didUpdateWidget(BuiPlaygroundApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.routes, widget.routes)) {
      _rebuildRouteMap();
    }
    if (oldWidget.initialRoute != widget.initialRoute &&
        widget.initialRoute != null) {
      _route = normalizePlaygroundRoute(widget.initialRoute);
    }
    if (oldWidget.initialDarkTheme != widget.initialDarkTheme &&
        widget.initialDarkTheme != null) {
      _isDark = widget.initialDarkTheme!;
    }
    if (oldWidget.embedded != widget.embedded && widget.embedded != null) {
      _embedded = widget.embedded!;
    }
  }

  @override
  void dispose() {
    if (_ownsBridge) {
      _bridge.dispose();
    }
    super.dispose();
  }

  void _rebuildRouteMap() {
    _routeMap = <String, PlaygroundRouteSpec>{
      for (final spec in widget.routes)
        normalizePlaygroundRoute(spec.route): spec,
    };
  }

  void _toggleTheme() {
    setState(() => _isDark = !_isDark);
  }

  void _selectRoute(String route) {
    final normalized = normalizePlaygroundRoute(route);
    if (normalized == _route) return;
    setState(() => _route = normalized);
    _bridge.updateHash(normalized);
  }

  PlaygroundRouteSpec _resolveStaticRoute(String route) {
    final normalized = normalizePlaygroundRoute(route);
    return _routeMap[normalized] ?? _routeMap['/'] ?? widget.routes.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = _isDark ? BuiThemeData.dark() : BuiThemeData.light();

    Widget buildHome(BuildContext context) {
      if (widget.routeBuilder != null) {
        return widget.routeBuilder!(
          context,
          _route,
          _isDark,
          _embedded,
          _toggleTheme,
        );
      }

      final active = _resolveStaticRoute(_route);
      final routeView = KeyedSubtree(
        key: ValueKey<String>(active.route),
        child: Builder(builder: active.builder),
      );
      if (_embedded) {
        return routeView;
      }
      return _buildStandaloneShell(active, routeView);
    }

    return BuiApp(
      title: widget.title,
      theme: theme,
      home: Builder(
        builder: (BuildContext context) {
          final content = buildHome(context);
          if (widget.shellWrapper != null) {
            return widget.shellWrapper!(context, content);
          }
          return content;
        },
      ),
    );
  }

  Widget _buildStandaloneShell(PlaygroundRouteSpec active, Widget routeView) {
    final query = _search.trim().toLowerCase();
    final filtered = query.isEmpty
        ? widget.routes
        : widget.routes
              .where((PlaygroundRouteSpec r) => r.matchesQuery(query))
              .toList();

    final labels = filtered
        .map(
          (PlaygroundRouteSpec r) =>
              r.group.isEmpty ? r.title : '${r.group} · ${r.title}',
        )
        .toList();
    final activeNormalized = normalizePlaygroundRoute(active.route);
    final selectedIdx = filtered.indexWhere(
      (PlaygroundRouteSpec r) =>
          normalizePlaygroundRoute(r.route) == activeNormalized,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BuiAreaHeader(
          children: <Widget>[
            BuiIcon(widget.headerIcon),
            BuiLabel(
              text: '${widget.title} (${widget.routes.length} routes)',
              bold: true,
            ),
            const BuiSpacer(),
            BuiLabel(text: activeNormalized, dim: true),
            const BuiSeparator(vertical: true, line: true),
            BuiToggle(
              label: _isDark ? 'Dark' : 'Light',
              icon: BuiIcons.lightSun,
              iconOn: BuiIcons.world,
              value: _isDark,
              onChanged: (bool dark) => setState(() => _isDark = dark),
            ),
          ],
        ),
        Expanded(
          child: BuiSplitter(
            initialRatio: widget.sidebarRatio,
            minExtent: 200,
            first: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BuiSearchField(
                    value: _search,
                    placeholder: widget.searchPlaceholder,
                    onChanged: (String value) =>
                        setState(() => _search = value),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints c) {
                        final rowEstimate = ((c.maxHeight - 6.0) / 20.0).clamp(
                          6.0,
                          60.0,
                        );
                        return BuiListView(
                          items: labels,
                          selectedIndex: selectedIdx,
                          rows: rowEstimate,
                          filterable: false,
                          sortable: false,
                          resizable: false,
                          onSelected: (int idx) {
                            if (idx >= 0 && idx < filtered.length) {
                              _selectRoute(filtered[idx].route);
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            second: routeView,
          ),
        ),
      ],
    );
  }
}
