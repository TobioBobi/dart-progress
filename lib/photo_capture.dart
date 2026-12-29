import 'dart:io';

import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

enum PhotoSource { camera, gallery }

/// Each photo owns a directory for its temporary processing files.
class PhotoCapture {
  const PhotoCapture({required this.directory, required this.pick});

  static const _channel = MethodChannel('dart_progress/photos');
  static final platform = PhotoCapture(
    directory: () async =>
        Directory((await _channel.invokeMethod<String>('directory'))!),
    pick: (source, target) async =>
        await _channel.invokeMethod<bool>('pick', {
          'source': source.name,
          'path': target.path,
        }) ??
        false,
  );

  final Future<Directory> Function() directory;
  final Future<bool> Function(PhotoSource source, File target) pick;

  Future<void> cleanStartup() async {
    final root = await directory();
    if (root.existsSync()) root.deleteSync(recursive: true);
    root.createSync(recursive: true);
  }

  Future<File?> select(PhotoSource source, {File? previous}) async {
    final root = await directory();
    final folder = Directory('${root.path}/${const Uuid().v4()}')
      ..createSync(recursive: true);
    final target = File('${folder.path}/photo.jpg');
    try {
      if (!await pick(source, target)) {
        remove(target);
        return null;
      }
      if (!target.existsSync() || target.lengthSync() == 0) {
        throw StateError('Empty photo');
      }
      if (previous != null) remove(previous);
      return target;
    } catch (_) {
      remove(target);
      rethrow;
    }
  }

  void remove(File photo) {
    final folder = photo.parent;
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  }
}
