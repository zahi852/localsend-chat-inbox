// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, unnecessary_cast
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'receive_history_entry.dart';

class ReceiveHistoryEntryMapper extends ClassMapperBase<ReceiveHistoryEntry> {
  ReceiveHistoryEntryMapper._();

  static ReceiveHistoryEntryMapper? _instance;
  static ReceiveHistoryEntryMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReceiveHistoryEntryMapper._());
      FileTypeMapper.ensureInitialized();
      DeviceTypeMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ReceiveHistoryEntry';

  static String _$id(ReceiveHistoryEntry v) => v.id;
  static const Field<ReceiveHistoryEntry, String> _f$id = Field('id', _$id);
  static String _$fileName(ReceiveHistoryEntry v) => v.fileName;
  static const Field<ReceiveHistoryEntry, String> _f$fileName = Field('fileName', _$fileName);
  static FileType _$fileType(ReceiveHistoryEntry v) => v.fileType;
  static const Field<ReceiveHistoryEntry, FileType> _f$fileType = Field('fileType', _$fileType);
  static String? _$path(ReceiveHistoryEntry v) => v.path;
  static const Field<ReceiveHistoryEntry, String> _f$path = Field('path', _$path);
  static bool _$savedToGallery(ReceiveHistoryEntry v) => v.savedToGallery;
  static const Field<ReceiveHistoryEntry, bool> _f$savedToGallery = Field('savedToGallery', _$savedToGallery);
  static int _$fileSize(ReceiveHistoryEntry v) => v.fileSize;
  static const Field<ReceiveHistoryEntry, int> _f$fileSize = Field('fileSize', _$fileSize);
  static String _$senderAlias(ReceiveHistoryEntry v) => v.senderAlias;
  static const Field<ReceiveHistoryEntry, String> _f$senderAlias = Field('senderAlias', _$senderAlias);
  static DateTime _$timestamp(ReceiveHistoryEntry v) => v.timestamp;
  static const Field<ReceiveHistoryEntry, DateTime> _f$timestamp = Field('timestamp', _$timestamp);
  static String? _$sessionId(ReceiveHistoryEntry v) => v.sessionId;
  static const Field<ReceiveHistoryEntry, String> _f$sessionId = Field('sessionId', _$sessionId, opt: true);
  static String? _$message(ReceiveHistoryEntry v) => v.message;
  static const Field<ReceiveHistoryEntry, String> _f$message = Field('message', _$message, opt: true);
  static DeviceType? _$senderDeviceType(ReceiveHistoryEntry v) => v.senderDeviceType;
  static const Field<ReceiveHistoryEntry, DeviceType> _f$senderDeviceType = Field('senderDeviceType', _$senderDeviceType, opt: true);
  static bool? _$outgoing(ReceiveHistoryEntry v) => v.outgoing;
  static const Field<ReceiveHistoryEntry, bool> _f$outgoing = Field('outgoing', _$outgoing, opt: true);

  @override
  final MappableFields<ReceiveHistoryEntry> fields = const {
    #id: _f$id,
    #fileName: _f$fileName,
    #fileType: _f$fileType,
    #path: _f$path,
    #savedToGallery: _f$savedToGallery,
    #fileSize: _f$fileSize,
    #senderAlias: _f$senderAlias,
    #timestamp: _f$timestamp,
    #sessionId: _f$sessionId,
    #message: _f$message,
    #senderDeviceType: _f$senderDeviceType,
    #outgoing: _f$outgoing,
  };

  static ReceiveHistoryEntry _instantiate(DecodingData data) {
    return ReceiveHistoryEntry(
        id: data.dec(_f$id),
        fileName: data.dec(_f$fileName),
        fileType: data.dec(_f$fileType),
        path: data.dec(_f$path),
        savedToGallery: data.dec(_f$savedToGallery),
        fileSize: data.dec(_f$fileSize),
        senderAlias: data.dec(_f$senderAlias),
        timestamp: data.dec(_f$timestamp),
        sessionId: data.dec(_f$sessionId),
        message: data.dec(_f$message),
        senderDeviceType: data.dec(_f$senderDeviceType),
        outgoing: data.dec(_f$outgoing));
  }

  @override
  final Function instantiate = _instantiate;

  static ReceiveHistoryEntry fromJson(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ReceiveHistoryEntry>(map);
  }

  static ReceiveHistoryEntry deserialize(String json) {
    return ensureInitialized().decodeJson<ReceiveHistoryEntry>(json);
  }
}

