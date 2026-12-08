// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final TestWidgetsFlutterBinding binding = TestWidgetsFlutterBinding.ensureInitialized();
  late List<MethodCall> calls;

  setUp(() {
    calls = <MethodCall>[];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      MethodCall call,
    ) async {
      calls.add(call);
      if (call.method == 'Clipboard.getPrimarySelection') {
        return <String, String>{'text': 'PRIMARY'};
      }
      return null;
    });
  });

  testWidgets(
    'Middle click inserts PRIMARY at the click position',
    (WidgetTester tester) async {
      final controller = TextEditingController(text: 'ab');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(child: TextField(controller: controller)),
        ),
      );
      final RenderEditable render = tester
          .state<EditableTextState>(find.byType(EditableText))
          .renderEditable;
      final Offset caret = render.localToGlobal(
        render.getLocalRectForCaret(const TextPosition(offset: 1)).center,
      );
      await tester.tapAt(caret, kind: PointerDeviceKind.mouse, buttons: kMiddleMouseButton);
      await tester.pump();
      expect(controller.text, 'aPRIMARYb');
      expect(controller.selection, const TextSelection.collapsed(offset: 8));
      expect(calls.map((MethodCall call) => call.method), isNot(contains('Clipboard.getData')));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
    skip: kIsWeb,
  );

  for (final obscure in <bool>[false, true]) {
    testWidgets(
      'Text field selection and PRIMARY with obscureText=$obscure',
      (WidgetTester tester) async {
        final controller = TextEditingController(text: 'selected');
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: TextField(controller: controller, obscureText: obscure),
            ),
          ),
        );
        tester
            .state<EditableTextState>(find.byType(EditableText))
            .selectAll(SelectionChangedCause.keyboard);
        await tester.pump();
        final Iterable<MethodCall> writes = calls.where(
          (MethodCall call) => call.method == 'Clipboard.setPrimarySelection',
        );
        if (obscure) {
          expect(writes, isEmpty);
        } else {
          expect(writes.last.arguments, <String, String>{'text': 'selected'});
        }
        expect(calls.map((MethodCall call) => call.method), isNot(contains('Clipboard.setData')));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
      skip: kIsWeb,
    );
  }

  testWidgets(
    'SelectionArea publishes selected content without a callback',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SelectionArea(child: Text('region'))));
      tester.state<SelectableRegionState>(find.byType(SelectableRegion)).selectAll();
      await tester.pump();
      expect(
        calls
            .where((MethodCall call) => call.method == 'Clipboard.setPrimarySelection')
            .last
            .arguments,
        <String, String>{'text': 'region'},
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
    skip: kIsWeb,
  );
}
