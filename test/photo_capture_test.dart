import 'dart:io';

import 'package:dart_progress/photo_capture.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('startup, replacement and discard clean only app-owned files', () async {
    final root = Directory.systemTemp.createTempSync('photo-test');
    addTearDown(() => root.deleteSync(recursive: true));
    final cache = Directory('${root.path}/capture')..createSync();
    final original = File('${root.path}/gallery.jpg')
      ..writeAsStringSync('original');
    File('${cache.path}/orphan').writeAsStringSync('orphan');
    final service = PhotoCapture(
      directory: () async => cache,
      pick: (source, target) async {
        original.copySync(target.path);
        return true;
      },
    );
    await service.cleanStartup();
    expect(cache.listSync(), isEmpty);
    final first = (await service.select(PhotoSource.gallery))!;
    final second = (await service.select(PhotoSource.camera, previous: first))!;
    expect(first.file.existsSync(), isFalse);
    expect(second.file.existsSync(), isTrue);
    service.remove(second);
    expect(cache.listSync(), isEmpty);
    expect(original.readAsStringSync(), 'original');
  });

  test('cancelled and failed picks clean their own work and preserve the previous photo', () async {
    final root = Directory.systemTemp.createTempSync('photo-failure-test');
    addTearDown(() => root.deleteSync(recursive: true));
    var status = 'success';
    final service = PhotoCapture(
      directory: () async => root,
      pick: (source, target) async {
        target.writeAsStringSync('temporary');
        File('${target.parent.path}/processing').writeAsStringSync('work');
        if (status == 'failed') throw StateError('unreadable');
        return status == 'success';
      },
    );
    final original = (await service.select(PhotoSource.gallery))!;
    status = 'cancelled';
    expect(
      await service.select(PhotoSource.camera, previous: original),
      isNull,
    );
    expect(root.listSync(), hasLength(1));
    status = 'failed';
    await expectLater(
      service.select(PhotoSource.gallery, previous: original),
      throwsStateError,
    );
    expect(root.listSync(), hasLength(1));
    expect(original.file.existsSync(), isTrue);
    service.remove(original);
    expect(root.listSync(), isEmpty);
  });
}
