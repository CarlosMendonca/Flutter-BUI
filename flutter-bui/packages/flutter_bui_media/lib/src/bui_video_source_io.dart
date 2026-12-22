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

import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'bui_video_source_stub.dart' show tryCreatePortableVideoDataSource;

export 'bui_video_source_stub.dart'
    show BuiVideoSourceKind, classifyVideoSource, stripAssetPrefix;

/// Native IO factory that constructs a [DataSource] for network URIs
/// (`http://`, `https://`, `rtsp://`, `rtmp://`, `blob:`, `data:`), `asset:`
/// paths, `file://` URIs, and local OS file paths without requiring
/// unconditional `dart:io` imports.
DataSource createVideoDataSource(String source) {
  final portable = tryCreatePortableVideoDataSource(source);
  if (portable != null) return portable;

  final Uri fileUri;
  if (source.toLowerCase().startsWith('file://')) {
    final parsed = Uri.tryParse(source);
    if (parsed == null) {
      throw const FormatException('Invalid file URI');
    }
    // Validate round-trip to local filesystem path before accepting.
    final resolvedPath = parsed.toFilePath();
    if (resolvedPath.isEmpty || resolvedPath.contains('\x00')) {
      throw const FormatException('Invalid local file path');
    }
    fileUri = parsed;
  } else {
    if (source.isEmpty || source.contains('\x00')) {
      throw const FormatException('Invalid local file path');
    }
    fileUri = Uri.file(source);
  }
  return DataSource(sourceType: DataSourceType.file, uri: fileUri.toString());
}
