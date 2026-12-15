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

import 'dart:ffi' as ffi;
import 'dart:io' show Platform;
import 'dart:ui' show Offset, Rect;

import 'package:ffi/ffi.dart';

import 'bui_pointer_lock_delegate.dart';

BuiPointerLockDelegate? _cachedPlatformDelegate;

/// Pure-Dart `dart:ffi` desktop cursor warper supporting:
/// - Windows (`user32.dll` `GetCursorPos` / `SetCursorPos` / `GetSystemMetrics`)
/// - macOS (`CoreGraphics.framework` `CGEventGetLocation` / `CGWarpMouseCursorPosition`)
/// - Linux X11 / XWayland (`libX11.so.6` `XQueryPointer` / `XWarpPointer`)
///
/// Security & memory guarantees:
/// - Automatically disabled when `FLUTTER_TEST` is set so unit/widget tests never
///   move the host machine's physical pointer.
/// - Every `DynamicLibrary.open` and symbol lookup is guarded by `try/catch`.
/// - Caches a single process-wide delegate instance so repeated `BuiScope`
///   mounts never leak native X11 `Display*` handles.
/// - Temporary C structs use `package:ffi`'s scoped `using((arena) => ...)` for
///   deterministic native memory deallocation.
/// - All coordinates are validated finite and clamped to `[-32768, 32767]`.
BuiPointerLockDelegate createPlatformPointerLockDelegate() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return const BuiFallbackPointerLockDelegate();
  }
  final cached = _cachedPlatformDelegate;
  if (cached != null) return cached;

  BuiPointerLockDelegate resolved = const BuiFallbackPointerLockDelegate();
  try {
    if (Platform.isWindows) {
      resolved = _Win32PointerLockDelegate.tryCreate() ?? resolved;
    } else if (Platform.isMacOS) {
      resolved = _MacOsPointerLockDelegate.tryCreate() ?? resolved;
    } else if (Platform.isLinux) {
      resolved = _LinuxX11PointerLockDelegate.tryCreate() ?? resolved;
    }
  } catch (_) {
    // Graceful fallback when native libraries are unavailable.
  }
  _cachedPlatformDelegate = resolved;
  return resolved;
}

int _clampCoord(double v) {
  if (!v.isFinite) return 0;
  return v.round().clamp(-32768, 32767);
}

// ---------------------------------------------------------------------------
// Windows (`user32.dll`)
// ---------------------------------------------------------------------------

final class _WinPoint extends ffi.Struct {
  @ffi.Int32()
  external int x;

  @ffi.Int32()
  external int y;
}

typedef _GetCursorPosNative = ffi.Int32 Function(ffi.Pointer<_WinPoint>);
typedef _GetCursorPosDart = int Function(ffi.Pointer<_WinPoint>);
typedef _SetCursorPosNative = ffi.Int32 Function(ffi.Int32, ffi.Int32);
typedef _SetCursorPosDart = int Function(int, int);
typedef _GetSystemMetricsNative = ffi.Int32 Function(ffi.Int32);
typedef _GetSystemMetricsDart = int Function(int);

class _Win32PointerLockDelegate extends BuiPointerLockDelegate {
  _Win32PointerLockDelegate._(
    this._getCursorPos,
    this._setCursorPos,
    this._getSystemMetrics,
  );

  final _GetCursorPosDart _getCursorPos;
  final _SetCursorPosDart _setCursorPos;
  final _GetSystemMetricsDart _getSystemMetrics;

  static _Win32PointerLockDelegate? tryCreate() {
    try {
      final lib = ffi.DynamicLibrary.open('user32.dll');
      final getPos = lib.lookupFunction<_GetCursorPosNative, _GetCursorPosDart>(
        'GetCursorPos',
      );
      final setPos = lib.lookupFunction<_SetCursorPosNative, _SetCursorPosDart>(
        'SetCursorPos',
      );
      final getMetrics = lib
          .lookupFunction<_GetSystemMetricsNative, _GetSystemMetricsDart>(
            'GetSystemMetrics',
          );
      return _Win32PointerLockDelegate._(getPos, setPos, getMetrics);
    } catch (_) {
      return null;
    }
  }

  @override
  bool get isHardwareWarpSupported => true;

  @override
  Offset? queryScreenCursor() {
    return using((arena) {
      final pt = arena<_WinPoint>();
      if (_getCursorPos(pt) == 0) return null;
      return Offset(pt.ref.x.toDouble(), pt.ref.y.toDouble());
    });
  }

