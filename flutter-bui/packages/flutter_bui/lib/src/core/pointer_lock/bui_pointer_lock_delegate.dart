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

import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';

import 'bui_pointer_lock_stub.dart'
    if (dart.library.io) 'bui_pointer_lock_io.dart'
    as platform_impl;

/// Pluggable OS cursor query & warp interface (`BKHost.warp` in `BUI_kit.h`).
///
/// Used by `BuiNumberField` (infinite screen-edge wrap + release restore) and
/// `BuiNumberSlider` (`USE_CONT_MOUSE_CORRECT` release warp-to-value).
abstract class BuiPointerLockDelegate {
  const BuiPointerLockDelegate();

  /// Creates the default platform delegate (`dart:ffi` on Win32 / macOS / Linux X11,
  /// or graceful fallback on Wayland / Web / Mobile / `flutter test`).
  factory BuiPointerLockDelegate.platformDefault() =>
      platform_impl.createPlatformPointerLockDelegate();

  /// Whether OS-level cursor querying and warping are supported in this session.
  bool get isHardwareWarpSupported;

  /// Queries the current OS screen-space cursor position, or `null` if unavailable.
  Offset? queryScreenCursor();

  /// Queries the usable monitor bounds containing [screenPoint], or `null`.
  Rect? queryScreenBounds(Offset screenPoint);

  /// Warps the OS cursor to [screenPoint] (clamped to finite 32-bit coordinates).
  bool warpScreenCursor(Offset screenPoint);
}

/// Safe no-op delegate used on Web, Wayland, Mobile, and headless environments.
class BuiFallbackPointerLockDelegate extends BuiPointerLockDelegate {
  const BuiFallbackPointerLockDelegate();

  @override
  bool get isHardwareWarpSupported => false;

  @override
  Offset? queryScreenCursor() => null;

  @override
  Rect? queryScreenBounds(Offset screenPoint) => null;

  @override
  bool warpScreenCursor(Offset screenPoint) => false;
}

/// Deterministic mock delegate for unit & widget tests verifying exact edge-wrap
/// and slider release-warp (`USE_CONT_MOUSE_CORRECT`) coordinates without moving
/// the developer's physical OS cursor.
class BuiRecordingPointerLockDelegate extends BuiPointerLockDelegate {
  BuiRecordingPointerLockDelegate({
    this.screenBounds = const Rect.fromLTWH(0, 0, 1920, 1080),
    Offset initialCursor = const Offset(500, 500),
    this.windowOriginOnScreen = Offset.zero,
  }) : _cursor = initialCursor;

  final Rect screenBounds;
  final Offset windowOriginOnScreen;
  Offset _cursor;
  final List<Offset> warpHistory = <Offset>[];

  Offset get currentCursor => _cursor;

  void syncWithWindowPointer(Offset windowPos) {
    _cursor = windowPos + windowOriginOnScreen;
  }

  @override
  bool get isHardwareWarpSupported => true;

  @override
  Offset? queryScreenCursor() => _cursor;

  @override
  Rect? queryScreenBounds(Offset screenPoint) => screenBounds;

  @override
  bool warpScreenCursor(Offset screenPoint) {
    if (!screenPoint.dx.isFinite || !screenPoint.dy.isFinite) return false;
    final clamped = Offset(
      screenPoint.dx.clamp(-32768.0, 32767.0),
      screenPoint.dy.clamp(-32768.0, 32767.0),
    );
    _cursor = clamped;
    warpHistory.add(clamped);
    return true;
  }
}

/// Stateful continuous-grab session tracking window-to-screen offset, edge
/// wrapping jumps, and release cursor restoration.
class BuiContinuousGrabSession {
  BuiContinuousGrabSession({
    required this.delegate,
    required this.pressWindowPosition,
    this.wrapHorizontal = true,
    this.wrapVertical = false,
  }) {
    _lastWindowPos = pressWindowPosition;
    if (delegate.isHardwareWarpSupported) {
      final osPos = delegate.queryScreenCursor();
      if (osPos != null) {
        _windowToScreenOffset = osPos - pressWindowPosition;
        _screenBounds = delegate.queryScreenBounds(osPos);
      }
    }
  }

  final BuiPointerLockDelegate delegate;
  final Offset pressWindowPosition;
  final bool wrapHorizontal;
  final bool wrapVertical;

  static const double _edgeMargin = 12.0;

  Offset? _windowToScreenOffset;
  Rect? _screenBounds;
  late Offset _lastWindowPos;
  Offset _pendingWarpCompensation = Offset.zero;

  bool get hasHardwareWarp =>
      _windowToScreenOffset != null && _screenBounds != null;

  /// Processes a new window-space pointer position, returning the logical
  /// continuous delta (automatically discounting synthetic edge-wrap jumps!).
  Offset consumeMove(Offset newWindowPosition) {
    var rawDelta = newWindowPosition - _lastWindowPos;
    _lastWindowPos = newWindowPosition;

    if (_pendingWarpCompensation != Offset.zero) {
      // Check if this event reflects the OS warp jump.
      final expectedJump = _pendingWarpCompensation;
      if ((rawDelta.dx - expectedJump.dx).abs() < expectedJump.dx.abs() * 0.6 ||
          (rawDelta.dy - expectedJump.dy).abs() < expectedJump.dy.abs() * 0.6) {
        rawDelta -= expectedJump;
        _pendingWarpCompensation = Offset.zero;
      }
    }

    if (hasHardwareWarp) {
      final bounds = _screenBounds!;
      final screenPos = newWindowPosition + _windowToScreenOffset!;
      var targetX = screenPos.dx;
      var targetY = screenPos.dy;
      var warped = false;

      if (wrapHorizontal && bounds.width > _edgeMargin * 4) {
        if (screenPos.dx <= bounds.left + _edgeMargin && rawDelta.dx < 0) {
          targetX = bounds.right - _edgeMargin * 2;
          warped = true;
        } else if (screenPos.dx >= bounds.right - _edgeMargin &&
            rawDelta.dx > 0) {
          targetX = bounds.left + _edgeMargin * 2;
          warped = true;
        }
      }

      if (wrapVertical && bounds.height > _edgeMargin * 4) {
        if (screenPos.dy <= bounds.top + _edgeMargin && rawDelta.dy < 0) {
          targetY = bounds.bottom - _edgeMargin * 2;
          warped = true;
        } else if (screenPos.dy >= bounds.bottom - _edgeMargin &&
            rawDelta.dy > 0) {
          targetY = bounds.top + _edgeMargin * 2;
          warped = true;
        }
      }

      if (warped) {
        final targetScreen = Offset(targetX, targetY);
        if (delegate.warpScreenCursor(targetScreen)) {
          _pendingWarpCompensation += targetScreen - screenPos;
        }
      }
    }

    return rawDelta;
  }

  /// Ends the grab session and optionally warps the OS cursor to
  /// [releaseWindowPosition] (e.g., `pressWindowPosition` for `NumberField`, or
  /// the new slider fill X for `NumberSlider`).
  void end({Offset? releaseWindowPosition}) {
    if (_windowToScreenOffset != null && releaseWindowPosition != null) {
      final targetScreen = releaseWindowPosition + _windowToScreenOffset!;
      delegate.warpScreenCursor(targetScreen);
    }
  }

  @visibleForTesting
  Offset? get debugWindowToScreenOffset => _windowToScreenOffset;
}
