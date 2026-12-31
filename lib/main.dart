import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'backup.dart';
import 'domain.dart';
import 'statistics.dart';
import 'progress_chart.dart';
import 'photo_capture.dart';
import 'recognition.dart';
import 'premium.dart';
import 'advertising.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await PhotoCapture.platform.cleanStartup();
  } catch (error) {
    debugPrint('Photo cache cleanup failed: $error');
  }
  runApp(DartProgressApp(repository: ProgressDatabase()));
}

extension EntryFieldLabel on EntryField {
  String get label => switch (this) {
    EntryField.startPoints => 'Startpunktzahl',
    EntryField.doubleIn => 'Double In',
    EntryField.doubleOut => 'Double Out',
    EntryField.playerCount => 'Spieleranzahl',
    EntryField.placement => 'Platzierung',
    EntryField.rounds => 'Rundenzahl',
    EntryField.cricketRoundLimit => 'Rundenlimit',
    EntryField.ppd => 'PPD',
    EntryField.avg => 'AVG',
    EntryField.remaining => 'Restpunkte',
    EntryField.mpr => 'MPR',
    EntryField.machineType => 'Automatentyp',
    EntryField.outcome => 'Spielergebnis',
  };
}

enum RuleChoice {
  unknown(null, 'Unbekannt'),
  yes(true, 'Ja'),
  no(false, 'Nein');

  const RuleChoice(this.value, this.label);
  final bool? value;
  final String label;
}

String dateLabel(DateTime date) =>
    DateFormat('dd.MM.yyyy, HH:mm', 'de_DE').format(date.toLocal());
String numberLabel(num value) =>
    NumberFormat('0.########', 'de_DE').format(value);
String outcomeLabel(GameOutcome outcome) => switch (outcome) {
  GameOutcome.unknown => 'Unbekannt',
  GameOutcome.won => 'Gewonnen',
  GameOutcome.lost => 'Verloren',
};
String variantLabel(ResultEntry entry) => [
  entry.mode == GameMode.x01
      ? (entry.startPoints?.toString() ?? 'X01')
      : 'Cricket',
  if (entry.doubleIn != null) 'Double In: ${entry.doubleIn! ? 'Ja' : 'Nein'}',
  if (entry.doubleOut != null)
    'Double Out: ${entry.doubleOut! ? 'Ja' : 'Nein'}',
  if (entry.cricketRoundLimit != null)
    'Rundenlimit: ${entry.cricketRoundLimit}',
].join(' · ');

