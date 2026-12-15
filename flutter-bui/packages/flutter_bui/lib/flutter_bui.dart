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

/// Native Dart/Flutter port of BUI (Blender UI Toolkit).
///
/// Exports all `Bui*`-prefixed widgets, layouts, themes, icons, painting
/// engines, math expression evaluator, fuzzy string search, and desktop cursor
/// warping delegates without colliding with `package:flutter/widgets.dart` or
/// `package:flutter/material.dart`.
///
/// For unprefixed BUI component names (`Column`, `Row`, `Panel`,
/// `NumberSlider`, `PieMenu`, etc.), import
/// `package:flutter_bui/components.dart`.
library;

export 'src/booleans/booleans.dart';
export 'src/buttons/buttons.dart';
export 'src/choices/choices.dart';
export 'src/color/color.dart';
export 'src/core/bui_app.dart';
export 'src/core/bui_hover_registry.dart';
export 'src/core/bui_metrics.dart';
export 'src/core/bui_pointer_sweep_arena.dart';
export 'src/core/bui_scope.dart';
export 'src/core/bui_undo_stack.dart';
export 'src/core/pointer_lock/bui_pointer_lock_delegate.dart';
export 'src/curves_scopes/curves_scopes.dart';
export 'src/file_browser/file_browser.dart';
export 'src/icons/bui_icon.dart';
export 'src/icons/bui_icon_data.dart';
export 'src/icons/bui_icons_data.g.dart';
export 'src/layout/layout.dart';
export 'src/math_eval/bui_expr_evaluator.dart';
export 'src/media_canvas/media_canvas.dart';
export 'src/menus/menus.dart';
export 'src/nodes/nodes.dart';
export 'src/numbers/numbers.dart';
export 'src/painting/bui_corners.dart';
export 'src/painting/bui_widget_painter.dart';
export 'src/search/bui_string_search.dart';
export 'src/templates/templates.dart';
export 'src/text/text.dart';
export 'src/theme/bui_theme_data.dart';
export 'src/theme/bui_widget_colors.dart';
export 'src/typography/bui_float_precision.dart';
export 'src/typography/bui_typography.dart';
export 'src/views/views.dart';
export 'src/virtualized/virtualized.dart';
