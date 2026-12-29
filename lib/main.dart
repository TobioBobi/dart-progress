import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'domain.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(DartProgressApp(repository: ProgressDatabase()));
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
  if (entry.doubleIn == true) 'Double In',
  if (entry.doubleOut == true) 'Double Out',
].join(' · ');

class DartProgressApp extends StatelessWidget {
  const DartProgressApp({
    super.key,
    required this.repository,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;
  final ResultRepository repository;
  final DateTime Function() clock;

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
    home: HomePage(repository: repository, clock: clock),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.repository, required this.clock});
  final ResultRepository repository;
  final DateTime Function() clock;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<String> profile = widget.repository.personalProfile();

  void openCapture(String id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CapturePage(
        repository: widget.repository,
        profileId: id,
        date: widget.clock(),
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
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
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
        if (!snapshot.hasData) {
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

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Einstellungen')),
    body: const ListTile(
      leading: Icon(Icons.person_outline),
      title: Text('Persönliches Spielerprofil'),
    ),
  );
}

class StatisticsPage extends StatelessWidget {
  const StatisticsPage({
    super.key,
    required this.repository,
    required this.profileId,
    required this.clock,
  });
  final ResultRepository repository;
  final String profileId;
  final DateTime Function() clock;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Statistiken')),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Statistiken folgen in einem späteren Schritt.'),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CapturePage(
                  repository: repository,
                  profileId: profileId,
                  date: clock(),
                ),
              ),
            ),
            child: const Text('Partie erfassen'),
          ),
        ],
      ),
    ),
  );
}

class CapturePage extends StatefulWidget {
  const CapturePage({
    super.key,
    required this.repository,
    required this.profileId,
    required this.date,
  });
  final ResultRepository repository;
  final String profileId;
  final DateTime date;
  @override
  State<CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<CapturePage> {
  final id = const Uuid().v4();
  final fields = {
    for (final label in [
      'Startpunktzahl',
      'Spieleranzahl',
      'Platzierung',
      'Rundenzahl',
      'PPD',
      'AVG',
      'Restpunkte',
      'Automatentyp',
    ])
      label: TextEditingController(),
  };
  late DateTime date = widget.date;
  bool? doubleIn, doubleOut;
  GameOutcome outcome = GameOutcome.unknown;
  bool saving = false, dirty = false, allowPop = false;
  Map<String, String> errors = {};
  String? saveError;

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> discard() async {
    if (saving || allowPop) return;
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
    });
  }

  Future<void> save() async {
    if (saving) return;
    final parseErrors = <String, String>{};
    int? integer(String label) {
      final text = fields[label]!.text.trim();
      if (text.isEmpty) return null;
      final value = int.tryParse(text);
      if (value == null) parseErrors[label] = 'Ganze Zahl eingeben.';
      return value;
    }

    Metric? metric(
      String label,
      MetricDefinition definition, {
      bool whole = false,
    }) {
      final text = fields[label]!.text.trim();
      if (text.isEmpty) return null;
      final value = whole
          ? integer(label)?.toDouble()
          : double.tryParse(text.replaceAll(',', '.'));
      if (value == null) {
        parseErrors[label] = 'Gültige Zahl eingeben.';
        return null;
      }
      return Metric(value, definition);
    }

    final machine = fields['Automatentyp']!.text.trim();
    final entry = ResultEntry(
      id: id,
      profileId: widget.profileId,
      playedAt: date,
      startPoints: integer('Startpunktzahl'),
      playerCount: integer('Spieleranzahl'),
      placement: integer('Platzierung'),
      rounds: integer('Rundenzahl'),
      doubleIn: doubleIn,
      doubleOut: doubleOut,
      outcome: outcome,
      machineType: machine.isEmpty ? null : machine,
      ppd: metric('PPD', MetricDefinition.pointsPerDart),
      avg: metric('AVG', MetricDefinition.average),
      remaining: metric(
        'Restpunkte',
        MetricDefinition.remainingPoints,
        whole: true,
      ),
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
      setState(() => allowPop = true);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Partie gespeichert')));
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          saveError = 'Speichern fehlgeschlagen. Bitte erneut versuchen.';
        });
      }
    }
  }

  Widget field(
    String label, {
    bool decimal = false,
    bool text = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: Key(label),
      enabled: !saving,
      controller: fields[label],
      keyboardType: text
          ? TextInputType.text
          : TextInputType.numberWithOptions(decimal: decimal, signed: false),
      decoration: InputDecoration(labelText: label, errorText: errors[label]),
      onChanged: (_) => setState(() {
        dirty = true;
        errors.remove(label);
      }),
    ),
  );

  Widget rule(String label, bool? value, ValueChanged<bool?> changed) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<int>(
          initialValue: value == null ? 0 : (value ? 1 : 2),
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: const [
            DropdownMenuItem(value: 0, child: Text('Unbekannt')),
            DropdownMenuItem(value: 1, child: Text('Ja')),
            DropdownMenuItem(value: 2, child: Text('Nein')),
          ],
          onChanged: saving
              ? null
              : (selected) => setState(() {
                  changed(selected == 0 ? null : selected == 1);
                  dirty = true;
                }),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: allowPop || (!dirty && !saving),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) discard();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Partie erfassen'),
        leading: IconButton(
          onPressed: saving ? null : discard,
          icon: const Icon(Icons.close),
          tooltip: 'Abbrechen',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'X01 · Manuelle Erfassung',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: saving ? null : changeDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(dateLabel(date)),
          ),
          const SizedBox(height: 16),
          Text(
            'Leistungskennzahlen',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          field('PPD', decimal: true),
          field('AVG', decimal: true),
          field('Restpunkte'),
          DropdownButtonFormField<GameOutcome>(
            initialValue: outcome,
            decoration: InputDecoration(
              labelText: 'Spielergebnis',
              errorText: errors['Spielergebnis'],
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
            onChanged: saving
                ? null
                : (value) => setState(() {
                    outcome = value!;
                    dirty = true;
                    errors.remove('Spielergebnis');
                  }),
          ),
          const SizedBox(height: 20),
          Text('Partiedaten', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          field('Startpunktzahl'),
          rule('Double In', doubleIn, (value) => doubleIn = value),
          rule('Double Out', doubleOut, (value) => doubleOut = value),
          field('Spieleranzahl'),
          field('Platzierung'),
          field('Rundenzahl'),
          field('Automatentyp', text: true),
          if (saveError != null)
            Text(
              saveError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (errors.isNotEmpty)
            Text(
              errors.entries
                  .map((error) => '${error.key}: ${error.value}')
                  .join('\n'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Speichern …' : 'Speichern'),
          ),
          TextButton(
            onPressed: saving ? null : discard,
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
  });
  final ResultRepository repository;
  final String profileId;
  final DateTime Function() clock;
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
                        '${metric.definition.label}: ${numberLabel(metric.value)}',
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
          'Startpunktzahl': optional(entry.startPoints),
          'Double In': rule(entry.doubleIn),
          'Double Out': rule(entry.doubleOut),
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
          (field) => entry.mode == GameMode.x01
              ? field.key != 'MPR'
              : field.key == 'MPR',
        ))
          ListTile(
            title: Text(field.key),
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
