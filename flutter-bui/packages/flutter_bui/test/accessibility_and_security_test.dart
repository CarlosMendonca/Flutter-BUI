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

import 'dart:io';
import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bui/flutter_bui.dart';
import 'package:flutter_test/flutter_test.dart';

Set<String> _customActionLabels(SemanticsNode node) {
  final ids = node.getSemanticsData().customSemanticsActionIds;
  if (ids == null) return const <String>{};
  return <String>{
    for (final id in ids)
      if (CustomSemanticsAction.getAction(id)?.label case final String label)
        label,
  };
}

int _findCustomActionId(SemanticsNode node, String label) {
  final ids = node.getSemanticsData().customSemanticsActionIds ?? const <int>[];
  for (final id in ids) {
    final action = CustomSemanticsAction.getAction(id);
    if (action?.label == label) return id;
  }
  throw StateError('Missing CustomSemanticsAction "$label" on $node');
}

void _collectAllSemanticsStrings(SemanticsNode node, List<String> out) {
  final data = node.getSemanticsData();
  if (data.label.isNotEmpty) out.add(data.label);
  if (data.value.isNotEmpty) out.add(data.value);
  if (data.hint.isNotEmpty) out.add(data.hint);
  if (data.tooltip.isNotEmpty) out.add(data.tooltip);
  node.visitChildren((SemanticsNode child) {
    _collectAllSemanticsStrings(child, out);
    return true;
  });
}

SemanticsNode? _findSemanticsNodeWhere(
  SemanticsNode node,
  bool Function(SemanticsNode) predicate,
) {
  if (predicate(node)) return node;
  SemanticsNode? match;
  node.visitChildren((SemanticsNode child) {
    match = _findSemanticsNodeWhere(child, predicate);
    return match == null;
  });
  return match;
}

