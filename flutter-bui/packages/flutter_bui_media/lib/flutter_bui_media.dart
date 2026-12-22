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

/// Optional hardware-accelerated video playback and native OS file-dialog
/// companion package for `flutter_bui`.
///
/// Exports [BuiVideoPlayerController] (driving `VideoPlayerPlatform.instance`
/// across official federated backends plus optional desktop backends when
/// `video_player_win` or `video_player_linux` is added to an application's
/// `pubspec.yaml`, with automatic `BuiProceduralVideoController` fallback)
/// alongside [BuiNativeFileDialog] and [BuiFileTypeGroup].
library;

export 'src/bui_native_file_dialog.dart'
    show BuiFileTypeGroup, BuiNativeFileDialog;
export 'src/bui_video_player_controller.dart' show BuiVideoPlayerController;
