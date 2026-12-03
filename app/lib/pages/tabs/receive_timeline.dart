import 'package:flutter/material.dart';
import 'package:localsend_app/model/persistence/receive_batches.dart';
import 'package:localsend_app/model/persistence/receive_history_entry.dart';
import 'package:localsend_app/windows_palette.dart';

class ReceiveTimeline extends StatefulWidget {
  final List<List<ReceiveHistoryEntry>> batches;
  final Widget Function(BuildContext, List<ReceiveHistoryEntry>, bool showDevice) buildEntry;

  const ReceiveTimeline({required this.batches, required this.buildEntry, super.key});

  @override
  State<ReceiveTimeline> createState() => _ReceiveTimelineState();
}

class _ReceiveTimelineState extends State<ReceiveTimeline> {
  static const _liveLaneKey = ValueKey('live-receive-lane');
  final _scroll = ScrollController();
  String? _anchorKey;
  DateTime? _anchorTime;
  String? _latestKey;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final batches = widget.batches;
    if (batches.isEmpty) {
      _anchorKey = null;
      _anchorTime = null;
      _latestKey = null;
      return Center(
        child: Text('收到的文字、图片和文件会显示在这里', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );
    }
    final latest = batches.first.first;
    final latestKey = receiveBatchKey(latest);
    _anchorKey ??= latestKey;
    _anchorTime ??= latest.timestamp;
    if (_latestKey != latestKey) {
      final atBottom = !_scroll.hasClients || _scroll.position.extentAfter <= 24;
      _latestKey = latestKey;
      if (atBottom) _followNewMessages(latestKey, 3);
    }

    // Keep the original history above a fixed sliver origin. Appending below
    // that origin does not move the content someone is already reading.
    var split = batches.indexWhere((batch) => receiveBatchKey(batch.first) == _anchorKey);
    if (split < 0) split = batches.indexWhere((batch) => !batch.first.timestamp.isAfter(_anchorTime!));
    if (split < 0) split = batches.length;
    return CustomScrollView(
      controller: _scroll,
      center: _liveLaneKey,
      anchor: 1,
      slivers: [
        _lane([for (var i = split; i < batches.length; i++) i]),
        _lane([for (var i = split - 1; i >= 0; i--) i], key: _liveLaneKey),
      ],
    );
  }

  void _followNewMessages(String key, int remaining) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _latestKey != key || _scroll.position.isScrollingNotifier.value) return;
      if (_scroll.position.extentAfter < 1) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
      if (remaining > 1) {
        _followNewMessages(key, remaining - 1);
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    });
  }

  Widget _lane(List<int> indices, {Key? key}) {
    final batches = widget.batches;
    final positions = {for (var i = 0; i < indices.length; i++) receiveBatchKey(batches[indices[i]].first): i};
    return SliverList(
      key: key,
      delegate: SliverChildBuilderDelegate(
        (context, laneIndex) {
          final index = indices[laneIndex];
          final entries = batches[index];
          final first = entries.first;
          final previous = index + 1 < batches.length ? batches[index + 1].first : null;
          final showTime = showReceiveTime(first.timestamp, previous?.timestamp);
          final showDevice = showTime ||
              first.senderAlias != previous?.senderAlias ||
              first.senderDeviceType != previous?.senderDeviceType ||
              (first.outgoing == true) != (previous?.outgoing == true);
          return Padding(
            key: ValueKey(receiveBatchKey(entries.first)),
            padding: EdgeInsets.fromLTRB(22, showDevice ? 8 : 2, 22, showDevice ? 10 : 7),
            child: Column(
              children: [
                if (showTime) _timeLabel(context, first.timestamp),
                widget.buildEntry(context, entries, showDevice),
              ],
            ),
          );
        },
        childCount: indices.length,
        findChildIndexCallback: (key) => positions[(key as ValueKey<String>).value],
      ),
    );
  }

  Widget _timeLabel(BuildContext context, DateTime timestamp) {
    final time = timestamp.toLocal();
    final now = DateTime.now();
    final sameDay = time.year == now.year && time.month == now.month && time.day == now.day;
    final hours = time.hour.toString().padLeft(2, '0');
    final minutes = time.minute.toString().padLeft(2, '0');
    final text = sameDay ? '$hours:$minutes' : '${time.month}月${time.day}日 $hours:$minutes';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, style: WindowsPalette.of(context).metadata(context)),
    );
  }
}
