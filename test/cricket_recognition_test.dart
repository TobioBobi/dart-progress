import 'dart:convert';
import 'dart:io';

import 'package:dart_progress/domain.dart';
import 'package:dart_progress/recognition.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixtures = jsonDecode(
    File('test/fixtures/hb10-cricket-lines.json').readAsStringSync(),
  ) as Map;
  test(
    'local photo recognition reads the original Cricket statistics',
    () async {
      const channel = MethodChannel('dart_progress/recognition');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => fixtures['cricket-detail/original'],
      );
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final result = await const LocalPhotoRecognition().recognize(
        File('fixture'),
        cancelled: () => false,
      );
      expect(result, isNotNull);
      expect(result!.mode, GameMode.cricket);
      expect(result.rounds, 3);
      expect(result.cricketRoundLimit, 25);
      expect(result.players, {
        1: {EntryField.mpr: 3.0},
        2: {EntryField.mpr: 5.33},
        3: {EntryField.mpr: 4.33},
        4: {EntryField.mpr: 7.0},
      });
    },
  );
  List<TextLine> snapshot(String name) => (fixtures[name] as List)
      .map((row) => TextLine.fromMap(row as Map))
      .toList();
  const parser = Hb10CricketParser();

  test('partial and distorted readings retain only attributable values', () {
    final dim = parser.parse(snapshot('cricket-detail/dim-blur'))!;
    expect(dim.rounds, isNull);
    expect(dim.cricketRoundLimit, 25);
    expect(dim.players[1], {EntryField.mpr: 3});
    final skew = parser.parse(snapshot('cricket-detail/rectified-skew'))!;
    expect(skew.players[1], isEmpty);
    expect(skew.players[4], {EntryField.mpr: 7});
    expect(skew.combine(dim).players[1], isEmpty);
  });

  test('missing labels, contrary values and invalid rounds stay unknown', () {
    final input = snapshot('cricket-detail/original')
        .where((line) => line.text != 'SPIELER2')
        .toList();
    input.add(const TextLine('8.33 M.p.R', 707, 251, 800, 273));
    input.add(const TextLine('Runde: 3/26', 721, 6, 814, 19));
    final result = parser.parse(input)!;
    expect(result.players.keys, [1, 3, 4]);
    expect(result.players[3], isEmpty);
    expect(result.rounds, isNull);
    expect(result.cricketRoundLimit, isNull);
  });

  test('single player and a variant retain their own statistics', () {
    final input = snapshot('cricket-detail/original')
        .where(
          (line) =>
              !line.normalized.startsWith('SPIELER') ||
              line.normalized == 'SPIELER1',
        )
        .where((line) => !line.normalized.startsWith('ISPIELER'))
        .map(
          (line) => line.normalized.startsWith('CRICKET')
              ? TextLine(
                  'Master Cricket (25 Runden)',
                  line.left,
                  line.top,
                  line.right,
                  line.bottom,
                )
              : line,
        )
        .toList();
    expect(parser.parse(input)!.players, {
      1: {EntryField.mpr: 3},
    });
  });

  test('rankings and identifiable intermediate scores are rejected', () {
    expect(parser.parse(snapshot('cricket-rank/original')), isNull);
    final input = snapshot('cricket-detail/original');
    input.add(const TextLine('ZWISCHENSTAND', 250, 50, 500, 70));
    expect(parser.parse(input), isNull);
  });

  test('known Cricket variants with the same layout are recognized', () {
    for (final variant in [
      'Cut Throat',
      'Cricket Cut Throat',
      'Chance It',
      'You Pick It / Master Cricket',
      'Chance It / Cut Throat',
    ]) {
      final input = snapshot('cricket-detail/original')
          .map(
            (line) => line.normalized.startsWith('CRICKET')
                ? TextLine(
                    '$variant (25 Runden)',
                    line.left,
                    line.top,
                    line.right,
                    line.bottom,
                  )
                : line,
          )
          .toList();
      final result = parser.parse(input)!;
      expect(result.cricketRoundLimit, 25, reason: variant);
      expect(result.players[4], {EntryField.mpr: 7}, reason: variant);
    }
  });

  test(
    'correction cannot assign a disputed player row to two different players',
    () {
      final first = parser.parse(snapshot('cricket-detail/original'))!;
      final changed = snapshot('cricket-detail/original')
          .map(
            (line) => line.text == 'SPIELER2'
                ? TextLine(
                    'SPIELER5',
                    line.left,
                    line.top,
                    line.right,
                    line.bottom,
                  )
                : line,
          )
          .toList();
      final combined = first.combine(parser.parse(changed)!);
      expect(combined.players.keys, [1, 3, 4]);
      expect(combined.players[3], {EntryField.mpr: 4.33});
    },
  );
}
