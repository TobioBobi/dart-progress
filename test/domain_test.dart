import 'package:dart_progress/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