class DartProgressApp extends StatelessWidget {
  const DartProgressApp({
    super.key,
    required this.repository,
    DateTime Function()? clock,
    this.photos,
    this.premiumStore,
    this.advertisingService,
  }) : clock = clock ?? DateTime.now;
  final ResultRepository repository;
  final DateTime Function() clock;
  final PhotoCapture? photos;
  final PremiumStore? premiumStore;
  final AdvertisingService? advertisingService;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Dart Progress',
    debugShowCheckedModeBanner: false,
    locale: const Locale('de', 'DE'),
    supportedLocales: const [Locale('de', 'DE')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff126a58)),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    ),
    home: HomePage(
      repository: repository,
      clock: clock,
      photos: photos,
      premiumStore: premiumStore,
      advertisingService: advertisingService,
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.repository,
    required this.clock,
    this.photos,
    this.premiumStore,
    this.advertisingService,
  });
  final ResultRepository repository;
  final DateTime Function() clock;
  final PhotoCapture? photos;
  final PremiumStore? premiumStore;
  final AdvertisingService? advertisingService;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  late Future<String> profile = widget.repository.personalProfile();
  late final PremiumStatus premium;
  late final Advertising advertising;
  Timer? premiumRefresh;

  @override
  void initState() {
    super.initState();
    premium = PremiumStatus(widget.premiumStore ?? PlayPremiumStore());
    WidgetsBinding.instance.addObserver(this);
    advertising = Advertising(
      premium,
      widget.advertisingService ?? AndroidAdvertisingService(),
    );
    unawaited(_initializeMonetization());
    _schedulePremiumRefresh();
  }

  Future<void> _initializeMonetization() async {
    await premium.initialize();
    if (mounted) await advertising.refresh();
  }

  void _schedulePremiumRefresh() {
    premiumRefresh?.cancel();
    premiumRefresh = Timer.periodic(
      const Duration(minutes: 1),
      (_) => premium.refresh(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(premium.refresh());
      _schedulePremiumRefresh();
    } else {
      premiumRefresh?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    premiumRefresh?.cancel();
    advertising.dispose();
    premium.dispose();
    super.dispose();
  }

  void openCapture(String id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CapturePage(
        repository: widget.repository,
        profileId: id,
        date: widget.clock(),
        photos: widget.photos,
        onSaved: advertising.entrySaved,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Dart Progress'),
      actions: [
        IconButton(
          tooltip: 'Einstellungen',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SettingsPage(
                premium: premium,
                advertising: advertising,
                repository: widget.repository,
                clock: widget.clock,
                onRestored: () => setState(() {
                  profile = widget.repository.personalProfile();
                }),
              ),
            ),
          ),
        ),
      ],
    ),
    body: FutureBuilder<String>(
      future: profile,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: FilledButton(
              onPressed: () =>
                  setState(() => profile = widget.repository.personalProfile()),
              child: const Text('Erneut versuchen'),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done ||
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final id = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.track_changes, size: 80),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => openCapture(id),
              icon: const Icon(Icons.add),
              label: const Text('Partie erfassen'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(64),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HistoryPage(
                    repository: widget.repository,
                    profileId: id,
                    clock: widget.clock,
                    photos: widget.photos,
                    onSaved: advertising.entrySaved,
                  ),
                ),
              ),
              icon: const Icon(Icons.history),
              label: const Text('Spielhistorie'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StatisticsPage(
                    repository: widget.repository,
                    profileId: id,
                    clock: widget.clock,
                    photos: widget.photos,
                    onSaved: advertising.entrySaved,
                  ),
                ),
              ),
              icon: const Icon(Icons.show_chart),
              label: const Text('Statistiken'),
            ),
          ],
        );
      },
    ),
  );
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.repository,
    required this.clock,
    required this.onRestored,
    required this.premium,
    required this.advertising,
  });
  final ResultRepository repository;
  final DateTime Function() clock;
  final VoidCallback onRestored;
  final PremiumStatus premium;
  final Advertising advertising;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool exporting = false;
  bool restoring = false;
  bool get busy => exporting || restoring;

  Future<void> premiumAction(Future<String?> Function() action) async {
    final message = await action();
    if (mounted && message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> restore() async {
    if (busy) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    setState(() => restoring = true);
    try {
      final backup = await selectBackup();
      if (!mounted || backup == null) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Datensicherung wiederherstellen?'),
          scrollable: true,
          content: Text(
            'Sicherung vom ${dateLabel(backup.createdAt)}\n'
            '${backup.entries.length} ${backup.entries.length == 1 ? 'Ergebniseintrag' : 'Ergebniseinträge'}\n\n'
            'Dein bisheriges Spielerprofil und alle Ergebniseinträge werden vollständig ersetzt.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Bestand ersetzen'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      await widget.repository.replaceData(backup.profileId, backup.entries);
      if (!mounted) return;
      widget.onRestored();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Datensicherung wiederhergestellt.')),
      );
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.code == 'too_large'
                  ? 'Die Sicherungsdatei ist zu groß für den verfügbaren Gerätespeicher.'
                  : 'Die Sicherungsdatei konnte nicht gelesen werden.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Datensicherung konnte nicht wiederhergestellt werden. Bitte versuche es erneut.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => restoring = false);
    }
  }

  Future<void> export() async {
    if (busy) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    setState(() => exporting = true);
    try {
      final saved = await exportBackup(widget.repository, widget.clock());
      if (mounted && saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Datensicherung exportiert.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Datensicherung konnte nicht gespeichert werden. Bitte versuche es erneut.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !restoring,
    child: Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: ListView(
        children: [
          const ListTile(
            leading: Icon(Icons.person_outline),
            title: Text('Persönliches Spielerprofil'),
          ),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: const Text('Datensicherung exportieren'),
            enabled: !busy,
            onTap: busy ? null : export,
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Datensicherung wiederherstellen'),
            enabled: !busy,
            onTap: busy ? null : restore,
          ),
          const Divider(),
          ListenableBuilder(
            listenable: Listenable.merge([widget.advertising, widget.premium]),
            builder: (context, _) {
              final enabled =
                  !busy &&
                  widget.premium.initialized &&
                  !widget.advertising.busy;
              return ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Datenschutzoptionen'),
                enabled: enabled,
                onTap: enabled
                    ? () async {
                        await widget.advertising.privacyOptions();
                        if (mounted && widget.advertising.consentError) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Datenschutzoptionen sind derzeit nicht verfügbar.',
                              ),
                            ),
                          );
                        }
                      }
                    : null,
              );
            },
          ),
          ListenableBuilder(
            listenable: widget.premium,
            builder: (context, _) {
              final premium = widget.premium;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    leading: Icon(
                      premium.isPremium
                          ? Icons.verified
                          : Icons.workspace_premium_outlined,
                    ),
                    title: const Text("Premium"),
                    subtitle: Text(
                      premium.isPremium
                          ? "Aktiv · Werbefrei"
                          : premium.pending
                          ? "Kauf steht aus"
                          : premium.initialized
                          ? "Nicht aktiv"
                          : "Status wird geladen",
                    ),
                  ),
                  if (!premium.isPremium && !premium.pending)
                    ListTile(
                      leading: const Icon(Icons.shopping_bag_outlined),
                      title: Text(
                        premium.price == null
                            ? "Premium kaufen"
                            : "Premium kaufen · ${premium.price}",
                      ),
                      subtitle: const Text("Einmalig · Werbefrei"),
                      enabled: !premium.busy,
                      onTap: premium.busy
                          ? null
                          : () => premiumAction(premium.buy),
                    ),
                  ListTile(
                    leading: const Icon(Icons.sync),
                    title: const Text("Kauf wiederherstellen"),
                    enabled: !premium.busy,
                    onTap: premium.busy
                        ? null
                        : () => premiumAction(premium.restore),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({
    super.key,
    required this.repository,
    required this.profileId,
    required this.clock,
    this.photos,
    this.onSaved,
  });
  final ResultRepository repository;
  final String profileId;
  final DateTime Function() clock;
  final PhotoCapture? photos;
  final Future<void> Function()? onSaved;

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  StatisticsData? data;
  StatisticsSelection? selection;
  ResultEntry? selected;
  bool loadFailed = false;
  bool saveFailed = false;
  int saveRevision = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final entries = await widget.repository.history();
      final stored = await widget.repository.statisticsSelection();
      if (!mounted) return;
      setState(() {
        final loaded = StatisticsData(entries);
        data = loaded;
        selection = loaded.normalize(
          StatisticsSelection.decode(stored) ??
              StatisticsSelection(metric: loaded.initialMetric),
        );
        loadFailed = false;
      });
      if (entries.isNotEmpty && stored == null) persist(selection!);
    } catch (_) {
      if (mounted) setState(() => loadFailed = true);
    }
  }

  void change(StatisticsSelection next) {
    setState(() {
      selection = data!.normalize(next);
      selected = null;
      saveFailed = false;
    });
    persist(selection!);
  }

  Future<void> persist(StatisticsSelection view) async {
    final revision = ++saveRevision;
    try {
      await widget.repository.saveStatisticsSelection(view.encode());
    } catch (_) {
      if (mounted && revision == saveRevision) {
        setState(() => saveFailed = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Statistiken')),
    body: loadFailed
        ? Center(
            child: FilledButton(
              onPressed: load,
              child: const Text('Erneut versuchen'),
            ),
          )
        : data == null
        ? const Center(child: CircularProgressIndicator())
        : buildStatistics(context),
  );

  Widget buildStatistics(BuildContext context) {
    final view = selection!;
    final variants = data!.variants(view.metric);
    final groups = data!.averageGroups(view.variant);
    final points = data!.points(view, widget.clock());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final metric in StatisticsSelection.metrics)
              ChoiceChip(
                label: Text(metric.field.label),
                selected: view.metric == metric,
                onSelected: (_) => change(view.withMetric(metric)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final period in StatisticPeriod.values)
              ChoiceChip(
                label: Text(period.label),
                selected: view.period == period,
                onSelected: (_) => change(view.withPeriod(period)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<GameVariant?>(
          key: ValueKey((view.metric, view.variant)),
          initialValue: view.variant,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Spielvariante'),
          items: [
            const DropdownMenuItem(
              value: null,
              child: Text('Alle Spielvarianten'),
            ),
            for (final variant in variants.entries)
              DropdownMenuItem(
                value: variant.key,
                child: Text(
                  variantLabel(variant.value),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => change(view.withVariant(value)),
        ),
        if (view.metric == MetricDefinition.average && groups.isNotEmpty) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<AverageSource>(
            key: ValueKey(view.averageGroup),
            initialValue: view.averageGroup,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'AVG-Quelle'),
            items: [
              for (final group in groups.entries)
                DropdownMenuItem(
                  value: group.key,
                  child: Text(
                    '${group.value.machineType?.trim().isNotEmpty == true ? group.value.machineType : 'Unbekannter Automat · ${dateLabel(group.value.playedAt)}'} · ${variantLabel(group.value)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) => change(view.withAverageGroup(value)),
          ),
          const SizedBox(height: 8),
          const Text(
            'AVG: Berechnungsgrundlage unbekannt. Auswertung je Quelle.',
          ),
        ],
        if (saveFailed)
          TextButton(
            onPressed: () => change(view),
            child: const Text('Ansicht erneut speichern'),
          ),
        const SizedBox(height: 20),
        if (points.isEmpty) ...[
          Text(
            data!.entries.isEmpty
                ? 'Noch keine Partien erfasst.'
                : 'Keine ${view.metric.field.label}-Werte für diese Auswahl.',
          ),
          if (data!.entries.isEmpty)
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CapturePage(
                    repository: widget.repository,
                    profileId: widget.profileId,
                    date: widget.clock(),
                    photos: widget.photos,
                    onSaved: widget.onSaved,
                  ),
                ),
              ),
              child: const Text('Partie erfassen'),
            ),
        ] else
          ProgressChart(
            entries: points,
            metric: view.metric,
            selected: points.contains(selected) ? selected : null,
            onSelected: (entry) => setState(() => selected = entry),
            formatDate: dateLabel,
            formatNumber: exactNumberLabel,
          ),
      ],
    );
  }
}

class CapturePage extends StatefulWidget {
  const CapturePage({
    super.key,
    required this.repository,
    required this.profileId,
    required this.date,
    this.photos,
    this.onSaved,
  });
  final ResultRepository repository;
  final String profileId;
  final DateTime date;
  final PhotoCapture? photos;
  final Future<void> Function()? onSaved;
  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> {
  final id = const Uuid().v4();
  final fields = {
    for (final field in [
      EntryField.startPoints,
      EntryField.playerCount,
      EntryField.placement,
      EntryField.rounds,
      EntryField.cricketRoundLimit,
      EntryField.ppd,
      EntryField.avg,
      EntryField.remaining,
      EntryField.mpr,
      EntryField.machineType,
    ])
      field: TextEditingController(),
  };
  late DateTime date = widget.date;
  GameMode mode = GameMode.x01;
  bool? doubleIn, doubleOut;
  GameOutcome outcome = GameOutcome.unknown;
  bool saving = false, dirty = false, allowPop = false;
  bool picking = false, recognizing = false, editedSinceRecognition = false;
  int recognitionGeneration = 0, formGeneration = 0;
  Recognition? recognized;
  int? selectedPlayer;
  Map<EntryField, double> recognizedMetrics = {};
  bool get needsPlayer => recognized != null && selectedPlayer == null;
  CapturedPhoto? photo;
  String? photoError;
  PhotoCapture get photos => widget.photos ?? PhotoCapture.platform;
  bool get busy => saving || picking || recognizing;
  bool get formDisabled => busy || needsPlayer;
  Map<EntryField, String> errors = {};
  String? saveError;

  @override
  void dispose() {
    clearPhoto();
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void clearPhoto() {
    recognitionGeneration++;
    final selected = photo;
    if (selected == null) return;
    if (recognizing) unawaited(photos.recognition!.cancel(selected.file));
    photo = null;
    try {
      photos.remove(selected);
    } catch (error) {
      debugPrint('Photo cleanup failed: $error');
    }
  }

  Future<void> selectPhoto(PhotoSource source) async {
    if (busy) return;
    if (editedSinceRecognition &&
        !await confirmDiscardInputs('Foto verwenden?')) {
      return;
    }
    if (!mounted) return;
    setState(() {
      picking = true;
      photoError = null;
    });
    try {
      final selected = await photos.select(source, previous: photo);
      if (!mounted) {
        if (selected != null) photos.remove(selected);
        return;
      }
      if (selected != null) {
        setState(() {
          if (recognized != null) resetRecognizedForm();
          photo = selected;
          dirty = true;
          picking = false;
        });
        if (photos.recognition != null) unawaited(recognizePhoto(selected));
      }
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              photoError = error is PlatformException && error.code == 'denied'
              ? 'Kamerazugriff verweigert. Du kannst ein Foto auswählen oder manuell erfassen.'
              : 'Foto konnte nicht verwendet werden. Bitte erneut versuchen oder manuell erfassen.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> recognizePhoto(CapturedPhoto selected) async {
    final generation = ++recognitionGeneration;
    bool cancelled() => !mounted || generation != recognitionGeneration;
    setState(() => recognizing = true);
    try {
      final result = await photos.recognition!.recognize(
        selected.file,
        cancelled: cancelled,
      );
      if (cancelled()) return;
      setState(() {
        if (result == null || result.players.isEmpty) {
          photoError = 'Keine Statistik erkannt. Bitte Foto ersetzen oder manuell erfassen.';
          return;
        }
        recognized = result;
        applyPlayer(
          result.players.length == 1 ? result.players.keys.single : null,
        );
      });
    } catch (_) {
      if (!cancelled()) {
        setState(
          () => photoError = 'Foto konnte nicht ausgewertet werden. Bitte erneut versuchen oder manuell erfassen.',
        );
      }
    } finally {
      if (!cancelled()) setState(() => recognizing = false);
    }
  }

  void cancelRecognition() {
    if (photo case final selected?) {
      unawaited(photos.recognition!.cancel(selected.file));
    }
    setState(() {
      recognitionGeneration++;
      recognizing = false;
      photoError = 'Erkennung abgebrochen. Du kannst manuell erfassen.';
    });
  }

  void resetRecognizedForm() {
    recognized = null;
    selectedPlayer = null;
    recognizedMetrics = {};
    editedSinceRecognition = false;
    for (final controller in fields.values) {
      controller.clear();
    }
    doubleIn = doubleOut = null;
    outcome = GameOutcome.unknown;
    errors = {};
    formGeneration++;
  }

  void applyPlayer(int? player) {
    final result = recognized!;
    selectedPlayer = player;
    for (final controller in fields.values) {
      controller.clear();
    }
    mode = result.mode;
    doubleIn = result.doubleIn;
    doubleOut = result.doubleOut;
    outcome = GameOutcome.unknown;
    fields[EntryField.startPoints]!.text = result.startPoints?.toString() ?? '';
    fields[EntryField.rounds]!.text = result.rounds?.toString() ?? '';
    fields[EntryField.cricketRoundLimit]!.text =
        result.cricketRoundLimit?.toString() ?? '';
    fields[EntryField.playerCount]!.text = result.playerCount?.toString() ?? '';
    fields[EntryField.machineType]!.text = result.machineType;
    recognizedMetrics = result.players[player] ?? {};
    for (final metric in recognizedMetrics.entries) {
      fields[metric.key]!.text = numberLabel(metric.value);
    }
    errors = {};
    editedSinceRecognition = false;
    formGeneration++;
  }

  Future<void> choosePlayer(int player) async {
    if (busy || player == selectedPlayer) return;
    FocusScope.of(context).unfocus();
    if (editedSinceRecognition) {
      if (!await confirmDiscardInputs('Spieler wechseln?') || !mounted) return;
      date = widget.date;
    }
    setState(() => applyPlayer(player));
  }

  Future<bool> confirmDiscardInputs(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: const Text(
            'Deine manuellen Eingaben und Korrekturen können verloren gehen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Weiter erfassen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Verwerfen'),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> useManualEntry() async {
    if (editedSinceRecognition &&
        !await confirmDiscardInputs('Manuell erfassen?')) {
      return;
    }
    if (!mounted) return;
    setState(() {
      resetRecognizedForm();
      photoError = null;
    });
  }

  Future<void> removePhoto() async {
    if (recognized != null &&
        editedSinceRecognition &&
        !await confirmDiscardInputs('Foto entfernen?')) {
      return;
    }
    if (!mounted) return;
    setState(() {
      clearPhoto();
      if (recognized != null) resetRecognizedForm();
    });
  }

  ImageProvider preview(CapturedPhoto selected) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return ResizeImage(
      FileImage(selected.file),
      width: (MediaQuery.sizeOf(context).width * pixelRatio).ceil(),
      height: (200 * pixelRatio).ceil(),
      policy: ResizeImagePolicy.fit,
    );
  }

  Future<void> showPhoto(CapturedPhoto selected) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Foto'),
          leading: IconButton(
            tooltip: 'Foto schließen',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            maxScale: 6,
            child: Image(
              image: ResizeImage(
                FileImage(selected.file),
                width: 3072,
                height: 3072,
                policy: ResizeImagePolicy.fit,
              ),
              errorBuilder: (_, _, _) =>
                  const Text('Foto kann nicht angezeigt werden.'),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> discard() async {
    if (busy || allowPop) return;
    final confirmed =
        !dirty ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Erfassung verwerfen?'),
                content: const Text('Deine Eingaben gehen verloren.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Weiter erfassen'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Verwerfen'),
                  ),
                ],
              ),
            ) ==
            true;
    if (!mounted || !confirmed) return;
    clearPhoto();
    setState(() => allowPop = true);
    Navigator.of(context).pop();
  }

  Future<void> changeDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (!mounted || selected == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(date),
    );
    if (!mounted || time == null) return;
    setState(() {
      date = DateTime(
        selected.year,
        selected.month,
        selected.day,
        time.hour,
        time.minute,
      );
      dirty = true;
      editedSinceRecognition = true;
    });
  }

  Future<void> save() async {
    if (formDisabled) return;
    final parseErrors = <EntryField, String>{};
    int? integer(EntryField field) {
      final text = fields[field]!.text.trim();
      if (text.isEmpty) return null;
      final value = int.tryParse(text);
      if (value == null) parseErrors[field] = 'Ganze Zahl eingeben.';
      return value;
    }

    Metric? metric(MetricDefinition definition, {bool whole = false}) {
      final field = definition.field;
      final text = fields[field]!.text.trim();
      if (text.isEmpty) return null;
      final value = whole
          ? integer(field)?.toDouble()
          : double.tryParse(text.replaceAll(',', '.'));
      if (value == null) {
        parseErrors[field] = 'Gültige Zahl eingeben.';
        return null;
      }
      final original = recognizedMetrics[field];
      return Metric(
        value,
        definition,
        origin: original == null
            ? ValueOrigin.manual
            : original == value
            ? ValueOrigin.recognized
            : ValueOrigin.corrected,
      );
    }

    final machine = fields[EntryField.machineType]!.text.trim();
    final entry = ResultEntry(
      id: id,
      profileId: widget.profileId,
      playedAt: date,
      mode: mode,
      captureMethod: photo == null ? CaptureMethod.manual : CaptureMethod.photo,
      startPoints: mode == GameMode.x01
          ? integer(EntryField.startPoints)
          : null,
      playerCount: integer(EntryField.playerCount),
      placement: integer(EntryField.placement),
      rounds: integer(EntryField.rounds),
      doubleIn: mode == GameMode.x01 ? doubleIn : null,
      doubleOut: mode == GameMode.x01 ? doubleOut : null,
      cricketRoundLimit: mode == GameMode.cricket
          ? integer(EntryField.cricketRoundLimit)
          : null,
      outcome: outcome,
      machineType: machine.isEmpty ? null : machine,
      ppd: mode == GameMode.x01 ? metric(MetricDefinition.pointsPerDart) : null,
      avg: mode == GameMode.x01 ? metric(MetricDefinition.average) : null,
      remaining: mode == GameMode.x01
          ? metric(MetricDefinition.remainingPoints, whole: true)
          : null,
      mpr: mode == GameMode.cricket
          ? metric(MetricDefinition.marksPerRound)
          : null,
    );
    setState(() {
      errors = {...entry.validate(), ...parseErrors};
      saveError = null;
    });
    if (errors.isNotEmpty) return;
    setState(() => saving = true);
    try {
      await widget.repository.save(entry);
      if (!mounted) return;
      clearPhoto();
      setState(() => allowPop = true);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Partie gespeichert')));
      Navigator.of(context).popUntil((route) => route.isFirst);
      unawaited(widget.onSaved?.call());
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          saveError = 'Speichern fehlgeschlagen. Bitte erneut versuchen.';
        });
      }
    }
  }

  Widget field(EntryField field, {bool decimal = false, bool text = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          key: ValueKey(field),
          enabled: !formDisabled,
          controller: fields[field],
          keyboardType: text
              ? TextInputType.text
              : TextInputType.numberWithOptions(
                  decimal: decimal,
                  signed: false,
                ),
          decoration: InputDecoration(
            labelText: field.label,
            hintText: 'Unbekannt',
            errorText: errors[field],
          ),
          onChanged: (_) => setState(() {
            dirty = true;
            editedSinceRecognition = true;
            errors.remove(field);
          }),
        ),
      );

  Widget rule(String label, bool? value, ValueChanged<bool?> changed) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<RuleChoice>(
          key: formGeneration == 0
              ? ValueKey(label)
              : ValueKey((label, formGeneration)),
          initialValue: RuleChoice.values.singleWhere(
            (choice) => choice.value == value,
          ),
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: RuleChoice.values
              .map(
                (choice) =>
                    DropdownMenuItem(value: choice, child: Text(choice.label)),
              )
              .toList(),
          onChanged: formDisabled
              ? null
              : (selected) => setState(() {
                  changed(selected?.value);
                  dirty = true;
                  editedSinceRecognition = true;
                }),
        ),
      );

  Widget pair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 320 ||
          MediaQuery.textScalerOf(context).scale(16) > 22) {
        return Column(children: [first, second]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 12),
          Expanded(child: second),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: allowPop || (!dirty && !busy),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) discard();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Partie erfassen'),
        leading: IconButton(
          onPressed: busy ? null : discard,
          icon: const Icon(Icons.close),
          tooltip: 'Abbrechen',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (photo != null)
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                GestureDetector(
                  onTap: busy ? null : () => showPhoto(photo!),
                  child: Image(
                    image: preview(photo!),
                    key: const ValueKey('capture-photo'),
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Text(
                      'Foto kann nicht angezeigt werden. Bitte ersetze es.',
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Foto vergrößern',
                  onPressed: busy ? null : () => showPhoto(photo!),
                  icon: const Icon(Icons.zoom_in),
                ),
              ],
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                onPressed: busy ? null : () => selectPhoto(PhotoSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Foto aufnehmen'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => selectPhoto(PhotoSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Foto auswählen'),
              ),
              if (photo != null)
                TextButton(
                  onPressed: busy ? null : removePhoto,
                  child: const Text('Foto entfernen'),
                ),
            ],
          ),
          if (picking || recognizing) const LinearProgressIndicator(),
          if (recognizing) ...[
            const Text('Foto wird ausgewertet \u2026'),
            TextButton(
              onPressed: cancelRecognition,
              child: const Text('Erkennung abbrechen'),
            ),
          ],
          if (recognized != null) ...[
            Text(
              'Eigener Spieler',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final player in recognized!.players.keys)
                  ChoiceChip(
                    label: Text('Spieler $player'),
                    selected: selectedPlayer == player,
                    onSelected: busy ? null : (_) => choosePlayer(player),
                  ),
              ],
            ),
            TextButton(
              onPressed: busy ? null : useManualEntry,
              child: const Text('Manuell erfassen'),
            ),
          ],
          if (photoError != null)
            Text(
              photoError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          Text(
            recognized == null
                ? 'Manuelle Erfassung'
                : 'Statistik kontrollieren',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          SegmentedButton<GameMode>(
            segments: const [
              ButtonSegment(value: GameMode.x01, label: Text('X01')),
              ButtonSegment(value: GameMode.cricket, label: Text('Cricket')),
            ],
            selected: {mode},
            onSelectionChanged: formDisabled
                ? null
                : (selection) => setState(() {
                    mode = selection.single;
                    errors = {};
                    dirty = true;
                    editedSinceRecognition = true;
                  }),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: formDisabled ? null : changeDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(dateLabel(date)),
          ),
          const SizedBox(height: 16),
          Text('Partiedaten', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (mode == GameMode.x01) ...[
            field(EntryField.startPoints),
            pair(
              rule('Double In', doubleIn, (value) => doubleIn = value),
              rule('Double Out', doubleOut, (value) => doubleOut = value),
            ),
          ] else
            field(EntryField.cricketRoundLimit),
          pair(field(EntryField.playerCount), field(EntryField.placement)),
          field(EntryField.rounds),
          field(EntryField.machineType, text: true),
          DropdownButtonFormField<GameOutcome>(
            key: formGeneration == 0
                ? const ValueKey(EntryField.outcome)
                : ValueKey((EntryField.outcome, formGeneration)),
            initialValue: outcome,
            decoration: InputDecoration(
              labelText: EntryField.outcome.label,
              errorText: errors[EntryField.outcome],
            ),
            isExpanded: true,
            items: GameOutcome.values
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(outcomeLabel(value)),
                  ),
                )
                .toList(),
            onChanged: formDisabled
                ? null
                : (value) => setState(() {
                    outcome = value!;
                    dirty = true;
                    editedSinceRecognition = true;
                    errors.remove(EntryField.outcome);
                  }),
          ),
          const SizedBox(height: 20),
          Text(
            'Leistungskennzahlen',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (mode == GameMode.x01) ...[
            pair(
              field(EntryField.ppd, decimal: true),
              field(EntryField.avg, decimal: true),
            ),
            field(EntryField.remaining),
          ] else
            field(EntryField.mpr, decimal: true),
          if (saveError != null)
            Text(
              saveError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (errors.isNotEmpty)
            Text(
              errors.entries
                  .map((error) => '${error.key.label}: ${error.value}')
                  .join('\n'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: formDisabled ? null : save,
            child: Text(saving ? 'Speichern …' : 'Speichern'),
          ),
          TextButton(
            onPressed: busy ? null : discard,
            child: const Text('Abbrechen'),
          ),
        ],
      ),
    ),
  );
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.repository,
    required this.profileId,
    required this.clock,
    this.photos,
    this.onSaved,
  });
  final ResultRepository repository;
  final String profileId;
  final DateTime Function() clock;
  final PhotoCapture? photos;
  final Future<void> Function()? onSaved;
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<ResultEntry>> history = widget.repository.history();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Spielhistorie')),
    body: FutureBuilder(
      future: history,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: FilledButton(
              onPressed: () =>
                  setState(() => history = widget.repository.history()),
              child: const Text('Erneut versuchen'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final entries = snapshot.data!;
        if (entries.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Noch keine Partien erfasst.'),
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CapturePage(
                        repository: widget.repository,
                        profileId: widget.profileId,
                        date: widget.clock(),
                        photos: widget.photos,
                        onSaved: widget.onSaved,
                      ),
                    ),
                  ),
                  child: const Text('Partie erfassen'),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          itemCount: entries.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, index) {
            final entry = entries[index];
            return ListTile(
              title: Text(variantLabel(entry)),
              subtitle: Text(
                [
                  dateLabel(entry.playedAt),
                  ...entry.metrics.values.nonNulls.map(
                    (metric) =>
                        '${metric.definition.field.label}: ${numberLabel(metric.value)}',
                  ),
                  if (entry.outcome != GameOutcome.unknown)
                    outcomeLabel(entry.outcome),
                ].join(' · '),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DetailPage(entry: entry),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class DetailPage extends StatelessWidget {
  const DetailPage({super.key, required this.entry});
  final ResultEntry entry;
  String optional(Object? value) => value?.toString() ?? 'Unbekannt';
  String rule(bool? value) =>
      value == null ? 'Unbekannt' : (value ? 'Ja' : 'Nein');
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(variantLabel(entry))),
    body: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final field in {
          'Zeitpunkt': dateLabel(entry.playedAt),
          'Spielmodus': entry.mode == GameMode.x01 ? 'X01' : 'Cricket',
          'Spielergebnis': outcomeLabel(entry.outcome),
          if (entry.mode == GameMode.x01) ...{
            'Startpunktzahl': optional(entry.startPoints),
            'Double In': rule(entry.doubleIn),
            'Double Out': rule(entry.doubleOut),
          } else
            'Rundenlimit': optional(entry.cricketRoundLimit),
          'Spieleranzahl': optional(entry.playerCount),
          'Platzierung': optional(entry.placement),
          'Rundenzahl': optional(entry.rounds),
          'Automatentyp': optional(entry.machineType),
          'Erfassungsweg': entry.captureMethod == CaptureMethod.manual
              ? 'Manuell'
              : 'Foto',
        }.entries)
          ListTile(title: Text(field.key), subtitle: Text(field.value)),
        for (final field in entry.metrics.entries.where(
          (field) => field.key.mode == entry.mode,
        ))
          ListTile(
            title: Text(field.key.field.label),
            subtitle: Text(
              field.value == null
                  ? 'Unbekannt'
                  : '${numberLabel(field.value!.value)}\n${field.value!.definition.description}\n${switch (field.value!.origin) {
                      ValueOrigin.manual => 'Manuell eingegeben',
                      ValueOrigin.recognized => 'Automatisch erkannt',
                      ValueOrigin.corrected => 'Nach Erkennung korrigiert',
                    }}',
            ),
          ),
      ],
    ),
  );
}
