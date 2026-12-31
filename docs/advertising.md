# Werbung und Werbeeinwilligung

## Technische Konfiguration

Android bindet Google Mobile Ads SDK 25.6.0 und Google UMP 4.0.0 ein. Flutter kommuniziert über `AdvertisingService` mit dem nativen Werbedienst. Der Kanal enthält ausschließlich Werbeaktionen und Einwilligungsstatus. Die automatische App-Messung des Werbe-SDK ist bis zur expliziten Initialisierung verzögert.

- Release: `ADMOB_APP_ID` und `ADMOB_INTERSTITIAL_ID` als Umgebungsvariablen beim Android-Build setzen. Ohne zwei gültig formatierte eigene IDs sind Anzeigen deaktiviert. Die Beispiel-App-ID dient dann ausschließlich der erforderlichen Manifest-Konfiguration.
- Debug: Googles Beispiel-App-ID und Android-Interstitial-Testanzeigenblock sind fest konfiguriert. Für eine kontounabhängige Prüfung ausdrücklich `ADMOB_TEST_CONSENT=true` setzen. Diese Entwicklungsoption wird nur in debugfähigen Builds angewandt und ist in Release-Builds deaktiviert.
- Beispiel in PowerShell: `$env:ADMOB_TEST_CONSENT='true'; flutter build apk --debug`. Danach kann die Variable wieder entfernt werden (`Remove-Item Env:ADMOB_TEST_CONSENT`).

## Verhalten

Die Einwilligungsinformationen werden beim Start nach dem Premium-Abgleich über UMP aktualisiert. Erforderliche Formulare werden über den SDK-Ablauf angezeigt. In den Einstellungen können die Datenschutzoptionen erneut geöffnet werden. UMP-Fehler, fehlende Verbindung oder fehlende Konfiguration sperren Werbung. Bei bestätigtem Premium wird das Mobile Ads SDK nicht explizit initialisiert; Kauf und Wiederherstellung verwerfen geladene Anzeigen und ungültig gewordene Ladeantworten.

Die technische UMP-Freigabe muss vorliegen. Bei TCF-Einwilligung verlangt Dart Progress zusätzlich die Zustimmung zu Zweck 1 und Google (Vendor 755); UMP/AdMob bestimmt anhand der übrigen Signale, ob personalisierte Werbung zulässig ist. Ohne erforderliche Einwilligung und ohne notwendige Datenschutzoptionen kann UMP Werbung freigeben. Unbekannte oder nicht unterstützte Einwilligungszustände bleiben werbefrei. Geladene Anzeigen werden bei Änderung der Datenschutzoptionen verworfen. Der native Adapter prüft die Freigabe und Netzwerkverfügbarkeit beim Laden und Anzeigen erneut.

Eine Ganzseitenanzeige kann frühestens nach drei erfolgreich gespeicherten Partien erscheinen; zwischen zwei Anzeigen liegen mindestens fünf Minuten innerhalb der laufenden App-Sitzung. Anzeigen werden erst nach einem erfolgreichen Speichervorgang geladen. Ist beim nächsten geeigneten Speichervorgang keine Anzeige bereit, läuft die App sofort weiter. Erfassung, Korrektur und Datensicherung lösen keine Anzeigen aus.

## Kontounabhängige Tests

`flutter test test/advertising_test.dart`: simulierte Erstfreigabe, vollständige Ablehnung trotz technischer UMP-Freigabe, Widerruf, geladene Anzeigen, Fehler, fehlende Anzeigen, Speichervorgang, Frequenz, Kauf, Wiederherstellung, bestätigtes Premium offline und verspätete Einwilligungsantwort nach Kauf.

Native Android-Tests nach `flutter pub get` und `flutter build apk --debug --no-pub` im Verzeichnis `android` mit `./gradlew :app:testDebugUnitTest` (Windows: `gradlew.bat :app:testDebugUnitTest`) starten. Die Tests verwenden kontrollierte SDK-Rückmeldungen und brauchen weder ein AdMob-Konto noch Netzwerkzugriff für Anzeigen. Sie laufen auch in der Flutter Android CI.

Entwicklungsbuild mit Testeinwilligung starten, mindestens drei gültige Partien nacheinander speichern und zwischen den ersten Speichervorgängen auf die Testanzeigen-Anfrage warten. Die Anzeige darf nur zu einem erfolgreich abgeschlossenen Speichervorgang und maximal einmal innerhalb von fünf Minuten erscheinen. Der Debug-Build ist ohne AdMob-Konto verfügbar. Mit veröffentlichten app-spezifischen UMP-Meldungen und tatsächlichen Anbieter-Testgeräten wird die Integration in #39 verifiziert.

Referenzen: [UMP für Android](https://developers.google.com/admob/android/privacy), [Anzeigemodi](https://developers.google.com/admob/android/privacy/ad-serving-modes), [Test-Interstitials](https://developers.google.com/admob/android/interstitial), [SDK-Konfiguration](https://developers.google.com/admob/android/quick-start).
