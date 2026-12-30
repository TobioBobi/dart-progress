import 'dart:convert';
import 'dart:io';

import 'package:dart_progress/database.dart';
import 'package:dart_progress/backup.dart';
import 'package:dart_progress/domain.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Leere Sicherung ersetzt Profil und bisherigen Datenbestand', () async {
    final source = ProgressDatabase(NativeDatabase.memory());
    addTearDown(source.close);
    final date = DateTime.utc(2026, 12, 30);
    final sourceId = await source.personalProfile();
    final backup = Backup.parse(await createBackup(source, date));
    await source.close();
    final db = ProgressDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final oldId = await db.personalProfile();
    await db.save(
      ResultEntry(
        id: 'old',
        profileId: oldId,
        playedAt: DateTime.utc(2026),
        outcome: GameOutcome.won,
      ),
    );
    expect(backup.createdAt, date);
    expect(backup.entries, isEmpty);
    await db.replaceData(backup.profileId, backup.entries);
    expect(await db.personalProfile(), sourceId);
    expect(await db.history(), isEmpty);
  });

  test(
    'Schreibfehler nach Löschung und erster neuer Partie setzt alles zurück',
    () async {
      final db = ProgressDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final oldId = await db.personalProfile();
      final date = DateTime.utc(2026);
      await db.save(
        ResultEntry(
          id: 'old',
          profileId: oldId,
          playedAt: date,
          ppd: const Metric(10, MetricDefinition.pointsPerDart),
        ),
      );
      final before = await createBackup(db, date);
      await db.customStatement(
        "CREATE TRIGGER reject_restore BEFORE INSERT ON results WHEN NEW.id = 'fail' BEGIN SELECT RAISE(ABORT, 'disk error'); END",
      );
      await expectLater(
        db.replaceData('new', [
          ResultEntry(
            id: 'first',
            profileId: 'new',
            playedAt: date,
            outcome: GameOutcome.won,
          ),
          ResultEntry(
            id: 'fail',
            profileId: 'new',
            playedAt: date,
            outcome: GameOutcome.won,
          ),
        ]),
        throwsA(anything),
      );
      expect(await createBackup(db, date), before);
    },
  );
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
    final backup = Backup.parse(
      jsonEncode({...data, 'premium': true, 'consent': true}),
    );
    final directory = await Directory.systemTemp.createTemp('restore-test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/history.sqlite');
    await db.close();
    final restored = ProgressDatabase(NativeDatabase(file));
    addTearDown(restored.close);
    final previous = await restored.personalProfile();
    await restored.save(
      ResultEntry(
        id: 'old',
        profileId: previous,
        playedAt: date,
        outcome: GameOutcome.lost,
      ),
    );
    await restored.saveStatisticsSelection('local preference');
    await restored.replaceData(backup.profileId, backup.entries);
    expect(jsonDecode(await createBackup(restored, date)), data);
    await restored.close();
    final reopened = ProgressDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    expect(jsonDecode(await createBackup(reopened, date)), data);
    expect(await reopened.statisticsSelection(), 'local preference');

    final result = (data['results'] as List).last as Map<String, dynamic>;
    final invalid = [
      {...data, 'formatVersion': 2},
      {...data, 'createdAt': '2026-02-31T12:00:00.000Z'},
      {
        ...data,
        'profile': {'id': ''},
      },
      {
        ...data,
        'results': [result, result],
      },
      for (final fields in [
        {'profileId': 'other'},
        {'placement': 5},
        {'startPoints': 0},
        {'mode': 'unknown'},
        {'captureMethod': 'unknown'},
        {'rounds': '8'},
        {
          'metrics': {
            'pointsPerDart': {'value': 61, 'origin': 'manual'},
            'average': null,
            'remainingPoints': null,
          },
        },
        {
          'metrics': {
            'pointsPerDart': null,
            'average': null,
            'marksPerRound': null,
          },
        },
        {
          'metrics': {
            'pointsPerDart': {'value': 5, 'origin': 'unknown'},
            'average': null,
            'remainingPoints': null,
          },
        },
      ])
        {
          ...data,
          'results': [
            {...result, ...fields},
          ],
        },
    ];
    for (final value in invalid) {
      expect(
        () => Backup.parse(jsonEncode(value)),
        throwsFormatException,
        reason: '$value',
      );
      expect(jsonDecode(await createBackup(reopened, date)), data);
    }
    expect(() => Backup.parse('{'), throwsFormatException);
  });
}