  @override
  Rect? queryScreenBounds(Offset screenPoint) {
    // Virtual screen metrics: SM_XVIRTUALSCREEN=76, SM_YVIRTUALSCREEN=77,
    // SM_CXVIRTUALSCREEN=78, SM_CYVIRTUALSCREEN=79.
    final x = _getSystemMetrics(76).toDouble();
    final y = _getSystemMetrics(77).toDouble();
    final w = _getSystemMetrics(78).toDouble();
    final h = _getSystemMetrics(79).toDouble();
    if (w <= 0 || h <= 0) return null;
    return Rect.fromLTWH(x, y, w, h);
  }

  @override
  bool warpScreenCursor(Offset screenPoint) {
    if (!screenPoint.dx.isFinite || !screenPoint.dy.isFinite) return false;
    return _setCursorPos(
          _clampCoord(screenPoint.dx),
          _clampCoord(screenPoint.dy),
        ) !=
        0;
  }
}

// ---------------------------------------------------------------------------
// macOS (`CoreGraphics.framework` + `CoreFoundation.framework`)
// ---------------------------------------------------------------------------

final class _CGPoint extends ffi.Struct {
  @ffi.Double()
  external double x;

  @ffi.Double()
  external double y;
}

typedef _CGEventCreateNative =
    ffi.Pointer<ffi.Void> Function(ffi.Pointer<ffi.Void>);
typedef _CGEventCreateDart =
    ffi.Pointer<ffi.Void> Function(ffi.Pointer<ffi.Void>);
typedef _CGEventGetLocationNative = _CGPoint Function(ffi.Pointer<ffi.Void>);
typedef _CGEventGetLocationDart = _CGPoint Function(ffi.Pointer<ffi.Void>);
typedef _CFReleaseNative = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _CFReleaseDart = void Function(ffi.Pointer<ffi.Void>);
typedef _CGWarpNative = ffi.Int32 Function(_CGPoint);
typedef _CGWarpDart = int Function(_CGPoint);
typedef _CGAssocNative = ffi.Int32 Function(ffi.Int32);
typedef _CGAssocDart = int Function(int);
typedef _CGMainDisplayNative = ffi.Uint32 Function();
typedef _CGMainDisplayDart = int Function();
typedef _CGDisplayDimNative = ffi.Size Function(ffi.Uint32);
typedef _CGDisplayDimDart = int Function(int);

class _MacOsPointerLockDelegate extends BuiPointerLockDelegate {
  _MacOsPointerLockDelegate._({
    required this.eventCreate,
    required this.eventGetLocation,
    required this.cfRelease,
    required this.warpCursor,
    required this.associateMouse,
    required this.mainDisplayId,
    required this.displayWide,
    required this.displayHigh,
  });

  final _CGEventCreateDart eventCreate;
  final _CGEventGetLocationDart eventGetLocation;
  final _CFReleaseDart cfRelease;
  final _CGWarpDart warpCursor;
  final _CGAssocDart associateMouse;
  final _CGMainDisplayDart mainDisplayId;
  final _CGDisplayDimDart displayWide;
  final _CGDisplayDimDart displayHigh;

