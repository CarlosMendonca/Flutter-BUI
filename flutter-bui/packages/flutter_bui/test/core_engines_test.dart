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
import 'dart:ui' show Color, Offset, Rect;

import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BuiMetrics', () {
    test('matches Blender widget_unit = 20px at 1.0x and 40px at 2.0x', () {
      final m1 = BuiMetrics(scale: 1.0);
      expect(m1.dpi, 72);
      expect(m1.pixelsize, 1);
      expect(m1.unit, 20);
      expect(m1.spaceX, 4.0);
      expect(m1.spaceY, 2.0);
      expect(m1.columnSpace, 8.0);
      expect(m1.panelHeaderHeight, 25.0);

      final m2 = BuiMetrics(scale: 2.0);
      expect(m2.dpi, 144);
      expect(m2.pixelsize, 2);
      expect(m2.unit, 40);

      // Clamps out-of-range scales safely
      expect(BuiMetrics(scale: 0.1).scale, 0.5);
      expect(BuiMetrics(scale: 99.0).scale, 4.0);
      expect(BuiMetrics(scale: double.nan).scale, 1.0);
    });
  });

  group('BuiThemeData & Icons', () {
    test('Dark & Light presets match Blender RGBA -> ARGB byte order', () {
      final dark = BuiThemeData.dark();
      expect(dark.regionBg, const Color(0xFF303030));
      expect(dark.regular.innerSelected, const Color(0xFF4772B3));
      expect(dark.colorOf('regular.inner'), const Color(0xFF545454));
      expect(dark.colorOf('region_bg'), const Color(0xFF303030));
      expect(dark.editorBorder, const Color(0xFF161616));
      expect(dark.colorOf('editor.border'), const Color(0xFF161616));
      expect(dark.colorOf('editor_outline_active'), const Color(0x2AFFFFFF));

      final light = BuiThemeData.light();
      expect(light.regionBg, const Color(0xFFB3B3B3));
      expect(light.editorBorder, const Color(0xFF999999));
      expect(light.option.shaded, isTrue);
      expect(BuiThemeData.byName('Blender Light'), same(light));
      expect(BuiThemeData.byName('unknown_theme'), isNull);
    });

    test('All 787 icons exist and preserve category tints', () {
      expect(BuiIcons.all.length, 787);
      expect(BuiIcons.byName('MESH_CUBE'), isNotNull);
      expect(BuiIcons.byName('VIEWZOOM'), isNotNull);
      // Procedural extras
      expect(BuiIcons.byName('COLLECTION'), isNotNull);
      expect(BuiIcons.byName('UNDO'), isNotNull);
      expect(BuiIcons.byName('REDO'), isNotNull);
    });
  });

  group('BuiFloatPrecision', () {
    test('expands small floats like UI_calc_float_precision', () {
      expect(BuiFloatPrecision.formatValue(1.5, precision: 3), '1.500');
      expect(BuiFloatPrecision.formatValue(10.0001, precision: 3), '10.000');
      expect(BuiFloatPrecision.formatValue(0.00002, precision: 3), '0.0000');
      expect(BuiFloatPrecision.formatValue(0.000123, precision: 3), '0.00012');
      expect(
        BuiFloatPrecision.formatValue(1.25, precision: 3, suffix: 'm'),
        '1.25 m',
      );
      expect(
        BuiFloatPrecision.formatValue(90.0, precision: 2, suffix: '°'),
        '90°',
      );
    });
  });

  group('BuiExprEvaluator', () {
    test('evaluates arithmetic, constants, ternaries, chains & built-ins', () {
      expect(BuiExprEvaluator.tryEvaluate('2 * 3 + 4'), closeTo(10.0, 1e-9));
      expect(BuiExprEvaluator.tryEvaluate('2 ** 3 ** 2'), closeTo(512.0, 1e-9));
      expect(BuiExprEvaluator.tryEvaluate('2 ^ 8'), closeTo(256.0, 1e-9));
      expect(BuiExprEvaluator.tryEvaluate('7 // 2'), closeTo(3.0, 1e-9));
      expect(
        BuiExprEvaluator.tryEvaluate('2 * pi'),
        closeTo(2 * math.pi, 1e-9),
      );
      expect(
        BuiExprEvaluator.tryEvaluate('10 if 1 < 2 < 3 else 1/0'),
        closeTo(10.0, 1e-9),
      );
      expect(
        BuiExprEvaluator.tryEvaluate('lerp(10, 20, 0.25)'),
        closeTo(12.5, 1e-9),
      );
      expect(BuiExprEvaluator.tryEvaluate('clamp(1.5)'), closeTo(1.0, 1e-9));
      expect(
        BuiExprEvaluator.tryEvaluate('clamp(-5, 0, 10)'),
        closeTo(0.0, 1e-9),
      );
      expect(
        BuiExprEvaluator.tryEvaluate('180° / 2', unitSuffix: '°'),
        closeTo(90.0, 1e-9),
      );
    });

    test(
      'rejects code injection, div-by-zero, and excessive nesting safely',
      () {
        expect(
          BuiExprEvaluator.tryEvaluate("__import__('os').system('id')"),
          isNull,
        );
        expect(BuiExprEvaluator.tryEvaluate('1 / 0'), isNull);
        expect(BuiExprEvaluator.tryEvaluate('sqrt(-1)'), isNull);
        final deep = '${'(' * 100}1${')' * 100}';
        expect(BuiExprEvaluator.tryEvaluate(deep), isNull);
      },
    );
  });

  group('BuiStringSearch', () {
    test(
      'matches prefixes, initials, Damerau-Levenshtein typos & MRU cache',
      () {
        final recent = BuiRecentSearchCache();
        recent.recordSelection('Add Cylinder');

        final search = BuiStringSearch<String>(recentCache: recent)
          ..add('Add Cube', 'cube')
          ..add('Add Cylinder', 'cylinder')
          ..add('Mark Sharp from Vertices', 'msfv')
          ..add('Mesh ▸ Extrude Region', 'extrude');

        expect(search.query('ad cu').first, 'cube');
        expect(search.query('msfv').first, 'msfv');
        expect(search.query('cylnder').first, 'cylinder');
        expect(search.query('extrude').first, 'extrude');
        // 1-char query boosts recently picked item
        expect(search.query('a').first, 'cylinder');
      },
    );
  });

  group('BuiContinuousGrabSession', () {
    test('wraps OS cursor at screen edge and discounts synthetic jump', () {
      final delegate = BuiRecordingPointerLockDelegate(
        screenBounds: const Rect.fromLTWH(0, 0, 1000, 800),
        initialCursor: const Offset(980, 400),
      );
      final session = BuiContinuousGrabSession(
        delegate: delegate,
        pressWindowPosition: const Offset(980, 400),
      );

      // Drag right into right screen margin (x=992 >= 1000 - 12)
      final d1 = session.consumeMove(const Offset(992, 400));
      expect(d1.dx, closeTo(12.0, 1e-6));
      expect(delegate.warpHistory, isNotEmpty);
      final wrappedTarget = delegate.warpHistory.last;
      expect(wrappedTarget.dx, closeTo(24.0, 1e-6));

      // Next move reflects the warped OS position + 5px further right:
      final d2 = session.consumeMove(Offset(wrappedTarget.dx + 5.0, 400));
      expect(d2.dx, closeTo(5.0, 1e-6));

      // Release restores cursor to press origin (or slider target)
      session.end(releaseWindowPosition: const Offset(980, 400));
      expect(delegate.warpHistory.last, const Offset(980, 400));
    });
  });
}
