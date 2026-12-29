import 'dart:io';

import 'package:flutter/services.dart';

import 'domain.dart';

class TextLine {
  const TextLine(this.text, this.left, this.top, this.right, this.bottom);

  factory TextLine.fromMap(Map row) {
    final box = (row['box'] as List).cast<num>();
    return TextLine(
      row['text'] as String,
      box[0].toDouble(),
      box[1].toDouble(),
      box[2].toDouble(),
      box[3].toDouble(),
    );
  }

  final String text;
  final double left, top, right, bottom;
  double get height => bottom - top;
  double get width => right - left;
  double get centerY => (top + bottom) / 2;
  double get centerX => (left + right) / 2;
  String get normalized => text.trim().toUpperCase();
}

class Recognition {
  const Recognition({
    required this.players,
    this.startPoints,
    this.doubleIn,
    this.doubleOut,
    this.rounds,
    this.activePlayer,
    this.mode = GameMode.x01,
    this.machineType = 'HB10',
    this.playerCount,
  });
  final Map<int, Map<EntryField, double>> players;
  final int? startPoints, rounds, activePlayer, playerCount;
  final bool? doubleIn, doubleOut;
  final GameMode mode;
  final String machineType;

  bool get complete =>
      startPoints != null &&
      rounds != null &&
      activePlayer != null &&
      players.values.every(
        (metrics) => metrics.containsKey(EntryField.remaining),
      ) &&
      players[activePlayer]!.containsKey(EntryField.ppd) &&
      players[activePlayer]!.containsKey(EntryField.avg);

  Recognition combine(Recognition other) {
    if (mode != other.mode || machineType != other.machineType) return this;
    T? agreed<T>(T? first, T? second) => first == null
        ? second
        : second == null || first == second
        ? first
        : null;
    final active = agreed(activePlayer, other.activePlayer);
    final conflictingActive =
        activePlayer != null && other.activePlayer != null && active == null;
    final combined = <int, Map<EntryField, double>>{};
    final ids = conflictingActive
        ? players.keys.toSet().intersection(other.players.keys.toSet())
        : {...players.keys, ...other.players.keys};
    for (final player in ids.toList()..sort()) {
      final first = players[player] ?? {};
      final second = other.players[player] ?? {};
      final metrics = <EntryField, double>{};
      for (final field in {...first.keys, ...second.keys}) {
        if ((field == EntryField.ppd || field == EntryField.avg) &&
            player != active) {
          continue;
        }
        final value = agreed(first[field], second[field]);
        if (value != null) metrics[field] = value;
      }
      combined[player] = metrics;
    }
    return Recognition(
      players: combined,
      startPoints: agreed(startPoints, other.startPoints),
      doubleIn: agreed(doubleIn, other.doubleIn),
      doubleOut: agreed(doubleOut, other.doubleOut),
      rounds: agreed(rounds, other.rounds),
      playerCount: agreed(playerCount, other.playerCount),
      activePlayer: active,
      mode: mode,
      machineType: machineType,
    );
  }
}

abstract interface class DisplayParser {
  Recognition? parse(List<TextLine> lines);
}

abstract interface class PhotoRecognition {
  Future<Recognition?> recognize(
    File photo, {
    required bool Function() cancelled,
  });
}

class LocalPhotoRecognition implements PhotoRecognition {
  const LocalPhotoRecognition({
    this.parsers = const [Hb10X01Parser()],
    this.correctScreen = true,
  });
  final List<DisplayParser> parsers;
  final bool correctScreen;
  static const _channel = MethodChannel('dart_progress/recognition');

  @override
  Future<Recognition?> recognize(
    File photo, {
    required bool Function() cancelled,
  }) async {
    Future<Recognition?> read(int rotation, {bool correct = false}) async {
      if (cancelled()) return null;
      final rows = await _channel.invokeListMethod<Map>('read', {
        'path': photo.path,
        'rotation': rotation,
        'correct': correct,
      });
      if (cancelled()) return null;
      final lines = (rows ?? []).map(TextLine.fromMap).toList();
      final candidates = parsers
          .map((parser) => parser.parse(lines))
          .nonNulls
          .toList();
      return candidates.length == 1 ? candidates.single : null;
    }

    for (final rotation in [0, 90, 180, 270]) {
      if (cancelled()) return null;
      final result = await read(rotation);
      if (result == null) continue;
      if (!correctScreen || result.complete) return result;
      // A secondary pass can fill unreadable fields. Conflicting readings
      // remain unknown, including conflicting player assignments.
      try {
        final corrected = await read(rotation, correct: true);
        if (cancelled()) return null;
        return corrected == null ? result : result.combine(corrected);
      } on PlatformException {
        return cancelled() ? null : result;
      }
    }
    return null;
  }
}