  static _MacOsPointerLockDelegate? tryCreate() {
    try {
      final cg = ffi.DynamicLibrary.open(
        '/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics',
      );
      final cf = ffi.DynamicLibrary.open(
        '/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation',
      );
      return _MacOsPointerLockDelegate._(
        eventCreate: cg
            .lookupFunction<_CGEventCreateNative, _CGEventCreateDart>(
              'CGEventCreate',
            ),
        eventGetLocation: cg
            .lookupFunction<_CGEventGetLocationNative, _CGEventGetLocationDart>(
              'CGEventGetLocation',
            ),
        cfRelease: cf.lookupFunction<_CFReleaseNative, _CFReleaseDart>(
          'CFRelease',
        ),
        warpCursor: cg.lookupFunction<_CGWarpNative, _CGWarpDart>(
          'CGWarpMouseCursorPosition',
        ),
        associateMouse: cg.lookupFunction<_CGAssocNative, _CGAssocDart>(
          'CGAssociateMouseAndMouseCursorPosition',
        ),
        mainDisplayId: cg
            .lookupFunction<_CGMainDisplayNative, _CGMainDisplayDart>(
              'CGMainDisplayID',
            ),
        displayWide: cg.lookupFunction<_CGDisplayDimNative, _CGDisplayDimDart>(
          'CGDisplayPixelsWide',
        ),
        displayHigh: cg.lookupFunction<_CGDisplayDimNative, _CGDisplayDimDart>(
          'CGDisplayPixelsHigh',
        ),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool get isHardwareWarpSupported => true;

  @override
  Offset? queryScreenCursor() {
    final ev = eventCreate(ffi.nullptr);
    if (ev == ffi.nullptr) return null;
    try {
      final pt = eventGetLocation(ev);
      return Offset(pt.x, pt.y);
    } finally {
      cfRelease(ev);
    }
  }

  @override
  Rect? queryScreenBounds(Offset screenPoint) {
    final id = mainDisplayId();
    final w = displayWide(id).toDouble();
    final h = displayHigh(id).toDouble();
    if (w <= 0 || h <= 0) return null;
    return Rect.fromLTWH(0, 0, w, h);
  }

  @override
  bool warpScreenCursor(Offset screenPoint) {
    if (!screenPoint.dx.isFinite || !screenPoint.dy.isFinite) return false;
    return using((arena) {
      final pt = arena<_CGPoint>();
      pt.ref.x = _clampCoord(screenPoint.dx).toDouble();
      pt.ref.y = _clampCoord(screenPoint.dy).toDouble();
      final err = warpCursor(pt.ref);
      // Re-associate mouse deltas immediately so macOS doesn't freeze deltas for 250ms
      // (matches `kit_window_cocoa.m`).
      associateMouse(1);
      return err == 0;
    });
  }
}

// ---------------------------------------------------------------------------
// Linux X11 (`libX11.so.6`)
// ---------------------------------------------------------------------------

typedef _XOpenDisplayNative = ffi.Pointer<ffi.Void> Function(ffi.Pointer<Utf8>);
typedef _XOpenDisplayDart = ffi.Pointer<ffi.Void> Function(ffi.Pointer<Utf8>);
typedef _XCloseDisplayNative = ffi.Int32 Function(ffi.Pointer<ffi.Void>);
typedef _XCloseDisplayDart = int Function(ffi.Pointer<ffi.Void>);
typedef _XDefaultRootWindowNative =
    ffi.UnsignedLong Function(ffi.Pointer<ffi.Void>);
typedef _XDefaultRootWindowDart = int Function(ffi.Pointer<ffi.Void>);
typedef _XDefaultScreenNative = ffi.Int32 Function(ffi.Pointer<ffi.Void>);
typedef _XDefaultScreenDart = int Function(ffi.Pointer<ffi.Void>);
typedef _XDisplayDimNative =
    ffi.Int32 Function(ffi.Pointer<ffi.Void>, ffi.Int32);
typedef _XDisplayDimDart = int Function(ffi.Pointer<ffi.Void>, int);
typedef _XQueryPointerNative =
    ffi.Int32 Function(
      ffi.Pointer<ffi.Void> display,
      ffi.UnsignedLong w,
      ffi.Pointer<ffi.UnsignedLong> rootReturn,
      ffi.Pointer<ffi.UnsignedLong> childReturn,
      ffi.Pointer<ffi.Int32> rootXReturn,
      ffi.Pointer<ffi.Int32> rootYReturn,
      ffi.Pointer<ffi.Int32> winXReturn,
      ffi.Pointer<ffi.Int32> winYReturn,
      ffi.Pointer<ffi.Uint32> maskReturn,
    );
typedef _XQueryPointerDart =
    int Function(
      ffi.Pointer<ffi.Void> display,
      int w,
      ffi.Pointer<ffi.UnsignedLong> rootReturn,
      ffi.Pointer<ffi.UnsignedLong> childReturn,
      ffi.Pointer<ffi.Int32> rootXReturn,
      ffi.Pointer<ffi.Int32> rootYReturn,
      ffi.Pointer<ffi.Int32> winXReturn,
      ffi.Pointer<ffi.Int32> winYReturn,
      ffi.Pointer<ffi.Uint32> maskReturn,
    );
typedef _XWarpPointerNative =
    ffi.Int32 Function(
      ffi.Pointer<ffi.Void> display,
      ffi.UnsignedLong srcW,
      ffi.UnsignedLong destW,
      ffi.Int32 srcX,
      ffi.Int32 srcY,
      ffi.Uint32 srcWidth,
      ffi.Uint32 srcHeight,
      ffi.Int32 destX,
      ffi.Int32 destY,
    );
typedef _XWarpPointerDart =
    int Function(
      ffi.Pointer<ffi.Void> display,
      int srcW,
      int destW,
      int srcX,
      int srcY,
      int srcWidth,
      int srcHeight,
      int destX,
      int destY,
    );
typedef _XFlushNative = ffi.Int32 Function(ffi.Pointer<ffi.Void>);
typedef _XFlushDart = int Function(ffi.Pointer<ffi.Void>);

class _LinuxX11PointerLockDelegate extends BuiPointerLockDelegate {
  _LinuxX11PointerLockDelegate._({
    required this.display,
    required this.rootWindow,
    required this.screenNum,
    required this.displayWidth,
    required this.displayHeight,
    required this.queryPointer,
    required this.warpPointer,
    required this.flush,
  });

  final ffi.Pointer<ffi.Void> display;
  final int rootWindow;
  final int screenNum;
  final _XDisplayDimDart displayWidth;
  final _XDisplayDimDart displayHeight;
  final _XQueryPointerDart queryPointer;
  final _XWarpPointerDart warpPointer;
  final _XFlushDart flush;

  static _LinuxX11PointerLockDelegate? tryCreate() {
    // Under pure Wayland, XWarpPointer does not move the compositor pointer;
    // gracefully fall back to hidden-cursor continuous delta scrubbing.
    final wayland = Platform.environment['WAYLAND_DISPLAY'];
    if (wayland != null && wayland.isNotEmpty) {
      return null;
    }
    final displayEnv = Platform.environment['DISPLAY'];
    if (displayEnv == null || displayEnv.isEmpty) {
      return null;
    }
    ffi.Pointer<ffi.Void> dpy = ffi.nullptr;
    _XCloseDisplayDart? closeDisplay;
    try {
      final x11 = ffi.DynamicLibrary.open('libX11.so.6');
      final openDisplay = x11
          .lookupFunction<_XOpenDisplayNative, _XOpenDisplayDart>(
            'XOpenDisplay',
          );
      closeDisplay = x11
          .lookupFunction<_XCloseDisplayNative, _XCloseDisplayDart>(
            'XCloseDisplay',
          );
      dpy = openDisplay(ffi.nullptr);
      if (dpy == ffi.nullptr) return null;

      final defaultRoot = x11
          .lookupFunction<_XDefaultRootWindowNative, _XDefaultRootWindowDart>(
            'XDefaultRootWindow',
          );
      final defaultScreen = x11
          .lookupFunction<_XDefaultScreenNative, _XDefaultScreenDart>(
            'XDefaultScreen',
          );
      return _LinuxX11PointerLockDelegate._(
        display: dpy,
        rootWindow: defaultRoot(dpy),
        screenNum: defaultScreen(dpy),
        displayWidth: x11.lookupFunction<_XDisplayDimNative, _XDisplayDimDart>(
          'XDisplayWidth',
        ),
        displayHeight: x11.lookupFunction<_XDisplayDimNative, _XDisplayDimDart>(
          'XDisplayHeight',
        ),
        queryPointer: x11
            .lookupFunction<_XQueryPointerNative, _XQueryPointerDart>(
              'XQueryPointer',
            ),
        warpPointer: x11.lookupFunction<_XWarpPointerNative, _XWarpPointerDart>(
          'XWarpPointer',
        ),
        flush: x11.lookupFunction<_XFlushNative, _XFlushDart>('XFlush'),
      );
    } catch (_) {
      if (dpy != ffi.nullptr && closeDisplay != null) {
        try {
          closeDisplay(dpy);
        } catch (_) {
          // Best-effort cleanup on symbol lookup failure.
        }
      }
      return null;
    }
  }

  @override
  bool get isHardwareWarpSupported => true;

  @override
  Offset? queryScreenCursor() {
    return using((arena) {
      final rootRet = arena<ffi.UnsignedLong>();
      final childRet = arena<ffi.UnsignedLong>();
      final rx = arena<ffi.Int32>();
      final ry = arena<ffi.Int32>();
      final wx = arena<ffi.Int32>();
      final wy = arena<ffi.Int32>();
      final mask = arena<ffi.Uint32>();
      final ok = queryPointer(
        display,
        rootWindow,
        rootRet,
        childRet,
        rx,
        ry,
        wx,
        wy,
        mask,
      );
      if (ok == 0) return null;
      return Offset(rx.value.toDouble(), ry.value.toDouble());
    });
  }

  @override
  Rect? queryScreenBounds(Offset screenPoint) {
    final w = displayWidth(display, screenNum).toDouble();
    final h = displayHeight(display, screenNum).toDouble();
    if (w <= 0 || h <= 0) return null;
    return Rect.fromLTWH(0, 0, w, h);
  }

  @override
  bool warpScreenCursor(Offset screenPoint) {
    if (!screenPoint.dx.isFinite || !screenPoint.dy.isFinite) return false;
    warpPointer(
      display,
      0,
      rootWindow,
      0,
      0,
      0,
      0,
      _clampCoord(screenPoint.dx),
      _clampCoord(screenPoint.dy),
    );
    flush(display);
    return true;
  }
}
