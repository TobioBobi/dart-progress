import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum StoreEntitlement { none, pending, confirmed }

enum PurchaseOutcome { completed, pending, cancelled, unavailable }

abstract interface class PremiumStore {
  Stream<void> get updates;
  Future<bool> readCache();
  Future<void> writeCache(bool confirmed);
  Future<StoreEntitlement> query();
  Future<String?> localizedPrice();
  Future<PurchaseOutcome> buy();
}

class PlayPremiumStore implements PremiumStore {
  PlayPremiumStore() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == "purchaseUpdated") _events.add(null);
    });
  }
  static const _channel = MethodChannel('dart_progress/premium');
  static final _events = StreamController<void>.broadcast();

  @override
  Stream<void> get updates => _events.stream;
  static const product = String.fromEnvironment(
    'PREMIUM_PRODUCT_ID',
    defaultValue: 'premium_no_ads',
  );

  Future<T?> _invoke<T>(String method, [Map<String, Object>? arguments]) =>
      _channel.invokeMethod<T>(method, {'product': product, ...?arguments});

  @override
  Future<bool> readCache() async => await _invoke<bool>('readCache') ?? false;
  @override
  Future<void> writeCache(bool confirmed) async =>
      _invoke<void>('writeCache', {'confirmed': confirmed});
  @override
  Future<StoreEntitlement> query() async =>
      StoreEntitlement.values.byName((await _invoke<String>('query'))!);
  @override
  Future<String?> localizedPrice() => _invoke<String>('price');
  @override
  Future<PurchaseOutcome> buy() async =>
      PurchaseOutcome.values.byName((await _invoke<String>('buy'))!);
}

/// The shared, observable entitlement used by settings and monetization.
class PremiumStatus extends ChangeNotifier {
  PremiumStatus(this._store);
  final PremiumStore _store;
  bool _isPremium = false;
  bool get isPremium => _isPremium;
  bool _initialized = false;
  bool get initialized => _initialized;
  bool _busy = false;
  bool get busy => _busy;
  bool _pending = false;
  bool get pending => _pending;
  String? _price;
  String? get price => _price;
  bool _disposed = false;
  StreamSubscription<void>? _updates;
  bool _refreshRequested = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> initialize() async {
    if (_initialized || _busy) return;
    _updates ??= _store.updates.listen((_) {
      if (_busy) {
        _refreshRequested = true;
      } else {
        unawaited(refresh());
      }
    }, onError: (Object _) {});
    await _run(() async {
      try {
        _isPremium = await _store.readCache();
      } catch (_) {
        // Missing or unreadable local cache must never grant entitlement.
      }
      _initialized = true;
      _changed();
      await _sync();
      return null;
    });
  }

  Future<void> _sync() async {
    final entitlement = await _store.query();
    final confirmed = entitlement == StoreEntitlement.confirmed;
    _isPremium = confirmed;
    _pending = entitlement == StoreEntitlement.pending;
    _changed();
    await _store.writeCache(confirmed);
    // Product lookup failure must not undo an authoritative entitlement query.
    try {
      _price = await _store.localizedPrice();
    } catch (_) {
      _price = null;
    }
  }

  Future<String?> _run(Future<String?> Function() operation) async {
    if (_busy || _disposed) return null;
    _busy = true;
    _changed();
    try {
      return await operation();
    } catch (_) {
      _price = null;
      return 'Google Play ist derzeit nicht erreichbar. Prüfe deine Internetverbindung und versuche es erneut.';
    } finally {
      _busy = false;
      _changed();
      if (_refreshRequested && !_disposed) {
        _refreshRequested = false;
        unawaited(refresh());
      }
    }
  }

  Future<void> refresh() async {
    if (!_initialized) return initialize();
    await _run(() async {
      await _sync();
      return null;
    });
  }

  Future<String?> restore() => _run(() async {
    await _sync();
    return _isPremium
        ? 'Premium wurde wiederhergestellt.'
        : _pending
        ? 'Dein Kauf steht noch aus.'
        : 'Kein bestätigter Premium-Kauf gefunden.';
  });

  Future<String?> buy() => _run(() async {
    if (_isPremium || _pending) return null;
    final outcome = await _store.buy();
    switch (outcome) {
      case PurchaseOutcome.completed:
        await _sync();
        return _isPremium
            ? 'Premium ist jetzt aktiv.'
            : 'Der Kauf konnte noch nicht bestätigt werden.';
      case PurchaseOutcome.pending:
        _pending = true;
        return 'Dein Kauf steht noch aus.';
      case PurchaseOutcome.cancelled:
        return 'Kauf abgebrochen.';
      case PurchaseOutcome.unavailable:
        return 'Premium ist derzeit bei Google Play nicht verfügbar.';
    }
  });

  @override
  void dispose() {
    _disposed = true;
    unawaited(_updates?.cancel());
    super.dispose();
  }
}
