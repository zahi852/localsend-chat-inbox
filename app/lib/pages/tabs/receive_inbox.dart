import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:common/common.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/model/persistence/receive_batches.dart';
import 'package:localsend_app/model/persistence/receive_history_entry.dart';
import 'package:localsend_app/pages/receive_history_page.dart';
import 'package:localsend_app/pages/tabs/chat_composer.dart';
import 'package:localsend_app/pages/tabs/chat_composer_split.dart';
import 'package:localsend_app/pages/tabs/receive_tab_vm.dart';
import 'package:localsend_app/pages/tabs/receive_timeline.dart';
import 'package:localsend_app/provider/receive_history_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/util/file_size_helper.dart';
import 'package:localsend_app/util/native/directories.dart';
import 'package:localsend_app/util/native/open_file.dart';
import 'package:localsend_app/util/native/open_folder.dart';
import 'package:localsend_app/util/native/windows_file_drag.dart';
import 'package:localsend_app/util/receive_links.dart';
import 'package:path/path.dart' as p;
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';
import 'package:url_launcher/url_launcher.dart';

final _batches = ViewProvider((ref) => groupReceiveBatches(ref.watch(receiveHistoryProvider)));

class ReceiveInbox extends StatefulWidget {
  final ReceiveTabVm vm;
  const ReceiveInbox({required this.vm, super.key});

  @override
  State<ReceiveInbox> createState() => _ReceiveInboxState();
}

