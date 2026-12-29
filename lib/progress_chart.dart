import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'domain.dart';

class ProgressChart extends StatelessWidget {
  const ProgressChart({
    super.key,
    required this.entries,
    required this.metric,
    required this.selected,
    required this.onSelected,
    required this.formatDate,
    required this.formatNumber,
  });

  final List<ResultEntry> entries;
  final MetricDefinition metric;
  final ResultEntry? selected;
  final ValueChanged<ResultEntry> onSelected;
  final String Function(DateTime) formatDate;
  final String Function(num) formatNumber;

  @override
  Widget build(BuildContext context) {
    final times = entries
        .map((entry) => entry.playedAt.millisecondsSinceEpoch)
        .toList();
    final values = entries
        .map((entry) => entry.metrics[metric]!.value)
        .toList();
    final span = times.last - times.first;
    final maximum = values.reduce(math.max);
    final scale = maximum == 0 ? 1.0 : maximum;
    final colors = Theme.of(context).colorScheme;
    final textStyle = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(formatNumber(scale), style: textStyle),
        SizedBox(
          height: 220,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Reserve room for hit targets on all chart edges.
              const padding = 16.0;
              final points = [
                for (var index = 0; index < entries.length; index++)
                  Offset(
                    span == 0
                        ? constraints.maxWidth / 2
                        : padding +
                              (times[index] - times.first) /
                                  span *
                                  (constraints.maxWidth - 2 * padding),
                    padding +
                        (1 - values[index] / scale) *
                            (constraints.maxHeight - 2 * padding),
                  ),
              ];
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        points,
                        colors.primary,
                        colors.outlineVariant,
                      ),
                    ),
                  ),
                  for (var index = 0; index < points.length; index++)
                    Positioned(
                      left: points[index].dx - padding,
                      top: points[index].dy - padding,
                      width: padding * 2,
                      height: padding * 2,
                      child: Semantics(
                        button: true,
                        label:
                            '${formatDate(entries[index].playedAt)}, ${formatNumber(values[index])}',
                        selected: selected?.id == entries[index].id,
                        child: GestureDetector(
                          key: ValueKey(entries[index].id),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final nearby = [
                              for (
                                var other = 0;
                                other < points.length;
                                other++
                              )
                                if ((points[index] - points[other]).distance <
                                    padding * 2)
                                  entries[other],
                            ];
                            final current = nearby.indexWhere(
                              (entry) => entry.id == selected?.id,
                            );
                            onSelected(nearby[(current + 1) % nearby.length]);
                          },
                          child: Center(
                            child: Container(
                              width: selected?.id == entries[index].id ? 14 : 8,
                              height: selected?.id == entries[index].id
                                  ? 14
                                  : 8,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.surface,
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        Text('0', style: textStyle),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          children: [
            Text(formatDate(entries.first.playedAt), style: textStyle),
            if (span != 0)
              Text(formatDate(entries.last.playedAt), style: textStyle),
          ],
        ),
        if (selected != null) ...[
          const SizedBox(height: 12),
          Text(
            '${metric.field.name.toUpperCase()}: ${formatNumber(selected!.metrics[metric]!.value)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(formatDate(selected!.playedAt)),
          if (entries.length > 1)
            Wrap(
              spacing: 8,
              children: [
                IconButton(
                  tooltip: 'Vorherige Partie',
                  onPressed: entries.first == selected
                      ? null
                      : () =>
                            onSelected(entries[entries.indexOf(selected!) - 1]),
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: 'Nächste Partie',
                  onPressed: entries.last == selected
                      ? null
                      : () =>
                            onSelected(entries[entries.indexOf(selected!) + 1]),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
        ],
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter(this.points, this.color, this.gridColor);
  final List<Offset> points;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = 16 + fraction * (size.height - 32);
      canvas.drawLine(Offset(16, y), Offset(size.width - 16, y), grid);
    }
    final line = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var index = 1; index < points.length; index++) {
      canvas.drawLine(points[index - 1], points[index], line);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) => true;
}
