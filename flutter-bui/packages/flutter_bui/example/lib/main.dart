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

import 'apps/asset_grid_and_media.dart';
import 'apps/cluster_dashboard.dart';
import 'apps/components_demo.dart';
import 'apps/counter_and_hello.dart';
import 'apps/data_tables_demo.dart';
import 'apps/demo_scene_canvas.dart';
import 'apps/forms_and_camera.dart';
import 'apps/geometry_nodes.dart';
import 'apps/gltf_export.dart';
import 'apps/inventory_notes_app.dart';
import 'apps/kit_hello.dart';
import 'apps/kit_modifiers.dart';
import 'apps/material_editor.dart';
import 'apps/render_farm_queue.dart';
import 'apps/render_props.dart';
import 'apps/scene_inspector.dart';
import 'apps/sprint_todo.dart';
import 'apps/virtual_list_and_chat.dart';
import 'gallery_shell.dart';

/// Complete catalog of all 18 recreated BUI example applications.
final List<BuiExampleEntry> kBuiAllExamples = <BuiExampleEntry>[
  BuiExampleEntry(
    id: 'components_demo',
    title: '1. Components Showcase (6 Tabs)',
    subtitle: 'Object, Modifiers, Material, Outliner, Preferences & Nodes',
    category: 'Blender Core',
    upstreamSource: 'examples/components_demo.py',
    icon: BuiIcons.blender,
    builder: (_) => const ComponentsDemoApp(),
  ),
  BuiExampleEntry(
    id: 'render_props',
    title: '2. Cycles Render Properties',
    subtitle: 'Sampling sub-panels, Light Paths & AgX Color Management',
    category: 'Blender Core',
    upstreamSource: 'examples/site/render_props.py',
    icon: 'SCENE',
    builder: (_) => const RenderPropsApp(),
  ),
  BuiExampleEntry(
    id: 'geometry_nodes',
    title: '3. Geometry Nodes Scatter Graph',
    subtitle: '7-node, 8-link procedural graph + Z Shading Pie Menu',
    category: 'Blender Core',
    upstreamSource: 'examples/site/geometry_nodes.py',
    icon: 'GEOMETRY_NODES',
    builder: (_) => const GeometryNodesApp(),
  ),
  BuiExampleEntry(
    id: 'kit_modifiers',
    title: '4. Modifier Stack (C Kit)',
    subtitle: 'Reorderable Subdivision Surface, Array & Bevel stack',
    category: 'Blender Core',
    upstreamSource: 'examples/site/kit_modifiers.c',
    icon: 'MODIFIER',
    builder: (_) => const KitModifiersApp(),
  ),
  BuiExampleEntry(
    id: 'kit_hello',
    title: '5. Hello BUI (Unprefixed API)',
    subtitle: 'Minimal starter using package:flutter_bui/components.dart',
    category: 'Blender Core',
    upstreamSource: 'examples/kit_hello.c',
    icon: 'INFO',
    builder: (_) => const KitHelloApp(),
  ),
  BuiExampleEntry(
    id: 'demo_scene_canvas',
    title: '6. Vector Canvas & Live SVG',
    subtitle: 'Interactive 2D retained canvas + live sanitized SVG preview',
    category: 'Desktop & Studio Tools',
    upstreamSource: 'examples/svg_demo.c & python_demo.py',
    icon: 'CURVE_DATA',
    builder: (_) => const DemoSceneCanvasApp(),
  ),
  BuiExampleEntry(
    id: 'material_editor',
    title: '7. Principled BSDF Material Editor',
    subtitle: 'IDSelector, ColorSwatch/Eyedropper, ColorRamp & NormalBall',
    category: 'Desktop & Studio Tools',
    upstreamSource: 'examples/site/qt_material.py',
    icon: 'MATERIAL',
    builder: (_) => const MaterialEditorApp(),
  ),
  BuiExampleEntry(
    id: 'gltf_export',
    title: '8. glTF 2.0 Scene Exporter',
    subtitle: 'PathField, FileBrowser/FileDialog & export preset panels',
    category: 'Desktop & Studio Tools',
    upstreamSource: 'examples/site/tk_export.py',
    icon: 'EXPORT',
    builder: (_) => const GltfExportApp(),
  ),
  BuiExampleEntry(
    id: 'render_farm_queue',
    title: '9. Studio Render Farm Queue',
    subtitle: 'UIList job queue, progress tracking & dispatcher console',
    category: 'Desktop & Studio Tools',
    upstreamSource: 'examples/site/ttk_queue.py',
    icon: 'RENDER_ANIMATION',
    builder: (_) => const RenderFarmQueueApp(),
  ),
  BuiExampleEntry(
    id: 'inventory_notes_app',
    title: '10. Studio Inventory & Notes',
    subtitle: 'Multi-tab Inventory table, styled TextArea, Canvas & Files',
    category: 'Desktop & Studio Tools',
    upstreamSource: 'examples/tk_unchanged_app.py',
    icon: 'TEXT',
    builder: (_) => const InventoryNotesApp(),
  ),
  BuiExampleEntry(
    id: 'scene_inspector',
    title: '11. Transform & Frame Histogram',
    subtitle: 'Alt-linked VectorFields, live RGB Histogram & state matrix',
    category: 'Desktop & Studio Tools',
    upstreamSource: 'examples/site/imgui_inspector.cpp',
    icon: 'OBJECT_DATA',
    builder: (_) => const SceneInspectorApp(),
  ),
  BuiExampleEntry(
    id: 'counter_and_hello',
    title: '12. Counter & Greeting Workbench',
    subtitle: 'Undoable counter with configurable step & milestone bar',
    category: 'Web & Rust Ports',
    upstreamSource: 'bindings/rust/blenderui/examples/counter.rs',
    icon: 'ADD',
    builder: (_) => const CounterAndHelloApp(),
  ),
  BuiExampleEntry(
    id: 'sprint_todo',
    title: '13. Sprint Todo (Drag-Sweep)',
    subtitle: '2px drag-sweep checkboxes, EnumRow filters & completion bar',
    category: 'Web & Rust Ports',
    upstreamSource: 'examples/site/js/todo_dom.js & TodoSvelte.svelte',
    icon: 'CHECKMARK',
    builder: (_) => const SprintTodoApp(),
  ),
  BuiExampleEntry(
    id: 'forms_and_camera',
    title: '14. Forms & Camera N-Panel',
    subtitle: 'Camera frustum inspector + collapsible N-panel Sidebar form',
    category: 'Web & Rust Ports',
    upstreamSource: 'bindings/rust/blenderui/examples/forms.rs',
    icon: 'CAMERA_DATA',
    builder: (_) => const FormsAndCameraApp(),
  ),
  BuiExampleEntry(
    id: 'cluster_dashboard',
    title: '15. Render Cluster Dashboard',
    subtitle: 'KPI cards, threshold Meters (green/amber/red) & node table',
    category: 'Scale & Media',
    upstreamSource: 'bindings/rust/blenderui/examples/site_dashboard.rs',
    icon: 'PREFERENCES',
    builder: (_) => const ClusterDashboardApp(),
  ),
  BuiExampleEntry(
    id: 'data_tables_demo',
    title: '16. 1M-Row Geometry Spreadsheet',
    subtitle: '1,000,000-row virtualized DataTable + Studio Payments table',
    category: 'Scale & Media',
    upstreamSource: 'site_data_table.rs & site_shadcn_table.rs',
    icon: 'SPREADSHEET',
    builder: (_) => const DataTablesDemoApp(),
  ),
  BuiExampleEntry(
    id: 'virtual_list_and_chat',
    title: '17. 10M VirtualList & 1M Chat',
    subtitle: 'Fenwick-tree O(log N) variable-height 10M rows & sticky chat',
    category: 'Scale & Media',
    upstreamSource: 'site_shadcn_list.rs & site_chat.rs',
    icon: 'OUTLINER',
    builder: (_) => const VirtualListAndChatApp(),
  ),
  BuiExampleEntry(
    id: 'asset_grid_and_media',
    title: '18. Asset Browser & Media Player',
    subtitle: 'GridView, SVG/raster Image & procedural BuiVideo',
    category: 'Scale & Media',
    upstreamSource: 'site_grid.rs & site_animation.rs',
    icon: 'ASSET_MANAGER',
    builder: (_) => const AssetGridAndMediaApp(),
  ),
];

void main() {
  final themeParam = Uri.base.queryParameters['theme']?.toLowerCase();
  final initialIsDark = themeParam != 'light';
  runApp(
    BuiGalleryApp(examples: kBuiAllExamples, initialIsDark: initialIsDark),
  );
}
