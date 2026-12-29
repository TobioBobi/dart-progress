import 'package:dart_progress/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show MemoryRepository, start;

void main() {
  testWidgets('Einzelpunkt mit Nullwert und Partiedatum', (tester) async {
    final repository = MemoryRepository();
    repository.entries.add(
      ResultEntry(
        id: 'zero',
        profileId: 'profile',
        playedAt: DateTime(2026, 12, 28, 12),
        ppd: const Metric(0, MetricDefinition.pointsPerDart),
      ),
    );
    await start(tester, repository);
    await tester.tap(find.text('Statistiken'));
    await tester.pumpAndSettle();
    final point = find.byKey(const ValueKey('zero'));
    expect(point, findsOneWidget);
    await tester.tap(point);
    await tester.pumpAndSettle();
    expect(find.text('PPD: 0'), findsOneWidget);
    expect(find.text('28.12.2026, 12:00'), findsNWidgets(2));
  });
  testWidgets('Zeitachse, fehlende Kennzahlen und kombinierte Filter', (
    tester,
  ) async {
    final repository = MemoryRepository();
    ResultEntry entry(
      String id,
      DateTime date,
      int startPoints,
      double? ppd, {
      String? machine,
    }) => ResultEntry(
      id: id,
      profileId: 'profile',
      playedAt: date,
      startPoints: startPoints,
      ppd: ppd == null ? null : Metric(ppd, MetricDefinition.pointsPerDart),
      outcome: GameOutcome.won,
      machineType: machine,
    );
    repository.entries.addAll([
      entry('old', DateTime(2026, 12, 1), 501, 10),
      entry('first', DateTime(2026, 12, 28, 10), 501, 10, machine: 'HB10'),
      entry('second', DateTime(2026, 12, 28, 11), 501, 12, machine: 'Other'),
      entry('third', DateTime(2026, 12, 28, 13), 301, 14),
      entry('missing', DateTime(2026, 12, 28, 14), 501, null),
      ResultEntry(
        id: 'cricket',
        profileId: 'profile',
        playedAt: DateTime(2026, 12, 28),
        mode: GameMode.cricket,
        mpr: const Metric(3, MetricDefinition.marksPerRound),
      ),
    ]);
    await start(tester, repository);
    await tester.tap(find.text('Statistiken'));
    await tester.pumpAndSettle();
    Finder point(String id) => find.byKey(ValueKey(id));
    expect(point('missing'), findsNothing);
    expect(point('cricket'), findsNothing);
    expect(point('old'), findsOneWidget);
    await tester.tap(find.text('7 Tage'));
    await tester.pumpAndSettle();
    expect(point('old'), findsNothing);
    final first = tester.getCenter(point('first')).dx;
    final second = tester.getCenter(point('second')).dx;
    final third = tester.getCenter(point('third')).dx;
    expect((third - second) / (second - first), closeTo(2, 0.01));
    await tester.tap(find.text('Alle Spielvarianten'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('501').last);
    await tester.pumpAndSettle();
    expect(point('first'), findsOneWidget);
    expect(point('second'), findsOneWidget);
    expect(point('third'), findsNothing);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statistiken'));
    await tester.pumpAndSettle();
    expect(point('old'), findsNothing);
    expect(point('third'), findsNothing);
    expect(point('first'), findsOneWidget);
    await tester.tap(find.text('MPR'));
    await tester.pumpAndSettle();
    expect(point('cricket'), findsOneWidget);
    expect(point('first'), findsNothing);
    expect(find.text('Alle Spielvarianten'), findsOneWidget);
  });

  testWidgets('AVG-Quellen bleiben getrennt und leere Auswahl ist bedienbar', (
    tester,
  ) async {
    final repository = MemoryRepository();
    for (final (id, machine, variant) in [
      ('one', 'HB10', 501),
      ('two', 'Other', 501),
      ('three', 'HB10', 301),
      ('four', 'HB10', 501),
    ]) {
      repository.entries.add(
        ResultEntry(
          id: id,
          profileId: 'profile',
          playedAt: DateTime(2026, 12, 28),
          startPoints: variant,
          machineType: machine,
          avg: const Metric(30, MetricDefinition.average),
        ),
      );
    }
    await start(tester, repository);
    await tester.tap(find.text('Statistiken'));
    await tester.pumpAndSettle();
    expect(find.text('Keine PPD-Werte für diese Auswahl.'), findsOneWidget);
    await tester.tap(find.text('AVG'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('four')), findsOneWidget);
    expect(find.byKey(const ValueKey('one')), findsOneWidget);
    expect(find.byKey(const ValueKey('two')), findsNothing);
    expect(find.byKey(const ValueKey('three')), findsNothing);
    await tester.tap(find.text('HB10 · 501'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other · 501').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('two')), findsOneWidget);
    expect(find.byKey(const ValueKey('one')), findsNothing);
  });

  testWidgets('Statistik auf kleinem Display mit großer Schrift', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = MemoryRepository();
    repository.entries.add(
      ResultEntry(
        id: 'cricket',
        profileId: 'profile',
        playedAt: DateTime(2026, 12, 28),
        mode: GameMode.cricket,
        mpr: const Metric(3, MetricDefinition.marksPerRound),
      ),
    );
    await start(tester, repository);
    await tester.tap(find.text('Statistiken'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('cricket')), 200);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Nahe und deckungsgleiche Datenpunkte lassen sich auswählen', (
    tester,
  ) async {
    final repository = MemoryRepository();
    final date = DateTime(2026, 12, 28, 12);
    for (final (id, playedAt, value) in [
      ('old', DateTime(2026, 1, 1), 10.0),
      ('first', date, 1.123456789),
      ('later', date.add(const Duration(hours: 1)), 1.123456789),
      ('duplicate', date.add(const Duration(hours: 1)), 1.123456789),
    ]) {
      repository.entries.add(
        ResultEntry(
          id: id,
          profileId: 'profile',
          playedAt: playedAt,
          ppd: Metric(value, MetricDefinition.pointsPerDart),
        ),
      );
    }
    await start(tester, repository);
    await tester.tap(find.text('Statistiken'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNWidgets(2));
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('later'))));
    await tester.pumpAndSettle();
    expect(find.text('PPD: 1,123456789'), findsOneWidget);
    expect(find.text('28.12.2026, 13:00'), findsNWidgets(2));
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('first'))));
    await tester.pumpAndSettle();
    expect(find.text('28.12.2026, 12:00'), findsOneWidget);
  });

  testWidgets('Leerer Statistikbestand führt direkt zur Erfassung', (
    tester,
  ) async {
    final repository = MemoryRepository();
    await start(tester, repository);
    await tester.tap(find.text('Statistiken'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partie erfassen'));
    await tester.pumpAndSettle();
    expect(find.text('Partie erfassen'), findsOneWidget);
    expect(find.text('X01'), findsOneWidget);
  });
}
