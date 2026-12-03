import 'package:localsend_app/model/persistence/receive_history_entry.dart';

String receiveBatchKey(ReceiveHistoryEntry entry) => entry.sessionId == null ? 'file:${entry.id}' : 'session:${entry.sessionId}';

/// The first entry in a batch supplies its time and sender.
List<List<ReceiveHistoryEntry>> groupReceiveBatches(Iterable<ReceiveHistoryEntry> entries) {
  final ordered = entries.indexed.toList()
    ..sort((a, b) {
      final byTime = b.$2.timestamp.compareTo(a.$2.timestamp);
      return byTime == 0 ? a.$1.compareTo(b.$1) : byTime;
    });
  final batches = <String, List<ReceiveHistoryEntry>>{};
  for (final (_, entry) in ordered) {
    (batches[receiveBatchKey(entry)] ??= []).add(entry);
  }
  return batches.values.toList();
}

List<ReceiveHistoryEntry> retainReceiveBatches(Iterable<ReceiveHistoryEntry> entries, int count) =>
    groupReceiveBatches(entries).take(count).expand((batch) => batch).toList();

bool showReceiveTime(DateTime current, DateTime? previous) => previous == null || current.difference(previous) > const Duration(minutes: 5);
