import 'package:common/common.dart';
import 'package:localsend_app/model/persistence/receive_batches.dart';
import 'package:localsend_app/model/persistence/receive_history_entry.dart';
import 'package:localsend_app/util/receive_links.dart';
import 'package:test/test.dart';

ReceiveHistoryEntry entry(int index, {String? sessionId, String? message, DeviceType? senderDeviceType}) => ReceiveHistoryEntry(
      id: '$index',
      fileName: '$index.png',
      fileType: message == null ? FileType.image : FileType.text,
      path: message == null ? 'C:/test/$index.png' : null,
      savedToGallery: false,
      fileSize: 1,
      senderAlias: 'same sender',
      timestamp: DateTime.utc(2026, 1, 1, 0, 0, index),
      sessionId: sessionId,
      message: message,
      senderDeviceType: senderDeviceType,
    );

void main() {
  test('a 350-file transfer stays in one card and retains every file', () {
    final files = List.generate(350, (index) => entry(index, sessionId: 'one upload'));
    final other = entry(351, sessionId: 'different upload');
    final retained = retainReceiveBatches([other, ...files.reversed, entry(-1)], 2);
    final batches = groupReceiveBatches(retained);
    expect(batches.map((batch) => batch.length), [1, 350]);
    expect(batches.last.map((file) => file.id).toSet().length, 350);
  });

  test('interleaved sessions do not merge, and old entries stay separate', () {
    final batches = groupReceiveBatches([
      entry(4, sessionId: 'first'),
      entry(3),
      entry(2, sessionId: 'second'),
      entry(1, sessionId: 'first'),
      entry(0),
    ]);
    expect(batches.map((batch) => batch.map((file) => file.id).toList()), [
      ['4', '1'],
      ['3'],
      ['2'],
      ['0'],
    ]);
  });

  test('new messages round-trip and old JSON without session metadata remains readable', () {
    final message = entry(0, sessionId: 'text', message: '你好\nLocalSend', senderDeviceType: DeviceType.mobile);
    expect(ReceiveHistoryEntry.fromJson(message.toJson()), message);
    final legacy = entry(1);
    final oldJson = legacy.toJson()
      ..remove('sessionId')
      ..remove('message')
      ..remove('senderDeviceType');
    expect(ReceiveHistoryEntry.fromJson(oldJson), legacy);
  });

  test('time pills appear at the beginning and after a gap greater than five minutes', () {
    final time = DateTime.utc(2026, 1, 1, 12);
    expect(showReceiveTime(time, null), isTrue);
    expect(showReceiveTime(time.add(const Duration(minutes: 5)), time), isFalse);
    expect(showReceiveTime(time.add(const Duration(minutes: 5, seconds: 1)), time), isTrue);
  });

  test('links retain surrounding Chinese punctuation and ignore local schemes', () {
    const text = '看看（https://example.org/路径），再开 www.example.org。file:///C:/local.txt';
    final parts = receiveTextParts(text).toList();
    expect(parts.map((part) => part.text).join(), text);
    expect(parts.where((part) => part.url != null).map((part) => part.url!.host), ['example.org', 'www.example.org']);
    expect(parts.last.url, isNull);
  });
}
