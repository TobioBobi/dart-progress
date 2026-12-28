"""Prepare the existing HB10 cases and evaluate Android ML Kit using the original parser."""

import argparse
import csv
import copy
import json
import shutil
from pathlib import Path

from hb10_benchmark import CASES, evaluate, prepare, rapid


def export_assets(work, assets):
    assets.mkdir(parents=True, exist_ok=True)
    manifest = []
    for item in prepare(work):
        source = Path(item['path'])
        shutil.copyfile(source, assets / source.name)
        manifest.append(dict(id=item['id'], file=source.name))
    (assets / 'manifest.json').write_text(json.dumps(manifest), encoding='utf-8')
    print(f'Prepared {len(manifest)} assets')


def metrics(rows):
    relevant = [row for row in rows if row['kind'] != 'player']
    for method in dict.fromkeys(row['method'] for row in relevant):
        for case in CASES:
            for variant in ('original', 'dim-blur', 'rectified-skew'):
                group = [row for row in relevant if (row['method'], row['case'], row['variant']) == (method, case, variant)]
                correct = sum(row['outcome'] == 'correct' for row in group)
                wrong = sum(row['outcome'] == 'wrong' for row in group)
                total = len(group)
                yield dict(method=method, case=case, variant=variant, total=total,
                           correct=correct, wrong=wrong, missing=total-correct-wrong,
                           coverage=f'{correct/total:.1%}',
                           precision=f'{correct/(correct+wrong):.1%}' if correct+wrong else 'n/a')


def write_csv(path, rows):
    with path.open('w', newline='', encoding='utf-8') as file:
        writer = csv.DictWriter(file, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)


def normalize_cricket_marker(results):
    """Exploratory: drop an OCR I from the drawn left-hand player marker only."""
    normalized = copy.deepcopy(results)
    for sample_id, words in normalized.items():
        if sample_id.count('/') != 1 or not sample_id.startswith('cricket-detail/'):
            continue
        for word in words:
            if word['box'][0] < 16 and word['text'].upper() == 'ISPIELER':
                word['text'] = 'SPIELER'
    return normalized


def evaluate_mlkit(raw, output):
    payload = json.loads(raw.read_text(encoding='utf-8-sig'))
    rows = []
    for level in ('lines', 'elements'):
        results = payload[level]
        for name, cropped in (('full', False), ('crop', True)):
            # Keep the original parser, positions, field types and owner guard intact.
            rows += evaluate(results, f'mlkit-{level}-{name}', cropped)
            rows += evaluate(results, f'mlkit-{level}-{name}-90', cropped, 0.90)
    output.mkdir(parents=True, exist_ok=True)
    marker_rows = evaluate(normalize_cricket_marker(payload['elements']),
                           'mlkit-elements-full-marker-experiment', False)
    write_csv(output / 'mlkit-marker-experiment-fields.csv', marker_rows)
    write_csv(output / 'mlkit-marker-experiment-metrics.csv', list(metrics(marker_rows)))
    write_csv(output / 'mlkit-fields.csv', rows)
    write_csv(output / 'mlkit-metrics.csv', list(metrics(rows)))


def evaluate_rapid(work, output):
    items = json.loads((work / 'manifest.json').read_text(encoding='utf-8'))
    results = rapid(items, work)
    rows = []
    for name, cropped in (('full', False), ('crop', True)):
        rows += evaluate(results, f'rapid-{name}', cropped)
        rows += evaluate(results, f'rapid-{name}-90', cropped, 0.90)
    output.mkdir(parents=True, exist_ok=True)
    write_csv(output / 'mlkit-comparison-rapid-fields.csv', rows)
    write_csv(output / 'mlkit-comparison-rapid-metrics.csv', list(metrics(rows)))


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest='command', required=True)
    preparation = commands.add_parser('prepare')
    preparation.add_argument('work', type=Path)
    preparation.add_argument('assets', type=Path)
    evaluation = commands.add_parser('evaluate')
    evaluation.add_argument('raw', type=Path)
    evaluation.add_argument('output', type=Path)
    rapid_evaluation = commands.add_parser('rapid')
    rapid_evaluation.add_argument('work', type=Path)
    rapid_evaluation.add_argument('output', type=Path)
    args = parser.parse_args()
    if args.command == 'prepare':
        export_assets(args.work, args.assets)
    elif args.command == 'evaluate':
        evaluate_mlkit(args.raw, args.output)
    else:
        evaluate_rapid(args.work, args.output)


if __name__ == '__main__':
    main()
