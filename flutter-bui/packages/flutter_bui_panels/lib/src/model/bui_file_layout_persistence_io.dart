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

import 'dart:io';

import 'bui_layout_persistence.dart';
import 'bui_layout_types.dart';

/// File-backed [BuiLayoutPersistence] adapter for desktop/mobile IO platforms.
class BuiFileLayoutPersistence implements BuiLayoutPersistence {
  const BuiFileLayoutPersistence({required this.path, this.pretty = false});

  final String path;
  final bool pretty;

  @override
  Future<BuiLayoutDocument?> load({String? expectedVersion}) async {
    try {
      final file = File(path);
      if (!await file.exists()) {
        return null;
      }
      final content = await file.readAsString();
      final doc = BuiLayoutDocument.fromJsonString(content);
      if (doc.schema != BuiLayoutDocument.currentSchema) {
        return null;
      }
      if (expectedVersion != null && doc.version != expectedVersion) {
        return null;
      }
      return doc;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(BuiLayoutDocument document) async {
    final file = File(path);
    final parent = file.parent;
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }
    await file.writeAsString(document.toJsonString(pretty: pretty));
  }

  @override
  Future<void> clear() async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
