import 'dart:io';

import 'package:dart_progress/database.dart';
import 'package:dart_progress/domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Persönliches Profil und Ergebniseinträge überleben Neustart', () async {
    final directory = await Directory.systemTemp.createTemp(
      'dart-progress-test',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/history.sqlite');
    var db = ProgressDatabase(NativeDatabase(file));
    final profileId = await db.personalProfile();
    final entry = ResultEntry(
      id: 'e1',
      profileId: profileId,
      playedAt: DateTime(2026, 12, 29),
      remaining: const Metric(0, MetricDefinition.remainingPoints),
    );
    await db.save(entry);
    final cricket = ResultEntry(
      id: 'e2',
      profileId: profileId,
      playedAt: DateTime(2026, 12, 30),
      mode: GameMode.cricket,
      cricketRoundLimit: 25,
      rounds: 12,
      playerCount: 3,
      placement: 2,
      machineType: 'HB10',
      outcome: GameOutcome.lost,
      mpr: const Metric(0, MetricDefinition.marksPerRound),
    );
    await db.save(cricket);
    await db.save(cricket);
    await db.save(
      ResultEntry(
        id: 'e3',
        profileId: profileId,
        playedAt: DateTime(2026, 12, 31),
        mode: GameMode.cricket,
        outcome: GameOutcome.won,
      ),
    );
    final firstSelection = db.saveStatisticsSelection('first');
    final lastSelection = db.saveStatisticsSelection('last');
    expect(await db.statisticsSelection(), 'last');
    await Future.wait([firstSelection, lastSelection]);
    await db.close();
    db = ProgressDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await db.personalProfile(), profileId);
    expect(await db.statisticsSelection(), 'last');
    final history = await db.history();
    expect(history.map((entry) => entry.id), ['e3', 'e2', 'e1']);
    expect(history.first.mpr, isNull);
    expect(history.first.cricketRoundLimit, isNull);
    expect(history[1].mode, GameMode.cricket);
    expect(history[1].cricketRoundLimit, 25);
    expect(history[1].rounds, 12);
    expect(history[1].playerCount, 3);
    expect(history[1].placement, 2);
    expect(history[1].machineType, 'HB10');
    expect(history[1].outcome, GameOutcome.lost);
    expect(history[1].mpr!.value, 0);
    expect(history[1].mpr!.definition, MetricDefinition.marksPerRound);
    expect(history[1].mpr!.origin, ValueOrigin.manual);
    expect(history[1].startPoints, isNull);
    expect(history[1].ppd, isNull);
    expect(history.last.mode, GameMode.x01);
    expect(history.last.remaining!.value, 0);
    expect(history.last.ppd, isNull);
  });

  test('Wiederholte Speicheraktion und identische neue Partie bleiben unterscheidbar', () async {
    final db = ProgressDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final profileId = await db.personalProfile();
    ResultEntry entry(String id, int day) => ResultEntry(
      id: id,
      profileId: profileId,
      playedAt: DateTime(2026, 12, day),
      outcome: GameOutcome.won,
    );
    await Future.wait([
      db.save(entry('older', 28)),
      db.save(entry('older', 28)),
    ]);
    await db.save(entry('newer', 29));
    await db.save(entry('repeat', 28));
    final history = await db.history();
    expect(history, hasLength(3));
    expect(history.first.id, 'newer');
    expect(
      history.skip(1).map((entry) => entry.id),
      unorderedEquals(['older', 'repeat']),
    );
  });

  test(
    'Migration von Schema 1 erhält Profil, Ursprungswerte und Herkunft',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'dart-progress-migration',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/history.sqlite');
      final old = ProgressDatabase(NativeDatabase(file));
      final profileId = await old.personalProfile();
      await old.save(
        ResultEntry(
          id: 'original',
          profileId: profileId,
          playedAt: DateTime(2026, 12, 29),
          startPoints: 501,
          doubleIn: false,
          doubleOut: true,
          playerCount: 2,
          placement: 1,
          rounds: 8,
          outcome: GameOutcome.won,
          avg: const Metric(51.5, MetricDefinition.average),
        ),
      );
      await old.customStatement('ALTER TABLE results DROP COLUMN machine_type');
      await old.customStatement('DROP TABLE statistics_preferences');
      await old.customStatement('PRAGMA user_version = 1');
      await old.close();
      final migrated = ProgressDatabase(NativeDatabase(file));
      addTearDown(migrated.close);
      expect(await migrated.personalProfile(), profileId);
      final entry = (await migrated.history()).single;
      expect(entry.id, 'original');
      expect(entry.startPoints, 501);
      expect(entry.doubleOut, isTrue);
      expect(entry.doubleIn, isFalse);
      expect(entry.avg!.value, 51.5);
      expect(entry.avg!.definition, MetricDefinition.average);
      expect(entry.avg!.origin, ValueOrigin.manual);
      expect(entry.machineType, isNull);
    },
  );
}
