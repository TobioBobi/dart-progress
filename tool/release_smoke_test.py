"""Exercise the installed release APK through Android's accessibility UI."""

import argparse
import re
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path


PACKAGE = 'com.tobiobobi.dart_progress'
ACTIVITY = f'{PACKAGE}/.MainActivity'
WINDOW = '/data/local/tmp/dart-progress-smoke.xml'


class ReleaseSmokeTest:
    def __init__(self, serial, diagnostics):
        self.serial = serial
        self.diagnostics = diagnostics

    def adb(self, *args, timeout=30):
        try:
            return subprocess.check_output(
                ['adb', '-s', self.serial, *args], timeout=timeout,
                stderr=subprocess.STDOUT, encoding='utf-8', errors='replace',
            ).strip()
        except subprocess.CalledProcessError as error:
            raise RuntimeError(f'ADB {args!r} failed: {error.output.strip()}') from error

    def nodes(self):
        result = self.adb('shell', 'uiautomator', 'dump', WINDOW)
        if 'dumped to' not in result:
            return []
        return list(ET.fromstring(self.adb('shell', 'cat', WINDOW)).iter('node'))

    def find(self, value, *, timeout=20, scroll=False):
        deadline = time.monotonic() + timeout
        tree = []
        while time.monotonic() < deadline:
            tree = self.nodes()
            for node in tree:
                if node.get('package') != PACKAGE:
                    continue
                if any(value in node.get(field, '') for field in ('text', 'content-desc')):
                    return node
            if scroll and tree:
                self.swipe()
            else:
                time.sleep(0.5)
        raise AssertionError(f'Could not find {value!r}: ' + str([
            (node.get('text'), node.get('content-desc')) for node in tree]))

    def swipe(self):
        size = self.adb('shell', 'wm', 'size')
        width, height = map(int, re.findall(r'(\d+)x(\d+)', size)[-1])
        self.adb('shell', 'input', 'swipe', str(width // 2), str(height * 3 // 4),
                 str(width // 2), str(height // 3), '550')

    def tap(self, value, **options):
        node = self.find(value, **options)
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
        self.adb('shell', 'input', 'tap', str((x1 + x2) // 2), str((y1 + y2) // 2))

    def collect_diagnostics(self):
        self.diagnostics.mkdir(parents=True, exist_ok=True)
        try:
            self.adb('shell', 'rm', '-f', WINDOW)
            self.adb('shell', 'uiautomator', 'dump', WINDOW, timeout=15)
        except (OSError, RuntimeError, subprocess.SubprocessError) as error:
            print(f'Could not dump current UI: {error}', flush=True)
        commands = {
            'logcat.txt': ('logcat', '-d', '-v', 'threadtime'),
            'crashes.txt': ('logcat', '-b', 'crash', '-d'),
            'activities.txt': ('shell', 'dumpsys', 'activity', 'activities'),
            'window.xml': ('shell', 'cat', WINDOW),
            'screen.png': ('exec-out', 'screencap', '-p'),
        }
        for filename, args in commands.items():
            try:
                result = subprocess.run(['adb', '-s', self.serial, *args],
                                        capture_output=True, timeout=15, check=True)
                (self.diagnostics / filename).write_bytes(result.stdout)
            except (OSError, subprocess.SubprocessError) as error:
                print(f'Could not collect {filename}: {error}', flush=True)

    def run(self, apk):
        if not self.serial.startswith('emulator-') or self.adb('shell', 'pm', 'list', 'packages', PACKAGE):
            raise RuntimeError('Use a disposable emulator without Dart Progress installed.')
        try:
            self.adb('shell', 'input', 'keyevent', 'KEYCODE_WAKEUP')
            self.adb('shell', 'wm', 'dismiss-keyguard')
            self.adb('shell', 'cmd', 'connectivity', 'airplane-mode', 'enable')
            self.adb('shell', 'svc', 'wifi', 'disable')
            self.adb('shell', 'svc', 'data', 'disable')
            if self.adb('shell', 'settings', 'get', 'global', 'airplane_mode_on') != '1':
                raise RuntimeError('Could not enable airplane mode on test emulator.')
            if self.adb('shell', 'settings', 'get', 'global', 'wifi_on') != '0':
                raise RuntimeError('Could not disable Wi-Fi on test emulator.')
            self.adb('logcat', '-c')
            print(f'Installing {apk}', flush=True)
            install = self.adb('install', str(apk), timeout=120)
            if 'Success' not in install:
                raise RuntimeError(install)
            print('Starting Dart Progress', flush=True)
            launch = self.adb('shell', 'am', 'start', '-W', '-n', ACTIVITY, timeout=60)
            if 'Status: ok' not in launch:
                raise RuntimeError(launch)
            self.find('Dart Progress', timeout=60)
            self.find('Spielhistorie')
            self.tap('Partie erfassen')
            self.find('Manuelle Erfassung')
            print('Entering an X01 result', flush=True)
            self.tap('Spielergebnis', scroll=True)
            self.tap('Gewonnen')
            self.tap('Speichern', scroll=True)
            self.find('Dart Progress')
            self.tap('Spielhistorie')
            self.find('X01')
            self.find('Gewonnen')
            if PACKAGE in self.adb('logcat', '-b', 'crash', '-d'):
                raise AssertionError('Dart Progress crashed during the smoke test.')
            print('Saved result is visible in history.', flush=True)
        except Exception:
            self.collect_diagnostics()
            raise


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('serial', help='Serial of a disposable Android emulator')
    parser.add_argument('apk', type=Path, help='Path to an existing release APK')
    parser.add_argument('--diagnostics', type=Path, default=Path('build/release-smoke-diagnostics'))
    args = parser.parse_args()
    ReleaseSmokeTest(args.serial, args.diagnostics).run(args.apk)
