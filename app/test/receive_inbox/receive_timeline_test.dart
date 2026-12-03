import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/model/persistence/receive_history_entry.dart';
import 'package:localsend_app/pages/tabs/receive_timeline.dart';

List<ReceiveHistoryEntry> _message(int index, {String device = '验收设备', bool outgoing = false}) => [
      ReceiveHistoryEntry(
        id: '$index',
        sessionId: '$index',
        fileName: '消息 $index',
        fileType: FileType.text,
        path: null,
        savedToGallery: false,
        fileSize: 0,
        senderAlias: device,
        timestamp: DateTime.utc(2026, 12, 3, 12, index),
        outgoing: outgoing,
      ),
    ];

Widget _page(List<List<ReceiveHistoryEntry>> messages) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 420,
          height: 300,
          child: ReceiveTimeline(
            batches: messages,
            buildEntry: (_, entries, showDevice) => SizedBox(
              height: 50,
              child: Text(entries.first.fileName, key: ValueKey('device-${entries.first.id}-$showDevice')),
            ),
          ),
        ),
      ),
    );

ScrollPosition _position(WidgetTester tester) => tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.position;

void main() {
  final history = List.generate(20, (index) => _message(20 - index));

  testWidgets('only the first consecutive message has a device label', (tester) async {
    await tester.pumpWidget(_page([_message(4, outgoing: true), _message(3), _message(2), _message(1, device: '另一台设备')]));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('device-1-true')), findsOneWidget);
    expect(find.byKey(const ValueKey('device-2-true')), findsOneWidget);
    expect(find.byKey(const ValueKey('device-3-false')), findsOneWidget);
    expect(find.byKey(const ValueKey('device-4-true')), findsOneWidget);
  });

  testWidgets('new messages move into view when already at the bottom', (tester) async {
    await tester.pumpWidget(_page(history));
    await tester.pumpAndSettle();
    expect(_position(tester).extentAfter, lessThan(1));
    final oldBottom = tester.getCenter(find.text('消息 20')).dy;
    expect(oldBottom, inInclusiveRange(230, 300));

    await tester.pumpWidget(_page([_message(21), ...history]));
    await tester.pumpAndSettle();
    expect(_position(tester).extentAfter, lessThan(1));
    final newBottom = tester.getCenter(find.text('消息 21')).dy;
    expect(newBottom, inInclusiveRange(230, 300));
    expect(tester.getCenter(find.text('消息 20')).dy, lessThan(newBottom));
  });

  testWidgets('appending a message does not move the history anchor', (tester) async {
    await tester.pumpWidget(_page(history));
    await tester.pumpAndSettle();
    final position = _position(tester);
    position.jumpTo(position.pixels - 350);
    await tester.pumpAndSettle();
    final anchor = tester.getCenter(find.text('消息 14'));
    final pixels = position.pixels;
    await tester.pumpWidget(_page([_message(21), ...history]));
    await tester.pumpAndSettle();
    expect(position.pixels, pixels);
    expect(tester.getCenter(find.text('消息 14')), anchor);
  });
}
