import 'dart:convert';

import 'domain.dart';

typedef GameVariant = ({
  GameMode mode,
  int? startPoints,
  bool? doubleIn,
  bool? doubleOut,
  int? cricketRoundLimit,
});
typedef AverageSource = ({
  GameVariant variant,
  String? machine,
  String? entryId,
});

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
  final GameVariant? variant;
  final AverageSource? averageGroup;

  String encode() => jsonEncode({
    'metric': metric.name,
    'period': period.name,
    'variant': variant == null ? null : encodeVariant(variant!),
    'averageGroup': averageGroup == null
        ? null
        : {
            'variant': encodeVariant(averageGroup!.variant),
            'machine': averageGroup!.machine,
            'entryId': averageGroup!.entryId,
          },
  });

  static StatisticsSelection? decode(String? value) {
    if (value == null) return null;
    try {
      final fields = jsonDecode(value) as Map<String, dynamic>;
      final metric = metrics.byName(fields['metric'] as String);
      final group = fields['averageGroup'] as Map<String, dynamic>?;
      return StatisticsSelection(
        metric: metric,
        period: StatisticPeriod.values.byName(fields['period'] as String),
        variant: fields['variant'] == null
            ? null
            : decodeVariant(fields['variant']),
        averageGroup: group == null
            ? null
            : (
                variant: decodeVariant(group['variant']),
                machine: group['machine'] as String?,
                entryId: group['entryId'] as String?,
              ),
      );
    } catch (_) {
      return null;
    }
  }

  StatisticsSelection withMetric(MetricDefinition next) => StatisticsSelection(
    metric: next,
    period: period,
    variant: next.mode == metric.mode ? variant : null,
    averageGroup: next == metric ? averageGroup : null,
  );

  StatisticsSelection withPeriod(StatisticPeriod next) => StatisticsSelection(
    metric: metric,
    period: next,
    variant: variant,
    averageGroup: averageGroup,
  );

  StatisticsSelection withVariant(GameVariant? next) => StatisticsSelection(
    metric: metric,
    period: period,
    variant: next,
    averageGroup: averageGroup,
  );

  StatisticsSelection withAverageGroup(AverageSource? next) =>
      StatisticsSelection(
        metric: metric,
        period: period,
        variant: variant,
        averageGroup: next,
      );
}

Map<String, dynamic> encodeVariant(GameVariant variant) => {
  'mode': variant.mode.name,
  'startPoints': variant.startPoints,
  'doubleIn': variant.doubleIn,
  'doubleOut': variant.doubleOut,
  'cricketRoundLimit': variant.cricketRoundLimit,
};

GameVariant decodeVariant(Map<String, dynamic> fields) => (
  mode: GameMode.values.byName(fields['mode'] as String),
  startPoints: fields['startPoints'] as int?,
  doubleIn: fields['doubleIn'] as bool?,
  doubleOut: fields['doubleOut'] as bool?,
  cricketRoundLimit: fields['cricketRoundLimit'] as int?,
);

GameVariant statisticVariant(ResultEntry entry) => (
  mode: entry.mode,
  startPoints: entry.startPoints,
  doubleIn: entry.doubleIn,
  doubleOut: entry.doubleOut,
  cricketRoundLimit: entry.cricketRoundLimit,
);

// The HB10 handbook calls AVG points per game, but the example does not
// establish the formula (OCR feasibility research, handbook p. 29). Preserve
// the original displayed metric and restrict comparisons
// to the same known machine type and exact variant. An unknown source cannot
// establish compatibility with any other entry.
AverageSource averageGroup(ResultEntry entry) => (
  variant: statisticVariant(entry),
  machine: entry.machineType?.trim().toLowerCase(),
  entryId: entry.machineType?.trim().isNotEmpty == true ? null : entry.id,
);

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

  Map<GameVariant, ResultEntry> variants(MetricDefinition metric) => {
    for (final entry in entries.where((entry) => entry.mode == metric.mode))
      statisticVariant(entry): entry,
  };

  Map<AverageSource, ResultEntry> averageGroups(GameVariant? variant) => {
    for (final entry in entries.where(
      (entry) =>
          entry.mode == GameMode.x01 &&
          entry.avg?.definition == MetricDefinition.average &&
          (variant == null || statisticVariant(entry) == variant),
    ))
      averageGroup(entry): entry,
  };

  StatisticsSelection normalize(StatisticsSelection next) {
    final variant = variants(next.metric).containsKey(next.variant)
        ? next.variant
        : null;
    final groups = averageGroups(variant);
    return StatisticsSelection(
      metric: next.metric,
      period: next.period,
      variant: variant,
      averageGroup: next.metric != MetricDefinition.average
          ? null
          : groups.containsKey(next.averageGroup)
          ? next.averageGroup
          : groups.keys.firstOrNull,
    );
  }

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
