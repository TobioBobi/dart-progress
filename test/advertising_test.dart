import 'dart:async';

import 'package:dart_progress/advertising.dart';
import 'package:dart_progress/premium.dart';
import 'package:dart_progress/main.dart';
import 'package:dart_progress/domain.dart';
import 'package:flutter/material.dart';

import 'widget_test.dart' as app;

import 'package:flutter_test/flutter_test.dart';

import 'premium_test.dart' show FakeStore;

class FakeAds implements AdvertisingService {
  bool permitted = true;
  bool technical = true;
  bool fail = false;
  int initialized = 0;
  int loads = 0;
  int shows = 0;
  int clears = 0;
  bool loaded = false;
  Completer<AdConsent>? pendingConsent;
  bool loadFails = false;
  bool sdkError = false;
  bool displayFails = false;

  @override
  Future<AdConsent> refresh() async {
    if (fail) throw StateError('offline');
    if (pendingConsent != null) return pendingConsent!.future;
    return AdConsent(technical, permitted);
  }

  @override
  Future<AdConsent> privacyOptions() => refresh();
  @override
  Future<void> initialize() async {
    initialized++;
  }

  @override
  Future<void> load() async {
    if (sdkError) throw StateError('SDK failure');
    loads++;
    loaded = !loadFails;
  }

  @override
  Future<bool> show() async {
    if (!loaded || !permitted) return false;
    loaded = false;
    if (displayFails) return false;
    shows++;
    return true;
  }

  @override
  Future<void> clear() async {
    clears++;
    loaded = false;
  }
}

void main() {
  test('failed display does not start the five-minute interval', () async {
    final premium = PremiumStatus(FakeStore());
    final service = FakeAds()..displayFails = true;
    final ads = Advertising(premium, service);
    await premium.initialize();
    await ads.refresh();
    for (var i = 0; i < 3; i++) {
      await ads.entrySaved();
    }
    expect(service.shows, 0);
    service.displayFails = false;
    await ads.entrySaved();
    expect(service.shows, 1);
    ads.dispose();
    premium.dispose();
  });

  test(
    'technical denial blocks ads and SDK failure recovers after another save',
    () async {
      final premium = PremiumStatus(FakeStore());
      final service = FakeAds()..technical = false;
      final ads = Advertising(premium, service);
      await premium.initialize();
      await ads.refresh();
      await ads.entrySaved();
      expect(service.initialized, 0);
      service.technical = true;
      await ads.privacyOptions();
      service.sdkError = true;
      await ads.entrySaved();
      expect(service.loaded, false);
      service.sdkError = false;
      await ads.entrySaved();
      expect(service.loaded, true);
      ads.dispose();
      premium.dispose();
    },
  );

  test(
    'late consent after confirmed purchase cannot initialize advertising',
    () async {
      final premium = PremiumStatus(FakeStore());
      final service = FakeAds()..pendingConsent = Completer<AdConsent>();
      final ads = Advertising(premium, service);
      await premium.initialize();
      final refresh = ads.refresh();
      await Future<void>.delayed(Duration.zero);
      await premium.buy();
      service.pendingConsent!.complete(const AdConsent(true, true));
      await refresh;
      await ads.entrySaved();
      expect(service.initialized, 0);
      expect(service.loads, 0);
      ads.dispose();
      premium.dispose();
    },
  );

  test(
    'missing ad never interrupts saving and a second ad needs time and saves',
    () async {
      final premium = PremiumStatus(FakeStore());
      final service = FakeAds()..loadFails = true;
      var now = DateTime(2026, 12, 31);
      final ads = Advertising(premium, service, clock: () => now);
      await premium.initialize();
      await ads.refresh();
      for (var i = 0; i < 3; i++) {
        await ads.entrySaved();
      }
      expect(service.shows, 0);
      service.loadFails = false;
      await ads.entrySaved();
      await ads.entrySaved();
      expect(service.shows, 1);
      for (var i = 0; i < 3; i++) {
        await ads.entrySaved();
      }
      expect(service.shows, 1);
      now = now.add(const Duration(minutes: 5));
      await ads.entrySaved();
      expect(service.shows, 2);
      ads.dispose();
      premium.dispose();
    },
  );

  testWidgets(
    'only successful capture triggers ads and settings change consent',
    (tester) async {
      final service = FakeAds();
      final repository = app.MemoryRepository()..fail = true;
      await tester.pumpWidget(
        DartProgressApp(
          repository: repository,
          premiumStore: FakeStore(),
          advertisingService: service,
        ),
      );
      await tester.pumpAndSettle();
      await app.openCapture(tester);
      await app.enter(tester, EntryField.ppd, '15');
      await app.save(tester);
      expect(service.loads, 0);
      repository.fail = false;
      await app.save(tester);
      expect(service.loads, 1);
      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      final options = find.text('Datenschutzoptionen');
      await tester.ensureVisible(options);
      service.permitted = false;
      await tester.tap(options);
      await tester.pumpAndSettle();
      expect(service.loaded, false);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'technical UMP permission alone, revocation and failures never show ads',
    () async {
      final premium = PremiumStatus(FakeStore());
      final service = FakeAds()..permitted = false;
      final ads = Advertising(premium, service);
      await premium.initialize();
      await ads.refresh();
      await ads.entrySaved();
      expect(service.initialized, 0);
      expect(service.loads, 0);
      service.permitted = true;
      await ads.privacyOptions();
      await ads.entrySaved();
      expect(service.loaded, true);
      service.permitted = false;
      await ads.privacyOptions();
      expect(service.loaded, false);
      for (var i = 0; i < 4; i++) {
        await ads.entrySaved();
      }
      expect(service.shows, 0);
      service.permitted = true;
      service.fail = true;
      await ads.refresh();
      await ads.entrySaved();
      expect(service.loads, 1);
      ads.dispose();
      premium.dispose();
    },
  );

  test('confirmed premium offline never initializes and purchase or restore clears ads', () async {
    final store = FakeStore()
      ..cached = true
      ..offline = true;
    final premium = PremiumStatus(store);
    final service = FakeAds();
    final ads = Advertising(premium, service);
    await premium.initialize();
    await ads.refresh();
    await ads.entrySaved();
    expect(service.initialized, 0);
    store.offline = false;
    await premium.refresh();
    await ads.entrySaved();
    expect(service.loaded, true);
    await premium.buy();
    expect(service.loaded, false);
    await ads.entrySaved();
    expect(service.shows, 0);
    store.entitlement = StoreEntitlement.none;
    await premium.refresh();
    await ads.entrySaved();
    store.entitlement = StoreEntitlement.confirmed;
    await premium.restore();
    expect(service.loaded, false);
    ads.dispose();
    premium.dispose();
  });

  test(
    'ads load only after current consent and show after three saved games',
    () async {
      final premium = PremiumStatus(FakeStore());
      final service = FakeAds();
      final ads = Advertising(premium, service);
      await premium.initialize();
      await ads.refresh();
      expect(service.initialized, 1);
      expect(service.shows, 0);
      await ads.entrySaved();
      await ads.entrySaved();
      expect(service.shows, 0);
      await ads.entrySaved();
      expect(service.shows, 1);
      ads.dispose();
      premium.dispose();
    },
  );
}
