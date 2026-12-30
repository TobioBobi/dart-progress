enum GameMode { x01, cricket }

enum GameOutcome { unknown, won, lost }

enum CaptureMethod { manual, photo }

enum ValueOrigin { manual, recognized, corrected }

enum EntryField {
  startPoints,
  doubleIn,
  doubleOut,
  playerCount,
  placement,
  rounds,
  cricketRoundLimit,
  ppd,
  avg,
  remaining,
  mpr,
  machineType,
  outcome,
}

enum MetricDefinition {
  pointsPerDart(EntryField.ppd, GameMode.x01, 'Punkte pro Dart'),
  average(
    EntryField.avg,
    GameMode.x01,
    'AVG laut Anzeige (Berechnungsgrundlage unbekannt)',
  ),
  remainingPoints(
    EntryField.remaining,
    GameMode.x01,
    'Eigene verbleibende Punkte',
  ),
  marksPerRound(EntryField.mpr, GameMode.cricket, 'Marks pro Runde');

  const MetricDefinition(this.field, this.mode, this.description);
  final EntryField field;
  final GameMode mode;
  final String description;
}

class Metric {
  const Metric(this.value, this.definition, {this.origin = ValueOrigin.manual});
  final double value;
  final MetricDefinition definition;
  final ValueOrigin origin;
}

class ResultEntry {
  const ResultEntry({
    required this.id,
    required this.profileId,
    required this.playedAt,
    this.mode = GameMode.x01,
    this.startPoints,
    this.doubleIn,
    this.doubleOut,
    this.playerCount,
    this.placement,
    this.rounds,
    this.cricketRoundLimit,
    this.outcome = GameOutcome.unknown,
    this.machineType,
    this.captureMethod = CaptureMethod.manual,
    this.ppd,
    this.avg,
    this.remaining,
    this.mpr,
  });

  final String id, profileId;
  final DateTime playedAt;
  final GameMode mode;
  final int? startPoints, playerCount, placement, rounds, cricketRoundLimit;
  final bool? doubleIn, doubleOut;
  final GameOutcome outcome;
  final String? machineType;
  final CaptureMethod captureMethod;
  final Metric? ppd, avg, remaining, mpr;

  Map<MetricDefinition, Metric?> get metrics => {
    MetricDefinition.pointsPerDart: ppd,
    MetricDefinition.average: avg,
    MetricDefinition.remainingPoints: remaining,
    MetricDefinition.marksPerRound: mpr,
  };

  Map<EntryField, String> validate() {
    final errors = <EntryField, String>{};
    if (metrics.values.every((metric) => metric == null) &&
        outcome == GameOutcome.unknown) {
      errors[EntryField.outcome] =
          'Mindestens eine Kennzahl oder ein Ergebnis erforderlich.';
    }
    for (final field in {
      EntryField.startPoints: startPoints,
      EntryField.playerCount: playerCount,
      EntryField.placement: placement,
      EntryField.rounds: rounds,
      EntryField.cricketRoundLimit: cricketRoundLimit,
    }.entries) {
      if (field.value != null && field.value! < 1) {
        errors[field.key] = 'Mindestens 1 eingeben.';
      }
    }
    if (placement != null && playerCount != null && placement! > playerCount!) {
      errors[EntryField.placement] =
          'Platzierung liegt außerhalb der Spieleranzahl.';
    }
    if (mode == GameMode.cricket) {
      for (final field in {
        EntryField.startPoints: startPoints,
        EntryField.doubleIn: doubleIn,
        EntryField.doubleOut: doubleOut,
      }.entries) {
        if (field.value != null) {
          errors[field.key] = 'Spielregel passt nicht zum Spielmodus.';
        }
      }
      if (rounds != null &&
          cricketRoundLimit != null &&
          rounds! > cricketRoundLimit!) {
        errors[EntryField.rounds] = 'Rundenzahl überschreitet das Rundenlimit.';
      }
    } else if (cricketRoundLimit != null) {
      errors[EntryField.cricketRoundLimit] =
          'Spielregel passt nicht zum Spielmodus.';
    }
    for (final field in metrics.entries) {
      final metric = field.value;
      if (metric == null) continue;
      if (!metric.value.isFinite || metric.value < 0) {
        errors[field.key.field] = 'Eine gültige, nicht negative Zahl eingeben.';
      }
      if (metric.definition != field.key) {
        errors[field.key.field] = 'Kennzahlendefinition passt nicht zum Feld.';
      }
      if (field.key.mode != mode) {
        errors[field.key.field] = 'Kennzahl passt nicht zum Spielmodus.';
      }
    }
    if (ppd != null && ppd!.value > 60) {
      errors[EntryField.ppd] = 'Maximal 60 Punkte pro Dart möglich.';
    }
    if (mpr != null && mpr!.value > 9) {
      errors[EntryField.mpr] = 'Maximal 9 Marks pro Runde möglich.';
    }
    if (remaining case final metric? when metric.value.isFinite) {
      if (metric.value.truncateToDouble() != metric.value ||
          (startPoints != null && metric.value > startPoints!)) {
        errors[EntryField.remaining] = 'Gültige Restpunktzahl eingeben.';
      }
    }
    return errors;
  }
}

abstract interface class ResultRepository {
  Future<String> personalProfile();
  Future<void> save(ResultEntry entry);
  Future<void> replaceData(String profileId, List<ResultEntry> entries);
  Future<List<ResultEntry>> history();
  Future<String?> statisticsSelection();
  Future<void> saveStatisticsSelection(String selection);
}

/// A personal history contains distinct, valid entries belonging to its profile.
bool isValidProfileData(String profileId, Iterable<ResultEntry> entries) {
  if (profileId.trim().isEmpty) return false;
  final ids = <String>{};
  return entries.every(
    (entry) =>
        entry.profileId == profileId &&
        entry.id.trim().isNotEmpty &&
        ids.add(entry.id) &&
        entry.validate().isEmpty,
  );
}
