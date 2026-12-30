import 'dart:convert';

import 'package:flutter/services.dart';

import 'domain.dart';

/// The JSON format is versioned independently of the local database.
Future<String> createBackup(ResultRepository repository, DateTime date) async {
  final profileId = await repository.personalProfile();
  final results = await repository.history();
  return const JsonEncoder.withIndent('  ').convert({
    'formatVersion': 1,
    'createdAt': date.toUtc().toIso8601String(),
    'profile': {'id': profileId},
    'results': results.map(_resultJson).toList(),
  });
}

Map<String, Object?> _resultJson(ResultEntry entry) => {
  'id': entry.id,
  'profileId': entry.profileId,
  'playedAt': entry.playedAt.toUtc().toIso8601String(),
  'mode': entry.mode.name,
  'startPoints': entry.startPoints,
  'doubleIn': entry.doubleIn,
  'doubleOut': entry.doubleOut,
  'cricketRoundLimit': entry.cricketRoundLimit,
  'playerCount': entry.playerCount,
  'placement': entry.placement,
  'rounds': entry.rounds,
  'outcome': entry.outcome.name,
  'machineType': entry.machineType,
  'captureMethod': entry.captureMethod.name,
  'metrics': {
    for (final definition in MetricDefinition.values.where(
      (d) => d.mode == entry.mode,
    ))
      definition.name: _metricJson(entry.metrics[definition]),
  },
};

Map<String, Object?>? _metricJson(Metric? metric) => metric == null
    ? null
    : {'value': metric.value, 'origin': metric.origin.name};

const _channel = MethodChannel('dart_progress/backup');
const _invalidBackup = FormatException(
  'Die Datensicherung ist ungültig oder beschädigt.',
);

class _UnsupportedVersion extends FormatException {
  const _UnsupportedVersion()
    : super('Diese Sicherungsversion wird nicht unterstützt.');
}

/// Returns null when the user cancels the document picker.
Future<Backup?> selectBackup() async {
  final bytes = await _channel.invokeMethod<Uint8List>('import');
  if (bytes == null) return null;
  final String content;
  try {
    content = utf8.decode(bytes);
  } on FormatException {
    throw _invalidBackup;
  }
  return Backup.parse(content);
}

class Backup {
  Backup._(this.createdAt, this.profileId, List<ResultEntry> entries)
    : entries = List.unmodifiable(entries);

  final DateTime createdAt;
  final String profileId;
  final List<ResultEntry> entries;

  factory Backup.parse(String content) {
    try {
      final json = jsonDecode(content) as Map<String, dynamic>;
      final version = json['formatVersion'];
      if (version is! int) throw const FormatException();
      if (version != 1) {
        throw const _UnsupportedVersion();
      }
      final date = _date(json['createdAt']);
      final profile = json['profile'] as Map<String, dynamic>;
      final profileId = _id(profile['id']);
      final ids = <String>{};
      final entries = <ResultEntry>[];
      for (final item in json['results'] as List<dynamic>) {
        final entry = _parseResult(item as Map<String, dynamic>);
        if (entry.profileId != profileId ||
            !ids.add(entry.id) ||
            entry.validate().isNotEmpty) {
          throw const FormatException();
        }
        entries.add(entry);
      }
      return Backup._(date, profileId, entries);
    } on _UnsupportedVersion {
      rethrow;
    } on FormatException {
      throw _invalidBackup;
    } on TypeError {
      throw _invalidBackup;
    } on ArgumentError {
      throw _invalidBackup;
    }
  }
}

String _id(dynamic value) {
  if (value is! String || value.trim().isEmpty) throw const FormatException();
  return value;
}

DateTime _date(dynamic value) {
  final date = DateTime.parse(value as String);
  // The format stores UTC timestamps in Dart's ISO-8601 representation.
  if (!date.isUtc || date.toIso8601String() != value) {
    throw const FormatException();
  }
  return date;
}

ResultEntry _parseResult(Map<String, dynamic> json) {
  final mode = GameMode.values.byName(json['mode'] as String);
  final values = json['metrics'] as Map<String, dynamic>;
  final definitions = MetricDefinition.values.where((d) => d.mode == mode);
  if (values.length != definitions.length ||
      definitions.any((d) => !values.containsKey(d.name))) {
    throw const FormatException();
  }
  final metrics = <MetricDefinition, Metric>{};
  for (final definition in definitions) {
    final value = values[definition.name];
    if (value == null) continue;
    final metric = value as Map<String, dynamic>;
    metrics[definition] = Metric(
      (metric['value'] as num).toDouble(),
      definition,
      origin: ValueOrigin.values.byName(metric['origin'] as String),
    );
  }
  // Every version-1 field is emitted, including explicitly unknown values.
  for (final field in [
    'startPoints',
    'doubleIn',
    'doubleOut',
    'cricketRoundLimit',
    'playerCount',
    'placement',
    'rounds',
    'machineType',
  ]) {
    if (!json.containsKey(field)) throw const FormatException();
  }
  return ResultEntry(
    id: _id(json['id']),
    profileId: _id(json['profileId']),
    playedAt: _date(json['playedAt']),
    mode: mode,
    startPoints: json['startPoints'] as int?,
    doubleIn: json['doubleIn'] as bool?,
    doubleOut: json['doubleOut'] as bool?,
    cricketRoundLimit: json['cricketRoundLimit'] as int?,
    playerCount: json['playerCount'] as int?,
    placement: json['placement'] as int?,
    rounds: json['rounds'] as int?,
    outcome: GameOutcome.values.byName(json['outcome'] as String),
    machineType: json['machineType'] as String?,
    captureMethod: CaptureMethod.values.byName(json['captureMethod'] as String),
    ppd: metrics[MetricDefinition.pointsPerDart],
    avg: metrics[MetricDefinition.average],
    remaining: metrics[MetricDefinition.remainingPoints],
    mpr: metrics[MetricDefinition.marksPerRound],
  );
}

/// Returns false when the user cancels the destination picker.
Future<bool> exportBackup(ResultRepository repository, DateTime date) async {
  final json = await createBackup(repository, date);
  final day = date.toLocal().toIso8601String().substring(0, 10);
  return await _channel.invokeMethod<bool>('export', {
        'filename': 'dart-progress-$day.json',
        'content': json,
      }) ??
      false;
}
