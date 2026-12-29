import 'dart:convert';

import 'domain.dart';

enum StatisticPeriod {
  all('Gesamt', null),
  week('7 Tage', 7),
  month('30 Tage', 30),
  quarter('90 Tage', 90);

  const StatisticPeriod(this.label, this.days);
  final String label;
  final int? days;
}

class StatisticsSelection {
  const StatisticsSelection({
    required this.metric,
    this.period = StatisticPeriod.all,
    this.variant,
    this.averageGroup,
  });

  static const metrics = [
    MetricDefinition.pointsPerDart,
    MetricDefinition.average,
    MetricDefinition.marksPerRound,
  ];

  final MetricDefinition metric;
  final StatisticPeriod period;
  final String? variant;
  final String? averageGroup;

  String encode() =>
      jsonEncode([metric.name, period.name, variant, averageGroup]);

  static StatisticsSelection? decode(String? value) {
    if (value == null) return null;
    try {
      final fields = jsonDecode(value) as List<dynamic>;
      final metric = metrics.byName(fields[0] as String);
      return StatisticsSelection(
        metric: metric,
        period: StatisticPeriod.values.byName(fields[1] as String),
        variant: fields[2] as String?,
        averageGroup: fields[3] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

String statisticVariant(ResultEntry entry) => jsonEncode([
  entry.mode.name,
  entry.startPoints,
  entry.doubleIn,
  entry.doubleOut,
  entry.cricketRoundLimit,
]);

// AVG values have no verified calculation basis yet. Restrict comparisons
// to the same known machine type and exact variant. An unknown source cannot
// establish compatibility with any other entry.
String averageGroup(ResultEntry entry) => jsonEncode([
  statisticVariant(entry),
  entry.machineType?.trim().toLowerCase(),
  if (entry.machineType?.trim().isNotEmpty != true) entry.id,
]);

class StatisticsData {
  StatisticsData(this.entries);
  final List<ResultEntry> entries;

  MetricDefinition get initialMetric {
    if (entries.any((entry) => entry.mode == GameMode.x01)) {
      return MetricDefinition.pointsPerDart;
    }
    if (entries.any((entry) => entry.mode == GameMode.cricket)) {
      return MetricDefinition.marksPerRound;
    }
    return MetricDefinition.pointsPerDart;
  }

  Map<String, ResultEntry> variants(MetricDefinition metric) => {
    for (final entry in entries.where((entry) => entry.mode == metric.mode))
      statisticVariant(entry): entry,
  };

  Map<String, ResultEntry> averageGroups(String? variant) => {
    for (final entry in entries.where(
      (entry) =>
          entry.mode == GameMode.x01 &&
          entry.avg?.definition == MetricDefinition.average &&
          (variant == null || statisticVariant(entry) == variant),
    ))
      averageGroup(entry): entry,
  };

  List<ResultEntry> points(StatisticsSelection selection, DateTime now) {
    final days = selection.period.days;
    final cutoff = days == null ? null : now.subtract(Duration(days: days));
    return entries.where((entry) {
      final metric = entry.metrics[selection.metric];
      return entry.mode == selection.metric.mode &&
          metric?.definition == selection.metric &&
          (selection.variant == null ||
              statisticVariant(entry) == selection.variant) &&
          (cutoff == null ||
              (!entry.playedAt.isBefore(cutoff) &&
                  !entry.playedAt.isAfter(now))) &&
          (selection.metric != MetricDefinition.average ||
              averageGroup(entry) == selection.averageGroup);
    }).toList()..sort((a, b) {
      final time = a.playedAt.compareTo(b.playedAt);
      return time == 0 ? a.id.compareTo(b.id) : time;
    });
  }
}
