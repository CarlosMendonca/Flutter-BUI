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

import 'dart:math' as math;

import '../model/bui_layout_types.dart';

/// Spring physics and animation duration constants (`motion.rs`).
const double kBuiSpringStiffness = 210.0;
const double kBuiSpringDamping = 29.0;
const double kBuiSpringMaxStep = 0.032;
const double kBuiSpringEpsilon = 0.0001;

const double kBuiLayoutDurationMs = 460.0;
const double kBuiPickupDurationMs = 280.0;
const double kBuiAppearDurationMs = 220.0;
const double kBuiDockHideDurationMs = 300.0;
const double kBuiDockRestoreDurationMs = 380.0;

/// Quintic ease-out curve (`ease_out_quint` in `motion.rs`).
double easeOutQuint(double t) {
  final clamped = t.clamp(0.0, 1.0);
  final inv = 1.0 - clamped;
  return 1.0 - inv * inv * inv * inv * inv;
}

/// Evaluates a 1D cubic Bézier curve at horizontal coordinate [x]
/// (`cubic_bezier` in `motion.rs`).
double cubicBezier(double x1, double y1, double x2, double y2, double x) {
  if (x <= 0.0) {
    return 0.0;
  }
  if (x >= 1.0) {
    return 1.0;
  }
  double sample(double a, double b, double t) =>
      ((1.0 - 3.0 * b + 3.0 * a) * t + (3.0 * b - 6.0 * a)) * t * t +
      3.0 * a * t;

  var lo = 0.0;
  var hi = 1.0;
  var t = x;
  for (var i = 0; i < 24; i++) {
    final v = sample(x1, x2, t);
    if ((v - x).abs() < 1e-5) {
      break;
    }
    if (v < x) {
      lo = t;
    } else {
      hi = t;
    }
    t = (lo + hi) / 2.0;
  }
  return sample(y1, y2, t);
}

/// Standard dock/undock easing curve (`dock_ease` in `motion.rs`).
double dockEase(double t) => cubicBezier(0.2, 0.75, 0.2, 1.0, t);

/// Rubber-band resistance outside `[lo, hi]` bounded asymptotically by [limit]
/// (`rubber_band` in `motion.rs`).
double rubberBand(double x, double lo, double hi, double limit) {
  double band(double d) => (1.0 - 1.0 / (d * 0.5 / limit + 1.0)) * limit;
  if (x < lo) {
    return lo - band(lo - x);
  }
  if (x > hi) {
    return hi + band(x - hi);
  }
  return x;
}

/// Critically damped 4-channel rectangle spring used for smooth camera framing
/// (`RectSpring` in `motion.rs`).
class BuiRectSpring {
  BuiRectSpring(
    BuiPanelRect initial, {
    this.stiffness = kBuiSpringStiffness,
    this.damping = kBuiSpringDamping,
  }) : value = initial,
       target = initial,
       velocity = BuiPanelRect.zero;

  final double stiffness;
  final double damping;

  BuiPanelRect value;
  BuiPanelRect target;
  BuiPanelRect velocity;

  bool get isMoving =>
      !value.approxEquals(target, 1e-9) ||
      !velocity.approxEquals(BuiPanelRect.zero, 1e-9);

  /// Advances the spring by [dtSeconds]. Returns `true` while still in motion.
  bool step(double dtSeconds) {
    final dt = dtSeconds > 0.0 ? math.min(dtSeconds, kBuiSpringMaxStep) : 0.016;

    (double, double, double) advance(double v, double t, double vel) {
      final nextVel = vel + ((t - v) * stiffness - vel * damping) * dt;
      final nextVal = v + nextVel * dt;
      final err = (t - nextVal).abs() + nextVel.abs() * 0.1;
      return (nextVal, nextVel, err);
    }

    final (nx, vx, ex) = advance(value.x, target.x, velocity.x);
    final (ny, vy, ey) = advance(value.y, target.y, velocity.y);
    final (nw, vw, ew) = advance(value.w, target.w, velocity.w);
    final (nh, vh, eh) = advance(value.h, target.h, velocity.h);

    value = BuiPanelRect(x: nx, y: ny, w: nw, h: nh);
    velocity = BuiPanelRect(x: vx, y: vy, w: vw, h: vh);

    if (ex + ey + ew + eh <= kBuiSpringEpsilon) {
      finish();
      return false;
    }
    return true;
  }

  void finish() {
    value = target;
    velocity = BuiPanelRect.zero;
  }

  void jump(BuiPanelRect rect) {
    target = rect;
    finish();
  }
}

/// Interpolates panel rectangles from a previous snapshot to new layout
/// targets (`LayoutTween` in `motion.rs`).
class BuiLayoutTween {
  final Map<String, BuiPanelRect> _from = <String, BuiPanelRect>{};
  double _startMs = 0.0;
  double _progress = 1.0;

  bool get isActive => _progress < 1.0;
  double get progress => _progress;

  void begin(Map<String, BuiPanelRect> from, double nowMs) {
    _from
      ..clear()
      ..addAll(from);
    _startMs = nowMs;
    _progress = _from.isEmpty ? 1.0 : 0.0;
  }

  bool step(double nowMs, {double durationMs = kBuiLayoutDurationMs}) {
    final elapsed = durationMs > 0.0 ? (nowMs - _startMs) / durationMs : 1.0;
    _progress = easeOutQuint(elapsed);
    if (elapsed >= 1.0) {
      stop();
    }
    return _progress < 1.0;
  }

  void stop() {
    _progress = 1.0;
    _from.clear();
  }

  BuiPanelRect apply(String id, BuiPanelRect target) {
    final start = _from[id];
    if (start != null && _progress < 1.0) {
      return start.lerp(target, _progress);
    }
    return target;
  }
}
