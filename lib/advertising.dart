import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'premium.dart';

class AdConsent {
  const AdConsent(this.canRequestAds, this.affirmative);
  final bool canRequestAds;
  final bool affirmative;
  bool get allowed => canRequestAds && affirmative;
}

abstract interface class AdvertisingService {
  Future<AdConsent> refresh();
  Future<AdConsent> privacyOptions();
  Future<void> initialize();
  Future<void> load();
  Future<bool> show();
  Future<void> clear();
}

class AndroidAdvertisingService implements AdvertisingService {
  static const _channel = MethodChannel('dart_progress/advertising');

  Future<AdConsent> _consent(String method) async {
    final result = await _channel.invokeMapMethod<String, bool>(method);
    return AdConsent(
      result?['canRequestAds'] == true,
      result?['affirmative'] == true,
    );
  }

  @override
  Future<AdConsent> refresh() => _consent('refresh');
  @override
  Future<AdConsent> privacyOptions() => _consent('privacyOptions');
  @override
  Future<void> initialize() => _channel.invokeMethod<void>('initialize');
  @override
  Future<void> load() => _channel.invokeMethod<void>('load');
  @override
  Future<bool> show() async =>
      await _channel.invokeMethod<bool>('show') == true;
  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}

class Advertising extends ChangeNotifier {
  Advertising(this._premium, this._service, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _premium.addListener(_premiumChanged);
  }
  final PremiumStatus _premium;
  final AdvertisingService _service;
  final DateTime Function() _clock;
  bool _allowed = false;
  bool _initialized = false;
  bool _busy = false;
  bool get busy => _busy;
  bool _disposed = false;
  bool _consentError = false;
  bool get consentError => _consentError;
  bool get _eligible =>
      !_disposed && _premium.initialized && !_premium.isPremium;
  int _revision = 0;
  int _saved = 0;
  DateTime? _lastShown;

  void _premiumChanged() {
    if (!_eligible) {
      _revision++;
      _allowed = false;
      _saved = 0;
      unawaited(_clear());
    }
  }

  Future<void> _clear() async {
    try {
      await _service.clear();
    } catch (_) {}
  }

  Future<void> refresh() => _update(_service.refresh);
  Future<void> privacyOptions() =>
      _update(_service.privacyOptions, userRequested: true);

  Future<void> _update(
    Future<AdConsent> Function() request, {
    bool userRequested = false,
  }) async {
    if (_disposed ||
        !_premium.initialized ||
        _busy ||
        (_premium.isPremium && !userRequested)) {
      return;
    }
    _busy = true;
    _consentError = false;
    _allowed = false;
    final revision = ++_revision;
    notifyListeners();
    try {
      await _clear();
      final consent = await request();
      if (_disposed || revision != _revision) return;
      if (!_eligible || !consent.allowed) return;
      if (!_initialized) {
        await _service.initialize();
        if (!_eligible || revision != _revision) return;
        _initialized = true;
      }
      _allowed = true;
    } catch (_) {
      _consentError = true;
      _allowed = false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> saved() async {
    if (!_eligible || !_allowed || _busy) return;
    _saved++;
    final revision = _revision;
    try {
      if (_saved >= 3 &&
          (_lastShown == null ||
              _clock().difference(_lastShown!) >= const Duration(minutes: 5))) {
        if (await _service.show()) {
          _saved = 0;
          _lastShown = _clock();
        }
      }
      if (_eligible && _allowed && revision == _revision) await _service.load();
    } catch (_) {
      await _clear();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _premium.removeListener(_premiumChanged);
    unawaited(_clear());
    super.dispose();
  }
}
