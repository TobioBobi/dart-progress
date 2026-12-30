# Premium – technische Integration

## Konfiguration

- Google Play Billing Library **8.0.0**, direkt über Android eingebunden.
- Standard-Produkt-ID `premium_no_ads`. Bei Bedarf per `--dart-define=PREMIUM_PRODUCT_ID=<id>` beim Flutter-Build ersetzen.
- In Google Play ein einmaliges Produkt mit einer dauerhaften Kaufoption (legacy-kompatibel) anlegen. Preisrichtwert 4,99 €, endgültiger Preis in #38. Die Oberfläche übernimmt `formattedPrice` vom Store; ohne verfügbares Produkt wird kein Preis angezeigt.
- Die App benötigt kein Store-Konto für den Build oder die lokalen Grundfunktionen. Der Store-Dialog benötigt Google Play und eine Internetverbindung.

## Ablauf

`PremiumStatus` ist ein beobachtbarer Status für die Einstellungen und die spätere Werbeintegration (#26). `initialized` zeigt, dass der lokale Status geladen ist. `isPremium` liefert den zuletzt bestätigten Anspruch. `PremiumStore` ist die Schnittstelle für den Store und seinen lokalen Cache.

Die Android-Integration fragt ausschließlich In-App-Produkte des eigenen Pakets ab, filtert auf die konfigurierte Produkt-ID und bestätigt abgeschlossene Käufe per `acknowledgePurchase`. Ein ausstehender Kauf wird nicht bestätigt oder freigeschaltet. Das Produkt wird nicht konsumiert. Ein erfolgreicher Abgleich ohne Anspruch widerruft den lokalen Status; bei einem Verbindungs- oder Store-Fehler bleibt der letzte bestätigte Status erhalten. Der Abgleich erfolgt beim Start, bei Rückkehr in die App, bei Kaufaktualisierungen und im Vordergrund einmal pro Minute. Kehrt die App ohne Kaufcallback aus dem Play-Dialog zurück, wird der Anspruch erneut abgefragt. Fachliche Datensicherungen enthalten weiterhin ausschließlich Spielerprofil und Ergebniseinträge. Der Kaufstatus liegt in separaten, von Android-Backups ausgeschlossenen SharedPreferences.

Das MVP arbeitet ohne eigenen Server. Es nutzt die lokale Google-Play-Billing-Abfrage als Anspruchsquelle. Die produktive Konfiguration und die Prüfung tatsächlicher Käufe, ausstehender Zahlungen, Bestätigung und Widerrufe über die offiziellen Play-Testmechanismen gehören zu #38.

## Kontounabhängige Prüfung

`flutter test test/premium_test.dart` simuliert Store-Antworten für Kauf, Abbruch, ausstehende Zahlung und Übergang zu bestätigtem Anspruch, nicht verfügbares Produkt, fehlende Verbindung, Kaufwiederherstellung, Offline-Neustart und Anspruchsverlust. Der Widget-Test prüft lokalisierten Preis, Premium-Kauf und die Statusanzeige. `flutter build apk --debug` kompiliert die echte native Integration. Der Testersatz wird ausschließlich von Tests injiziert.

Referenz: [Google Play Billing Integration](https://developer.android.com/google/play/billing/integrate).
