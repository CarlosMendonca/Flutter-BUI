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
import 'package:flutter_bui_media_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'BuiMediaExampleApp renders BuiVideo, native dialog presets, and themes cleanly',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(const BuiMediaExampleApp());
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(BuiVideo), findsOneWidget);
        expect(find.byType(BuiPanel), findsNWidgets(3));
        expect(find.textContaining('video_player'), findsWidgets);
        expect(find.textContaining('media_kit'), findsNothing);
        expect(find.textContaining('libmpv'), findsNothing);
        expect(find.bySemanticsLabel('Open Video...'), findsOneWidget);
        expect(find.bySemanticsLabel('Select Folder...'), findsOneWidget);
        expect(find.bySemanticsLabel('Save Render...'), findsOneWidget);
        expect(find.bySemanticsLabel('Blender (.blend)'), findsOneWidget);
        expect(find.bySemanticsLabel('Load URL'), findsOneWidget);
        expect(find.bySemanticsLabel('1.5x'), findsOneWidget);
        expect(find.text('Error Code'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const BuiMediaExampleApp(initialIsDark: false));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(BuiVideo), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      } finally {
        semantics.dispose();
      }
    },
  );
}
