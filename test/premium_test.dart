import 'dart:async';

import 'package:dart_progress/premium.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dart_progress/main.dart';
import 'package:flutter/material.dart';

import 'widget_test.dart' show MemoryRepository;

class FakeStore implements PremiumStore {
  final events = StreamController<void>.broadcast();
  @override
  Stream<void> get updates => events.stream;
  bool cached = false;
  StoreEntitlement entitlement = StoreEntitlement.none;
  PurchaseOutcome outcome = PurchaseOutcome.completed;
  bool offline = false;
  String? price = '4,99 €';

  @override
  Future<bool> readCache() async => cached;
  @override
  Future<void> writeCache(bool confirmed) async => cached = confirmed;
  @override
  Future<StoreEntitlement> query() async {
    if (offline) throw StateError('offline');
    return entitlement;
  }

  @override
  Future<String?> localizedPrice() async => price;
  @override
  Future<PurchaseOutcome> buy() async {
    if (offline) throw StateError('offline');
    if (price == null) return PurchaseOutcome.unavailable;
    if (outcome == PurchaseOutcome.completed) {
      entitlement = StoreEntitlement.confirmed;
    }
    if (outcome == PurchaseOutcome.pending) {
      entitlement = StoreEntitlement.pending;
    }
    return outcome;
  }
}

void main() {
  test(
    "a pending purchase update reconciles entitlement without user action",
    () async {
      final store = FakeStore()..entitlement = StoreEntitlement.pending;
      final premium = PremiumStatus(store);
      await premium.initialize();
      expect(premium.pending, isTrue);
      expect(premium.isPremium, isFalse);
      store.entitlement = StoreEntitlement.confirmed;
      store.events.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(premium.isPremium, isTrue);
      expect(store.cached, isTrue);
      premium.dispose();
      await store.events.close();
    },
  );
  test(
    'pending, cancellation and unavailable product never grant Premium',
    () async {
      final store = FakeStore();
      final premium = PremiumStatus(store);
      await premium.initialize();
      store.outcome = PurchaseOutcome.cancelled;
      expect(await premium.buy(), 'Kauf abgebrochen.');
      expect(premium.isPremium, isFalse);
      store.price = null;
      expect(await premium.buy(), contains('nicht verfügbar'));
      expect(premium.isPremium, isFalse);
      store.price = '4,99 €';
      store.outcome = PurchaseOutcome.pending;
      expect(await premium.buy(), contains('steht noch aus'));
      expect(premium.pending, isTrue);
      expect(store.cached, isFalse);
      store.entitlement = StoreEntitlement.confirmed;
      await premium.refresh();
      expect(premium.isPremium, isTrue);
      expect(premium.pending, isFalse);
    },
  );

  test(
    'error preserves cache, restore confirms only an existing purchase',
    () async {
      final store = FakeStore()..offline = true;
      final premium = PremiumStatus(store);
      await premium.initialize();
      expect(await premium.buy(), contains('Internetverbindung'));
      expect(await premium.restore(), contains('Internetverbindung'));
      expect(premium.isPremium, isFalse);
      store.offline = false;
      expect(await premium.restore(), contains('Kein bestätigter'));
      store.entitlement = StoreEntitlement.confirmed;
      expect(await premium.restore(), contains('wiederhergestellt'));
      expect(premium.isPremium, isTrue);
      store.offline = true;
      expect(await premium.restore(), contains('Internetverbindung'));
      expect(premium.isPremium, isTrue);
      expect(store.cached, isTrue);
    },
  );

  testWidgets('settings show store price and confirmed status after purchase', (
    tester,
  ) async {
    final store = FakeStore();
    await tester.pumpWidget(
      DartProgressApp(repository: MemoryRepository(), premiumStore: store),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    final buy = find.text('Premium kaufen · 4,99 €');
    await tester.ensureVisible(buy);
    await tester.tap(buy);
    await tester.pumpAndSettle();
    expect(find.text('Aktiv · Werbefrei'), findsOneWidget);
    expect(buy, findsNothing);
    expect(find.text('Kauf wiederherstellen'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Partie erfassen'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('confirmed purchase survives offline restart', () async {
    final store = FakeStore();
    final premium = PremiumStatus(store);
    await premium.initialize();
    expect(premium.isPremium, isFalse);
    expect(premium.price, '4,99 €');
    await premium.buy();
    expect(premium.isPremium, isTrue);
    store.offline = true;
    final restarted = PremiumStatus(store);
    await restarted.initialize();
    expect(restarted.isPremium, isTrue);
    store.offline = false;
    store.entitlement = StoreEntitlement.none;
    await restarted.refresh();
    expect(restarted.isPremium, isFalse);
    expect(store.cached, isFalse);
  });
}
