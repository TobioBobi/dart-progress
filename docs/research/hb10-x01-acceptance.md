# HB10-X01-Erkennung in Dart Progress (#21)

## Fachliche Grundlage

Die ML-Kit-Erkennung verwendet das gebündelte lateinische Modell (`com.google.mlkit:text-recognition:16.0.1`). Das Ergebnis der Textdetektion besteht aus Zeilen und Positionen. Der Parser bestimmt das Anzeigeformat und die Spielerzuordnung unabhängig von Fotoauswahl, Benutzeroberfläche und Datenbank. Die Bilder werden zuerst im Original verarbeitet. Weitere Orientierungen werden versucht, falls kein Format erkannt wurde. Bei einem teilweise erkannten Format kann eine automatisch lokalisierte, ausgeschnittene beziehungsweise perspektivisch entzerrte Bildschirmfläche weitere Werte liefern. Widersprüchliche Werte aus den Durchläufen bleiben unbekannt. Bei einem lesbaren Spielfeld mit nicht eindeutig abgeschlossenem Punktestand wird keine Statistik angeboten. Eine tatsächlich erkannte Null im Punkteraster oder der große Null-Punktestand des eindeutig identifizierten Detailspielers belegt den Abschluss. Eine unlesbare Restpunktzahl bleibt auch dann unbekannt.

Die technische Anleitung LÖWEN Dart HB10 (03/2022), Abschnitte 8.2.1, 8.5 und 8.6, beschreibt 301, 501 und 701 sowie den Statistikbildschirm nach Spielende. PPD entspricht dort den durchschnittlichen Punkten pro Wurf. AVG wird als durchschnittliche Punktzahl pro Spiel bezeichnet. Die genaue Rechenformel ist nicht angegeben. Die angezeigten 37,6 PPD und 100,3 AVG sind kein Faktor-drei-Paar. AVG bleibt deshalb bei der bestehenden Kennzahlendefinition mit unbekannter Berechnungsgrundlage und wird in der Statistik nur innerhalb derselben Automatenquelle und exakten Spielvariante verglichen. 301-Elimination hat eine andere Wertsemantik (aufsteigende Punkte) und wird ausgeschlossen. Eine bloße Anzahl lesbarer Spielerbeschriftungen gibt nicht sicher die gesamte Spieleranzahl an. Spieleranzahl, Platzierung und Spielergebnis bleiben ohne eindeutige Anzeige unbekannt.