mixin ReceiveHistoryEntryMappable {
  String serialize() {
    return ReceiveHistoryEntryMapper.ensureInitialized().encodeJson<ReceiveHistoryEntry>(this as ReceiveHistoryEntry);
  }

  Map<String, dynamic> toJson() {
    return ReceiveHistoryEntryMapper.ensureInitialized().encodeMap<ReceiveHistoryEntry>(this as ReceiveHistoryEntry);
  }

  ReceiveHistoryEntryCopyWith<ReceiveHistoryEntry, ReceiveHistoryEntry, ReceiveHistoryEntry> get copyWith =>
      _ReceiveHistoryEntryCopyWithImpl(this as ReceiveHistoryEntry, $identity, $identity);
  @override
  String toString() {
    return ReceiveHistoryEntryMapper.ensureInitialized().stringifyValue(this as ReceiveHistoryEntry);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (runtimeType == other.runtimeType && ReceiveHistoryEntryMapper.ensureInitialized().isValueEqual(this as ReceiveHistoryEntry, other));
  }

  @override
  int get hashCode {
    return ReceiveHistoryEntryMapper.ensureInitialized().hashValue(this as ReceiveHistoryEntry);
  }
}

extension ReceiveHistoryEntryValueCopy<$R, $Out> on ObjectCopyWith<$R, ReceiveHistoryEntry, $Out> {
  ReceiveHistoryEntryCopyWith<$R, ReceiveHistoryEntry, $Out> get $asReceiveHistoryEntry =>
      $base.as((v, t, t2) => _ReceiveHistoryEntryCopyWithImpl(v, t, t2));
}

abstract class ReceiveHistoryEntryCopyWith<$R, $In extends ReceiveHistoryEntry, $Out> implements ClassCopyWith<$R, $In, $Out> {
  $R call(
      {String? id,
      String? fileName,
      FileType? fileType,
      String? path,
      bool? savedToGallery,
      int? fileSize,
      String? senderAlias,
      DateTime? timestamp,
      String? sessionId,
      String? message,
      DeviceType? senderDeviceType,
      bool? outgoing});
  ReceiveHistoryEntryCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ReceiveHistoryEntryCopyWithImpl<$R, $Out> extends ClassCopyWithBase<$R, ReceiveHistoryEntry, $Out>
    implements ReceiveHistoryEntryCopyWith<$R, ReceiveHistoryEntry, $Out> {
  _ReceiveHistoryEntryCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ReceiveHistoryEntry> $mapper = ReceiveHistoryEntryMapper.ensureInitialized();
  @override
  $R call(
          {String? id,
          String? fileName,
          FileType? fileType,
          Object? path = $none,
          bool? savedToGallery,
          int? fileSize,
          String? senderAlias,
          DateTime? timestamp,
          Object? sessionId = $none,
          Object? message = $none,
          Object? senderDeviceType = $none,
          Object? outgoing = $none}) =>
      $apply(FieldCopyWithData({
        if (id != null) #id: id,
        if (fileName != null) #fileName: fileName,
        if (fileType != null) #fileType: fileType,
        if (path != $none) #path: path,
        if (savedToGallery != null) #savedToGallery: savedToGallery,
        if (fileSize != null) #fileSize: fileSize,
        if (senderAlias != null) #senderAlias: senderAlias,
        if (timestamp != null) #timestamp: timestamp,
        if (sessionId != $none) #sessionId: sessionId,
        if (message != $none) #message: message,
        if (senderDeviceType != $none) #senderDeviceType: senderDeviceType,
        if (outgoing != $none) #outgoing: outgoing
      }));
  @override
  ReceiveHistoryEntry $make(CopyWithData data) => ReceiveHistoryEntry(
      id: data.get(#id, or: $value.id),
      fileName: data.get(#fileName, or: $value.fileName),
      fileType: data.get(#fileType, or: $value.fileType),
      path: data.get(#path, or: $value.path),
      savedToGallery: data.get(#savedToGallery, or: $value.savedToGallery),
      fileSize: data.get(#fileSize, or: $value.fileSize),
      senderAlias: data.get(#senderAlias, or: $value.senderAlias),
      timestamp: data.get(#timestamp, or: $value.timestamp),
      sessionId: data.get(#sessionId, or: $value.sessionId),
      message: data.get(#message, or: $value.message),
      senderDeviceType: data.get(#senderDeviceType, or: $value.senderDeviceType),
      outgoing: data.get(#outgoing, or: $value.outgoing));

  @override
  ReceiveHistoryEntryCopyWith<$R2, ReceiveHistoryEntry, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _ReceiveHistoryEntryCopyWithImpl($value, $cast, t);
}
