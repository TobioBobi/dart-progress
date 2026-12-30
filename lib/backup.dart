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
