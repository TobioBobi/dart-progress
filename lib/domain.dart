enum GameMode { x01, cricket }

enum GameOutcome { unknown, won, lost }

enum CaptureMethod { manual, photo }

enum ValueOrigin { manual, recognized, corrected }

enum MetricDefinition {
  pointsPerDart('PPD', 'Punkte pro Dart'),
  average('AVG', 'AVG laut Anzeige (Berechnungsgrundlage unbekannt)'),
  remainingPoints('Restpunkte', 'Eigene verbleibende Punkte'),
  marksPerRound('MPR', 'Marks pro Runde');

  const MetricDefinition(this.label, this.description);
  final String label;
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

  Map<String, Metric?> get metrics => {
    'PPD': ppd,
    'AVG': avg,
    'Restpunkte': remaining,
    'MPR': mpr,
  };

  Map<String, String> validate() {
    final errors = <String, String>{};
    if (metrics.values.every((metric) => metric == null) &&
        outcome == GameOutcome.unknown) {
      errors['Spielergebnis'] =
          'Mindestens eine Kennzahl oder ein Ergebnis erforderlich.';
    }
    for (final field in {
      'Startpunktzahl': startPoints,
      'Spieleranzahl': playerCount,
      'Platzierung': placement,
      'Rundenzahl': rounds,
      'Rundenlimit': cricketRoundLimit,
    }.entries) {
      if (field.value != null && field.value! < 1) {
        errors[field.key] = 'Mindestens 1 eingeben.';
      }
    }
    if (placement != null && playerCount != null && placement! > playerCount!) {
      errors['Platzierung'] = 'Platzierung liegt außerhalb der Spieleranzahl.';
    }
    for (final field in metrics.entries) {
      final value = field.value?.value;
      if (value != null && (!value.isFinite || value < 0)) {
        errors[field.key] = 'Eine gültige, nicht negative Zahl eingeben.';
      }
      if (field.value != null && field.value!.definition.label != field.key) {
        errors[field.key] = 'Kennzahlendefinition passt nicht zum Feld.';
      }
    }
    if (ppd != null && ppd!.value > 60) {
      errors['PPD'] = 'Maximal 60 Punkte pro Dart möglich.';
    }
    if (remaining case final metric? when metric.value.isFinite) {
      if (metric.value.truncateToDouble() != metric.value ||
          (startPoints != null && metric.value > startPoints!)) {
        errors['Restpunkte'] = 'Gültige Restpunktzahl eingeben.';
      }
    }
    if (mode == GameMode.x01 && mpr != null) {
      errors['MPR'] = 'Nur für Cricket verfügbar.';
    }
    if (mode == GameMode.cricket &&
        (ppd != null || avg != null || remaining != null)) {
      errors['Spielmodus'] = 'X01-Kennzahlen sind nur für X01 verfügbar.';
    }
    return errors;
  }
}

abstract interface class ResultRepository {
  Future<String> personalProfile();
  Future<void> save(ResultEntry entry);
  Future<List<ResultEntry>> history();
}
