# HB10 – Google ML Kit auf Android im OCR-Vergleich

Stand 28.12.2026 · Recherche zu [Google ML Kit und RapidOCR auf HB10-Testbildern vergleichen](https://github.com/TobioBobi/dart-progress/issues/12)

## Ergebnis und Empfehlung

Die bisherige RapidOCR-Auswertung wurde auf den erneut erzeugten Bilddateien reproduziert. Google ML Kit Text Recognition v2 mit gebündeltem lateinischem Modell wurde für dieselben 117 Bilddateien auf einem Android-16-Emulator ausgeführt. WLAN und mobile Daten waren deaktiviert. Alle 117 Verarbeitungsvorgänge wurden abgeschlossen.

Beim unveränderten Parser erreicht ML Kit für die beiden MVP-Statistikansichten zusammen 13/14 korrekt erkannte Werte auf den Originalen (92,9 %), bei durchgehend korrekten Übernahmen. RapidOCR erreicht 14/14. Pro Anzeigeformat betrachtet, erzielt ML Kit 8/8 bei X01 und 5/6 bei Cricket. Bei der Cricket-Ansicht wird die Ziffer des markierten Spielers korrekt gelesen, aber ein grafischer Markierungsstrich wird als führendes „I“ in die Spielerbeschriftung aufgenommen. Der strikte Parser unterlässt folgerichtig die Zuordnung des MPR-Werts. Eine gesonderte, nachträglich untersuchte layoutbezogene Normalisierung erzielt 6/6 in Cricket und damit 14/14 über beide Detailansichten. Die Datenmenge ist klein und diese Verbesserung ist auf derselben Stichprobe entwickelt und gemessen worden.

Bei künstlichem Lichtverlust und Unschärfe erkennt ML Kit mehr der ausgewählten Werte als RapidOCR. Bei künstlich verzerrten und anhand bekannter Eckpunkte entzerrten Bildern liegt RapidOCR vorne. Unveränderte vollständige Bildauswertung liefert in beiden Verfahren in diesem Versuch keine falsch übernommenen Werte. Beim ML-Kit-Verfahren mit Feldausschnitten treten zwei Fehlübernahmen in den Ranglisten auf.

**Empfehlung:** Für das MVP Google ML Kit mit gebündeltem Modell und lokaler, positionsbezogener Auswertung bevorzugen. Die Cricket-Spielerzuordnung benötigt eine gezielte layoutbezogene Behandlung des grafischen Markers. RapidOCR bleibt die bereits erprobte Qualitätsreferenz. Die volle X01-/Cricket-Statistik und eine konservative Übernahmelogik sind den Ranglisten vorzuziehen. Die vorläufige Auswahl stützt sich auf die verfügbaren Testbilder. Echte Handyfotos können später ergänzende Erkenntnisse liefern und sind keine Voraussetzung für die MVP-Planung, Umsetzung oder Freigabe.

## Testmaterial und Verfahren

Die Fälle, Annotationen, Auflösung und Bildtransformationen wurden aus der [bisherigen OCR-Machbarkeitsstudie](ocr-machbarkeit.md) und dem [unveränderten gemeinsamen Benchmarkskript](ocr/hb10_benchmark.py) übernommen:

- Dasselbe Herstellerhandbuch (SHA-256 `6BCF32B8E34246A34151968933107D90EE9E27C9AF9D653CB134A7D4BD585CF9`), S. 29–30, mit Poppler 26.11.0 bei 180 dpi gerendert.
- 4 Ansichten × 3 Bedingungen ergeben 12 vollständige Bilder; hinzu kommen 105 vorverarbeitete Feldausschnitte. Beide OCR-Verfahren erhalten dieselben Dateien.
- 26 ausgewählte relevante Werte auf den vier Screenshots werden pro Bedingung gezählt. Zusätzliche Spielerbeschriftungen dienen bei beiden Verfahren ausschließlich der Zuordnungsprüfung der davon abhängigen Werte. Der Parser verwendet die Position der erkannten Begrenzungsrahmen, erwartete Feldtypen und tatsächlich erkannte Spielerkennungen. Sollwerte fließen nur in die Bewertung ein.
- RapidOCR 1.4.4 mit PP-OCRv4 und ONNX Runtime 1.32.0 wurde erneut ausgeführt. Die Prüfsummen aller drei Modelle stimmen mit der ursprünglichen Untersuchung überein. Alle aggregierten RapidOCR-Ergebnisse wurden reproduziert. Die Python-Umgebung ist Python 3.11.2, OpenCV 5.1.0, Pillow 13.0.0 und NumPy 2.4.6 (im früheren Versuch Python 3.12.14/NumPy 2.5.5).
- Google ML Kit [`com.google.mlkit:text-recognition:16.0.1`](https://developers.google.com/ml-kit/vision/text-recognition/v2/android), Android 16/x86_64-Emulator `Medium_Phone_API_36.1`. Die minimal gehaltene [Android-Testanwendung](ocr/mlkit-android) nutzt `TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)` und `InputImage.fromBitmap(bitmap, 0)`. Die App verarbeitet die eingebetteten Dateien nacheinander und exportiert Texte, Bounding Boxes sowie die gelieferten Konfidenzen sowohl für Zeilen als auch einzelne Elemente.
- Für den unmittelbaren Vergleich werden dieselben Parserregeln und Positionen mit ML-Kit-Zeilen und -Elementen verwendet. Zusätzlich wird dieselbe nominale Konfidenzschwelle 0,90 geprüft, obwohl die Konfidenzen unterschiedlicher OCR-Engines nicht unmittelbar vergleichbar sind. Die Feldausschnitte verwenden dieselbe Vorverarbeitung wie im RapidOCR-Versuch, werden bei ML Kit durch die normale Textdetektion verarbeitet.
- Während der Messung waren WLAN und mobile Daten des Emulators ausgeschaltet. Die tatsächliche Laufzeit für alle 117 Bilder einschließlich der einzelnen Verarbeitungsschritte und Modellerstinitialisierung betrug 11,597 Sekunden. Eine nachfolgende erneute Ausführung lief in 10,514 Sekunden und lieferte für sämtliche Bilder exakt dieselben Texte, Begrenzungsrahmen und Konfidenzen. Die Laufzeit dieses Emulators ist kein Maß für die Leistung eines Ziel-Smartphones.

Die Metriken und Feldresultate werden als CSV veröffentlicht: [ML Kit Felder](ocr/mlkit-fields.csv), [ML Kit Metriken](ocr/mlkit-metrics.csv), [RapidOCR erneut – Felder](ocr/mlkit-comparison-rapid-fields.csv) und [RapidOCR erneut – Metriken](ocr/mlkit-comparison-rapid-metrics.csv). Die [rohen ML-Kit-Ergebnisse](ocr/mlkit-raw.json) können für die erneute Auswertung verwendet werden.

## Direkter Vergleich mit unverändertem Parser

Korrekt erkannte relevante Werte / sichtbare ausgewählte Sollwerte, falsche Übernahmen in Klammern. Bei allen vollständigen Bildauswertungen waren 100 % der übernommenen Werte korrekt.

| Anzeigeformat | RapidOCR original | ML Kit (Elemente) original | RapidOCR dunkel/unscharf | ML Kit dunkel/unscharf | RapidOCR verzerrt, entzerrt | ML Kit verzerrt, entzerrt |
|---|---:|---:|---:|---:|---:|---:|
| X01 Statistik | 8/8 | 8/8 | 4/8 | 7/8 | 8/8 | 7/8 |
| Cricket Statistik | 6/6 | 5/6 | 4/6 | 5/6 | 6/6 | 4/6 |
| **MVP-Statistikansichten** | **14/14** | **13/14** | **8/14** | **12/14** | **14/14** | **11/14** |
| X01 Rangliste | 6/6 | 5/6 | 3/6 | 4/6 | 6/6 | 5/6 |
| Cricket Rangliste | 6/6 | 5/6 | 2/6 | 4/6 | 6/6 | 5/6 |
| **Alle Ansichten** | **26/26** | **23/26** | **13/26** | **20/26** | **26/26** | **21/26** |

Die OCR-Ergebnisse der Detailansichten enthalten bei ML Kit 5/6 der ausgewählten PPD-, AVG- und MPR-Werte auf dem Original, 6/6 bei Dunkelheit/Unschärfe, 3/6 bei künstlich verzerrten und entzerrten Bildern. Der wesentliche Ausfall im Cricket-Original ist die fehlende Spielerzuordnung; der MPR-Wert selbst ist korrekt erkannt. Weitere Ausfälle betreffen Rundenzahlen und in der Entzerrungsvariante die Punktnotation für AVG bzw. den fehlenden Dezimalpunkt von MPR1.

| Verfahren | Original korrekt/sichtbar (falsch) | Dunkel/unscharf | Verzerrt, entzerrt |
|---|---:|---:|---:|
| RapidOCR ganzes Bild | 26/26 (0) | 13/26 (0) | 26/26 (0) |
| RapidOCR ganzes Bild ≥ 0,90 | 26/26 (0) | 12/26 (0) | 26/26 (0) |
| RapidOCR Feldausschnitte | 19/26 (0) | 12/26 (0) | 20/26 (0) |
| RapidOCR Feldausschnitte ≥ 0,90 | 13/26 (0) | 9/26 (0) | 15/26 (0) |
| ML Kit ganzes Bild, Zeilen | 22/26 (0) | 20/26 (0) | 21/26 (0) |
| ML Kit ganzes Bild, Elemente | 23/26 (0) | 20/26 (0) | 21/26 (0) |
| ML Kit ganzes Bild, Zeilen ≥ 0,90 | 1/26 (0) | 0/26 (0) | 1/26 (0) |
| ML Kit ganzes Bild, Elemente ≥ 0,90 | 0/26 (0) | 0/26 (0) | 0/26 (0) |
| ML Kit Feldausschnitte, Zeilen oder Elemente | 23/26 (0) | 17/26 (0) | 21/26 (2) |
| ML Kit Feldausschnitte, Zeilen ≥ 0,90 | 2/26 (0) | 0/26 (0) | 0/26 (0) |
| ML Kit Feldausschnitte, Elemente ≥ 0,90 | 0/26 (0) | 0/26 (0) | 0/26 (0) |

Die falschen Ranglistenwerte stammen aus zwei entzerrten Feldausschnitten mit identischer Typografie: `4SPIELER8` statt `4 SPIELER3`. Die Präzision der Feldausschnittmethode beträgt dort 21/23 = 91,3 %. Die Ergebnisse sprechen für die vollständige Bildauswertung und gegen die unkritische Übertragung desselben Konfidenz-Schwellenwerts zwischen den Engines. Die Annahmeregeln sollen weiterhin zu unsicheren Werten keine zuverlässige Zuordnung vortäuschen.

## Gesondertes Parserexperiment – grafischer Cricket-Spielermarker

Im Herstelleroriginal ist unmittelbar links der hervorgehobenen Spielerbeschriftung ein vertikaler weißer Markierungsstrich. ML Kit erkennt das Text-Element im Original als `ISPIELER` (Bounding Box `[10,285,107,310]`) und die Spielernummer separat korrekt als `4`. In der Entzerrungsvariante entsteht `iSPIELER` mit linkem Begrenzungsrand 9. Der bisherige Parser erwartet `SPIELER` und Zahl. Da der Markierungsstrich außerhalb des eigentlichen Spielerbeschriftungsbereichs liegt (dessen linker Rand 16 im normierten Detailbild ist), wurde gezielt nur diese Verwechslung untersucht:

- Für die vollständige Cricket-Statistikansicht wird das OCR-Element `ISPIELER`/`iSPIELER` genau dann zu `SPIELER` normalisiert, wenn sein Begrenzungsrahmen links über den Beschriftungsbereich hinausreicht.
- Die Spielernummer bleibt unverändert. Alle übrigen Texte, Positionen, Feldregeln und die Spielerzuordnungsprüfung bleiben identisch. Der Fall nutzt keinen Sollwert zur Bestimmung der Spielernummer oder des MPR-Werts.
- Die Verbesserung wurde erst anhand des aufgetretenen Fehlers entwickelt und auf denselben Beispielen getestet. Sie ist eine plausible layoutspezifische Anpassung und kein unabhängig nachgewiesenes Generalisierungsergebnis. Das Entfernen grafischer Markierungen vor der OCR wäre eine weitere Umsetzungsmöglichkeit.

| Anzeigeformat | Original | Dunkel/unscharf | Verzerrt, entzerrt |
|---|---:|---:|---:|
| X01 Statistik | 8/8 | 7/8 | 7/8 |
| Cricket Statistik (mit Normalisierung) | 6/6 | 5/6 | 5/6 |
| Gesamt MVP-Statistik | 14/14 | 12/14 | 12/14 |

Alle übernommenen Werte sind korrekt zugeordnet. Die Ergebnisse sind separat in [Metriken zum Markerexperiment](ocr/mlkit-marker-experiment-metrics.csv) und [Felder zum Markerexperiment](ocr/mlkit-marker-experiment-fields.csv) dokumentiert. Damit erreicht ML Kit im Labor auf den vorhandenen Originalbildern die angestrebten ≥ 90 % je MVP-Anzeigeformat und 100 % korrekte Übernahmen nach der layoutbezogenen Verbesserung.

## Android-Eignung, Offlinebetrieb und Betriebsaufwand

| Kriterium | Google ML Kit | RapidOCR/PP-OCR |
|---|---|---|
| Android-Integration | Offizielle Google-Maven-Abhängigkeit, direkt über Java/Kotlin im Test lauffähig. | Android-Beispielprojekte vorhanden. Integration über ONNX Runtime und ggf. OpenCV, eigenständige Modell- und native Bibliothekspflege. Kein Android-Runtime-Vergleich in diesem Versuch. |
| Offlinebetrieb | Gebündeltes Modell lief im Test ohne WLAN und mobile Daten. | Lokal mit den gebündelten ONNX-Modellen; im Windows-Versuch nachgewiesen. |
| Lizenz | Kostenfreies proprietäres SDK unter Google-Nutzungsbedingungen. | Apache-2.0 für RapidOCR; Lizenz- und Attributionshinweise der Modelle und Abhängigkeiten prüfen. |
| Wartbarkeit | Offizielles SDK für Android und iOS, dokumentierte API und Release Notes. | Aktiv gepflegter OCR-Kern, die vorhandenen spezifischen Android-Beispiel-Release-Stände sind älter (ONNX-Beispiel 2023, Compose-Beispiel 2022). |
| Umfang im Test | Das Debug-APK enthält alle vier ABI-Varianten und Testbilder, insgesamt 52,4 MB, davon 5,9 MB Testbilder/Manifest. OCR-Modellassets 1,28 MB komprimiert, native OCR-Bibliothek für arm64-v8a 11,06 MB und x86_64 11,63 MB im APK. Die Produktionsgröße hängt von ABI-Splits, App-Bundle und übrigen Abhängigkeiten ab. | Drei getestete ONNX-Modelle in der bisherigen Studie; Android-Paketgröße wurde noch nicht gemessen. |

Die Google-Nutzungsbedingungen erläutern die lokale Verarbeitung der Eingaben und Resultate, aber auch die Übertragung möglicher SDK-Metriken für Diagnose und Nutzung. Das ist bei Datenschutz und Store-Angaben zu berücksichtigen. Ausführliche Quellen: [ML Kit Android Setup und Größenangaben](https://developers.google.com/ml-kit/vision/text-recognition/v2/android), [ML Kit Installationsvarianten](https://developers.google.com/ml-kit/tips/installation-paths), [ML Kit Datenschutz und Bedingungen](https://developers.google.com/ml-kit/terms), [Android-Angaben zur Datensicherheit](https://developers.google.com/ml-kit/android-data-disclosure), [Release Notes](https://developers.google.com/ml-kit/release-notes), [RapidOCR Releases](https://github.com/RapidAI/RapidOCR/releases), [RapidOCR Android ONNX Releases](https://github.com/RapidAI/RapidOcrAndroidOnnx/releases), [Compose-Beispiel](https://github.com/RapidAI/RapidOcrAndroidOnnxCompose/releases), [RapidOCR Lizenz](https://github.com/RapidAI/RapidOCR/blob/main/LICENSE).

Dieser Versuch untersucht allein einen korrekt ausgerichteten Bildschirmausschnitt mit bekannten Layouts. Die automatische Bildschirm- und Anzeigeformaterkennung, die Qualität anderer Firmwarevarianten sowie die Performance normaler Handys sind noch nicht gemessen. Die Ergebnisse aus einer Stichprobe von zwei Partien belegen die Machbarkeit, keine statistische Garantie für zukünftige Aufnahmen.

## Reproduktion

Voraussetzungen: Python 3.11+, Poppler, Android SDK/ADB, Gradle 9.3.1, JDK 17+ (getestet JDK 25), Android-Emulator bzw. Android-Gerät. Android Gradle Plugin 9.1.0 und compileSdk 36 sind im Testprojekt festgelegt. Aus Repository-Stamm:

```powershell
New-Item -ItemType Directory -Force .ocr-lab | Out-Null
Invoke-WebRequest 'https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf' -OutFile .ocr-lab/hb10.pdf
pdftoppm -f 29 -l 30 -r 180 -png .ocr-lab/hb10.pdf .ocr-lab/hb10-page
python -m venv .ocr-lab/venv
.ocr-lab/venv/Scripts/python -m pip install rapidocr_onnxruntime==1.4.4 onnxruntime==1.32.0 opencv-python==5.1.0.95 numpy==2.4.6 Pillow==13.0.0
.ocr-lab/venv/Scripts/python docs/research/ocr/hb10_mlkit.py prepare .ocr-lab docs/research/ocr/mlkit-android/app/src/main/assets
.ocr-lab/venv/Scripts/python docs/research/ocr/hb10_mlkit.py rapid .ocr-lab docs/research/ocr
Push-Location docs/research/ocr/mlkit-android
# JAVA_HOME und ANDROID_HOME auf die lokale Installation setzen.
gradle --no-daemon :app:assembleDebug
Pop-Location
adb install -r docs/research/ocr/mlkit-android/app/build/outputs/apk/debug/app-debug.apk
adb shell am start -n org.dartprogress.ocrlab/.BenchmarkActivity
# Im Log auf BENCHMARK_COMPLETE 117 warten.
adb logcat -d -s Hb10MlKit:I
adb exec-out run-as org.dartprogress.ocrlab cat files/mlkit-raw.json | Set-Content .ocr-lab/mlkit-raw.json -Encoding utf8
.ocr-lab/venv/Scripts/python docs/research/ocr/hb10_mlkit.py evaluate .ocr-lab/mlkit-raw.json docs/research/ocr
```

Für eine Offline-Probe auf einem eigens dafür gestarteten Emulator vor dem Start der App `adb shell svc wifi disable` und `adb shell svc data disable` verwenden und danach den ursprünglichen Netzstatus wiederherstellen. Der Bericht enthält keine APKs, Herstellerbilder oder Modelldateien. Sie entstehen lokal beim Reproduzieren.
