import 'dart:io';

import 'package:dart_progress/database.dart';
import 'package:dart_progress/domain.dart';
import 'package:dart_progress/main.dart';
import 'package:dart_progress/photo_capture.dart';
import 'package:dart_progress/recognition.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const reference = <String, Object>{
  'game': 301,
  'round': 3,
  '1:remaining': 100,
  '2:remaining': 98,
  '3:remaining': 119,
  '4:remaining': 0,
  '4:ppd': 37.6,
  '4:avg': 100.3,
};

Map<String, Object> values(Recognition? result) => {
  'game': ?result?.startPoints,
  'round': ?result?.rounds,
  'limit': ?result?.cricketRoundLimit,
  for (final player
      in (result?.players.entries ??
          const <MapEntry<int, Map<EntryField, double>>>[]))
    for (final metric in player.value.entries)
      '${player.key}:${metric.key.name}': metric.value,
};

Future<void> copyFixture(String name, File target) async {
  // The host fixture server is exposed only through ADB reverse loopback.
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.parse('http://127.0.0.1:8765/$name.png'),
    );
    final response = await request.close();
    if (response.statusCode != 200) {
      throw StateError('Missing benchmark fixture $name');
    }
    await response.pipe(target.openWrite());
  } finally {
    client.close(force: true);
  }
}

