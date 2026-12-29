import 'dart:async';

import 'package:dart_progress/domain.dart';
import 'package:dart_progress/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryRepository implements ResultRepository {
  final entries = <ResultEntry>[];
  bool fail = false;
  Completer<void>? pending;
  int attempts = 0;
  int profiles = 0;
  @override
  Future<String> personalProfile() async {
    profiles++;
    return 'profile';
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

Future<void> start(WidgetTester tester, MemoryRepository repository) async {
  await tester.pumpWidget(
    DartProgressApp(
      repository: repository,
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
  String label,
  String value, {
  double delta = 250,
}) async {
  final finder = find.byKey(Key(label));
  await reveal(tester, finder, delta: delta);
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await reveal(tester, find.text('Speichern'));
  await tester.tap(find.text('Speichern'));
  await tester.pumpAndSettle();
}

void main() {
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
      await enter(tester, 'PPD', '12,5');
      await enter(tester, 'Restpunkte', '0');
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
    await enter(tester, 'Restpunkte', '-1');
    await save(tester);
    expect(repository.entries, isEmpty);
    expect(find.textContaining('nicht negative Zahl'), findsWidgets);
    await tester.tap(find.byTooltip('Abbrechen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weiter erfassen'));
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('Restpunkte')), delta: -250);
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
      await enter(tester, 'AVG', '50');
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
    await enter(tester, 'PPD', '0');
    await save(tester);
    expect(repository.entries.single.ppd!.value, 0);
    expect(tester.takeException(), isNull);
  });
}

