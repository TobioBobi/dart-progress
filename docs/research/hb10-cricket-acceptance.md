# HB10-Cricket-Erkennung (#22)

Die Erfolgsstatistik der HB10 zeigt MPR als durchschnittliche Marks pro Runde. Treffer auf bereits von allen Mitspielern abgedeckten Segmenten zählen dabei nicht. Die Anleitung beschreibt diese Anzeige im Abschnitt 8.7 nach Spielende (Abschnitt 8.5). Eine erkennbare Rangliste oder Zwischenstandsbeschriftung wird verworfen. Die Spielerwahl bleibt ausdrücklich erforderlich, wenn mehrere Spielerbeschriftungen erkannt werden. Der grafische Marker wird nur innerhalb des Cricket-Layouts als vorangestelltes I behandelt; er bestimmt weder die Spielernummer noch die eigene Statistik. Die Anzahl lesbarer Beschriftungen belegt nicht die Gesamtspieleranzahl.

Quelle und Reproduktion siehe [HB10-X01-Erkennung](hb10-x01-acceptance.md). `tool/hb10_benchmark.py` erzeugt zusätzlich die `cricket-*`-Testbilder aus dem Herstellerhandbuch (Seite 30). Der Android-Integrationstest verwendet den produktiven gebündelten ML-Kit-Erkennungsdienst inklusive automatischer Bildschirmkorrektur. Originale bleiben außerhalb von Git. Die Parser-Regressionstests verwenden die OCR-Zeilen aus der [ML-Kit-Vergleichsstudie](https://github.com/TobioBobi/dart-progress/blob/5caf49e07664795427d7c03f83fa925497d25d0d/docs/research/ocr-mlkit-vergleich.md).

## Gemessene Übernahmen

Android 16 (API 36.1), Flugmodus, kein Standard-Netzwerk (`Active default network: none`). Die Referenz besteht aus dem Rundenlimit 25, Runde 3 und den MPR-Werten 3,00 / 5,33 / 4,33 / 7,00 für Spieler 1–4. Die Quote zählt korrekte Übernahmen geteilt durch sichtbare Referenzwerte; bei fehlender Spielerbeschriftung zählt der sichtbare, aber nicht mehr zuordenbare MPR-Wert im Nenner mit. Die Präzision zählt korrekte Übernahmen geteilt durch alle angebotenen Werte. Spielerkennungen und Format werden zusätzlich geprüft.

| Bildbedingung | Quote | Präzision | Erkannte Spieler | Format |
| --- | ---: | ---: | --- | --- |
| Original | 6/6 (100 %) | 100 % | 1, 2, 3, 4 | Cricket |
| Dunkel / unscharf | 5/6 (83,3 %) | 100 % | 1, 2, 3, 4 | Cricket |
| Perspektive ohne bekannte Eckpunkte | 6/6 (100 %) | 100 % | 1, 2, 3, 4 | Cricket |
| Rotation 90° | 5/6 (83,3 %) | 100 % | 1, 2, 3, 4 | Cricket |
| Rotation 180° | 5/6 (83,3 %) | 100 % | 1, 2, 3, 4 | Cricket |
| Rotation 270° | 5/6 (83,3 %) | 100 % | 1, 2, 3, 4 | Cricket |
| Umgebender Hintergrund | 6/6 (100 %) | 100 % | 1, 2, 3, 4 | Cricket |
| Abgeschnittener Bildschirm | 4/5 (80 %) | 100 % | 1, 2, 3 | Cricket |
| Fehlende Spielerbeschriftung und MPR | 4/5 (80 %) | 100 % | 1, 3, 4 | Cricket |
| Cricket-Rangliste | 0 Übernahmen | undefiniert | – | unbekannt |
| Fremdes Format | 0 Übernahmen | undefiniert | – | unbekannt |
| Erkennbarer Zwischenstand | 0 Übernahmen | undefiniert | – | unbekannt |

Die X01-Bildfälle erreichen weiterhin die dokumentierten Werte. Die Stichprobe enthält ein Herstelleroriginal pro Anzeigeformat und daraus erzeugte Varianten. Die Ergebnisse erlauben Aussagen über diese reproduzierbaren Fälle.
