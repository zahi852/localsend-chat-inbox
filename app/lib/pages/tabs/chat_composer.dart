import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:common/common.dart';
import 'package:file_selector/file_selector.dart' as desktop_picker;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/model/persistence/receive_history_entry.dart';
import 'package:localsend_app/pages/tabs/send_tab_vm.dart';
import 'package:localsend_app/pages/tabs/settings_tab.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/provider/network/scan_facade.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/receive_history_provider.dart';
import 'package:localsend_app/provider/selection/chat_attachments_provider.dart';
import 'package:localsend_app/util/determine_image_type.dart';
import 'package:localsend_app/util/device_type_ext.dart';
import 'package:localsend_app/util/native/pick_directory_path.dart';
import 'package:localsend_app/widget/dialogs/address_input_dialog.dart';
import 'package:localsend_app/widget/dialogs/favorite_dialog.dart';
import 'package:localsend_app/widget/windows_chrome.dart';
import 'package:localsend_app/windows_palette.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

String chatDeviceKey(Device device) => device.fingerprint.isNotEmpty ? device.fingerprint : '${device.ip}:${device.port}';

Device? selectChatDevice(List<Device> devices, String? remembered, {String? selected, Set<String> favorites = const {}}) {
  if (devices.length == 1) return devices.single;
  final current = devices.firstWhereOrNull((device) => chatDeviceKey(device) == selected);
  if (current != null) return current;
  final previous = devices.firstWhereOrNull((device) => chatDeviceKey(device) == remembered);
  if (previous != null) return previous;
  return devices.where((device) => favorites.contains(chatDeviceKey(device))).singleOrNull;
}

