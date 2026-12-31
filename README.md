# dart-progress
Dart-Fortschrittstracker mit automatischer Erfassung von Spielstatistiken

## Android Release-Smoke-Test

Die Flutter Android CI baut und prüft die Release-APK mit den regulären Release-Optimierungen. Ohne produktive AdMob-Konfiguration lässt sich der Test auch lokal ausführen. Die Umgebungsvariablen `ADMOB_APP_ID` und `ADMOB_INTERSTITIAL_ID` müssen dafür leer sein.

```sh
flutter build apk --release
adb devices
python tool/release_smoke_test.py emulator-5554 build/app/outputs/flutter-apk/app-release.apk
```

Benötigt werden Python 3, ADB und ein gestarteter, separater Android-Emulator (in der CI API 35) ohne installierte Dart-Progress-App. Die Emulator-ID gegebenenfalls anpassen. Der Test deaktiviert dessen Netzwerkverbindungen und hinterlässt die Testpartie auf dem Emulator. Bei Fehlern stehen Logcat, Absturzprotokoll, Aktivitätsstatus, UI-Hierarchie und Screenshot unter `build/release-smoke-diagnostics/` zur Verfügung.