void verifyMetadata(Recognition? result, String name, int visible) {
  if (visible == 0) {
    expect(result, isNull, reason: name);
    return;
  }
  if (result == null) {
    // Difficult positive images may be left unresolved. Only the original
    // must meet the specified minimum recall; no uncertain values are offered.
    expect(name, isNot('original'));
    return;
  }
  expect(result.mode, GameMode.x01, reason: name);
  expect(result.machineType, 'HB10', reason: name);
  expect(result.doubleOut, isNull, reason: name);
  expect(result.playerCount, isNull, reason: name);
  expect(
    result.doubleIn,
    result.startPoints == null ? isNull : isTrue,
    reason: name,
  );
  final expectedPlayers = switch (name) {
    'cropped' => [1, 2, 4],
    'missing-labels' => [2, 3, 4],
    _ => [1, 2, 3, 4],
  };
  expect(
    result.players.keys.every(expectedPlayers.contains),
    isTrue,
    reason: name,
  );
  expect(
    result.activePlayer,
    name == 'missing-labels' ? isNull : 4,
    reason: name,
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final capture = PhotoCapture.platform;
  final recognition = const LocalPhotoRecognition();
  final baseline = const LocalPhotoRecognition(correctScreen: false);
  final cases = {
    'original': 8,
    'dim-blur': 8,
    'dim-contrast': 8,
    'perspective': 8,
    'perspective-auto': 8,
    'rotation-90': 8,
    'rotation-180': 8,
    'rotation-270': 8,
    'exif-90': 8,
    'background': 8,
    'background-auto': 8,
    'cropped': 6,
    'missing-labels': 6,
    'x01-ranking': 0,
    'cricket-ranking': 0,
    'cricket-unknown': 0,
    'unknown-x01-like': 0,
    'intermediate': 0,
    'intermediate-missing': 0,
  };
  testWidgets('bundled ML Kit recognizes benchmark photos without network', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final directory = await capture.directory();
      for (final entry in cases.entries) {
        final name = entry.key;
        final service = PhotoCapture(
          directory: capture.directory,
          pick: (_, target) async {
            await copyFixture(name, target);
            return true;
          },
        );
        final photo = (await service.select(PhotoSource.gallery))!;
        try {
          if ([
            'dim-blur',
            'dim-contrast',
            'perspective',
            'perspective-auto',
            'background',
            'background-auto',
          ].contains(name)) {
            final before = await baseline.recognize(
              photo.file,
              cancelled: () => false,
            );
            final baselineValues = values(before);
            final baselineCorrect = baselineValues.entries
                .where((value) => reference[value.key] == value.value)
                .length;
            debugPrint(
              'HB10 raw $name: $baselineCorrect/${entry.value} correct, ${baselineValues.length} offered, players=${before?.players.keys.toList()}, active=${before?.activePlayer}',
            );
            expect(baselineCorrect, baselineValues.length, reason: 'raw $name');
            verifyMetadata(before, name, entry.value);
          }
          final result = await recognition.recognize(
            photo.file,
            cancelled: () => false,
          );
          final actual = values(result);
          final correct = actual.entries
              .where((value) => reference[value.key] == value.value)
              .length;
          debugPrint(
            'HB10 $name: $correct/${entry.value} correct, ${actual.length} offered, players=${result?.players.keys.toList()}, active=${result?.activePlayer}, format=${result?.mode.name}, values=$actual',
          );
          expect(correct, actual.length, reason: name);
          verifyMetadata(result, name, entry.value);
          if (name == 'original') {
            expect(actual, reference);
            expect(result!.players.keys, [1, 2, 3, 4]);
            expect(result.activePlayer, 4);
          }
          if (name == 'missing-labels' && result != null) {
            expect(result.activePlayer, isNull);
            expect(result.players.containsKey(1), isFalse);
            expect(actual.containsKey('4:ppd'), isFalse);
          }
        } finally {
          service.remove(photo);
        }
      }
      expect(directory.listSync(), isEmpty);
    });
  });

  testWidgets('bundled ML Kit recognizes Cricket benchmark photos offline', (
    tester,
  ) async {
    const expected = <String, Object>{
      'limit': 25,
      'round': 3,
      '1:mpr': 3.0,
      '2:mpr': 5.33,
      '3:mpr': 4.33,
      '4:mpr': 7.0,
    };
    final cases = {
      'original': 6,
      'dim-blur': 6,
      'perspective': 6,
      'rotation-90': 6,
      'rotation-180': 6,
      'rotation-270': 6,
      'background': 6,
      'cropped': 5,
      'missing-labels': 5,
      'ranking': 0,
      'unknown': 0,
      'intermediate': 0,
    };
    await tester.runAsync(() async {
      final directory = await capture.directory();
      for (final item in cases.entries) {
        final name = item.key;
        final service = PhotoCapture(
          directory: capture.directory,
          pick: (_, target) async {
            await copyFixture('cricket-$name', target);
            return true;
          },
        );
        final photo = (await service.select(PhotoSource.gallery))!;
        try {
          final result = await recognition.recognize(
            photo.file,
            cancelled: () => false,
          );
          final actual = values(result);
          final correct = actual.entries
              .where((value) => expected[value.key] == value.value)
              .length;
          debugPrint(
            'Cricket $name: $correct/${item.value} correct, ${actual.length} offered, players=${result?.players.keys.toList()}, format=${result?.mode.name}, values=$actual',
          );
          expect(correct, actual.length, reason: name);
          if (item.value == 0) {
            expect(result, isNull, reason: name);
          } else {
            expect(result, isNotNull, reason: name);
            expect(result!.mode, GameMode.cricket, reason: name);
            final ids = switch (name) {
              'cropped' => [1, 2, 3],
              'missing-labels' => [1, 3, 4],
              _ => [1, 2, 3, 4],
            };
            expect(result.players.keys, ids, reason: name);
            expect(result.activePlayer, isNull);
            if (name == 'original') {
              expect(actual, expected);
            }
          }
        } finally {
          service.remove(photo);
        }
      }
      expect(directory.listSync(), isEmpty);
    });
  });

  for (final cricket in [false, true]) {
    testWidgets(
      'real ${cricket ? 'Cricket' : 'X01'} photo recognition goes through player choice and saving',
      (tester) async {
        final directory = await capture.directory();
        final databaseDirectory = await Directory.systemTemp.createTemp(
          'hb10-offline',
        );
        final databaseFile = File('${databaseDirectory.path}/history.sqlite');
        var repository = ProgressDatabase(NativeDatabase(databaseFile));
        addTearDown(() async {
          await repository.close();
          await databaseDirectory.delete(recursive: true);
        });
        final photos = PhotoCapture(
          directory: capture.directory,
          recognition: recognition,
          pick: (_, target) async {
            await copyFixture(
              cricket ? 'cricket-original' : 'original',
              target,
            );
            return true;
          },
        );
        await tester.pumpWidget(
          DartProgressApp(
            repository: repository,
            photos: photos,
            clock: () => DateTime(2026, 12, 29),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Partie erfassen'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Foto auswählen'));
        await tester.pump();
        for (
          var attempt = 0;
          attempt < 120 && find.text('Spieler 4').evaluate().isEmpty;
          attempt++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('Spieler 4'), findsOneWidget);
        await tester.ensureVisible(find.text('Spieler 4'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Spieler 4'));
        await tester.pumpAndSettle();
        final metricField = find.byKey(
          ValueKey(cricket ? EntryField.mpr : EntryField.ppd),
        );
        await tester.scrollUntilVisible(
          metricField,
          350,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(
          tester.widget<TextField>(metricField).controller!.text,
          cricket ? '7' : '37,6',
        );
        await tester.enterText(metricField, cricket ? '6,9' : '37,5');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Speichern'),
          350,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Speichern'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();
        expect(find.text('Dart Progress'), findsOneWidget);
        await repository.close();
        repository = ProgressDatabase(NativeDatabase(databaseFile));
        final entry = (await repository.history()).single;
        if (cricket) {
          expect(entry.mode, GameMode.cricket);
          expect(entry.mpr!.value, 6.9);
          expect(entry.mpr!.origin, ValueOrigin.corrected);
          expect(entry.rounds, 3);
          expect(entry.cricketRoundLimit, 25);
          expect(entry.ppd, isNull);
          expect(entry.avg, isNull);
          expect(entry.remaining, isNull);
        } else {
          expect(entry.ppd!.value, 37.5);
          expect(entry.ppd!.origin, ValueOrigin.corrected);
          expect(entry.avg!.value, 100.3);
          expect(entry.avg!.origin, ValueOrigin.recognized);
          expect(entry.remaining!.value, 0);
        }
        expect(entry.machineType, 'HB10');
        expect(directory.listSync(), isEmpty);
      },
    );
  }
}