class ChatComposer extends StatefulWidget {
  const ChatComposer({super.key});

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _text = TextEditingController();
  String? _remembered;
  String? _selected;
  Device? _manualDevice;
  bool _initialized = false;
  bool _sending = false;
  String? _pendingSession;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _remembered = context.read(persistenceProvider).getChatTarget();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.ref.dispatchAsync(SendTabInitAction(context)));
    });
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<Device> _devices(SendTabVm vm) => [
        ...vm.nearbyDevices,
        if (_manualDevice case final device?)
          if (!vm.nearbyDevices.any((found) => chatDeviceKey(found) == chatDeviceKey(device))) device,
      ];

  void _show(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _select(Device device, {bool manual = false}) {
    final key = chatDeviceKey(device);
    setState(() {
      _selected = key;
      _manualDevice = manual ? device : null;
    });
  }

  Future<void> _choose(bool favorite) async {
    final device = await showDialog<Device>(
      context: context,
      builder: (_) => favorite ? const FavoritesDialog() : const AddressInputDialog(),
    );
    if (device != null && mounted) _select(device, manual: true);
  }

  Future<void> _addPaths(Iterable<String> paths) async {
    try {
      final failed = await addChatPaths(context.ref, paths);
      if (failed != 0) _show('$failed 项无法添加或文件夹为空');
    } catch (_) {
      _show('无法添加选中的文件');
    }
  }

  Future<void> _pick(bool folder) async {
    try {
      if (folder) {
        final directory = await pickDirectoryPath();
        if (directory != null && mounted) await _addPaths([directory]);
      } else {
        final files = await desktop_picker.openFiles();
        if (files.isNotEmpty && mounted) await _addPaths(files.map((file) => file.path));
      }
    } catch (_) {
      _show('无法打开文件选择窗口');
    }
  }

  Future<void> _paste() async {
    try {
      final files = await Pasteboard.files();
      if (!mounted) return;
      if (files.isNotEmpty) {
        await _addPaths(files);
        return;
      }
      final plain = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (!mounted) return;
      if (plain != null && plain.isNotEmpty) {
        insertChatText(_text, plain);
        return;
      }
      final image = await Pasteboard.image;
      if (!mounted) return;
      if (image == null) {
        _show('剪贴板里没有可发送的内容');
        return;
      }
      final suffix = determineImageType(image);
      final name = '剪贴板-${DateTime.now().microsecondsSinceEpoch}.$suffix';
      addChatAttachments(context.ref, [
        ChatAttachment(
          key: name,
          label: name,
          files: [CrossFile(name: name, fileType: FileType.image, size: image.length, thumbnail: null, asset: null, path: null, bytes: image)],
        ),
      ]);
    } catch (_) {
      _show('无法读取剪贴板');
    }
  }

  Future<void> _send(Device? target) async {
    if (_sending) return;
    final message = _text.text;
    final draft = context.read(chatAttachmentsProvider);
    if (message.trim().isEmpty && draft.isEmpty) return;
    if (target == null) {
      _show('请先选择接收设备');
      return;
    }

    final ref = context.ref;
    final notifier = ref.notifier(sendProvider);
    final peer =
        context.read(sendTabVmProvider).favoriteDevices.where((item) => item.fingerprint == target.fingerprint).firstOrNull?.alias ?? target.alias;
    final hasText = message.trim().isNotEmpty;
    final bytes = hasText ? utf8.encode(message) : null;
    final textFile = bytes == null
        ? null
        : CrossFile(
            name: '消息-${DateTime.now().microsecondsSinceEpoch}.txt',
            fileType: FileType.text,
            size: bytes.length,
            thumbnail: null,
            asset: null,
            path: null,
            bytes: bytes,
          );
    final files = [if (textFile != null) textFile, for (final attachment in draft) ...attachment.files];
    setState(() => _sending = true);
    try {
      final result = await notifier.startSession(
        target: target,
        files: files,
        background: true,
        clearSelection: false,
        onStarted: (id) {
          if (mounted) setState(() => _pendingSession = id);
        },
      );
      if (result == null) {
        _show('发送已取消');
        return;
      }
      notifier.closeSession(result.sessionId, clearSelection: false);
      final results = result.files.values.toList();
      final sent = HashSet<CrossFile>.identity();
      for (var i = 0; i < files.length; i++) {
        if (results[i].status == FileStatus.finished ||
            (identical(files[i], textFile) &&
                files.length == 1 &&
                result.status == SessionStatus.finished &&
                results[i].status == FileStatus.queue)) {
          sent.add(files[i]);
        }
      }
      if (sent.isEmpty) {
        _show(switch (result.status) {
          SessionStatus.declined => '对方拒绝了此次传输',
          SessionStatus.recipientBusy => '对方正在接收其他传输',
          SessionStatus.finished => '对方未接收这些文件',
          _ => '发送未完成，草稿已保留',
        });
        return;
      }
      await _rememberSender(ref, target);
      if (mounted && sent.contains(textFile) && _text.text == message) _text.clear();
      ref.notifier(chatAttachmentsProvider).setState((current) => [
            for (final attachment in current)
              if (attachment.files.any((file) => !sent.contains(file)))
                ChatAttachment(
                  key: attachment.key,
                  label: attachment.label,
                  files: attachment.files.where((file) => !sent.contains(file)).toList(),
                ),
          ]);
      final time = DateTime.now().toUtc();
      try {
        await recordReceiveBatch(ref, [
          for (final (index, file) in files.indexed)
            if (sent.contains(file))
              ReceiveHistoryEntry(
                id: 'out:${result.sessionId}:$index',
                sessionId: 'out:${result.sessionId}',
                fileName: file.name,
                fileType: file.fileType,
                path: file.path,
                savedToGallery: false,
                fileSize: file.size,
                senderAlias: peer,
                senderDeviceType: target.deviceType,
                timestamp: time,
                outgoing: true,
                message: identical(file, textFile) ? message : null,
              ),
        ]);
      } catch (_) {
        _show('已发送，未能保存到聊天历史');
      }
      if (sent.length < files.length) _show('已发送 ${sent.length} 项，剩余内容保留在草稿');
    } catch (_) {
      _show('发送未完成，请检查接收设备和附件');
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
          _pendingSession = null;
        });
      }
    }
  }

  Future<void> _rememberSender(Ref ref, Device device) async {
    final key = chatDeviceKey(device);
    if (_remembered == key) return;
    _remembered = key;
    try {
      await ref.read(persistenceProvider).setChatTarget(key);
    } catch (_) {
      // An unavailable preference store should not prevent sending.
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch(sendTabVmProvider);
    final draft = context.watch(chatAttachmentsProvider);
    final devices = _devices(vm);
    final target = selectChatDevice(
      devices,
      _remembered,
      selected: _selected,
      favorites: vm.favoriteDevices.map((device) => device.fingerprint).where((key) => key.isNotEmpty).toSet(),
    );
    final scanning = context.watch(nearbyDevicesProvider.select((state) => state.runningFavoriteScan || state.runningIps.isNotEmpty));
    final theme = Theme.of(context);
    final palette = WindowsPalette.of(context);

    Widget tool(IconData icon, String label, VoidCallback? action) => WindowsToolbarButton(icon: icon, label: label, onPressed: action);

    Widget deviceChip(Device device) {
      final selected = target != null && chatDeviceKey(device) == chatDeviceKey(target);
      final favorite = vm.favoriteDevices.firstWhereOrNull((item) => item.fingerprint == device.fingerprint);
      return Padding(
        padding: const EdgeInsets.only(right: 5),
        child: ChoiceChip(
          avatar: selected
              ? Icon(Icons.circle, size: 7, color: palette.blue)
              : Icon(favorite == null ? device.deviceType.icon : Icons.favorite_border, size: 14, color: palette.muted),
          label: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 172),
            child: Text(favorite?.alias ?? device.alias, overflow: TextOverflow.ellipsis),
          ),
          selected: selected,
          showCheckmark: false,
          backgroundColor: Colors.transparent,
          selectedColor: palette.selected,
          side: BorderSide(color: selected ? palette.blue.withOpacity(.28) : palette.line),
          shape: const StadiumBorder(),
          labelStyle: TextStyle(color: selected ? palette.blue : palette.text, fontWeight: FontWeight.w500),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onSelected: (_) => _select(device, manual: identical(device, _manualDevice)),
        ),
      );
    }

    final guidance = target == null ? (devices.isEmpty ? '暂无设备，可手动指定' : '请先点选目标设备') : null;
    return Material(
      color: palette.canvas,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 153;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 22, vertical: compact ? 4 : 10),
                child: Row(
                  children: [
                    tool(Icons.attach_file, '添加文件', () => unawaited(_pick(false))),
                    tool(Icons.folder_open_outlined, '添加文件夹', () => unawaited(_pick(true))),
                    tool(Icons.content_paste_outlined, '从剪贴板添加', () => unawaited(_paste())),
                    Expanded(
                      child: Text(
                        _sending ? '发送中…' : guidance ?? '',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
              if (draft.isNotEmpty)
                SizedBox(
                  height: compact ? 29 : 33,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    scrollDirection: Axis.horizontal,
                    itemCount: draft.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 5),
                    itemBuilder: (context, index) {
                      final item = draft[index];
                      return Align(
                        child: InputChip(
                          label: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 185),
                            child: Text(item.label, overflow: TextOverflow.ellipsis),
                          ),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onDeleted: () =>
                              context.ref.notifier(chatAttachmentsProvider).setState((files) => files.where((file) => file != item).toList()),
                        ),
                      );
                    },
                  ),
                ),
              Expanded(
                child: ChatTextField(
                  controller: _text,
                  onSend: () => unawaited(_send(target)),
                  onPaste: () => unawaited(_paste()),
                  expands: true,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(22, 3, 22, compact ? 5 : 9),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          if (devices.isNotEmpty)
                            Flexible(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: devices.map(deviceChip).toList(),
                                ),
                              ),
                            ),
                          tool(
                              Icons.refresh, '刷新设备', scanning ? null : () => unawaited(context.ref.dispatchAsync(StartSmartScan(forceLegacy: true)))),
                          tool(Icons.ads_click, '手动指定设备', () => unawaited(_choose(false))),
                          tool(Icons.favorite_border, '收藏设备', () => unawaited(_choose(true))),
                          tool(Icons.settings_outlined, 'LocalSend 设置', () {
                            unawaited(context.push(() => Scaffold(appBar: AppBar(title: const Text('LocalSend 设置')), body: const SettingsTab())));
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_sending && _pendingSession != null)
                      OutlinedButton(
                        onPressed: () {
                          final id = _pendingSession;
                          if (id != null) context.ref.notifier(sendProvider).cancelSession(id);
                        },
                        style: OutlinedButton.styleFrom(minimumSize: const Size(72, 33), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        child: const Text('取消'),
                      )
                    else
                      Tooltip(
                        message: guidance ?? '发送（Enter）',
                        child: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _text,
                          builder: (context, value, _) => FilledButton(
                            onPressed: !_sending && target != null && (value.text.trim().isNotEmpty || draft.isNotEmpty)
                                ? () => unawaited(_send(target))
                                : null,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(72, 33),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              backgroundColor: palette.blue,
                              foregroundColor: palette.blueInk,
                              disabledBackgroundColor: palette.card,
                              disabledForegroundColor: palette.muted,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                              animationDuration: const Duration(milliseconds: 180),
                            ),
                            child: const Text('发送'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

void insertChatText(TextEditingController controller, String text) {
  final value = controller.value;
  final selection = value.selection;
  final start = selection.isValid ? selection.start : value.text.length;
  final end = selection.isValid ? selection.end : start;
  controller.value = TextEditingValue(
    text: value.text.replaceRange(start, end, text),
    selection: TextSelection.collapsed(offset: start + text.length),
  );
}

class ChatTextField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onPaste;
  final bool expands;

  const ChatTextField({required this.controller, required this.onSend, required this.onPaste, this.expands = false, super.key});

  @override
  Widget build(BuildContext context) => Focus(
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          final pressed = HardwareKeyboard.instance.logicalKeysPressed;
          final control = pressed.contains(LogicalKeyboardKey.controlLeft) || pressed.contains(LogicalKeyboardKey.controlRight);
          if (control && event.logicalKey == LogicalKeyboardKey.keyV) {
            onPaste();
            return KeyEventResult.handled;
          }
          final composing = controller.value.composing;
          if (composing.isValid && !composing.isCollapsed) return KeyEventResult.ignored;
          if (event.logicalKey != LogicalKeyboardKey.enter && event.logicalKey != LogicalKeyboardKey.numpadEnter) {
            return KeyEventResult.ignored;
          }
          if (pressed.contains(LogicalKeyboardKey.shiftLeft) || pressed.contains(LogicalKeyboardKey.shiftRight)) {
            insertChatText(controller, '\n');
          } else {
            onSend();
          }
          return KeyEventResult.handled;
        },
        child: TextField(
          controller: controller,
          minLines: expands ? null : 2,
          maxLines: expands ? null : 4,
          expands: expands,
          textAlignVertical: TextAlignVertical.top,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14),
          decoration: const InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            isDense: true,
            contentPadding: EdgeInsets.fromLTRB(16, 4, 16, 3),
            hintStyle: TextStyle(fontSize: 14),
            hintText: '输入消息或拖入文件 · Shift+Enter 换行',
          ),
        ),
      );
}
