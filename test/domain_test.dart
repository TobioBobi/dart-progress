import 'package:dart_progress/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Cricket akzeptiert Null und bekannte Ergebnisse, aber keine leere Statistik', () {
    ResultEntry entry({
      Metric? mpr,
      GameOutcome outcome = GameOutcome.unknown,
    }) => ResultEntry(
      id: 'entry',
      profileId: 'player',
      playedAt: DateTime(2026, 12, 29),
      mode: GameMode.cricket,
      mpr: mpr,
      outcome: outcome,
    );
    expect(entry().validate(), contains(EntryField.outcome));
    expect(entry(outcome: GameOutcome.lost).validate(), isEmpty);
    expect(
      entry(mpr: const Metric(0, MetricDefinition.marksPerRound)).validate(),
      isEmpty,
    );
    expect(
      entry(mpr: const Metric(3.75, MetricDefinition.marksPerRound)).validate(),
      isEmpty,
    );
    expect(
      entry(mpr: const Metric(-1, MetricDefinition.marksPerRound)).validate(),
      contains(EntryField.mpr),
    );
    expect(
      entry(mpr: const Metric(9.1, MetricDefinition.marksPerRound)).validate(),
      contains(EntryField.mpr),
    );
  });

  test('Cricket lehnt widersprüchliche Regeln und Kennzahlen ab', () {
    final cricket = ResultEntry(
      id: 'entry',
      profileId: 'player',
      playedAt: DateTime(2026, 12, 29),
      mode: GameMode.cricket,
      startPoints: 501,
      rounds: 21,
      cricketRoundLimit: 20,
      playerCount: 2,
      placement: 3,
      ppd: const Metric(12, MetricDefinition.pointsPerDart),
    );
    expect(
      cricket.validate().keys,
      containsAll([
        EntryField.startPoints,
        EntryField.rounds,
        EntryField.placement,
        EntryField.ppd,
      ]),
    );
    final x01 = ResultEntry(
      id: 'entry',
      profileId: 'player',
      playedAt: DateTime(2026, 12, 29),
      cricketRoundLimit: 25,
      mpr: const Metric(2, MetricDefinition.marksPerRound),
    );
    expect(
      x01.validate().keys,
      containsAll([EntryField.cricketRoundLimit, EntryField.mpr]),
    );
  });
  test('Teilstatistik erhält Null und fehlende Werte', () {
    final entry = ResultEntry(
      id: 'entry',
      profileId: 'player',
      playedAt: DateTime(2026, 12, 29),
      remaining: const Metric(0, MetricDefinition.remainingPoints),
    );
    expect(entry.validate(), isEmpty);
    expect(entry.remaining!.value, 0);
    expect(entry.ppd, isNull);
  });
  test('Bekanntes Spielergebnis genügt; unbekanntes Ergebnis allein nicht', () {
    final date = DateTime(2026, 12, 29);
    expect(
      ResultEntry(
        id: 'entry',
        profileId: 'player',
        playedAt: date,
        outcome: GameOutcome.won,
      ).validate(),
      isEmpty,
    );
    expect(
      ResultEntry(id: 'entry', profileId: 'player', playedAt: date).validate(),
      contains(EntryField.outcome),
    );
  });
  test('Unmögliche Werte werden am Feld erkannt', () {
    final entry = ResultEntry(
      id: 'entry',
      profileId: 'player',
      playedAt: DateTime(2026, 12, 29),
      playerCount: 4,
      placement: 5,
      remaining: const Metric(-1, MetricDefinition.remainingPoints),
      ppd: const Metric(61, MetricDefinition.pointsPerDart),
    );
    expect(
      entry.validate().keys,
      unorderedEquals([
        EntryField.placement,
        EntryField.remaining,
        EntryField.ppd,
      ]),
    );
  });
  test('Ungewöhnliche gültige Werte sind erlaubt', () {
    final entry = ResultEntry(
      id: 'entry',
      profileId: 'player',
      playedAt: DateTime(2026, 12, 29),
      startPoints: 777,
      rounds: 300,
      ppd: const Metric(59.9, MetricDefinition.pointsPerDart),
    );
    expect(entry.validate(), isEmpty);
  });
}
