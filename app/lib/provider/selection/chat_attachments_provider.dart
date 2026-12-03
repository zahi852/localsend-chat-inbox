import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/util/native/cross_file_converters.dart';
import 'package:path/path.dart' as p;
import 'package:refena_flutter/refena_flutter.dart';

class ChatAttachment {
  final String key;
  final String label;
  final List<CrossFile> files;

  const ChatAttachment({required this.key, required this.label, required this.files});
}

final chatAttachmentsProvider = StateProvider<List<ChatAttachment>>((_) => []);

void addChatAttachments(Ref ref, List<ChatAttachment> additions) {
  ref.notifier(chatAttachmentsProvider).setState((current) {
    final keys = current.map((item) => item.key).toSet();
    return [...current, ...additions.where((item) => keys.add(item.key))];
  });
}

Future<int> addChatPaths(Ref ref, Iterable<String> paths) async {
  final additions = <ChatAttachment>[];
  var unavailable = 0;
  for (final path in paths) {
    try {
      final type = await FileSystemEntity.type(path);
      final List<CrossFile> files;
      if (type == FileSystemEntityType.directory) {
        files = await CrossFileConverters.convertDirectory(path, followLinks: false).toList();
      } else if (type == FileSystemEntityType.file) {
        files = [await CrossFileConverters.convertXFile(XFile(path))];
      } else {
        unavailable++;
        continue;
      }
      if (files.isEmpty) {
        unavailable++;
        continue;
      }
      final name = p.basename(path);
      additions.add(ChatAttachment(
        key: p.normalize(p.absolute(path)).toLowerCase(),
        label: type == FileSystemEntityType.directory ? '$name · ${files.length} 个文件' : name,
        files: files,
      ));
    } on FileSystemException {
      unavailable++;
    }
  }
  if (additions.isNotEmpty) addChatAttachments(ref, additions);
  return unavailable;
}
