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

import 'bui_file_models.dart';
import 'bui_file_system_provider.dart';

/// Web / non-`dart:io` stub delegating to [BuiMemoryFileSystemProvider] so
/// [BuiLocalFileSystemProvider] compiles cleanly on every Flutter target.
BuiFileSystemProvider createPlatformLocalFileSystem({
  String? sandboxRoot,
  String? initialPath,
}) {
  return BuiMemoryFileSystemProvider(initialDirectory: initialPath);
}

Future<List<BuiFileEntry>> platformListDirectory(
  String dirPath, {
  String? sandboxRoot,
}) async => const <BuiFileEntry>[];
