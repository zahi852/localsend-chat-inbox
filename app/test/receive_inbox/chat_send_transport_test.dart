import 'dart:convert';
import 'dart:io';

import 'package:common/common.dart';
import 'package:dart_mappable/dart_mappable.dart';
import 'package:dio/dio.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/provider/dio_provider.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:test/test.dart';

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

CrossFile _file(String name, String text, FileType type) {
  final bytes = utf8.encode(text);
  return CrossFile(name: name, size: bytes.length, fileType: type, path: null, bytes: bytes, thumbnail: null, asset: null);
}

void main() {
  test('chat sends text by preview and sends mixed content as one file session', () async {
    MapperContainer.globals.use(const FileDtoMapper());
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final ref = RefenaContainer(overrides: [
      deviceFullInfoProvider.overrideWithBuilder((_) => _device('sender')),
      dioProvider.overrideWithBuilder((_) => DioCollection(startupCheckAnotherInstance: dio, discovery: dio, longLiving: dio)),
    ]);
    final prepares = <Map<String, dynamic>>[];
    final received = <String, String>{};
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      if (request.uri.path.endsWith('/prepare-upload')) {
        final json = jsonDecode(body) as Map<String, dynamic>;
        final files = (json['files'] as Map).cast<String, dynamic>();
        prepares.add(files);
        if (files.length == 1 && files.values.single['preview'] != null) {
          request.response.statusCode = HttpStatus.noContent;
        } else {
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode({
            'sessionId': 'remote',
            'files': {for (final id in files.keys) id: 'token'}
          }));
        }
      } else if (request.uri.path.endsWith('/upload')) {
        received[request.uri.queryParameters['fileId']!] = body;
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });
    final target = _device('receiver', port: server.port);
    final notifier = ref.notifier(sendProvider);
    ref.redux(selectedSendingFilesProvider).dispatch(AddMessageAction(message: '左侧发送页的草稿'));
    final text = _file('消息.txt', '中文消息', FileType.text);
    final image = _file('图片.png', 'image-data', FileType.image);
    final textResult = await notifier.startSession(target: target, files: [text], background: true, clearSelection: false);
    expect(textResult?.status, SessionStatus.finished);
    expect(prepares.single.values.single['preview'], '中文消息');
    expect(received, isEmpty);
    final mixed = await notifier.startSession(target: target, files: [text, image], background: true, clearSelection: false);
    expect(mixed?.status, SessionStatus.finished);
    expect(mixed?.files.values.map((entry) => entry.status), [FileStatus.finished, FileStatus.finished]);
    expect(prepares.last.values.map((entry) => entry['fileName']), ['消息.txt', '图片.png']);
    expect(received.values, containsAll(['中文消息', 'image-data']));
    expect(ref.read(sendProvider), isEmpty);
    expect(utf8.decode(ref.read(selectedSendingFilesProvider).single.bytes!), '左侧发送页的草稿');
  });
}