class Hb10X01Parser implements DisplayParser {
  const Hb10X01Parser();
  static final _player = RegExp(r'^SPIELER\s*([1-8])$');
  static final _game = RegExp(
    r'^(301|501|701|901)(?:\s+(DOUBLE IN|DOUBLE OUT|DOUBLE IN DOUBLE OUT|SINGLE OUT|MASTER OUT))?$',
  );
  static final _round = RegExp(r'^RUNDE\s*:?\s*([1-9]\d*)$');
  static final _ppd = RegExp(r'^PPD\s*:?\s*(\d{1,2}[.,]\d{1,2})$');
  static final _avg = RegExp(r'^AVG\s*:?\s*(\d{1,3}[.,]\d{1,2})$');

  T? _unique<T>(Iterable<T> values) {
    final distinct = values.toSet();
    return distinct.length == 1 ? distinct.single : null;
  }

  @override
  Recognition? parse(List<TextLine> lines) {
    if (lines.any(
      (line) => RegExp(
        r'RANGLISTE|ZWISCHENSTAND|SPIEL LÄUFT|^\d+[.]\s*SPIELER|CRICKET|ELIMINATION',
      ).hasMatch(line.normalized),
    )) {
      return null;
    }
    final ppdLabels = lines
        .where((line) => line.normalized.startsWith('PPD'))
        .toList();
    final avgLabels = lines
        .where((line) => line.normalized.startsWith('AVG'))
        .toList();
    // These two metric labels occupy the same large-text detail header.
    if (ppdLabels.length > 1 ||
        avgLabels.length > 1 ||
        (ppdLabels.isEmpty && avgLabels.isEmpty)) {
      return null;
    }
    final anchor = ppdLabels.firstOrNull ?? avgLabels.single;
    bool header(TextLine line) =>
        (line.centerY - anchor.centerY).abs() <= anchor.height * .6 &&
        line.height >= anchor.height * .55 &&
        line.height <= anchor.height * 1.6;
    if (ppdLabels.isNotEmpty &&
        avgLabels.isNotEmpty &&
        (!header(avgLabels.single) ||
            avgLabels.single.left <= ppdLabels.single.right)) {
      return null;
    }
    final playerLabels = lines
        .where((line) => _player.hasMatch(line.normalized))
        .toList();
    int id(TextLine line) =>
        int.parse(_player.firstMatch(line.normalized)![1]!);
    final active = _unique(
      playerLabels
          .where((line) => header(line) && line.right < anchor.left)
          .map(id),
    );
    final bottom = playerLabels
        .where(
          (line) =>
              line.top > anchor.bottom + anchor.height * 3 &&
              line.height <= anchor.height * .7,
        )
        .toList();
    if (active == null && bottom.isEmpty) return null;
    final game = _unique(
      lines
          .where((line) => line.bottom < anchor.top && line.left < anchor.left)
          .map((line) => _game.firstMatch(line.normalized))
          .nonNulls
          .map((match) => match[0]!),
    );
    final gameMatch = game == null ? null : _game.firstMatch(game);
    final start = int.tryParse(gameMatch?[1] ?? '');
    final rules = gameMatch?[2];
    final players = <int, Map<EntryField, double>>{};
    for (final label in bottom) {
      final player = id(label);
      if (bottom.where((other) => id(other) == player).length != 1) continue;
      final candidates = lines.where(
        (line) =>
            line.top > label.bottom &&
            line.top - label.bottom <= label.height * 2.8 &&
            line.height >= label.height * 1.15 &&
            line.height <= label.height * 3.5 &&
            (line.centerX - label.centerX).abs() <= label.width * .8 &&
            RegExp(r'^\d{1,3}$').hasMatch(line.normalized),
      );
      final score = _unique(
        candidates.map((line) => double.parse(line.normalized)),
      );
      players[player] = {
        if (score != null && (start == null || score <= start))
          EntryField.remaining: score,
      };
    }
    if (active != null) {
      final metrics = players.putIfAbsent(active, () => {});
      for (final (label, pattern, field, max) in [
        (ppdLabels.firstOrNull, _ppd, EntryField.ppd, 60),
        (avgLabels.firstOrNull, _avg, EntryField.avg, start ?? 901),
      ]) {
        final value = double.tryParse(
          (pattern.firstMatch(label?.normalized ?? '')?[1] ?? '').replaceAll(
            ',',
            '.',
          ),
        );
        if (value != null && value <= max) metrics[field] = value;
      }
    }
    // A fully visible points grid without a finished player is a running game.
    if (bottom.length >= 2 &&
        players.values.every(
          (metrics) => (metrics[EntryField.remaining] ?? 0) > 0,
        )) {
      return null;
    }
    final round = _unique(
      lines
          .where((line) => line.bottom < anchor.top && line.left > anchor.left)
          .map((line) => _round.firstMatch(line.normalized))
          .nonNulls
          .map((match) => int.parse(match[1]!)),
    );
    return Recognition(
      players: Map.fromEntries(
        players.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      ),
      startPoints: start,
      doubleIn: rules?.contains('DOUBLE IN') == true ? true : null,
      doubleOut: rules?.contains('DOUBLE OUT') == true
          ? true
          : (rules == 'SINGLE OUT' || rules == 'MASTER OUT')
          ? false
          : null,
      rounds: round,
      activePlayer: active,
    );
  }
}
