import 'dart:io';

import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import 'recognition.dart';

enum PhotoSource { camera, gallery }

/// A photo copied into an app-owned capture directory.
class CapturedPhoto {
  const CapturedPhoto._(this.file);

  final File file;
}

/// Each photo owns a directory for its temporary processing files.
class PhotoCapture {
  const PhotoCapture({
    required this.directory,
    required this.pick,
    this.recognition,
  });

  static const _channel = MethodChannel('dart_progress/photos');
  static final platform = PhotoCapture(
    recognition: const LocalPhotoRecognition(),
    directory: () async =>
        Directory((await _channel.invokeMethod<String>('directory'))!),
    pick: (source, target) async =>
        await _channel.invokeMethod<bool>('pick', {
          'source': source.name,
          'path': target.path,
        }) ??
        false,
  );

  final PhotoRecognition? recognition;
  final Future<Directory> Function() directory;
  final Future<bool> Function(PhotoSource source, File target) pick;

  Future<void> cleanStartup() async {
    final root = await directory();
    if (root.existsSync()) root.deleteSync(recursive: true);
    root.createSync(recursive: true);
  }

  Future<CapturedPhoto?> select(
    PhotoSource source, {
    CapturedPhoto? previous,
  }) async {
    final root = await directory();
    final folder = Directory('${root.path}/${const Uuid().v4()}')
      ..createSync(recursive: true);
    final target = CapturedPhoto._(File('${folder.path}/photo.jpg'));
    try {
      if (!await pick(source, target.file)) {
        remove(target);
        return null;
      }
      if (!target.file.existsSync() || target.file.lengthSync() == 0) {
        throw StateError('Empty photo');
      }
      if (previous != null) remove(previous);
      return target;
    } catch (_) {
      remove(target);
      rethrow;
    }
  }

  void remove(CapturedPhoto photo) {
    final folder = photo.file.parent;
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  }
}