class _ReceiveInboxState extends State<ReceiveInbox> with AutomaticKeepAliveClientMixin {
  final _refreshFiles = ValueNotifier(0);
  late final Timer _timer;
  bool _dragging = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _refreshFiles.value++);
  }

  @override
  void dispose() {
    _timer.cancel();
    _refreshFiles.dispose();
    super.dispose();
  }

  Future<void> _drag(List<ReceiveHistoryEntry> entries) async {
    if (_dragging) return;
    _dragging = true;
    try {
      final result = await dragWindowsFiles(entries.map((entry) => entry.path).whereType<String>().toList());
      if (mounted && result == WindowsFileDrop.missing) _show('原文件已移除');
    } catch (_) {
      if (mounted) _show('无法拖出文件，请确认文件仍在接收目录');
    } finally {
      _dragging = false;
      if (mounted) _refreshFiles.value++;
    }
  }

  void _show(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _openDirectory() async {
    final configured = context.read(settingsProvider).destination;
    await openFolder(configured ?? await getDefaultDestinationDirectory());
  }

  Future<void> _openReceived(ReceiveHistoryEntry entry) async {
    final path = entry.path;
    if (!_available(path)) {
      _refreshFiles.value++;
      _show(entry.outgoing == true && path == null ? '该附件没有本地副本' : '文件已移除');
      return;
    }
    try {
      await openFile(context, entry.fileType, path!);
    } catch (_) {
      if (!mounted) return;
      _refreshFiles.value++;
      _show(_available(path) ? '无法打开文件' : '文件已移除');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final vm = widget.vm;
    final batches = context.watch(_batches);
    final saveToHistory = context.watch(settingsProvider.select((settings) => settings.saveToHistory));
    final session = vm.serverState?.session;
    final active = session?.status == SessionStatus.sending;
    final done = active ? session!.files.values.where((file) => file.status == FileStatus.finished).length : 0;
    final total = active ? session!.files.values.where((file) => file.status != FileStatus.skipped).length : 0;
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('接收', style: Theme.of(context).textTheme.titleLarge),
                    Text(
                      vm.serverState == null ? '${vm.aliasSettings} · 离线' : '${vm.serverState!.alias} · 可接收',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(tooltip: '打开接收文件夹', onPressed: _openDirectory, icon: const Icon(Icons.folder_open_outlined)),
              IconButton(
                tooltip: '管理接收历史',
                onPressed: () async {
                  await context.push(() => const ReceiveHistoryPage());
                },
                icon: const Icon(Icons.history),
              ),
              Tooltip(
                message: '自动接收',
                child: Switch(
                  value: vm.quickSaveSettings,
                  onChanged: (enabled) async {
                    await vm.onSetQuickSave(context, enabled);
                  },
                ),
              ),
            ],
          ),
        ),
        if (active) LinearProgressIndicator(value: total == 0 || done == 0 ? null : done / total, semanticsLabel: '正在接收 $done / $total'),
        if (!saveToHistory) const Padding(padding: EdgeInsets.all(8), child: Text('接收历史已关闭。开启后，新接收内容会出现在这里。')),
        const Divider(height: 1),
        Expanded(
          child: ChatComposerSplit(
            timeline: ColoredBox(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Color.alphaBlend(Colors.black.withOpacity(.17), colors.surface)
                  : Color.alphaBlend(colors.primary.withOpacity(.035), colors.surface),
              child: ReceiveTimeline(batches: batches, buildEntry: _entryCard),
            ),
            composer: const ChatComposer(),
          ),
        ),
      ],
    );
  }

  Widget _entryCard(BuildContext context, List<ReceiveHistoryEntry> entries) {
    final first = entries.first;
    final colors = Theme.of(context).colorScheme;
    final outgoing = first.outgoing == true;
    final message = entries.where((entry) => entry.message != null).firstOrNull?.message;
    final files = message == null ? entries : entries.where((entry) => entry.message == null).toList();
    final icon = switch (first.senderDeviceType) {
      DeviceType.mobile => Icons.smartphone_outlined,
      DeviceType.desktop => Icons.computer_outlined,
      DeviceType.web => Icons.language_outlined,
      DeviceType.headless || DeviceType.server => Icons.dns_outlined,
      null => Icons.devices_other_outlined,
    };
    final palette = [colors.primaryContainer, colors.secondaryContainer, colors.tertiaryContainer];
    final paletteIndex = first.senderAlias.codeUnits.fold(0, (sum, unit) => sum + unit) % palette.length;
    final avatar = Tooltip(
      message: first.senderAlias,
      child: SizedBox(
        width: 36,
        height: 36,
        child: DecoratedBox(
          decoration: BoxDecoration(color: palette[paletteIndex], borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 19, color: colors.onSurface),
        ),
      ),
    );
    final content = Flexible(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 635),
        child: Column(
          crossAxisAlignment: outgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(outgoing ? '发给 ${first.senderAlias}' : first.senderAlias,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            if (message != null) _TextBubble(message: message),
            if (message != null && files.isNotEmpty) const SizedBox(height: 6),
            if (files.length == 1)
              _fileTile(files.single, singleImage: true)
            else if (files.isNotEmpty)
              _BatchCard(
                entries: files,
                refresh: _refreshFiles,
                onDrag: _drag,
                onMissing: () => _show('文件已移除'),
                fileTile: _fileTile,
                thumbnail: _thumbnail,
              ),
          ],
        ),
      ),
    );
    return Row(
      mainAxisAlignment: outgoing ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: outgoing ? [content, const SizedBox(width: 9), avatar] : [avatar, const SizedBox(width: 9), content],
    );
  }

  Widget _fileTile(ReceiveHistoryEntry entry, {bool singleImage = false}) {
    return ValueListenableBuilder<int>(
      valueListenable: _refreshFiles,
      builder: (context, _, __) {
        final path = entry.path;
        final available = _available(path);
        final isImage = entry.fileType == FileType.image;
        final outgoing = entry.outgoing == true;
        final status = available || (outgoing && path == null) ? (outgoing ? '已发送' : '已接收') : '文件已移除';
        void open() => unawaited(_openReceived(entry));
        if (available && isImage && singleImage) {
          return _DragHandle(
            onDrag: () => unawaited(_drag([entry])),
            child: SizedBox(
              width: 278,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(
                  children: [
                    _thumbnail(path, 278, 182, onTap: open),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: Colors.black.withOpacity(.68),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(entry.fileName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                                Text('${entry.fileSize.asReadableFileSize} · $status', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final colors = Theme.of(context).colorScheme;
        return _DragHandle(
          onDrag: available ? () => unawaited(_drag([entry])) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: _BubbleSurface(
              child: InkWell(
                onTap: open,
                borderRadius: BorderRadius.circular(13),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                  child: Row(
                    children: [
                      if (isImage && available) ...[
                        _thumbnail(path, 42, 42),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(entry.fileName, maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 3),
                            Text(
                              '${entry.fileSize.asReadableFileSize} · $status',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      if (available)
                        IconButton(
                          tooltip: '打开所在文件夹',
                          onPressed: () async {
                            if (!_available(path)) {
                              _refreshFiles.value++;
                              _show('文件已移除');
                              return;
                            }
                            try {
                              await openFolder(p.dirname(path!));
                            } catch (_) {
                              if (mounted) _show('无法打开所在文件夹');
                            }
                          },
                          icon: const Icon(Icons.folder_open_outlined, size: 17),
                        ),
                      Icon(available || (outgoing && path == null) ? _fileIcon(entry) : Icons.hide_source_outlined, size: 30, color: colors.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _thumbnail(String? path, double width, double height, {VoidCallback? onTap}) {
    final placeholder = SizedBox(width: width, height: height, child: const Icon(Icons.hide_image_outlined));
    if (!_available(path)) {
      return Tooltip(message: '文件已移除', child: placeholder);
    }
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image(
        image: ResizeImage(
          FileImage(File(path!)),
          width: (width * 1.75).round(),
          height: (height * 1.75).round(),
          policy: ResizeImagePolicy.fit,
        ),
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
    return onTap == null ? image : GestureDetector(onTap: onTap, child: image);
  }
}

bool _available(String? path) => path != null && File(path).existsSync();

IconData _fileIcon(ReceiveHistoryEntry entry) {
  if (entry.fileType == FileType.image) return Icons.image_outlined;
  if (entry.fileType == FileType.video) return Icons.movie_outlined;
  switch (p.extension(entry.fileName).toLowerCase()) {
    case '.doc':
    case '.docx':
    case '.odt':
      return Icons.article_outlined;
    case '.pdf':
      return Icons.picture_as_pdf_outlined;
    case '.zip':
    case '.rar':
    case '.7z':
    case '.tar':
    case '.gz':
      return Icons.folder_zip_outlined;
    case '.xlsx':
    case '.xls':
    case '.csv':
      return Icons.table_chart_outlined;
    case '.mp3':
    case '.wav':
    case '.flac':
      return Icons.audio_file_outlined;
    case '.mp4':
    case '.mkv':
    case '.webm':
      return Icons.movie_outlined;
    case '.txt':
    case '.md':
      return Icons.notes_outlined;
    default:
      return Icons.insert_drive_file_outlined;
  }
}

class _BubbleSurface extends StatelessWidget {
  final Widget child;
  const _BubbleSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Color.alphaBlend(colors.onSurface.withOpacity(.055), colors.surface),
      borderRadius: BorderRadius.circular(13),
      child: child,
    );
  }
}

class _TextBubble extends StatefulWidget {
  final String message;
  const _TextBubble({required this.message});

  @override
  State<_TextBubble> createState() => _TextBubbleState();
}

class _TextBubbleState extends State<_TextBubble> {
  final _links = <TapGestureRecognizer>[];
  late List<({String text, TapGestureRecognizer? tap})> _parts;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(covariant _TextBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message != widget.message) _prepare();
  }

  void _prepare() {
    for (final link in _links) {
      link.dispose();
    }
    _links.clear();
    _parts = receiveTextParts(widget.message).map((part) {
      final url = part.url;
      if (url == null) return (text: part.text, tap: null);
      final tap = TapGestureRecognizer()..onTap = () => unawaited(_open(url));
      _links.add(tap);
      return (text: part.text, tap: tap);
    }).toList();
  }

  Future<void> _open(Uri link) async {
    try {
      if (await launchUrl(link, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Some Windows systems have no default browser registered.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('无法打开链接，可复制后重试')));
    }
  }

  @override
  void dispose() {
    for (final link in _links) {
      link.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final linkStyle = TextStyle(color: colors.primary, decoration: TextDecoration.underline, decorationColor: colors.primary);
    return _BubbleSurface(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 3, 3, 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SelectableText.rich(
                TextSpan(
                  children: [
                    for (final part in _parts)
                      TextSpan(
                        text: part.text,
                        recognizer: part.tap,
                        style: part.tap == null ? null : linkStyle,
                        mouseCursor: part.tap == null ? null : SystemMouseCursors.click,
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: '复制整条消息',
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: widget.message));
              },
              icon: const Icon(Icons.content_copy_outlined, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchCard extends StatefulWidget {
  final List<ReceiveHistoryEntry> entries;
  final ValueNotifier<int> refresh;
  final Future<void> Function(List<ReceiveHistoryEntry>) onDrag;
  final VoidCallback onMissing;
  final Widget Function(ReceiveHistoryEntry) fileTile;
  final Widget Function(String?, double, double) thumbnail;

  const _BatchCard({
    required this.entries,
    required this.refresh,
    required this.onDrag,
    required this.onMissing,
    required this.fileTile,
    required this.thumbnail,
  });

  @override
  State<_BatchCard> createState() => _BatchCardState();
}

class _BatchCardState extends State<_BatchCard> {
  Set<String>? _existing;
  bool _checking = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_check);
    unawaited(_check());
  }

  @override
  void didUpdateWidget(covariant _BatchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refresh != widget.refresh) {
      oldWidget.refresh.removeListener(_check);
      widget.refresh.addListener(_check);
    }
    if (!identical(widget.entries, oldWidget.entries)) unawaited(_check());
  }

  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    final entries = widget.entries;
    try {
      final paths = entries.map((item) => item.path).whereType<String>().toSet();
      final matches = await Future.wait(paths.map((path) async => await File(path).exists() ? path : null));
      final next = matches.whereType<String>().toSet();
      if (!mounted || !identical(entries, widget.entries)) return;
      final current = _existing;
      if (current == null || current.length != next.length || !current.containsAll(next)) {
        setState(() => _existing = next);
      }
    } finally {
      _checking = false;
      if (mounted && !identical(entries, widget.entries)) unawaited(_check());
    }
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    final colors = Theme.of(context).colorScheme;
    final existing = _existing;
    final outgoing = entries.first.outgoing == true;
    final missing = existing == null ? 0 : entries.where((item) => (!outgoing || item.path != null) && !existing.contains(item.path)).length;
    final allMissing = missing == entries.length;
    final size = entries.fold(0, (int bytes, entry) => bytes + entry.fileSize).asReadableFileSize;
    final leading = entries.where((entry) => entry.fileType == FileType.image).take(4).toList();
    if (leading.isEmpty) leading.addAll(entries.take(4));
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 490),
      child: _BubbleSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DragHandle(
              onDrag: existing == null || existing.isEmpty ? null : () => unawaited(widget.onDrag(entries)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 7, 5, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(allMissing ? Icons.hide_source_outlined : Icons.drag_indicator, color: colors.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('共 ${entries.length} 个文件'),
                              Text(
                                '$size · ${allMissing ? '文件已移除' : missing == 0 ? (outgoing ? '已发送' : '已接收') : '$missing 个文件已移除'}',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => setState(() => _expanded = !_expanded),
                          icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more, size: 17),
                          label: Text(_expanded ? '收起' : '展开'),
                        ),
                      ],
                    ),
                    if (allMissing)
                      TextButton(onPressed: widget.onMissing, child: const Text('查看状态'))
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 3, left: 2),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final entry in leading)
                              if (entry.fileType == FileType.image && (!outgoing || entry.path != null))
                                widget.thumbnail(entry.path, 62, 55)
                              else
                                SizedBox(
                                  width: 56,
                                  height: 55,
                                  child: Tooltip(
                                    message: entry.fileName,
                                    child: ColoredBox(
                                      color: colors.onSurface.withOpacity(.06),
                                      child: Icon(existing?.contains(entry.path) == false ? Icons.hide_source_outlined : _fileIcon(entry),
                                          color: colors.primary),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 0, 7, 7),
                child: SizedBox(
                  height: math.min(entries.length * 72.0, 340),
                  child: ListView.separated(
                    primary: false,
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, index) => widget.fileTile(entries[index]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DragHandle extends StatefulWidget {
  final VoidCallback? onDrag;
  final Widget child;
  const _DragHandle({required this.onDrag, required this.child});

  @override
  State<_DragHandle> createState() => _DragHandleState();
}

class _DragHandleState extends State<_DragHandle> {
  ({int pointer, Offset start})? _press;

  void _reset(PointerEvent event) {
    if (_press?.pointer == event.pointer) _press = null;
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: widget.onDrag == null ? SystemMouseCursors.basic : SystemMouseCursors.grab,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (widget.onDrag != null && event.kind == PointerDeviceKind.mouse && event.buttons == kPrimaryMouseButton) {
              _press = (pointer: event.pointer, start: event.position);
            }
          },
          onPointerUp: _reset,
          onPointerCancel: _reset,
          onPointerMove: (event) {
            final press = _press;
            if (press == null || press.pointer != event.pointer) return;
            if (event.buttons != kPrimaryMouseButton) {
              _press = null;
              return;
            }
            if ((event.position - press.start).distance < 6) return;
            _press = null;
            GestureBinding.instance.cancelPointer(event.pointer);
            widget.onDrag?.call();
          },
          child: widget.child,
        ),
      );
}
