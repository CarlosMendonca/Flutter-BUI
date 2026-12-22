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

/// Parsed kind of media source accepted by `BuiVideoPlayerController.open`.
enum BuiVideoSourceKind {
  /// Network or streaming URI (`http://`, `https://`, `rtsp://`, `rtmp://`,
  /// `blob:`, `data:`).
  network,

  /// Bundled Flutter asset (`asset:...`).
  asset,

  /// Local filesystem path or `file://` URI (only supported with `dart:io`).
  file,
}

/// Classifies a sanitized media [source] string without touching `dart:io`.
BuiVideoSourceKind classifyVideoSource(String source) {
  final lower = source.toLowerCase();
  if (lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.startsWith('rtsp://') ||
      lower.startsWith('rtmp://') ||
      lower.startsWith('blob:') ||
      lower.startsWith('data:')) {
    return BuiVideoSourceKind.network;
  }
  if (lower.startsWith('asset:')) {
    return BuiVideoSourceKind.asset;
  }
  return BuiVideoSourceKind.file;
}

/// Strips the `asset:` URI scheme prefix from an asset media source.
String stripAssetPrefix(String source) {
  var path = source.substring('asset:'.length).trim();
  while (path.startsWith('/')) {
    path = path.substring(1);
  }
  return path;
}

/// Creates a [DataSource] for a [BuiVideoSourceKind.network] or
/// [BuiVideoSourceKind.asset] media [source], or returns `null` when [source]
/// is classified as [BuiVideoSourceKind.file].
DataSource? tryCreatePortableVideoDataSource(String source) {
  switch (classifyVideoSource(source)) {
    case BuiVideoSourceKind.network:
      final uri = Uri.tryParse(source);
      if (uri == null) {
        throw const FormatException('Invalid media URI');
      }
      return DataSource(
        sourceType: DataSourceType.network,
        uri: uri.toString(),
      );
    case BuiVideoSourceKind.asset:
      final assetPath = stripAssetPrefix(source);
      if (assetPath.isEmpty) {
        throw const FormatException('Invalid asset media path');
      }
      return DataSource(sourceType: DataSourceType.asset, asset: assetPath);
    case BuiVideoSourceKind.file:
      return null;
  }
}

/// Web / Wasm stub factory that constructs a [DataSource] for network
/// (`http://`, `https://`, `rtsp://`, `rtmp://`, `blob:`, `data:`) and
/// `asset:` sources without importing `dart:io`.
DataSource createVideoDataSource(String source) {
  final portable = tryCreatePortableVideoDataSource(source);
  if (portable != null) return portable;
  throw UnsupportedError(
    'Local file playback is not supported on Web/Wasm runtimes.',
  );
}
