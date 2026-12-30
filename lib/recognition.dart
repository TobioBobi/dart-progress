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

typedef PlayerField = ({int player, EntryField field});

class Recognition {
  const Recognition({
    required this.players,
    this.startPoints,
    this.doubleIn,
    this.doubleOut,
    this.rounds,
    this.cricketRoundLimit,
    this.activePlayer,
    this.mode = GameMode.x01,
    this.machineType = 'HB10',
    this.playerCount,
    this.blockedMetrics = const {},
    this.blockedFields = const {},
    this.activeConflict = false,
    this.visibleRestPlayers = const {},
    this.centralZeroPlayer,
    this.completionConflict = false,
  });

  final Map<int, Map<EntryField, double>> players;
  final int? startPoints, rounds, activePlayer, playerCount;
  final int? cricketRoundLimit;
  final bool? doubleIn, doubleOut;
  final GameMode mode;
  final String machineType;
  // Missing readings can be filled by a second pass. Invalid or contradictory
  // readings must stay unknown even if that pass produces a plausible value.
  final Set<PlayerField> blockedMetrics;
  final Set<EntryField> blockedFields;
  final bool activeConflict;
  final Set<int> visibleRestPlayers;
  final int? centralZeroPlayer;
  final bool completionConflict;

  Recognition combine(Recognition other) {
    if (mode != other.mode || machineType != other.machineType) return this;
    final fields = {...blockedFields, ...other.blockedFields};
    final blocked = {...blockedMetrics, ...other.blockedMetrics};
    T? common<T>(EntryField field, T? first, T? second) {
      if (first != null && second != null && first != second) fields.add(field);
      return fields.contains(field) ? null : first ?? second;
    }

    final start = common(
      EntryField.startPoints,
      startPoints,
      other.startPoints,
    );
    final limit = common(
      EntryField.cricketRoundLimit,
      cricketRoundLimit,
      other.cricketRoundLimit,
    );
    var round = common(EntryField.rounds, rounds, other.rounds);
    if (limit != null && round != null && round > limit) {
      fields.add(EntryField.rounds);
      round = null;
    }
    final conflict =
        activeConflict ||
        other.activeConflict ||
        (activePlayer != null &&
            other.activePlayer != null &&
            activePlayer != other.activePlayer);
    final active = conflict ? null : activePlayer ?? other.activePlayer;
    final centralZero = conflict
        ? null
        : centralZeroPlayer ?? other.centralZeroPlayer;
    var inconsistentCompletion = completionConflict || other.completionConflict;
    final combined = <int, Map<EntryField, double>>{};
    // Cricket metrics belong to distinct rows. A player identifier seen in
    // only one pass could instead be a misread identifier of the same row.
    final ids = conflict || mode == GameMode.cricket
        ? players.keys.toSet().intersection(other.players.keys.toSet())
        : {...players.keys, ...other.players.keys};
    for (final player in ids.toList()..sort()) {
      final first = players[player] ?? {};
      final second = other.players[player] ?? {};
      final metrics = <EntryField, double>{};
      for (final field in {...first.keys, ...second.keys}) {
        final key = (player: player, field: field);
        if ((field == EntryField.ppd || field == EntryField.avg) &&
            player != active) {
          continue;
        }
        if (first[field] != null &&
            second[field] != null &&
            first[field] != second[field]) {
          blocked.add(key);
        }
        final value = first[field] ?? second[field];
        if (field == EntryField.remaining &&
            player == centralZero &&
            (first[field] != null && first[field]! > 0 ||
                second[field] != null && second[field]! > 0)) {
          blocked.add(key);
          inconsistentCompletion = true;
        }
        if (start != null &&
            value != null &&
            (field == EntryField.remaining || field == EntryField.avg) &&
            value > start) {
          blocked.add(key);
        }
        if (value != null && !blocked.contains(key)) metrics[field] = value;
      }
      combined[player] = metrics;
    }
    return Recognition(
      players: combined,
      startPoints: start,
      doubleIn: common(EntryField.doubleIn, doubleIn, other.doubleIn),
      doubleOut: common(EntryField.doubleOut, doubleOut, other.doubleOut),
      rounds: round,
      cricketRoundLimit: limit,
      playerCount: common(
        EntryField.playerCount,
        playerCount,
        other.playerCount,
      ),
      activePlayer: active,
      mode: mode,
      machineType: machineType,
      blockedMetrics: blocked,
      blockedFields: fields,
      activeConflict: conflict,
      visibleRestPlayers: {...visibleRestPlayers, ...other.visibleRestPlayers},
      centralZeroPlayer: centralZero,
      completionConflict: inconsistentCompletion,
    );
  }
}

