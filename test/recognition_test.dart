import 'dart:convert';
import 'dart:io';

import 'package:dart_progress/domain.dart';
import 'package:dart_progress/recognition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixtures = jsonDecode(
    File('test/fixtures/hb10-x01-lines.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  List<TextLine> snapshot(String name) => (fixtures[name] as List)
      .map((row) => TextLine.fromMap(row as Map))
      .toList();
  Recognition? parse(String name) => Hb10X01Parser().parse(snapshot(name));
  List<TextLine> replace(String source, String replacement) =>
      snapshot('x01-detail/original')
          .map(
            (line) => line.text == source
                ? TextLine(
                    replacement,
                    line.left,
                    line.top,
                    line.right,
                    line.bottom,
                  )
                : line,
          )
          .toList();

  test('original assigns detail metrics only to player 4 and each remaining score to its label', () {
    final result = parse('x01-detail/original')!;
    expect(result.startPoints, 301);
    expect(result.doubleIn, true);
    expect(result.rounds, 3);
    expect(result.players.keys, [1, 2, 3, 4]);
    expect(result.players[1], {EntryField.remaining: 100});
    expect(result.players[2], {EntryField.remaining: 98});
    expect(result.players[3], {EntryField.remaining: 119});
    expect(result.players[4], {
      EntryField.remaining: 0,
      EntryField.ppd: 37.6,
      EntryField.avg: 100.3,
    });
  });

  test(
    'a different variant and decimal notation are read from their labels',
    () {
      final input = replace('301 Double In', '501 Double Out');
      final result = Hb10X01Parser().parse(input)!;
      expect(result.startPoints, 501);
      expect(result.doubleOut, true);
      expect(result.doubleIn, isNull);
    },
  );

  test('a missing decimal point is never reconstructed', () {
    final result = Hb10X01Parser().parse(replace('PPD: 37.6', 'PPD: 376'))!;
    expect(result.players[4]!.containsKey(EntryField.ppd), isFalse);
    expect(result.players[4]![EntryField.avg], 100.3);
  });

  test('unknown active player keeps detail metrics empty', () {
    final result = Hb10X01Parser().parse(
      snapshot('x01-detail/original')
          .where((line) => line.text != 'SPIELER4')
          .toList(),
    )!;
    expect(result.activePlayer, isNull);
    expect(
      result.players.values.every(
        (metrics) =>
            !metrics.containsKey(EntryField.ppd) &&
            !metrics.containsKey(EntryField.avg),
      ),
      isTrue,
    );
    expect(result.players[4]![EntryField.remaining], 0);
  });

  test('contradictory rest points are not offered', () {
    final input = snapshot('x01-detail/original');
    input.add(const TextLine('101', 24, 350, 78, 375));
    final result = Hb10X01Parser().parse(input)!;
    expect(result.players[1], isEmpty);
    expect(result.players[2]![EntryField.remaining], 98);
  });

  test('a recognized running game and elimination format are rejected', () {
    final input = snapshot('x01-detail/original');
    input.add(const TextLine('Zwischenstand', 250, 100, 550, 130));
    expect(Hb10X01Parser().parse(input), isNull);
    expect(
      Hb10X01Parser().parse(replace('301 Double In', '301 Elimination')),
      isNull,
    );
  });

  test('screen correction fills only consistent readings and drops contradictory fields', () {
    const first = Recognition(
      players: {
        1: {EntryField.remaining: 100},
        4: {EntryField.ppd: 37.6},
      },
      activePlayer: 4,
      startPoints: 301,
    );
    const second = Recognition(
      players: {
        1: {EntryField.remaining: 101},
        4: {
          EntryField.remaining: 0,
          EntryField.ppd: 37.6,
          EntryField.avg: 100.3,
        },
      },
      activePlayer: 4,
      startPoints: 301,
      rounds: 3,
    );
    final combined = first.combine(second);
    expect(combined.players[1], isEmpty);
    expect(combined.players[4], {
      EntryField.remaining: 0,
      EntryField.ppd: 37.6,
      EntryField.avg: 100.3,
    });
    expect(combined.rounds, 3);
    final conflict = combined.combine(
      const Recognition(
        players: {
          1: {EntryField.ppd: 25},
          4: {EntryField.remaining: 0},
        },
        activePlayer: 1,
      ),
    );
    expect(conflict.activePlayer, isNull);
    expect(
      conflict.players.values.every(
        (metrics) =>
            !metrics.containsKey(EntryField.ppd) &&
            !metrics.containsKey(EntryField.avg),
      ),
      isTrue,
    );
  });

  test('rankings never offer values', () {
    expect(parse('x01-rank/original'), isNull);
    expect(parse('cricket-rank/original'), isNull);
  });
}
