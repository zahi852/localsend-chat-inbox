import 'package:common/common.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:localsend_app/pages/tabs/chat_composer.dart';
import 'package:localsend_app/pages/tabs/chat_composer_split.dart';

import 'package:localsend_app/util/window_drop_guard.dart';

Device _device(String id, {int port = 53317}) => Device(
      ip: '127.0.0.1',
      version: '2.0',
      port: port,
      https: false,
      fingerprint: id,
      alias: id,
      deviceModel: null,
      deviceType: DeviceType.desktop,
      download: false,
    );

void main() {
  test('autosel only device, restore remembered among several', () {
    final one = _device('one');
    final two = _device('two');
    expect(selectChatDevice([one], 'two'), one);
    expect(selectChatDevice([one, two], 'two'), two);
    expect(selectChatDevice([one, two], 'missing'), isNull);
    expect(selectChatDevice([one, two], null, favorites: {'two'}), two);
    expect(selectChatDevice([one, two], null, favorites: {'one', 'two'}), isNull);
    expect(selectChatDevice([one, two], 'two', favorites: {'one'}), two);
    expect(selectChatDevice([one, two], 'two', selected: 'one'), one);
  });

  testWidgets('composer starts at chat proportions and the drag handle clamps both limits', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 540,
          height: 600,
          child: ChatComposerSplit(timeline: Text('聊天流'), composer: Text('输入画布')),
        ),
      ),
    ));
    final handle = find.byKey(const ValueKey('chat-height-handle'));
    final area = find.byKey(const ValueKey('chat-composer-height'));
    expect(tester.getSize(area).height, inInclusiveRange(160, 180));
    await tester.drag(handle, const Offset(0, -200));
    await tester.pump();
    expect(tester.getSize(area).height, 300);
    await tester.drag(handle, const Offset(0, 220));
    await tester.pump();
    expect(tester.getSize(area).height, 130);
  });

  test('external drops resume after an internal export, even with a delayed drop event', () {
    final guard = WindowDropGuard();
    expect(guard.enter(exporting: true), isFalse);
    expect(guard.finish(exporting: false), isFalse);
    expect(guard.enter(exporting: false), isTrue);
    expect(guard.finish(exporting: false), isTrue);
    expect(guard.finish(exporting: true), isFalse);
  });

  testWidgets('Enter sends, Shift+Enter inserts a newline, and composing Enter is ignored', (tester) async {
    final controller = TextEditingController(text: '测试');
    addTearDown(controller.dispose);
    var sent = 0;
    var pasted = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ChatTextField(controller: controller, onSend: () => sent++, onPaste: () => pasted++)),
    ));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    controller.selection = const TextSelection.collapsed(offset: 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(sent, 1);
    expect(controller.text, '测试');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(sent, 1);
    expect(controller.text, '测试\n');
    controller.value = const TextEditingValue(text: '输', selection: TextSelection.collapsed(offset: 1), composing: TextRange(start: 0, end: 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(sent, 1);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(pasted, 1);
  });
}
