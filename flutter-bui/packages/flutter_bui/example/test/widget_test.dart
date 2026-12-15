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
import 'package:flutter_bui_example/gallery_shell.dart';
import 'package:flutter_bui_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BuiGalleryApp registers and renders all 18 BUI example apps', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    expect(kBuiAllExamples.length, 18);

    // Mount the unified gallery shell first.
    await tester.pumpWidget(BuiGalleryApp(examples: kBuiAllExamples));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);

    // Also mount each of the 18 recreated apps inside BuiApp to verify zero
    // layout/paint/lifecycle exceptions across the entire catalog.
    for (final entry in kBuiAllExamples) {
      await tester.pumpWidget(
        BuiApp(
          key: ValueKey<String>(entry.id),
          title: entry.title,
          home: Builder(builder: entry.builder),
        ),
      );
      await tester.pump(const Duration(milliseconds: 32));
      expect(
        tester.takeException(),
        isNull,
        reason: 'Example "${entry.id}" (${entry.title}) threw an exception',
      );
    }

    // Unmount cleanly so controllers dispose before test exit.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