Quelle [Herstellerhandbuch](https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf), S. 24 und 29. SHA-256 `6BCF32B8E34246A34151968933107D90EE9E27C9AF9D653CB134A7D4BD585CF9`. Referenzwerte und Bildausschnitte stammen aus [#13](https://github.com/TobioBobi/dart-progress/issues/13) und dem [ML-Kit-Vergleich](https://github.com/TobioBobi/dart-progress/blob/5caf49e07664795427d7c03f83fa925497d25d0d/docs/research/ocr-mlkit-vergleich.md).

## Reproduktion unter Windows

Mit Android-Emulator, Python, Poppler (`pdftoppm` im PATH), Flutter und Android SDK/ADB:

```powershell
New-Item -ItemType Directory -Force .ocr-lab | Out-Null
Invoke-WebRequest 'https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf' -OutFile .ocr-lab/hb10.pdf
python -m pip install --target .ocr-lab/python pillow==13.0.0 numpy==2.4.6 opencv-python==5.1.0.95
$env:PYTHONPATH='.ocr-lab/python'
python tool/hb10_benchmark.py
```

In einer zweiten Konsole einen lokalen Fixture-Server starten:

```powershell
python -m http.server 8765 --bind 127.0.0.1 --directory .ocr-lab/photos
```

Auf einem isolierten Android-Testemulator den Flugmodus aktivieren und den fehlenden Standard-Netzwerkzugang kontrollieren. Die ausschließlich lokale Bildübertragung für den Integrationstest erfolgt über ADB-Loopback. Das dient allein der Bereitstellung der Testbilder.

```powershell
adb shell cmd connectivity airplane-mode enable
adb shell svc wifi disable
adb shell svc data disable
adb shell dumpsys connectivity
adb reverse tcp:8765 tcp:8765
flutter test integration_test/hb10_offline_test.dart -d emulator-5554
adb reverse --remove tcp:8765
```

Der Test nutzt die gleiche Android-Textdetektion, den gleichen Parser und die gleiche Erfassungsmaske wie die App. Die Originalfotos werden nur lokal erzeugt. Die eingecheckten OCR-Zeilen bilden einen reproduzierbaren Regressionstest für Parserregeln.

## Auswertung

Die Quote zählt die acht relevanten Sollwerte (Spielvariante, Runde, vier Restpunktzahlen, PPD und AVG des aktiven Spielers). Spielerkennungen und aktiver Spieler werden separat ausgewiesen. Beim abgeschnittenen Bild sind sechs Werte sichtbar. Beim Bild mit fehlenden Beschriftungen sind sechs annotierte Werte sichtbar und fünf davon eindeutig zuordenbar. Der sichtbare PPD-Wert ohne Spielerkennung darf nicht übernommen werden und wird im Nenner der Quote mitgezählt. Ranglisten, Zwischenstand und das für dieses Ticket unbekannte Cricket-Format bieten keine Werte an.

Gemessen auf Android 16 (API 36.1) x86_64 mit Flugmodus und ohne Standard-Netzwerk (`Active default network: none`). Die Übernahmepräzision beträgt in allen positiven Fällen 100 %. Bei den Negativfällen mit null Übernahmen ist sie undefiniert. Die Striche in der Vergleichsspalte bedeuten, dass kein separater Durchlauf ohne Bildschirmkorrektur gemessen wurde. Die Vergleichsbilder mit `-auto` wurden mit dem in `tool/hb10_benchmark.py` dokumentierten Konturverfahren ohne bekannte Eckpunkte erzeugt. Die produktive Android-Korrektur verarbeitet die Original-Eingabedateien direkt.

| Bildbedingung | Ohne Bildschirmkorrektur | Produktive Quote | Präzision | Erkannte Spieler | Aktiver Spieler | Format |
| --- | ---: | ---: | ---: | --- | --- | --- |
| Original | 8/8 | 8/8 (100 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Dunkel / unscharf | 7/8 | 7/8 (87,5 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Dunkel / mit zusätzlichem Kontrast (Experiment) | 6/8 | 6/8 (75 %) | 100 % | 1, 2, 4 | 4 | X01 |
| Perspektive (ohne Eckpunkte) | 0/8 | 7/8 (87,5 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Perspektive / automatische Entzerrung (Experiment) | 8/8 | 8/8 (100 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Rotation 90° | – | 7/8 (87,5 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Rotation 180° | – | 7/8 (87,5 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Rotation 270° | – | 8/8 (100 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| JPEG mit EXIF-Drehung 90° | – | 8/8 (100 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Hintergrund | 7/8 | 7/8 (87,5 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Hintergrund / automatischer Ausschnitt (Experiment) | 8/8 | 8/8 (100 %) | 100 % | 1, 2, 3, 4 | 4 | X01 |
| Abgeschnittener Bildschirm | – | 6/6 (100 %) | 100 % | 1, 2, 4 | 4 | X01 |
| Fehlende Beschriftungen und AVG | – | 5/6 (83,3 %) | 100 % | 2, 3, 4 | unbekannt | X01 |
| X01-Rangliste | – | 0 Übernahmen | undefiniert | – | – | unbekannt |
| Cricket-Rangliste | – | 0 Übernahmen | undefiniert | – | – | unbekannt |
| Cricket-Statistik (unbekanntes Format in #21) | – | 0 Übernahmen | undefiniert | – | – | unbekannt |
| Fremdes Anzeigeformat mit X01-ähnlichem Layout (Count Up) | – | 0 Übernahmen | undefiniert | – | – | unbekannt |
| Zwischenstand (synthetisch) | – | 0 Übernahmen | undefiniert | – | – | unbekannt |
| Zwischenstand mit unlesbarem Restpunktestand | – | 0 Übernahmen | undefiniert | – | – | unbekannt |

Die Rotationen werden von ML Kit beziehungsweise bei Bedarf durch den Drehversuch berücksichtigt. Vor der strengeren Abschlussprüfung lieferte das perspektivisch verzerrte Rohbild 6/8 Werte. Mit dem Abschlussnachweis bleibt das Rohbild zunächst unklar (0/8, Präzision undefiniert). Die produktive automatische Entzerrung ermöglicht danach 7/8 korrekte Werte. Der automatisch gefundene Ausschnitt verbessert die Hintergrundquote im separaten Bildexperiment von 7/8 auf 8/8. Im produktiven Erkennungsweg bleibt AVG nach der konservativen Zusammenführung der beiden Lesungen unbekannt (7/8). Die zusätzliche Kontrastkorrektur verschlechterte die Quote bei Dunkelheit und Unschärfe, daher wird sie nicht produktiv eingesetzt. Alle angegebenen Spielerzuordnungen sind korrekt. Die Stichprobe besteht aus einem Herstelleroriginal und reproduzierbar veränderten Bildern; daraus lässt sich keine allgemeine Präzisionsgarantie für weitere Bilder ableiten.

Der Ablauf-Integrationstest lädt das Herstelleroriginal über die Fotoeingabe, wählt Spieler 4, korrigiert PPD auf 37,5 und speichert. Nach erneutem Öffnen einer SQLite-Testdatenbank sind PPD mit korrigierter Wertherkunft, AVG 100,3 mit erkannter Wertherkunft, Restpunkte 0 und Automatentyp HB10 erhalten. Das temporäre Foto ist entfernt. Zusätzlich sind alle 47 Flutter-Unit- und Widget-Tests bestanden und die statische Analyse ist ohne Befund.