abstract interface class DisplayParser {
  Recognition? parse(List<TextLine> lines);
  bool excludes(List<TextLine> lines);
  bool isComplete(Recognition result);
  bool canOffer(Recognition result);
}

abstract interface class PhotoRecognition {
  Future<Recognition?> recognize(
    File photo, {
    required bool Function() cancelled,
  });
  Future<void> cancel(File photo);
}

class LocalPhotoRecognition implements PhotoRecognition {
  const LocalPhotoRecognition({
    this.parsers = const [Hb10X01Parser(), Hb10CricketParser()],
    this.correctScreen = true,
  });
  final List<DisplayParser> parsers;
  final bool correctScreen;
  static const _channel = MethodChannel('dart_progress/recognition');

  @override
  Future<void> cancel(File photo) async {
    try {
      await _channel.invokeMethod<void>('cancel', {'path': photo.path});
    } on PlatformException {
      // The UI cancellation remains authoritative if the platform is unavailable.
    } on MissingPluginException {
      // The platform has already detached.
    }
  }

  @override
  Future<Recognition?> recognize(
    File photo, {
    required bool Function() cancelled,
  }) async {
    Future<({Recognition? result, DisplayParser? parser, bool excluded})> read(
      int rotation, {
      bool correct = false,
    }) async {
      const empty = (result: null, parser: null, excluded: false);
      if (cancelled()) return empty;
      final rows = await _channel.invokeListMethod<Map>('read', {
        'path': photo.path,
        'rotation': rotation,
        'correct': correct,
      });
      if (cancelled()) return empty;
      final lines = (rows ?? []).map(TextLine.fromMap).toList();
      final matches = <(DisplayParser, Recognition)>[];
      for (final parser in parsers) {
        if (parser.parse(lines) case final result?) {
          matches.add((parser, result));
        }
      }
      if (matches.length == 1) {
        return (
          result: matches.single.$2,
          parser: matches.single.$1,
          excluded: false,
        );
      }
      return (
        result: null,
        parser: null,
        excluded: parsers.any((parser) => parser.excludes(lines)),
      );
    }

    final rotations = [0, 90, 180, 270];
    for (final rotation in rotations) {
      if (cancelled()) return null;
      final original = await read(rotation);
      if (original.excluded) return null;
      final result = original.result;
      if (result == null) continue;
      if (!correctScreen || original.parser!.isComplete(result)) return result;
      try {
        final corrected = await read(rotation, correct: true);
        if (cancelled() || corrected.excluded) return null;
        if (corrected.result == null) return result;
        if (corrected.result!.mode != result.mode) return null;
        final combined = result.combine(corrected.result!);
        return original.parser!.canOffer(combined) ? combined : null;
      } on PlatformException {
        return cancelled() ? null : result;
      }
    }
    if (correctScreen) {
      for (final rotation in rotations) {
        if (cancelled()) return null;
        try {
          final corrected = await read(rotation, correct: true);
          if (corrected.excluded) return null;
          if (corrected.result != null) return corrected.result;
        } on PlatformException {
          if (cancelled()) return null;
        }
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
  static final _gamePrefix = RegExp(r'^(301|501|701|901)(?:\s|$)');
  static final _round = RegExp(r'^RUNDE\s*:?\s*([1-9]\d*)$');
  static final _ppd = RegExp(r'^PPD\s*:?\s*(\d{1,2}[.,]\d{1,2})$');
  static final _avg = RegExp(r'^AVG\s*:?\s*(\d{1,3}[.,]\d{1,2})$');
  static final _number = RegExp(r'^\d+$');
  static final _excluded = RegExp(
    r'ELIMINATION|COUNT\s*UP|TRAINING|HIGH\s*SCORE|SHANGHAI',
  );

  @override
  bool isComplete(Recognition result) =>
      result.startPoints != null &&
      result.rounds != null &&
      result.players.values.every(
        (metrics) => metrics.containsKey(EntryField.remaining),
      ) &&
      result.players[result.activePlayer]?.containsKey(EntryField.ppd) ==
          true &&
      result.players[result.activePlayer]?.containsKey(EntryField.avg) == true;

  List<TextLine> _gameHeader(List<TextLine> lines, TextLine anchor) => lines
      .where(
        (line) =>
            line.bottom < anchor.top &&
            anchor.top - line.bottom <= anchor.height * 1.1 &&
            line.height <= anchor.height * .8 &&
            line.left < anchor.left,
      )
      .toList();

  bool _hasExcludedFormat(List<TextLine> lines) {
    if (lines.any(
      (line) =>
          _excludedDisplay.hasMatch(line.normalized) ||
          _excluded.hasMatch(line.normalized),
    )) {
      return true;
    }
    final anchor =
        lines.where((line) => line.normalized.startsWith('PPD')).firstOrNull ??
        lines.where((line) => line.normalized.startsWith('AVG')).firstOrNull;
    if (anchor == null) return false;
    final header = _gameHeader(lines, anchor);
    return header.isNotEmpty &&
        !header.any((line) => _gamePrefix.hasMatch(line.normalized));
  }

  bool _confirmedEnd(Recognition result) =>
      result.centralZeroPlayer != null ||
      result.players.values.any(
        (metrics) => metrics[EntryField.remaining] == 0,
      );

  bool _looksRunning(Recognition result) =>
      !_confirmedEnd(result) &&
      result.players.isNotEmpty &&
      result.players.values.every((metrics) {
        final score = metrics[EntryField.remaining];
        return score != null && score > 0;
      });

  bool _unresolvedEnd(Recognition result) =>
      !_confirmedEnd(result) &&
      result.visibleRestPlayers.isNotEmpty &&
      (result.activePlayer == null ||
          result.visibleRestPlayers.contains(result.activePlayer));

  @override
  bool canOffer(Recognition result) =>
      !result.completionConflict &&
      !_looksRunning(result) &&
      !_unresolvedEnd(result);

  @override
  bool excludes(List<TextLine> lines) {
    if (_hasExcludedFormat(lines)) return true;
    final result = _parseLayout(lines);
    // Complete positive grids or contradictory finishing information are
    // rejected. A grid with an unreadable score can be checked again.
    return result != null &&
        (result.completionConflict || _looksRunning(result));
  }

  @override
  Recognition? parse(List<TextLine> lines) {
    final result = _parseLayout(lines);
    return result != null && canOffer(result) ? result : null;
  }

  Recognition? _parseLayout(List<TextLine> lines) {
    if (_hasExcludedFormat(lines)) return null;
    if (lines.any((line) => line.normalized.contains('CRICKET'))) return null;
    final ppdLabels = lines
        .where((line) => line.normalized.startsWith('PPD'))
        .toList();
    final avgLabels = lines
        .where((line) => line.normalized.startsWith('AVG'))
        .toList();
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
    final activeIds = playerLabels
        .where((line) => header(line) && line.right < anchor.left)
        .map(id)
        .toSet();
    final active = activeIds.length == 1 ? activeIds.single : null;
    final bottom = playerLabels
        .where(
          (line) =>
              line.top > anchor.bottom + anchor.height * 3 &&
              line.height <= anchor.height * .7,
        )
        .toList();
    if (active == null && bottom.isEmpty) return null;
    final headerLines = _gameHeader(lines, anchor);
    if (headerLines.isEmpty &&
        (ppdLabels.isEmpty || avgLabels.isEmpty || bottom.isEmpty)) {
      return null;
    }
    final games = headerLines
        .map((line) => _game.firstMatch(line.normalized))
        .nonNulls
        .map((match) => match[0]!)
        .toSet();
    final gameMatch = games.length == 1 ? _game.firstMatch(games.single) : null;
    final start = int.tryParse(gameMatch?[1] ?? '');
    final rules = gameMatch?[2];
    final blocked = <PlayerField>{};
    final blockedFields = <EntryField>{};
    if (games.length > 1) {
      blockedFields.addAll([
        EntryField.startPoints,
        EntryField.doubleIn,
        EntryField.doubleOut,
      ]);
    }
    final players = <int, Map<EntryField, double>>{};
    bool belongs(TextLine number, TextLine label) =>
        number.top > label.bottom &&
        number.top - label.bottom <= label.height * 2.8 &&
        number.height >= label.height * 1.15 &&
        number.height <= label.height * 3.5 &&
        (number.centerX - label.centerX).abs() <= label.width * .8;
    for (final label in bottom) {
      final player = id(label);
      final key = (player: player, field: EntryField.remaining);
      if (bottom.where((other) => id(other) == player).length != 1) {
        blocked.add(key);
        continue;
      }
      final candidates = lines
          .where(
            (line) => _number.hasMatch(line.normalized) && belongs(line, label),
          )
          .toList();
      final scores = candidates
          .map((line) => double.parse(line.normalized))
          .toSet();
      if (scores.length > 1 ||
          candidates.any(
            (line) => bottom.where((other) => belongs(line, other)).length != 1,
          ) ||
          scores.any((score) => score > (start ?? 901))) {
        blocked.add(key);
      }
      players[player] = {
        if (scores.length == 1 && !blocked.contains(key))
          EntryField.remaining: scores.single,
      };
    }
    if (active != null) {
      final metrics = players.putIfAbsent(active, () => {});
      for (final (label, pattern, field, max) in [
        (ppdLabels.firstOrNull, _ppd, EntryField.ppd, 60),
        (avgLabels.firstOrNull, _avg, EntryField.avg, start ?? 901),
      ]) {
        if (label == null) continue;
        final value = double.tryParse(
          (pattern.firstMatch(label.normalized)?[1] ?? '').replaceAll(',', '.'),
        );
        if (value != null && value <= max) {
          metrics[field] = value;
        } else {
          blocked.add((player: active, field: field));
        }
      }
    }
    // The large, central current score belongs to the player named in the
    // detail header. A legible zero is independent evidence of game completion;
    // a missing grid score is never converted to zero.
    final centralZero =
        active != null &&
        lines.any(
          (line) =>
              line.normalized == '0' &&
              line.top > anchor.bottom &&
              line.top - anchor.bottom <= anchor.height * 3 &&
              line.height >= anchor.height * 2.3 &&
              line.centerX > anchor.left,
        );
    final activeRest = players[active]?[EntryField.remaining];
    final inconsistentCompletion =
        centralZero && activeRest != null && activeRest > 0;
    final rounds = lines
        .where((line) => line.bottom < anchor.top && line.left > anchor.left)
        .map((line) => _round.firstMatch(line.normalized))
        .nonNulls
        .map((match) => int.parse(match[1]!))
        .toSet();
    if (rounds.length > 1) blockedFields.add(EntryField.rounds);
    return Recognition(
      players: Map.fromEntries(
        players.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      ),
      startPoints: start,
      doubleIn: rules?.contains('DOUBLE IN') == true ? true : null,
      doubleOut: rules?.contains('DOUBLE OUT') == true
          ? true
          : rules == 'SINGLE OUT'
          ? false
          : null,
      rounds: rounds.length == 1 ? rounds.single : null,
      activePlayer: active,
      blockedMetrics: blocked,
      blockedFields: blockedFields,
      activeConflict: activeIds.length > 1,
      visibleRestPlayers: bottom.map(id).toSet(),
      centralZeroPlayer: centralZero ? active : null,
      completionConflict: inconsistentCompletion,
    );
  }
}

final _excludedDisplay = RegExp(
  r'RANGLISTE|ZWISCHENSTAND|SPIEL L[ÄA]UFT|^\d+[.]\s*SPIELER',
);

class Hb10CricketParser implements DisplayParser {
  const Hb10CricketParser();

  static final _header = RegExp(
    r'^(?:CRICKET(?:\s+(?:MASTER|CUT[ -]THROAT|CHANCE IT|YOU PICK IT))?|'
    r'(?:(?:CHANCE IT|YOU PICK IT)\s*(?:/\s*|\s+))?(?:MASTER CRICKET|CUT[ -]THROAT(?:\s+CRICKET)?)|'
    r'(?:CHANCE IT|YOU PICK IT)(?:\s+CRICKET)?)(?:\s*\(([1-9]\d*)\s+RUNDEN?\))?\s*:?$',
  );
  static final _round = RegExp(r'^RUNDE\s*:?\s*([1-9]\d*)\s*/\s*([1-9]\d*)$');
  static final _player = RegExp(r'^(I)?SPIELER\s*([1-8])$');
  static final _mpr = RegExp(r'(?:^|\s)(\d[.,]\d{1,2})\s*M\.?P\.?R\.?$');
  static final _mprLabel = RegExp(r'M\.?P\.?R\.?$');

  @override
  bool excludes(List<TextLine> lines) =>
      lines.any((line) => _excludedDisplay.hasMatch(line.normalized));

  @override
  bool canOffer(Recognition result) =>
      result.mode == GameMode.cricket && result.players.isNotEmpty;

  @override
  bool isComplete(Recognition result) =>
      result.rounds != null &&
      result.cricketRoundLimit != null &&
      result.players.values.every(
        (metrics) => metrics.containsKey(EntryField.mpr),
      );

  @override
  Recognition? parse(List<TextLine> lines) {
    if (excludes(lines)) return null;
    final headers = lines
        .where((line) => _header.hasMatch(line.normalized))
        .toList();
    if (headers.length != 1) return null;
    final header = headers.single;
    final labels = lines.where((line) {
      final match = _player.firstMatch(line.normalized);
      if (match == null ||
          line.top < header.bottom + header.height * 2 ||
          line.left > header.left + header.height * 4) {
        return false;
      }
      if (match[1] == null) return true;
      // A graphical marker is sometimes read as a leading I. It lies left
      // of the player text column and never changes the following digit.
      return line.left < header.left + header.height;
    }).toList();
    if (labels.isEmpty) return null;
    final metrics = lines
        .where((line) => _mprLabel.hasMatch(line.normalized))
        .toList();
    bool belongs(TextLine metric, TextLine label) =>
        metric.right - label.right > header.height * 12 &&
        metric.left > label.right &&
        (metric.centerY - label.centerY).abs() <= label.height * .8;
    if (!metrics.any(
      (metric) => labels.any((label) => belongs(metric, label)),
    )) {
      return null;
    }

    final players = <int, Map<EntryField, double>>{};
    final blocked = <PlayerField>{};
    int id(TextLine label) =>
        int.parse(_player.firstMatch(label.normalized)![2]!);
    for (final label in labels) {
      final player = id(label);
      final candidates = metrics
          .where((metric) => belongs(metric, label))
          .toList();
      final values = <double>{};
      for (final metric in candidates) {
        final match = _mpr.firstMatch(metric.normalized);
        final value = double.tryParse((match?[1] ?? '').replaceAll(',', '.'));
        if (value == null ||
            value > 9 ||
            labels.where((other) => belongs(metric, other)).length != 1) {
          blocked.add((player: player, field: EntryField.mpr));
        } else {
          values.add(value);
        }
      }
      if (values.length > 1 ||
          labels.where((other) => id(other) == player).length > 1) {
        blocked.add((player: player, field: EntryField.mpr));
      }
      players[player] = {
        if (values.length == 1 &&
            !blocked.contains((player: player, field: EntryField.mpr)))
          EntryField.mpr: values.single,
      };
    }
    final rounds = <int>{};
    final limits = <int>{};
    final blockedFields = <EntryField>{};
    final headerLimit = int.tryParse(
      _header.firstMatch(header.normalized)?[1] ?? '',
    );
    if (headerLimit != null) limits.add(headerLimit);
    for (final line in lines.where(
      (line) =>
          line.left > header.right &&
          (line.centerY - header.centerY).abs() <= header.height,
    )) {
      final match = _round.firstMatch(line.normalized);
      if (match == null) continue;
      final current = int.parse(match[1]!);
      final limit = int.parse(match[2]!);
      if (current > limit) {
        blockedFields.add(EntryField.rounds);
      } else {
        rounds.add(current);
      }
      limits.add(limit);
    }
    if (limits.length > 1) {
      blockedFields.addAll([EntryField.cricketRoundLimit, EntryField.rounds]);
    }
    if (rounds.length > 1) blockedFields.add(EntryField.rounds);
    return Recognition(
      mode: GameMode.cricket,
      players: Map.fromEntries(
        players.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      ),
      rounds: rounds.length == 1 && !blockedFields.contains(EntryField.rounds)
          ? rounds.single
          : null,
      cricketRoundLimit:
          limits.length == 1 &&
              !blockedFields.contains(EntryField.cricketRoundLimit)
          ? limits.single
          : null,
      blockedFields: blockedFields,
      blockedMetrics: blocked,
    );
  }
}