void main() {
  group('Accessibility (Semantics & Focus)', () {
    testWidgets(
      'Semantics roles, labels, values, checked/expanded states, and tap/scroll/custom actions on BUI controls',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        var buttonPressed = 0;
        var iconPressed = 0;
        var checked = true;
        var sliderVal = 0.6;
        var panelCollapsed = false;
        var stops = <BuiColorStop>[
          const BuiColorStop(position: 0.0, color: Color(0xFF000000)),
          const BuiColorStop(position: 1.0, color: Color(0xFFFFFFFF)),
        ];
        var nodes = <BuiGraphNode>[
          const BuiGraphNode(
            id: 'shader_1',
            title: 'Principled BSDF',
            nodeClass: BuiNodeClass.shader,
            position: Offset(20, 20),
            outputs: <BuiNodeSocket>[
              BuiNodeSocket(
                id: 'bsdf',
                name: 'BSDF',
                type: BuiSocketType.shader,
                isOutput: true,
              ),
            ],
          ),
        ];

        final treeItems = List<BuiTreeItem>.generate(
          12,
          (int i) => BuiTreeItem(
            id: 'obj_$i',
            label: 'MeshObject_$i',
            children: i == 0
                ? const <BuiTreeItem>[
                    BuiTreeItem(id: 'child_0', label: 'SubMesh_0'),
                  ]
                : const <BuiTreeItem>[],
          ),
        );

        final scrollController = ScrollController();
        addTearDown(scrollController.dispose);

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return BuiApp(
                animationsEnabled: false,
                home: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 480,
                    height: 380,
                    child: SingleChildScrollView(
                      controller: scrollController,
                      child: BuiColumn(
                        children: <Widget>[
                          BuiButton(
                            key: const ValueKey<String>('sem_btn'),
                            text: 'Render Image',
                            onPressed: () => setState(() => buttonPressed++),
                          ),
                          // Omit tooltip to verify automatic fallback to resolvedIcon.semanticLabel!
                          BuiIconButton(
                            key: const ValueKey<String>('sem_icon_btn'),
                            icon: BuiIcons.add,
                            onPressed: () => setState(() => iconPressed++),
                          ),
                          BuiCheckbox(
                            key: const ValueKey<String>('sem_chk'),
                            label: 'Cast Shadows',
                            value: checked,
                            onChanged: (bool v) => setState(() => checked = v),
                          ),
                          BuiNumberSlider(
                            key: const ValueKey<String>('sem_slider'),
                            label: 'Roughness',
                            min: -1.0,
                            max: 1.0,
                            value: sliderVal,
                            defaultValue: 0.25,
                            onChanged: (double v) =>
                                setState(() => sliderVal = v),
                          ),
                          BuiPanel(
                            key: const ValueKey<String>('sem_panel'),
                            title: 'Surface Properties',
                            collapsed: panelCollapsed,
                            onToggle: (bool next) {
                              setState(() => panelCollapsed = next);
                            },
                            children: const <Widget>[
                              BuiLabel(text: 'Panel Inner Content'),
                            ],
                          ),
                          SizedBox(
                            width: 320,
                            child: BuiTreeView(
                              key: const ValueKey<String>('sem_tree'),
                              roots: treeItems,
                              selectedId: 'obj_0',
                              rows: 3.0,
                            ),
                          ),
                          SizedBox(
                            width: 320,
                            child: BuiColorRamp(
                              key: const ValueKey<String>('sem_ramp'),
                              stops: stops,
                              onChanged: (List<BuiColorStop> next) {
                                setState(() => stops = next);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 400,
                            height: 220,
                            child: BuiNodeEditor(
                              key: const ValueKey<String>('sem_nodes'),
                              nodes: nodes,
                              initialPan: const Offset(20, 20),
                              onNodesChanged: (List<BuiGraphNode> next) {
                                setState(() => nodes = next);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pump();

        final semOwner =
            tester.binding.renderViews.first.owner!.semanticsOwner!;

        // 1. BuiButton
        final btnNode = tester.getSemantics(
          find.bySemanticsLabel('Render Image'),
        );
        expect(
          btnNode,
          matchesSemantics(
            label: 'Render Image',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        semOwner.performAction(btnNode.id, SemanticsAction.tap);
        await tester.pump();
        expect(buttonPressed, 1);

        // 2. BuiIconButton fallback to resolvedIcon.semanticLabel
        expect(BuiIcons.add.semanticLabel, isNotEmpty);
        final iconBtnNode = tester.getSemantics(
          find.bySemanticsLabel(BuiIcons.add.semanticLabel),
        );
        expect(
          iconBtnNode,
          matchesSemantics(
            label: BuiIcons.add.semanticLabel,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        semOwner.performAction(iconBtnNode.id, SemanticsAction.tap);
        await tester.pump();
        expect(iconPressed, 1);

        // 3. BuiCheckbox
        final chkNode = tester.getSemantics(
          find.bySemanticsLabel('Cast Shadows'),
        );
        final chkData = chkNode.getSemanticsData();
        expect(chkData.label, 'Cast Shadows');
        expect(chkData.flagsCollection.isChecked, CheckedState.isTrue);
        expect(chkData.flagsCollection.isEnabled, Tristate.isTrue);
        expect(chkData.hasAction(SemanticsAction.tap), isTrue);
        semOwner.performAction(chkNode.id, SemanticsAction.tap);
        await tester.pump();
        expect(checked, isFalse);

        // 4. BuiNumberSlider (slider role + increase/decrease + CustomSemanticsActions Reset/Negate)
        final sliderNode = tester.getSemantics(
          find.bySemanticsLabel('Roughness'),
        );
        final sliderData = sliderNode.getSemanticsData();
        expect(sliderData.label, 'Roughness');
        expect(sliderData.value, '0.600');
        expect(sliderData.flagsCollection.isSlider, isTrue);
        expect(sliderData.flagsCollection.isEnabled, Tristate.isTrue);
        expect(sliderData.hasAction(SemanticsAction.increase), isTrue);
        expect(sliderData.hasAction(SemanticsAction.decrease), isTrue);
        expect(sliderData.hasAction(SemanticsAction.tap), isTrue);
        expect(
          _customActionLabels(sliderNode),
          containsAll(<String>['Reset to default', 'Negate value']),
        );

        final negateId = _findCustomActionId(sliderNode, 'Negate value');
        semOwner.performAction(
          sliderNode.id,
          SemanticsAction.customAction,
          negateId,
        );
        await tester.pump();
        expect(sliderVal, closeTo(-0.6, 1e-6));

        final resetId = _findCustomActionId(sliderNode, 'Reset to default');
        semOwner.performAction(
          sliderNode.id,
          SemanticsAction.customAction,
          resetId,
        );
        await tester.pump();
        expect(sliderVal, closeTo(0.25, 1e-6));

        // 5. BuiPanel (header + expanded state + tap collapse/expand + CustomSemanticsAction)
        final panelHeaderNode = tester.getSemantics(
          find.bySemanticsLabel('Surface Properties'),
        );
        final panelData = panelHeaderNode.getSemanticsData();
        expect(panelData.label, 'Surface Properties');
        expect(panelData.flagsCollection.isHeader, isTrue);
        expect(panelData.flagsCollection.isExpanded, Tristate.isTrue);
        expect(panelData.flagsCollection.isEnabled, Tristate.isTrue);
        expect(panelData.hasAction(SemanticsAction.tap), isTrue);
        expect(
          _customActionLabels(panelHeaderNode),
          contains('Solo expand panel'),
        );
        semOwner.performAction(panelHeaderNode.id, SemanticsAction.tap);
        await tester.pump();
        expect(panelCollapsed, isTrue);

        // 6. Scroll semantics action + BuiTreeView (container + row selection + CustomSemanticsActions)
        final scrollNode = _findSemanticsNodeWhere(
          semOwner.rootSemanticsNode!,
          (SemanticsNode n) =>
              n.getSemanticsData().flagsCollection.hasImplicitScrolling,
        );
        expect(scrollNode, isNotNull);
        expect(
          scrollNode!.getSemanticsData().hasAction(SemanticsAction.scrollUp),
          isTrue,
        );
        final treeContainerNode = tester.getSemantics(
          find.bySemanticsLabel('Outliner Tree View'),
        );
        expect(
          treeContainerNode.getSemanticsData().label,
          'Outliner Tree View',
        );
        expect(
          treeContainerNode.getSemanticsData().flagsCollection.isEnabled,
          Tristate.isTrue,
        );
        final treeRowNode = tester.getSemantics(
          find.bySemanticsLabel('MeshObject_0'),
        );
        expect(
          treeRowNode.getSemanticsData().flagsCollection.isSelected,
          Tristate.isTrue,
        );
        expect(
          _customActionLabels(treeRowNode),
          containsAll(<String>[
            'Expand/Collapse',
            'Expand/Collapse All',
            'Toggle Hide in Viewport',
          ]),
        );

        // Perform semantic scrollUp to bring lower controls (BuiColorRamp, BuiNodeEditor) into view!
        semOwner.performAction(scrollNode.id, SemanticsAction.scrollUp);
        await tester.pumpAndSettle();
        expect(scrollController.offset, greaterThan(0.0));

        // 7. BuiColorRamp (container + CustomSemanticsActions Add/Delete stop)
        final rampNode = tester.getSemantics(
          find.bySemanticsLabel('Color Ramp'),
        );
        expect(
          _customActionLabels(rampNode),
          containsAll(<String>['Add color stop', 'Delete active stop']),
        );
        semOwner.performAction(
          rampNode.id,
          SemanticsAction.customAction,
          _findCustomActionId(rampNode, 'Add color stop'),
        );
        await tester.pump();
        expect(stops.length, 3);

        // 8. BuiNodeEditor (container + per-node CustomSemanticsActions)
        expect(find.bySemanticsLabel('Blender Node Editor'), findsOneWidget);
        final shaderNodeSem = tester.getSemantics(
          find.bySemanticsLabel('Principled BSDF (shader node)'),
        );
        expect(
          _customActionLabels(shaderNodeSem),
          containsAll(<String>[
            'Toggle collapse',
            'Toggle mute',
            'Delete node',
            'Start link from BSDF',
          ]),
        );
        semOwner.performAction(
          shaderNodeSem.id,
          SemanticsAction.customAction,
          _findCustomActionId(shaderNodeSem, 'Toggle mute'),
        );
        await tester.pump();
        expect(nodes.first.muted, isTrue);

        semantics.dispose();
      },
    );

    testWidgets(
      'BuiFocusMode.fullAccessible allows Tab traversal across controls while BuiDisabledScope excludes disabled subtrees',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(
          BuiApp(
            focusMode: BuiFocusMode.fullAccessible,
            animationsEnabled: false,
            home: Builder(
              builder: (BuildContext context) {
                return BuiColumn(
                  children: <Widget>[
                    BuiButton(
                      key: const ValueKey<String>('focus_btn_1'),
                      text: 'First Enabled',
                      onPressed: () {},
                    ),
                    BuiDisabledScope.wrap(
                      context: context,
                      enabled: false,
                      child: BuiColumn(
                        enabled: false,
                        children: <Widget>[
                          BuiButton(
                            key: const ValueKey<String>('disabled_btn'),
                            text: 'Disabled Secret Action',
                            onPressed: () {},
                          ),
                          BuiNumberSlider(
                            key: const ValueKey<String>('disabled_slider'),
                            label: 'Disabled Slider',
                            value: 0.5,
                            onChanged: (_) {},
                          ),
                        ],
                      ),
                    ),
                    BuiCheckbox(
                      key: const ValueKey<String>('focus_chk_2'),
                      label: 'Second Enabled',
                      value: false,
                      onChanged: (_) {},
                    ),
                    BuiNumberSlider(
                      key: const ValueKey<String>('focus_slider_3'),
                      label: 'Third Enabled',
                      value: 0.3,
                      onChanged: (_) {},
                    ),
                  ],
                );
              },
            ),
          ),
        );
        await tester.pump();

        bool hasDescendantFocus(Finder finder) {
          final element = tester.element(finder);
          var focused = false;
          void visit(Element el) {
            final widget = el.widget;
            if (widget is Focus && (widget.focusNode?.hasFocus ?? false)) {
              focused = true;
            }
            el.visitChildren(visit);
          }

          visit(element);
          return focused;
        }

        // Verify disabled scope marks semantics subtree as disabled.
        final disabledScopeSem = tester.getSemantics(
          find
              .ancestor(
                of: find.byKey(const ValueKey<String>('disabled_btn')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(
          disabledScopeSem.getSemanticsData().flagsCollection.isEnabled,
          isNot(Tristate.isTrue),
        );

        // Tab 1 -> First Enabled button
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(
          hasDescendantFocus(find.byKey(const ValueKey<String>('focus_btn_1'))),
          isTrue,
        );
        expect(
          hasDescendantFocus(
            find.byKey(const ValueKey<String>('disabled_btn')),
          ),
          isFalse,
        );

        // Tab 2 -> Skips disabled subtree completely and lands on Second Enabled checkbox!
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(
          hasDescendantFocus(
            find.byKey(const ValueKey<String>('disabled_btn')),
          ),
          isFalse,
        );
        expect(
          hasDescendantFocus(
            find.byKey(const ValueKey<String>('disabled_slider')),
          ),
          isFalse,
        );
        expect(
          hasDescendantFocus(find.byKey(const ValueKey<String>('focus_chk_2'))),
          isTrue,
        );

        // Tab 3 -> Lands on Third Enabled slider!
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(
          hasDescendantFocus(
            find.byKey(const ValueKey<String>('focus_slider_3')),
          ),
          isTrue,
        );

        semantics.dispose();
      },
    );
  });

  group('Security Verification', () {
    testWidgets(
      'BuiTextField(password: true) sets SemanticsFlag.isObscured, masks plaintext in semantics/display, and blocks hover Ctrl+C copy',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();

        String? copiedClipboardText = 'SENTINEL_CLIPBOARD';
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (
              MethodCall call,
            ) async {
              if (call.method == 'Clipboard.setData') {
                final args = call.arguments as Map<Object?, Object?>;
                copiedClipboardText = args['text'] as String?;
              } else if (call.method == 'Clipboard.getData') {
                return <String, Object?>{'text': copiedClipboardText};
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        const secret = 's3cr3t_token';
        late BuiScopeController capturedScope;

        await tester.pumpWidget(
          BuiApp(
            animationsEnabled: false,
            home: Builder(
              builder: (BuildContext context) {
                capturedScope = BuiScope.read(context);
                return Center(
                  child: SizedBox(
                    width: 240,
                    child: BuiTextField(
                      key: const ValueKey<String>('pwd_field'),
                      label: 'API Key',
                      password: true,
                      value: secret,
                      onChanged: (_) {},
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pump();

        final fieldFinder = find.byKey(const ValueKey<String>('pwd_field'));
        final semNode = tester.getSemantics(find.bySemanticsLabel('API Key'));

        // 1. Semantics has isObscured flag and masked bullet value.
        expect(semNode.getSemanticsData().flagsCollection.isObscured, isTrue);
        expect(semNode.getSemanticsData().flagsCollection.isTextField, isTrue);
        expect(semNode.getSemanticsData().label, 'API Key');
        expect(
          semNode.getSemanticsData().value,
          BuiTypography.maskPassword(secret),
        );

        // 2. Traverse ENTIRE semantics tree and verify 's3cr3t_token' never appears anywhere!
        final allSemanticsStrings = <String>[];
        final rootSem = tester
            .binding
            .renderViews
            .first
            .owner!
            .semanticsOwner!
            .rootSemanticsNode!;
        _collectAllSemanticsStrings(rootSem, allSemanticsStrings);
        for (final text in allSemanticsStrings) {
          expect(text, isNot(contains(secret)));
        }
        expect(find.textContaining(secret), findsNothing);

        // 3. Hover over password field and press Ctrl+C -> onHoverCopy returns null and never leaks secret!
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: tester.getCenter(fieldFinder));
        await tester.pump();
        await mouse.moveTo(tester.getCenter(fieldFinder));
        await tester.pump();

        expect(capturedScope.hoverRegistry.current, isNotNull);
        expect(capturedScope.hoverRegistry.current!.onHoverCopy(), isNull);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyC);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyC);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();

        expect(copiedClipboardText, 'SENTINEL_CLIPBOARD');
        expect(copiedClipboardText, isNot(contains(secret)));

        semantics.dispose();
      },
    );

    test(
      'BuiExprEvaluator rejects adversarial fuzzing vectors cleanly as null in < 5ms',
      () {
        // Warm up JIT once before microsecond timing assertions.
        expect(BuiExprEvaluator.tryEvaluate('2 + 2'), 4.0);

        final tokenBomb600 = List<String>.filled(301, '1').join(' + ');
        final nestedParens100 = '${'(' * 100}1${')' * 100}';

        final adversarialInputs = <String>[
          tokenBomb600,
          nestedParens100,
          '1 / 0',
          '0 / 0',
          '10 ** 10000',
          'factorial(1000)',
          "__import__('os').system('ls')",
          '1 + \x002',
          '1 ++ * / 2',
          '))((',
          '1e308 * 100',
        ];

        for (final payload in adversarialInputs) {
          final sw = Stopwatch()..start();
          final result = BuiExprEvaluator.tryEvaluate(payload);
          sw.stop();

          expect(
            result,
            isNull,
            reason: 'Expected null for adversarial input: $payload',
          );
          expect(
            sw.elapsedMicroseconds,
            lessThan(5000),
            reason:
                'Evaluation exceeded 5ms for payload length ${payload.length}',
          );
        }
      },
    );

    test(
      'BuiLocalFileSystemProvider enforces sandboxRoot boundary against null bytes and ../../etc/passwd traversal',
      () async {
        final sandboxDir = Directory.systemTemp.createTempSync('bui_sandbox_');
        addTearDown(() {
          if (sandboxDir.existsSync()) {
            sandboxDir.deleteSync(recursive: true);
          }
        });

        File('${sandboxDir.path}/scene.blend').writeAsStringSync('BLENDER');
        final fs = BuiLocalFileSystemProvider(sandboxRoot: sandboxDir.path);

        // Valid sandboxed read succeeds.
        final validEntries = await fs.listDirectory(sandboxDir.path);
        expect(
          validEntries.map((BuiFileEntry e) => e.name),
          contains('scene.blend'),
        );

        // Null-byte injection throws BuiFileSystemAccessException.
        await expectLater(
          () => fs.listDirectory('${sandboxDir.path}/sub\x00evil'),
          throwsA(isA<BuiFileSystemAccessException>()),
        );
        await expectLater(
          () => fs.listDirectory('scene.blend\x00/etc/passwd'),
          throwsA(isA<BuiFileSystemAccessException>()),
        );

        // Parent traversal outside sandboxRoot throws BuiFileSystemAccessException and never reads /etc/passwd.
        await expectLater(
          () => fs.listDirectory('${sandboxDir.path}/../../etc/passwd'),
          throwsA(isA<BuiFileSystemAccessException>()),
        );
        await expectLater(
          () => fs.listDirectory('${sandboxDir.path}/../../etc'),
          throwsA(isA<BuiFileSystemAccessException>()),
        );
        expect(
          await fs.fileExists('${sandboxDir.path}/../../etc/passwd'),
          isFalse,
        );
        expect(await fs.fileExists('/etc/passwd'), isFalse);
        expect(await fs.directoryExists('/etc'), isFalse);
      },
    );

    test(
      'BuiLocalFileSystemProvider blocks symlink sandbox escapes via OS realpath resolution',
      () async {
        final outerDir = Directory.systemTemp.createTempSync('bui_outer_');
        final sandboxDir = Directory.systemTemp.createTempSync(
          'bui_sym_sandbox_',
        );
        addTearDown(() {
          if (sandboxDir.existsSync()) {
            sandboxDir.deleteSync(recursive: true);
          }
          if (outerDir.existsSync()) {
            outerDir.deleteSync(recursive: true);
          }
        });

        final secretFile = File('${outerDir.path}/secret.txt')
          ..writeAsStringSync('TOP_SECRET');
        final insideSub = Directory('${sandboxDir.path}/inside')..createSync();
        File('${insideSub.path}/ok.txt').writeAsStringSync('OK');

        // Symlinks pointing outside the sandbox (directory, file, and dangling).
        Link('${sandboxDir.path}/escape_dir').createSync(outerDir.path);
        Link('${sandboxDir.path}/escape_file').createSync(secretFile.path);
        Link(
          '${sandboxDir.path}/dangling_escape',
        ).createSync('${outerDir.path}/does_not_exist');
        // Valid symlink staying inside the sandbox.
        Link('${sandboxDir.path}/valid_link').createSync(insideSub.path);

        final fs = BuiLocalFileSystemProvider(sandboxRoot: sandboxDir.path);

        // Parent listing omits all outside-escaping and broken symlinks while keeping valid in-sandbox symlinks.
        final listed = await fs.listDirectory(sandboxDir.path);
        final names = listed.map((BuiFileEntry e) => e.name).toSet();
        expect(names, contains('inside'));
        expect(names, contains('valid_link'));
        expect(names, isNot(contains('escape_dir')));
        expect(names, isNot(contains('escape_file')));
        expect(names, isNot(contains('dangling_escape')));

        // Direct traversal through escaping symlinks is blocked across all operations.
        await expectLater(
          () => fs.listDirectory('${sandboxDir.path}/escape_dir'),
          throwsA(isA<BuiFileSystemAccessException>()),
        );
        expect(
          await fs.directoryExists('${sandboxDir.path}/escape_dir'),
          isFalse,
        );
        expect(
          await fs.fileExists('${sandboxDir.path}/escape_dir/secret.txt'),
          isFalse,
        );
        expect(await fs.fileExists('${sandboxDir.path}/escape_file'), isFalse);
        expect(
          await fs.fileExists('${sandboxDir.path}/dangling_escape'),
          isFalse,
        );
        expect(
          await fs.createDirectory('${sandboxDir.path}/escape_dir', 'pwned'),
          isFalse,
        );
        expect(
          await fs.createDirectory(
            '${sandboxDir.path}/dangling_escape',
            'pwned',
          ),
          isFalse,
        );
        expect(Directory('${outerDir.path}/pwned').existsSync(), isFalse);
        expect(
          await fs.renameEntry(
            '${sandboxDir.path}/escape_dir',
            'secret.txt',
            'stolen.txt',
          ),
          isFalse,
        );
        expect(secretFile.existsSync(), isTrue);
        expect(
          fs.normalizePath('${sandboxDir.path}/escape_dir/secret.txt'),
          equals(fs.initialDirectory),
        );

        // Valid in-sandbox operations and symlinks continue working cleanly.
        expect(
          await fs.fileExists('${sandboxDir.path}/valid_link/ok.txt'),
          isTrue,
        );
        expect(await fs.createDirectory(sandboxDir.path, 'created_ok'), isTrue);
        expect(Directory('${sandboxDir.path}/created_ok').existsSync(), isTrue);
      },
    );

    test(
      'BuiImage.sanitizeSvg strips XXE DOCTYPE/ENTITY, scripts, foreignObject, iframe, event handlers, external/javascript hrefs, and stray sodipodi tags while preserving valid SVG',
      () {
        const maliciousSvg = '''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE svg [<!ENTITY xxe SYSTEM "file:///etc/passwd">]>
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 24 24" onload="evil()">
  <defs>
    <linearGradient id="grad1"><stop offset="0%" stop-color="#ffffff"/></linearGradient>
  </defs>
  <script>alert(1)</script>
  <foreignObject width="100" height="100"><div>xss</div></foreignObject>
  <iframe src="https://evil.example/frame.html"></iframe>
  <image href="https://evil.example/track.png"/>
  <a xlink:href="javascript:alert(1)">
    <rect width="24" height="24" href="#grad1" onclick="steal()"/>
  </a>
  <path d="M 2 2 L 22 12 L 2 22 Z" fill="url(#grad1)"/>
  </sodipodi:namedview>
</svg>
''';

        final sanitized = BuiImage.sanitizeSvg(maliciousSvg);
        expect(sanitized, isNotNull);

        // All dangerous XXE / XSS / SSRF / Inkscape stray tags must be stripped.
        expect(sanitized, isNot(contains('<!DOCTYPE')));
        expect(sanitized, isNot(contains('<!ENTITY')));
        expect(sanitized, isNot(contains('/etc/passwd')));
        expect(sanitized, isNot(contains('<script')));
        expect(sanitized, isNot(contains('alert(1)')));
        expect(sanitized, isNot(contains('<foreignObject')));
        expect(sanitized, isNot(contains('<iframe')));
        expect(sanitized, isNot(contains('onload')));
        expect(sanitized, isNot(contains('onclick')));
        expect(sanitized, isNot(contains('javascript:')));
        expect(sanitized, isNot(contains('evil.example')));
        expect(sanitized, isNot(contains('sodipodi:namedview')));

        // Legitimate vector geometry and internal #grad1 fragment reference are preserved!
        expect(sanitized, contains('<path d="M 2 2 L 22 12 L 2 22 Z"'));
        expect(sanitized, contains('href="#grad1"'));

        // Null-byte SVG input is rejected outright.
        expect(BuiImage.sanitizeSvg('<svg>\x00<path d="M0 0"/></svg>'), isNull);
      },
    );
  });
}
