import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dart_progress/backup.dart';
import 'package:dart_progress/domain.dart';
import 'package:dart_progress/main.dart';
import 'package:dart_progress/photo_capture.dart';
import 'package:dart_progress/recognition.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryRepository implements ResultRepository {
  final entries = <ResultEntry>[];
  bool fail = false;
  Completer<void>? pending;
  int attempts = 0;
  int profiles = 0;
  String? selection;
  String profileId = 'profile';
  @override
  Future<void> replaceData(String profileId, List<ResultEntry> entries) async {
    if (fail) throw StateError('unavailable');
    await pending?.future;
    this.profileId = profileId;
    this.entries
      ..clear()
      ..addAll(entries);
  }

  @override
  Future<String?> statisticsSelection() async => selection;
  @override
  Future<void> saveStatisticsSelection(String selection) async {
    this.selection = selection;
  }

  @override
  Future<String> personalProfile() async {
    profiles++;
    return profileId;
  }

  @override
  Future<List<ResultEntry>> history() async => entries.reversed.toList();
  @override
  Future<void> save(ResultEntry entry) async {
    attempts++;
    if (fail) throw StateError('unavailable');
    await pending?.future;
    entries.add(entry);
  }
}

Future<void> start(
  WidgetTester tester,
  MemoryRepository repository, {
  PhotoCapture? photos,
}) async {
  await tester.pumpWidget(
    DartProgressApp(
      repository: repository,
      photos: photos,
      clock: () => DateTime(2026, 12, 29, 18, 30),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openCapture(WidgetTester tester) async {
  await tester.tap(find.text('Partie erfassen'));
  await tester.pumpAndSettle();
}

Future<void> reveal(
  WidgetTester tester,
  Finder finder, {
  double delta = 250,
}) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> enter(
  WidgetTester tester,
  EntryField field,
  String value, {
  double delta = 250,
}) async {
  final finder = find.byKey(ValueKey(field));
  await reveal(tester, finder, delta: delta);
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await reveal(tester, find.text('Speichern'));
  await tester.tap(find.text('Speichern'));
  await tester.pumpAndSettle();
}

class PendingRecognition implements PhotoRecognition {
  bool wasCancelled = false;
  @override
  Future<void> cancel(File photo) async {
    wasCancelled = true;
  }

  final pending = Completer<Recognition?>();
  @override
  Future<Recognition?> recognize(
    File photo, {
    required bool Function() cancelled,
  }) => pending.future;
}

void main() {
  testWidgets('existing manual values survive declining a photo replacement', (
    tester,
  ) async {
    final repository = MemoryRepository();
    final root = Directory.systemTemp.createTempSync('ocr-manual');
    addTearDown(() => root.deleteSync(recursive: true));
    var picks = 0;
    final photos = PhotoCapture(
      directory: () async => root,
      recognition: PendingRecognition(),
      pick: (_, _) async {
        picks++;
        return false;
      },
    );
    await start(tester, repository, photos: photos);
    await openCapture(tester);
    await enter(tester, EntryField.ppd, '15');
    final pick = find.text('Foto ausw\u00e4hlen');
    await reveal(tester, pick, delta: -250);
    await tester.tap(pick);
    await tester.pumpAndSettle();
    expect(find.text('Foto verwenden?'), findsOneWidget);
    await tester.tap(find.text('Weiter erfassen'));
    await tester.pumpAndSettle();
    expect(picks, 0);
    final ppd = find.byKey(const ValueKey(EntryField.ppd));
    await reveal(tester, ppd);
    expect(tester.widget<TextField>(ppd).controller!.text, '15');
  });

  for (final (label, result) in <(String, Recognition?)>[
    (
      'single player',
      const Recognition(
        players: {
          4: {EntryField.remaining: 0},
        },
      ),
    ),
    ('failed recognition', null),
  ]) {
    testWidgets('$label can be saved with partial values', (tester) async {
      final repository = MemoryRepository();
      final root = Directory.systemTemp.createTempSync('ocr-single');
      addTearDown(() => root.deleteSync(recursive: true));
      final recognition = PendingRecognition();
      final photos = PhotoCapture(
        directory: () async => root,
        recognition: recognition,
        pick: (_, target) async {
          target.writeAsBytesSync(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aZ1sAAAAASUVORK5CYII=',
            ),
          );
          return true;
        },
      );
      await start(tester, repository, photos: photos);
      await openCapture(tester);
      await tester.tap(find.text('Foto ausw\u00e4hlen'));
      await tester.pump();
      await tester.pump();
      recognition.pending.complete(result);
      await tester.pumpAndSettle();
      if (result == null) {
        expect(find.textContaining('Keine Statistik erkannt'), findsOneWidget);
      }
      await enter(tester, EntryField.ppd, '12');
      await save(tester);
      final entry = repository.entries.single;
      expect(entry.ppd!.origin, ValueOrigin.manual);
      expect(entry.remaining?.value, result == null ? null : 0);
      expect(
        entry.remaining?.origin,
        result == null ? null : ValueOrigin.recognized,
      );
      expect(root.listSync(), isEmpty);
    });
  }

  testWidgets(
    'cancelling recognition ignores a late result and permits a manual entry',
    (tester) async {
      final repository = MemoryRepository();
      final root = Directory.systemTemp.createTempSync('ocr-cancel');
      addTearDown(() => root.deleteSync(recursive: true));
      final recognition = PendingRecognition();
      final photos = PhotoCapture(
        directory: () async => root,
        recognition: recognition,
        pick: (_, target) async {
          target.writeAsBytesSync(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aZ1sAAAAASUVORK5CYII=',
            ),
          );
          return true;
        },
      );
      await start(tester, repository, photos: photos);
      await openCapture(tester);
      await tester.tap(find.text('Foto ausw\u00e4hlen'));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Erkennung abbrechen'));
      await tester.pumpAndSettle();
      expect(recognition.wasCancelled, isTrue);
      recognition.pending.complete(
        const Recognition(
          players: {
            4: {EntryField.ppd: 37.6},
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Spieler 4'), findsNothing);
      await enter(tester, EntryField.ppd, '12');
      await save(tester);
      expect(repository.entries.single.ppd!.value, 12);
      expect(repository.entries.single.ppd!.origin, ValueOrigin.manual);
      expect(root.listSync(), isEmpty);
    },
  );

  testWidgets(
    'OCR waits for player selection, confirms switching and saves corrected and recognized metrics',
    (tester) async {
      final repository = MemoryRepository();
      final root = Directory.systemTemp.createTempSync('ocr-widget');
      addTearDown(() => root.deleteSync(recursive: true));
      final recognition = PendingRecognition();
      final photos = PhotoCapture(
        directory: () async => root,
        recognition: recognition,
        pick: (_, target) async {
          target.writeAsBytesSync(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aZ1sAAAAASUVORK5CYII=',
            ),
          );
          return true;
        },
      );
      await start(tester, repository, photos: photos);
      await openCapture(tester);
      await tester.tap(find.text('Foto auswählen'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Foto wird ausgewertet …'), findsOneWidget);
      recognition.pending.complete(
        const Recognition(
          startPoints: 301,
          doubleIn: true,
          rounds: 3,
          players: {
            1: {EntryField.remaining: 100},
            4: {
              EntryField.remaining: 0,
              EntryField.ppd: 37.6,
              EntryField.avg: 100.3,
            },
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spieler 1'));
      await tester.pumpAndSettle();
      await enter(tester, EntryField.ppd, '15');
      await reveal(tester, find.text('Spieler 4'), delta: -250);
      await tester.tap(find.text('Spieler 4'));
      await tester.pumpAndSettle();
      expect(find.text('Spieler wechseln?'), findsOneWidget);
      await tester.tap(find.text('Weiter erfassen'));
      await tester.pumpAndSettle();
      final ppdField = find.byKey(const ValueKey(EntryField.ppd));
      await reveal(tester, ppdField);
      expect(tester.widget<TextField>(ppdField).controller!.text, '15');
      await reveal(tester, find.text('Spieler 4'), delta: -250);
      await tester.tap(find.text('Spieler 4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verwerfen'));
      await tester.pumpAndSettle();
      await enter(tester, EntryField.ppd, '37,5');
      await save(tester);
      final entry = repository.entries.single;
      expect(entry.ppd!.value, 37.5);
      expect(entry.ppd!.origin, ValueOrigin.corrected);
      expect(entry.avg!.value, 100.3);
      expect(entry.avg!.origin, ValueOrigin.recognized);
      expect(entry.remaining!.value, 0);
      expect(entry.machineType, 'HB10');
      expect(entry.startPoints, 301);
      expect(root.listSync(), isEmpty);
    },
  );

  for (final single in [false, true]) {
    testWidgets(
      'Cricket photo with ${single ? 'one player' : 'player switching'} saves only own MPR',
      (tester) async {
        final repository = MemoryRepository();
        final root = Directory.systemTemp.createTempSync('ocr-cricket');
        addTearDown(() => root.deleteSync(recursive: true));
        final recognition = PendingRecognition();
        final photos = PhotoCapture(
          directory: () async => root,
          recognition: recognition,
          pick: (_, target) async {
            target.writeAsBytesSync(
              base64Decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aZ1sAAAAASUVORK5CYII=',
              ),
            );
            return true;
          },
        );
        await start(tester, repository, photos: photos);
        await openCapture(tester);
        await tester.tap(find.text('Foto auswählen'));
        await tester.pump();
        await tester.pump();
        recognition.pending.complete(
          Recognition(
            mode: GameMode.cricket,
            rounds: 3,
            cricketRoundLimit: 25,
            players: {
              if (!single) 1: {EntryField.mpr: 3},
              4: {EntryField.mpr: 7},
            },
          ),
        );
        await tester.pumpAndSettle();
        if (!single) {
          await tester.tap(find.text('Spieler 1'));
          await tester.pumpAndSettle();
          await enter(tester, EntryField.mpr, '3,5');
          await reveal(tester, find.text('Spieler 4'), delta: -250);
          await tester.tap(find.text('Spieler 4'));
          await tester.pumpAndSettle();
          expect(find.text('Spieler wechseln?'), findsOneWidget);
          await tester.tap(find.text('Verwerfen'));
          await tester.pumpAndSettle();
        }
        final field = find.byKey(const ValueKey(EntryField.mpr));
        await reveal(tester, field);
        expect(tester.widget<TextField>(field).controller!.text, '7');
        await save(tester);
        final entry = repository.entries.single;
        expect(entry.mode, GameMode.cricket);
        expect(entry.mpr!.value, 7);
        expect(entry.mpr!.origin, ValueOrigin.recognized);
        expect(entry.rounds, 3);
        expect(entry.cricketRoundLimit, 25);
        expect(entry.ppd, isNull);
        expect(entry.remaining, isNull);
        expect(root.listSync(), isEmpty);
      },
    );
  }

  testWidgets(
    'Fotoauswahl, Ersatz, Ablehnung, Speicherfehler und Speicherung',
    (tester) async {
      final repository = MemoryRepository()..fail = true;
      final root = Directory.systemTemp.createTempSync('capture-widget');
      addTearDown(() => root.deleteSync(recursive: true));
      final sources = <PhotoSource>[];
      var denied = true;
      var cancelled = false;
      final photos = PhotoCapture(
        directory: () async => root,
        pick: (source, target) async {
          sources.add(source);
          if (source == PhotoSource.camera && denied) {
            throw PlatformException(code: 'denied');
          }
          if (cancelled) return false;
          target.writeAsBytesSync(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aZ1sAAAAASUVORK5CYII=',
            ),
          );
          return true;
        },
      );
      await start(tester, repository, photos: photos);
      await openCapture(tester);
      await tester.tap(find.text('Foto aufnehmen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Kamerazugriff'), findsOneWidget);
      await tester.tap(find.text('Foto auswählen'));
      await tester.pumpAndSettle();
      final first = root.listSync().single.path;
      expect(find.byKey(const ValueKey('capture-photo')), findsOneWidget);
      await tester.tap(find.byTooltip('Foto vergrößern'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byTooltip('Foto schließen'));
      await tester.pumpAndSettle();
      cancelled = true;
      await tester.tap(find.text('Foto auswählen'));
      await tester.pumpAndSettle();
      expect(root.listSync().single.path, first);
      cancelled = false;
      denied = false;
      await tester.tap(find.text('Foto aufnehmen'));
      await tester.pumpAndSettle();
      expect(root.listSync().single.path, isNot(first));
      await enter(tester, EntryField.ppd, '12');
      await save(tester);
      expect(root.listSync(), hasLength(1));
      repository.fail = false;
      await save(tester);
      expect(root.listSync(), isEmpty);
      expect(repository.entries.single.captureMethod, CaptureMethod.photo);
      expect(repository.entries.single.ppd!.origin, ValueOrigin.manual);
      expect(sources, [
        PhotoSource.camera,
        PhotoSource.gallery,
        PhotoSource.gallery,
        PhotoSource.camera,
      ]);
      await openCapture(tester);
      await tester.tap(find.text('Foto auswählen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Abbrechen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weiter erfassen'));
      await tester.pumpAndSettle();
      expect(root.listSync(), hasLength(1));
      await tester.tap(find.byTooltip('Abbrechen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verwerfen'));
      await tester.pumpAndSettle();
      expect(root.listSync(), isEmpty);
      await openCapture(tester);
      denied = true;
      await tester.tap(find.text('Foto aufnehmen'));
      await tester.pumpAndSettle();
      await enter(tester, EntryField.ppd, '10');
      await save(tester);
      expect(repository.entries.last.captureMethod, CaptureMethod.manual);
    },
  );
  testWidgets('Cricket mit bekanntem Ergebnis und unbekannter MPR speichern', (
    tester,
  ) async {
    final repository = MemoryRepository();
    await start(tester, repository);
    await openCapture(tester);
    await tester.tap(find.text('Cricket'));
    await tester.pumpAndSettle();
    final outcome = find.byKey(const ValueKey(EntryField.outcome));
    await reveal(tester, outcome);
    await tester.tap(outcome);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gewonnen').last);
    await tester.pumpAndSettle();
    await save(tester);
    expect(repository.entries.single.mode, GameMode.cricket);
    expect(repository.entries.single.outcome, GameOutcome.won);
    expect(repository.entries.single.mpr, isNull);
  });
  testWidgets(
    'Cricket-Modus prüft Mindestangaben und erhält den Entwurf bei Wechsel und Speicherfehler',
    (tester) async {
      final repository = MemoryRepository();
      await start(tester, repository);
      await openCapture(tester);
      await enter(tester, EntryField.ppd, '12');
      await reveal(tester, find.text('Cricket'), delta: -250);
      await tester.tap(find.text('Cricket'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(repository.entries, isEmpty);
      expect(find.textContaining('Mindestens eine Kennzahl'), findsWidgets);
      await enter(tester, EntryField.mpr, '9,5', delta: -250);
      await save(tester);
      expect(find.textContaining('Maximal 9 Marks'), findsWidgets);
      await enter(tester, EntryField.mpr, '2,5', delta: -250);
      await reveal(tester, find.text('X01'), delta: -250);
      await tester.tap(find.text('X01'));
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(const ValueKey(EntryField.ppd)));
      expect(find.text('12'), findsOneWidget);
      await reveal(tester, find.text('Cricket'), delta: -250);
      await tester.tap(find.text('Cricket'));
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(const ValueKey(EntryField.mpr)));
      await tester.tap(find.byTooltip('Abbrechen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weiter erfassen'));
      await tester.pumpAndSettle();
      expect(find.text('2,5'), findsOneWidget);
      repository.fail = true;
      await save(tester);
      expect(find.textContaining('Speichern fehlgeschlagen'), findsOneWidget);
      repository.fail = false;
      repository.pending = Completer<void>();
      await tester.tap(find.text('Speichern'));
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(repository.attempts, 2);
      repository.pending!.complete();
      await tester.pumpAndSettle();
      expect(repository.entries.single.mpr!.value, 2.5);
      expect(repository.entries.single.ppd, isNull);
      expect(repository.entries.single.cricketRoundLimit, isNull);
    },
  );
  testWidgets('Cricket erfassen und mit X01 in der Historie anzeigen', (
    tester,
  ) async {
    final repository = MemoryRepository();
    await start(tester, repository);
    await openCapture(tester);
    await enter(tester, EntryField.ppd, '12');
    await save(tester);
    await openCapture(tester);
    await tester.tap(find.text('Cricket'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey(EntryField.startPoints)), findsNothing);
    expect(find.byKey(const ValueKey('Double Out')), findsNothing);
    await enter(tester, EntryField.cricketRoundLimit, '25');
    await enter(tester, EntryField.rounds, '12');
    await enter(tester, EntryField.mpr, '0');
    expect(find.byKey(const ValueKey(EntryField.ppd)), findsNothing);
    await save(tester);
    final cricket = repository.entries.last;
    expect(cricket.mode, GameMode.cricket);
    expect(cricket.cricketRoundLimit, 25);
    expect(cricket.rounds, 12);
    expect(cricket.mpr!.value, 0);
    expect(cricket.ppd, isNull);
    await tester.tap(find.text('Spielhistorie'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PPD: 12'), findsOneWidget);
    expect(find.textContaining('MPR: 0'), findsOneWidget);
    await tester.tap(find.textContaining('MPR: 0'));
    await tester.pumpAndSettle();
    expect(find.text('Rundenlimit'), findsOneWidget);
    await reveal(tester, find.textContaining('Marks pro Runde'));
    expect(find.textContaining('Manuell eingegeben'), findsOneWidget);
    expect(find.text('Startpunktzahl'), findsNothing);
  });
  testWidgets('Sicherung wartet auf Abschluss und ermöglicht erneuten Export', (
    tester,
  ) async {
    final repository = MemoryRepository();
    final calls = <MethodCall>[];
    var response = Completer<bool>();
    const channel = MethodChannel('dart_progress/backup');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return response.future;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await start(tester, repository);
    expect(calls, isEmpty);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    final export = find.text('Datensicherung exportieren');
    await tester.tap(export);
    await tester.pump();
    expect(calls.single.method, 'export');
    expect(calls.single.arguments['filename'], 'dart-progress-2026-12-29.json');
    expect(jsonDecode(calls.single.arguments['content'] as String)['profile'], {
      'id': 'profile',
    });
    expect(find.text('Datensicherung exportiert.'), findsNothing);
    await tester.tap(export);
    await tester.pump();
    expect(calls, hasLength(1));
    response.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Datensicherung exportiert.'), findsNothing);
    response = Completer<bool>();
    await tester.tap(export);
    await tester.pump();
    response.completeError(PlatformException(code: 'write_failed'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Datensicherung konnte nicht gespeichert werden. Bitte versuche es erneut.',
      ),
      findsOneWidget,
    );
    response = Completer<bool>();
    await tester.tap(export);
    await tester.pump();
    response.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Datensicherung exportiert.'), findsOneWidget);
    expect(repository.entries, isEmpty);
  });

  testWidgets(
    'Wiederherstellung verlangt Bestätigung und aktualisiert das Profil',
    (tester) async {
      final repository = MemoryRepository();
      const channel = MethodChannel('dart_progress/backup');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final source = MemoryRepository()..profileId = 'restored';
      source.entries.add(
        ResultEntry(
          id: 'restored-entry',
          profileId: 'restored',
          playedAt: DateTime.utc(2026, 12, 28),
          ppd: const Metric(17.5, MetricDefinition.pointsPerDart),
        ),
      );
      final content = await createBackup(
        source,
        DateTime.utc(2026, 12, 30, 12),
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'import');
        return Uint8List.fromList(utf8.encode(content));
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await start(tester, repository);
      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      final restore = find.text('Datensicherung wiederherstellen');
      await tester.tap(restore);
      await tester.pumpAndSettle();
      expect(find.textContaining('30.12.2026'), findsOneWidget);
      expect(find.textContaining('1 Ergebniseintrag'), findsOneWidget);
      expect(repository.profileId, 'profile');
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(repository.profileId, 'profile');
      await tester.tap(restore);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bestand ersetzen'));
      await tester.pumpAndSettle();
      expect(find.text('Datensicherung wiederhergestellt.'), findsOneWidget);
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spielhistorie'));
      await tester.pumpAndSettle();
      expect(find.textContaining('PPD: 17,5'), findsOneWidget);
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Statistiken'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('restored-entry')));
      await tester.pumpAndSettle();
      expect(find.text('PPD: 17,5'), findsOneWidget);
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      await openCapture(tester);
      await enter(tester, EntryField.ppd, '12');
      await save(tester);
      expect(repository.entries, hasLength(2));
      expect(repository.entries.last.profileId, 'restored');
    },
  );

  testWidgets('Wiederherstellung behandelt Abbruch, Datei- und Schreibfehler', (
    tester,
  ) async {
    final repository = MemoryRepository();
    final original = ResultEntry(
      id: 'old',
      profileId: 'profile',
      playedAt: DateTime.utc(2026),
      outcome: GameOutcome.won,
    );
    repository.entries.add(original);
    const channel = MethodChannel('dart_progress/backup');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Object? response;
    messenger.setMockMethodCallHandler(channel, (_) async {
      if (response is PlatformException) throw response;
      return response;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await start(tester, repository);
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    final restore = find.text('Datensicherung wiederherstellen');
    for (final (value, message) in <(Object?, String?)>[
      (null, null),
      (
        Uint8List.fromList([0xff]),
        'Die Datensicherung ist ungültig oder beschädigt.',
      ),
      (
        Uint8List.fromList(utf8.encode('{"formatVersion": 2}')),
        'Diese Sicherungsversion wird nicht unterstützt.',
      ),
      (
        PlatformException(code: 'read_failed'),
        'Die Sicherungsdatei konnte nicht gelesen werden.',
      ),
      (
        PlatformException(code: 'too_large'),
        'Die Sicherungsdatei ist zu groß für den verfügbaren Gerätespeicher.',
      ),
    ]) {
      response = value;
      await tester.tap(restore);
      await tester.pumpAndSettle();
      expect(find.text('Bestand ersetzen'), findsNothing);
      if (message != null) expect(find.text(message), findsOneWidget);
      expect(repository.entries, [original]);
    }
    response = Uint8List.fromList(
      utf8.encode(
        '{"formatVersion":1,"createdAt":"2026-12-30T12:00:00.000Z","profile":{"id":"new"},"results":[]}',
      ),
    );
    repository.fail = true;
    await tester.tap(restore);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bestand ersetzen'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('konnte nicht wiederhergestellt werden'),
      findsOneWidget,
    );
    expect(repository.entries, [original]);
    expect(repository.profileId, 'profile');
    repository.fail = false;
    repository.pending = Completer<void>();
    await tester.tap(restore);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bestand ersetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Datensicherung wiederhergestellt.'), findsNothing);
    expect(repository.entries, [original]);
    repository.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Datensicherung wiederhergestellt.'), findsOneWidget);
    expect(repository.entries, isEmpty);
  });

  testWidgets('Erststart und Navigation zu leeren Ansichten', (tester) async {
    final repository = MemoryRepository();
    await start(tester, repository);
    expect(repository.profiles, 1);
    for (final title in ['Spielhistorie', 'Statistiken']) {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('Partie erfassen'), findsOneWidget);
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    expect(find.text('Persönliches Spielerprofil'), findsOneWidget);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    expect(find.text('Dart Progress'), findsOneWidget);
  });

  testWidgets('Teilstatistik, Null, echte Wiederholung und Details', (
    tester,
  ) async {
    final repository = MemoryRepository();
    await start(tester, repository);
    for (var i = 0; i < 2; i++) {
      await openCapture(tester);
      expect(find.text('29.12.2026, 18:30'), findsOneWidget);
      await enter(tester, EntryField.ppd, '12,5');
      await enter(tester, EntryField.remaining, '0');
      await save(tester);
      expect(find.text('Partie gespeichert'), findsOneWidget);
    }
    expect(repository.entries, hasLength(2));
    expect(repository.entries.map((entry) => entry.id).toSet(), hasLength(2));
    expect(repository.entries.first.ppd!.value, 12.5);
    expect(repository.entries.first.remaining!.value, 0);
    expect(repository.entries.first.avg, isNull);
    await tester.tap(find.text('Spielhistorie'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12,5'), findsNWidgets(2));
    await tester.tap(find.textContaining('12,5').first);
    await tester.pumpAndSettle();
    await reveal(tester, find.textContaining('Punkte pro Dart'));
    expect(find.textContaining('Manuell eingegeben'), findsWidgets);
  });

  testWidgets('Ungültige Erfassung und bestätigter Abbruch', (tester) async {
    final repository = MemoryRepository();
    await start(tester, repository);
    await openCapture(tester);
    await enter(tester, EntryField.remaining, '-1');
    await save(tester);
    expect(repository.entries, isEmpty);
    expect(find.textContaining('nicht negative Zahl'), findsWidgets);
    await tester.tap(find.byTooltip('Abbrechen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weiter erfassen'));
    await tester.pumpAndSettle();
    await reveal(
      tester,
      find.byKey(const ValueKey(EntryField.remaining)),
      delta: -250,
    );
    expect(find.text('-1'), findsOneWidget);
    await tester.tap(find.byTooltip('Abbrechen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verwerfen'));
    await tester.pumpAndSettle();
    expect(find.text('Dart Progress'), findsOneWidget);
    expect(repository.entries, isEmpty);
  });

  testWidgets(
    'Speicherfehler bleibt wiederholbar; Mehrfachantippen speichert einmal',
    (tester) async {
      final repository = MemoryRepository()..fail = true;
      await start(tester, repository);
      await openCapture(tester);
      await enter(tester, EntryField.avg, '50');
      await save(tester);
      expect(find.textContaining('Speichern fehlgeschlagen'), findsOneWidget);
      repository.fail = false;
      repository.pending = Completer<void>();
      await tester.tap(find.text('Speichern'));
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(repository.attempts, 2);
      repository.pending!.complete();
      await tester.pumpAndSettle();
      expect(repository.entries.single.avg!.value, 50);
    },
  );

  testWidgets('Kleines Display mit großer Schrift bleibt bedienbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = MemoryRepository();
    await start(tester, repository);
    await openCapture(tester);
    await enter(tester, EntryField.ppd, '0');
    await save(tester);
    expect(repository.entries.single.ppd!.value, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Partiedaten und Spielergebnis ohne Kennzahl erfassen', (
    tester,
  ) async {
    final repository = MemoryRepository();
    await start(tester, repository);
    await openCapture(tester);
    await tester.tap(find.text('29.12.2026, 18:30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('28').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await enter(tester, EntryField.startPoints, '501');
    for (final (label, selection) in [
      ('Double In', 'Nein'),
      ('Double Out', 'Ja'),
    ]) {
      final dropdown = find.byKey(ValueKey(label));
      await reveal(tester, dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text(selection).last);
      await tester.pumpAndSettle();
    }
    await enter(tester, EntryField.playerCount, '2');
    await enter(tester, EntryField.placement, '1');
    await enter(tester, EntryField.rounds, '8');
    await enter(tester, EntryField.machineType, 'HB10');
    final outcome = find.byKey(const ValueKey(EntryField.outcome));
    await reveal(tester, outcome);
    await tester.tap(outcome);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gewonnen').last);
    await tester.pumpAndSettle();
    await save(tester);
    final entry = repository.entries.single;
    expect(entry.playedAt, DateTime(2026, 12, 28, 18, 30));
    expect(entry.startPoints, 501);
    expect(entry.doubleIn, isFalse);
    expect(entry.doubleOut, isTrue);
    expect(entry.playerCount, 2);
    expect(entry.placement, 1);
    expect(entry.rounds, 8);
    expect(entry.machineType, 'HB10');
    expect(entry.outcome, GameOutcome.won);
    expect(entry.metrics.values.whereType<Metric>(), isEmpty);
    await tester.tap(find.text('Spielhistorie'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Double In: Nein'), findsOneWidget);
  });
}
