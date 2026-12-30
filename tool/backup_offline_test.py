"""Run the native backup roundtrip on an empty, disposable Android emulator.

Usage: python tool/backup_offline_test.py emulator-5556 build/app/outputs/flutter-apk/app-debug.apk
"""

import json
import re
import subprocess
import sys
import tempfile
import time
import uuid
import xml.etree.ElementTree as ET
from pathlib import Path


PACKAGE = 'com.tobiobobi.dart_progress'
ACTIVITY = f'{PACKAGE}/.MainActivity'
SERIAL, APK = sys.argv[1:]


def adb(*args):
    return subprocess.check_output(['adb', '-s', SERIAL, *args], text=True,
                                   encoding='utf-8', errors='replace').strip()


def nodes():
    result = adb('shell', 'uiautomator', 'dump', '/sdcard/backup-test-window.xml')
    if 'dumped to' not in result:
        return []
    return list(ET.fromstring(adb('shell', 'cat', '/sdcard/backup-test-window.xml')).iter('node'))


def find(value, timeout=20):
    deadline = time.monotonic() + timeout
    tree = []
    while time.monotonic() < deadline:
        tree = nodes()
        for node in tree:
            if any(value in node.get(field, '') for field in ('text', 'content-desc')):
                return node
        time.sleep(.5)
    raise AssertionError(f'Could not find {value!r}: ' + str([
        (node.get('text'), node.get('content-desc')) for node in tree]))


def tap(value):
    node = find(value)
    x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
    adb('shell', 'input', 'tap', str((x1 + x2) // 2), str((y1 + y2) // 2))


def back():
    adb('shell', 'input', 'keyevent', '4')


def backup(profile_id, entry_id, ppd):
    return {
        'formatVersion': 1, 'createdAt': '2026-12-30T12:00:00.000Z',
        'profile': {'id': profile_id}, 'results': [{
            'id': entry_id, 'profileId': profile_id,
            'playedAt': '2026-12-28T12:00:00.000Z', 'mode': 'x01',
            'startPoints': 501, 'doubleIn': None, 'doubleOut': None,
            'cricketRoundLimit': None, 'playerCount': None, 'placement': None,
            'rounds': None, 'outcome': 'won', 'machineType': None,
            'captureMethod': 'manual', 'metrics': {
                'pointsPerDart': {'value': ppd, 'origin': 'manual'},
                'average': None, 'remainingPoints': None,
            },
        }],
    }


def select_document(filename):
    tap('Datensicherung wiederherstellen')
    try:
        tap(filename)
    except AssertionError:
        tap('Show roots')
        tap('Downloads')
        tap(filename)
    find('Bestand ersetzen')


def history(value):
    back()
    tap('Spielhistorie')
    find(value)
    back()
    tap('Einstellungen')


def main():
    if not SERIAL.startswith('emulator-') or adb('shell', 'pm', 'list', 'packages', PACKAGE):
        raise RuntimeError('Use a disposable emulator without Dart Progress installed.')
    adb('shell', 'svc', 'wifi', 'disable')
    adb('shell', 'svc', 'data', 'disable')
    assert adb('shell', 'settings', 'get', 'global', 'wifi_on') == '0'
    assert adb('shell', 'settings', 'get', 'global', 'mobile_data') == '0'
    adb('install', APK)
    with tempfile.TemporaryDirectory() as directory:
        for filename, ppd in [('restore-first.json', 17.5), ('restore-second.json', 23.5)]:
            path = Path(directory) / filename
            path.write_text(json.dumps(backup(str(uuid.uuid4()), str(uuid.uuid4()), ppd)),
                            encoding='utf-8')
            adb('push', str(path), f'/sdcard/Download/{filename}')
            adb('shell', 'am', 'broadcast', '-a', 'android.intent.action.MEDIA_SCANNER_SCAN_FILE',
                '-d', f'file:///sdcard/Download/{filename}')
    adb('shell', 'am', 'start', '-n', ACTIVITY)
    adb('shell', 'input', 'keyevent', 'KEYCODE_WAKEUP')
    adb('shell', 'wm', 'dismiss-keyguard')
    tap('Einstellungen')
    select_document('restore-first.json')
    find('1 Ergebniseintrag')
    tap('Bestand ersetzen')
    find('Datensicherung wiederhergestellt.')
    history('PPD: 17,5')

    # Cancelling both the system picker and the explicit confirmation preserves history.
    tap('Datensicherung wiederherstellen')
    back()
    find('Datensicherung wiederherstellen')
    select_document('restore-second.json')
    tap('Abbrechen')
    history('PPD: 17,5')

    select_document('restore-second.json')
    tap('Bestand ersetzen')
    find('Datensicherung wiederhergestellt.')
    back()
    tap('Spielhistorie')
    find('PPD: 23,5')
    assert not any('PPD: 17,5' in node.get(field, '')
                   for node in nodes() for field in ('text', 'content-desc'))
    adb('shell', 'am', 'force-stop', PACKAGE)
    adb('shell', 'am', 'start', '-n', ACTIVITY)
    tap('Spielhistorie')
    find('PPD: 23,5')
    back()
    tap('Statistiken')
    find(', 23,5')
    print('Offline backup restore, cancellation, replacement and restart passed.')


if __name__ == '__main__':
    main()
