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

import 'bui_scope.dart';

/// Internal [State] mixin sharing global bounds lookup and delayed Blender
/// tooltip scheduling/cancellation across interactive BUI widget states.
mixin BuiHoverTooltipMixin<T extends StatefulWidget> on State<T> {
  /// Returns this widget's current global bounding box if laid out and attached.
  Rect? computeGlobalRect() {
    if (!mounted) return null;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  /// Schedules a delayed Blender tooltip anchored to [computeGlobalRect].
  void scheduleWidgetTooltip(
    String? text, {
    String? shortcut,
    BuiScopeController? scope,
  }) {
    if (text == null || text.isEmpty) return;
    final rect = computeGlobalRect();
    if (rect == null) return;
    (scope ?? BuiScope.read(context)).scheduleTooltip(
      owner: this,
      anchorGlobalRect: rect,
      text: text,
      shortcut: shortcut,
    );
  }

  /// Cancels any pending or visible tooltip owned by this state.
  void cancelWidgetTooltip([BuiScopeController? scope]) {
    (scope ?? BuiScope.read(context)).cancelTooltip(this);
  }
}
