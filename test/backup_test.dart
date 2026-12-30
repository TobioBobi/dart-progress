import 'dart:convert';

import 'package:dart_progress/database.dart';
import 'package:dart_progress/backup.dart';
import 'package:dart_progress/domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Leerer Bestand enthält Profil, Sicherungsdatum und Formatversion',
    () async {
      final db = ProgressDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final id = await db.personalProfile();
      await db.saveStatisticsSelection('private preference');
      final date = DateTime.utc(2026, 12, 30, 12);
      final data = jsonDecode(await createBackup(db, date));
      expect(data, {
        'formatVersion': 1,
        'createdAt': '2026-12-30T12:00:00.000Z',
        'profile': {'id': id},
        'results': [],
      });
      expect(await db.personalProfile(), id);
    },
  );

  test('Vollständige Sicherung bewahrt beide Spielmodi samt Null, IDs und Wertherkunft', () async {
    final db = ProgressDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final id = await db.personalProfile();
    final date = DateTime.utc(2026, 12, 30, 12);
    await db.save(
      ResultEntry(
        id: 'x01-id',
        profileId: id,
        playedAt: date,
        startPoints: 501,
        doubleIn: false,
        doubleOut: true,
        playerCount: 4,
        placement: 1,
        rounds: 8,
        outcome: GameOutcome.won,
        machineType: 'HB10',
        captureMethod: CaptureMethod.photo,
        ppd: const Metric(
          22.5,
          MetricDefinition.pointsPerDart,
          origin: ValueOrigin.corrected,
        ),
        remaining: const Metric(
          0,
          MetricDefinition.remainingPoints,
          origin: ValueOrigin.recognized,
        ),
      ),
    );
    await db.save(
      ResultEntry(
        id: 'cricket-id',
        profileId: id,
        playedAt: date.add(const Duration(hours: 1)),
        mode: GameMode.cricket,
        cricketRoundLimit: 25,
        mpr: const Metric(3.5, MetricDefinition.marksPerRound),
      ),
    );
    final data = jsonDecode(await createBackup(db, date));
    expect(data['results'], [
      {
        'id': 'cricket-id',
        'profileId': id,
        'playedAt': '2026-12-30T13:00:00.000Z',
        'mode': 'cricket',
        'startPoints': null,
        'doubleIn': null,
        'doubleOut': null,
        'cricketRoundLimit': 25,
        'playerCount': null,
        'placement': null,
        'rounds': null,
        'outcome': 'unknown',
        'machineType': null,
        'captureMethod': 'manual',
        'metrics': {
          'marksPerRound': {'value': 3.5, 'origin': 'manual'},
        },
      },
      {
        'id': 'x01-id',
        'profileId': id,
        'playedAt': '2026-12-30T12:00:00.000Z',
        'mode': 'x01',
        'startPoints': 501,
        'doubleIn': false,
        'doubleOut': true,
        'cricketRoundLimit': null,
        'playerCount': 4,
        'placement': 1,
        'rounds': 8,
        'outcome': 'won',
        'machineType': 'HB10',
        'captureMethod': 'photo',
        'metrics': {
          'pointsPerDart': {'value': 22.5, 'origin': 'corrected'},
          'average': null,
          'remainingPoints': {'value': 0, 'origin': 'recognized'},
        },
      },
    ]);
    expect((await db.history()).map((entry) => entry.id), [
      'cricket-id',
      'x01-id',
    ]);
  });
}
