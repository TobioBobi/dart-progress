import 'dart:convert';
import 'dart:io';

import 'package:dart_progress/domain.dart';
import 'package:dart_progress/recognition.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  test(
    'other game headers are excluded even when the metric layout matches',
    () {
      final parser = Hb10X01Parser();
      for (final title in ['COUNT UP', 'Training', 'FOO GAME']) {
        final input = replace('301 Double In', title);
        expect(parser.excludes(input), isTrue, reason: title);
        expect(parser.parse(input), isNull, reason: title);
      }
    },
  );

  test('a second reading cannot restore a contradictory rest score or decimal-less PPD', () {
    final parser = Hb10X01Parser();
    final input = replace('PPD: 37.6', 'PPD: 376');
    input.add(const TextLine('101', 24, 350, 78, 375));
    final first = parser.parse(input)!;
    final combined = first.combine(parse('x01-detail/original')!);
    expect(combined.players[1], isEmpty);
    expect(combined.players[4]!.containsKey(EntryField.ppd), isFalse);
    expect(combined.players[4]![EntryField.avg], 100.3);
  });

  test('a points score exceeding every supported variant remains unknown', () {
    final input = replace('100', '999');
    input.removeWhere((line) => line.text == '301 Double In');
    final result = Hb10X01Parser().parse(input)!;
    expect(result.players[1], isEmpty);
  });

  test('an entirely positive rest grid is excluded before correction', () {
    final input = snapshot('x01-detail/original')
        .map(
          (line) => line.text == '0' && line.top > 400
              ? TextLine('10', line.left, line.top, line.right, line.bottom)
              : line,
        )
        .toList();
    final parser = Hb10X01Parser();
    expect(parser.parse(input), isNull);
    expect(parser.excludes(input), isTrue);
  });

  test('unreadable remaining score is not affirmative completion evidence', () {
    final input = snapshot('x01-detail/original')
        .where((line) => !(line.text == '0'))
        .toList();
    final parser = Hb10X01Parser();
    expect(parser.parse(input), isNull);
    expect(parser.excludes(input), isFalse);
    final finished = parser.parse(
      snapshot('x01-detail/original')
          .where((line) => !(line.text == '0' && line.top > 400))
          .toList(),
    )!;
    expect(finished.centralZeroPlayer, 4);
    expect(finished.players[4]!.containsKey(EntryField.remaining), isFalse);
    expect(finished.players[4]![EntryField.ppd], 37.6);
  });

  test('one remaining score cannot be assigned to two nearby labels', () {
    final input = snapshot('x01-detail/original');
    input.add(const TextLine('SPIELER 5', 15, 322, 74, 332));
    final result = Hb10X01Parser().parse(input)!;
    expect(result.players[1], isEmpty);
    expect(result.players[5], isEmpty);
  });

  test('screen correction is tried after unsuccessful format recognition but never for an excluded layout', () async {
    const channel = MethodChannel('dart_progress/recognition');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var excluded = false;
    var corrections = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.arguments['correct'] == true) {
        corrections++;
        return fixtures['x01-detail/original'];
      }
      return excluded ? fixtures['x01-rank/original'] : [];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final service = LocalPhotoRecognition();
    final result = await service.recognize(
      File('fixture'),
      cancelled: () => false,
    );
    expect(result!.players[4]![EntryField.ppd], 37.6);
    expect(corrections, 1);
    excluded = true;
    expect(
      await service.recognize(File('fixture'), cancelled: () => false),
      isNull,
    );
    expect(corrections, 1);
  });

  test('rankings never offer values', () {
    expect(parse('x01-rank/original'), isNull);
    expect(parse('cricket-rank/original'), isNull);
  });
}
