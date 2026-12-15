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

/// Optional layout weight hint implemented by intrinsic-size or spacer BUI
/// widgets (`BuiIconButton`, `BuiDecorator`, `BuiSeparator`, `BuiSpacer`).
///
/// Explicit [BuiWeighted] wrappers always take precedence over these hints.
mixin BuiLayoutWeightHint on Widget {
  /// Default flex weight when placed directly inside [BuiRow] (`0.0` = natural
  /// intrinsic width; `> 0.0` = proportional flex; `null` = container default).
  double? get defaultRowWeight => null;

  /// Default flex weight when placed directly inside [BuiColumn] (`0.0` =
  /// natural intrinsic height; `> 0.0` = proportional flex; `null` = container
  /// default).
  double? get defaultColumnWeight => null;

  /// Optional replacement leaf widget when a BUI layout container handles the
  /// flex weight directly (e.g. `const SizedBox.shrink()` for flexible spacers).
  Widget? get unwrappedLayoutChild => null;
}

/// Wraps a child inside [BuiRow], [BuiColumn], or [BuiAreaHeader] with an
/// explicit layout [weight].
///
/// - `weight == 0`: child keeps its natural intrinsic width (in [BuiRow]) or
///   height (in [BuiColumn]), matching Blender icon buttons & decorators.
/// - `weight > 0`: child participates in proportional flex distribution
///   (`flex = (weight * 1000).round()`).
class BuiWeighted extends StatelessWidget {
  const BuiWeighted({super.key, this.weight = 1.0, required this.child})
    : assert(weight >= 0.0, 'weight must be >= 0.0');

  /// Relative flex weight (`0` for natural intrinsic size, `> 0` for proportional flex).
  final double weight;

  /// Wrapped widget.
  final Widget child;

  /// Extracts `(weight, unwrappedChild)` for a child inside [BuiRow] or
  /// [BuiColumn], defaulting unwrapped widgets to their [BuiLayoutWeightHint]
  /// (if any) or [defaultWeight].
  static (double weight, Widget child) unwrapForLayout(
    Widget widget, {
    required double defaultWeight,
    bool isRow = true,
  }) {
    if (widget is BuiWeighted) {
      return (widget.weight, widget.child);
    }
    if (widget is Spacer) {
      return (widget.flex.toDouble(), const SizedBox.shrink());
    }
    if (widget is Flexible) {
      return (widget.flex.toDouble(), widget.child);
    }
    if (widget is BuiLayoutWeightHint) {
      final hinted = isRow
          ? widget.defaultRowWeight
          : widget.defaultColumnWeight;
      if (hinted != null) {
        return (hinted, widget.unwrappedLayoutChild ?? widget);
      }
    }
    return (defaultWeight, widget);
  }

  @override
  Widget build(BuildContext context) => child;
}

/// Alias for [BuiWeighted] matching Flutter's `Flexible` naming convention.
typedef BuiFlexible = BuiWeighted;

class _BuiDisabledInherited extends InheritedWidget {
  const _BuiDisabledInherited({required this.enabled, required super.child});

  final bool enabled;

  @override
  bool updateShouldNotify(_BuiDisabledInherited oldWidget) =>
      oldWidget.enabled != enabled;
}

/// Propagates container-level `enabled: false` state down a Blender layout
/// subtree (`NODE_ENABLED` in `kit_widgets.c`) without double-dimming nested
/// disabled containers.
class BuiDisabledScope extends StatelessWidget {
  const BuiDisabledScope({
    super.key,
    required this.enabled,
    required this.child,
  });

  /// Whether controls in this subtree are interactive.
  final bool enabled;

  /// Descendant widget subtree.
  final Widget child;

  /// Returns `true` unless an ancestor [BuiDisabledScope] is disabled.
  static bool isEnabled(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_BuiDisabledInherited>()
          ?.enabled ??
      true;

  /// Reads the nearest [BuiDisabledScope] without subscribing to rebuilds.
  static bool readEnabled(BuildContext context) {
    final element = context
        .getElementForInheritedWidgetOfExactType<_BuiDisabledInherited>();
    final widget = element?.widget;
    if (widget is _BuiDisabledInherited) {
      return widget.enabled;
    }
    return true;
  }

  /// Applies `IgnorePointer` + `ExcludeFocus` + `0.5` alpha dimming + disabled
  /// [Semantics] when [enabled] transitions from `true` to `false`.
  static Widget wrap({
    required BuildContext context,
    required bool enabled,
    required Widget child,
  }) {
    if (enabled) return child;
    return BuiDisabledScope(enabled: false, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final parentEnabled = isEnabled(context);
    if (!parentEnabled) {
      return child;
    }
    if (enabled) {
      return _BuiDisabledInherited(enabled: true, child: child);
    }
    return _BuiDisabledInherited(
      enabled: false,
      child: Semantics(
        container: true,
        enabled: false,
        child: ExcludeFocus(
          child: IgnorePointer(child: Opacity(opacity: 0.5, child: child)),
        ),
      ),
    );
  }
}
