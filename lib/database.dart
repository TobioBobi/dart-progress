import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'domain.dart';

part 'database.g.dart';

class Profiles extends Table {
  IntColumn get slot => integer().withDefault(const Constant(1))();
  TextColumn get id => text().unique()();
  @override
  Set<Column> get primaryKey => {slot};
}

class Results extends Table {
  TextColumn get id => text()();
  TextColumn get profileId => text().references(Profiles, #id)();
  DateTimeColumn get playedAt => dateTime()();
  TextColumn get mode => textEnum<GameMode>()();
  IntColumn get startPoints => integer().nullable()();
  BoolColumn get doubleIn => boolean().nullable()();
  BoolColumn get doubleOut => boolean().nullable()();
  IntColumn get playerCount => integer().nullable()();
  IntColumn get placement => integer().nullable()();
  IntColumn get rounds => integer().nullable()();
  IntColumn get cricketRoundLimit => integer().nullable()();
  TextColumn get outcome => textEnum<GameOutcome>()();
  TextColumn get captureMethod => textEnum<CaptureMethod>()();
  TextColumn get machineType => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('StoredMetric')
class Metrics extends Table {
  TextColumn get resultId => text().references(Results, #id)();
  TextColumn get definition => textEnum<MetricDefinition>()();
  RealColumn get value => real()();
  TextColumn get origin => textEnum<ValueOrigin>()();
  @override
  Set<Column> get primaryKey => {resultId, definition};
}

class StatisticsPreferences extends Table {
  IntColumn get slot => integer().withDefault(const Constant(1))();
  TextColumn get selection => text()();
  @override
  Set<Column> get primaryKey => {slot};
}

@DriftDatabase(tables: [Profiles, Results, Metrics, StatisticsPreferences])
class ProgressDatabase extends _$ProgressDatabase implements ResultRepository {
  ProgressDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'dart_progress'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(results, results.machineType);
      if (from < 3) await m.createTable(statisticsPreferences);
    },
    beforeOpen: (_) async => customStatement('PRAGMA foreign_keys = ON'),
  );

  Future<void> _statisticsWrites = Future.value();

  @override
  Future<String?> statisticsSelection() async {
    await _statisticsWrites;
    return (await select(statisticsPreferences).getSingleOrNull())?.selection;
  }

  @override
  Future<void> saveStatisticsSelection(String selection) {
    final write = _statisticsWrites.then((_) async {
      await into(statisticsPreferences).insertOnConflictUpdate(
        StatisticsPreferencesCompanion.insert(
          slot: const Value(1),
          selection: selection,
        ),
      );
    });
    // A failed write must not prevent later selections from being saved.
    _statisticsWrites = write.catchError((Object _) {});
    return write;
  }

  @override
  Future<String> personalProfile() => transaction(() async {
    final existing = await select(profiles).getSingleOrNull();
    if (existing != null) return existing.id;
    final id = const Uuid().v4();
    await into(profiles).insert(ProfilesCompanion.insert(id: id));
    return id;
  });

  @override
  Future<void> save(ResultEntry entry) async {
    final errors = entry.validate();
    if (errors.isNotEmpty) throw ArgumentError(errors);
    await transaction(() async {
      final existing = await (select(
        results,
      )..where((row) => row.id.equals(entry.id))).getSingleOrNull();
      if (existing != null) return;
      await into(results).insert(
        ResultsCompanion.insert(
          id: entry.id,
          profileId: entry.profileId,
          playedAt: entry.playedAt,
          mode: entry.mode,
          startPoints: Value(entry.startPoints),
          doubleIn: Value(entry.doubleIn),
          doubleOut: Value(entry.doubleOut),
          playerCount: Value(entry.playerCount),
          placement: Value(entry.placement),
          rounds: Value(entry.rounds),
          cricketRoundLimit: Value(entry.cricketRoundLimit),
          outcome: entry.outcome,
          captureMethod: entry.captureMethod,
          machineType: Value(entry.machineType),
        ),
      );
      for (final metric in entry.metrics.values.nonNulls) {
        await into(metrics).insert(
          MetricsCompanion.insert(
            resultId: entry.id,
            definition: metric.definition,
            value: metric.value,
            origin: metric.origin,
          ),
        );
      }
    });
  }

  @override
  Future<void> replaceData(String profileId, List<ResultEntry> entries) async {
    final ids = <String>{};
    if (profileId.trim().isEmpty ||
        entries.any(
          (entry) =>
              entry.profileId != profileId ||
              entry.id.trim().isEmpty ||
              !ids.add(entry.id) ||
              entry.validate().isNotEmpty,
        )) {
      throw ArgumentError('Invalid backup data');
    }
    await transaction(() async {
      await delete(metrics).go();
      await delete(results).go();
      await delete(profiles).go();
      await into(profiles).insert(ProfilesCompanion.insert(id: profileId));
      for (final entry in entries) {
        await save(entry);
      }
    });
  }

  @override
  Future<List<ResultEntry>> history() async => transaction(() async {
    final rows = await (select(
      results,
    )..orderBy([(row) => OrderingTerm.desc(row.playedAt)])).get();
    final values = await select(metrics).get();
    final byResult = <String, Map<MetricDefinition, Metric>>{};
    for (final value in values) {
      (byResult[value.resultId] ??= {})[value.definition] = Metric(
        value.value,
        value.definition,
        origin: value.origin,
      );
    }
    return rows.map((row) {
      final metricsForResult = byResult[row.id] ?? {};
      return ResultEntry(
        id: row.id,
        profileId: row.profileId,
        playedAt: row.playedAt,
        mode: row.mode,
        startPoints: row.startPoints,
        doubleIn: row.doubleIn,
        doubleOut: row.doubleOut,
        playerCount: row.playerCount,
        placement: row.placement,
        rounds: row.rounds,
        cricketRoundLimit: row.cricketRoundLimit,
        outcome: row.outcome,
        captureMethod: row.captureMethod,
        machineType: row.machineType,
        ppd: metricsForResult[MetricDefinition.pointsPerDart],
        avg: metricsForResult[MetricDefinition.average],
        remaining: metricsForResult[MetricDefinition.remainingPoints],
        mpr: metricsForResult[MetricDefinition.marksPerRound],
      );
    }).toList();
  });
}
