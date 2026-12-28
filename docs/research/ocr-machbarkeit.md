# OCR-Machbarkeit für Dart Progress

Stand 28.12.2026 · Recherche zu [OCR-Machbarkeit anhand konkreter Automatenbilder untersuchen](https://github.com/TobioBobi/dart-progress/issues/10)

## Ergebnis

Für den ersten MVP-Schritt sind die HB10-Erfolgsstatistiken für 301 Double In und Cricket (25 Runden) die bestbelegten Kandidaten. RapidOCR (PP-OCRv4, offline über ONNX Runtime) erkannte auf den vier Bildschirmabbildungen des Herstellerhandbuchs mit positions- und typbasierter Auswertung 26 von 26 ausgewählten sichtbaren Werten korrekt einschließlich Spielerzuordnung. Die Trefferquote lag auch bei künstlich verzerrten und anhand bekannter Eckpunkte entzerrten Bildern bei 26/26. Bei künstlich verdunkelten und unscharfen Bildern blieben 13/26 Werte erkennbar. Alle übernommenen Werte in diesen Testfällen waren korrekt. Das ist eine erste Machbarkeitsaussage auf zwei dargestellten Partien, ohne unabhängige Validierungsstichprobe.

Die HB8-/HB9-Handbücher belegen ein grundsätzlich anderes Anzeigeformat, das einzelne Kennzahlen über Siebensegmentanzeigen nacheinander präsentiert. Ein geometrischer Decoder erkennt ausgewählte Kennzahlencodes in den Handbuchdiagrammen. Für Cyberdine und Radikal liegen nach der Suche ebenfalls keine ausreichend lesbaren, eindeutig einer abgeschlossenen einzelnen Partie zuordenbaren Statistikbilder vor. Für diese Automaten lässt sich die Zielquote noch nicht bewerten.

Die Entscheidung über die MVP-Unterstützung erfolgt gemeinsam im Folgeticket [OCR-Testergebnisse bewerten und MVP-Anzeigeformate auswählen](https://github.com/TobioBobi/dart-progress/issues/11). Eine echte Handyfoto-Stichprobe bleibt gemäß [Automaten auswählen und OCR-Machbarkeit nachweisen](https://github.com/TobioBobi/dart-progress/issues/4) Voraussetzung für die spätere Validierung der vorläufigen Auswahl.

## Testmaterial und Sollwerte

Die Bilder stammen aus Handbüchern der Hersteller, die Fachhändler öffentlich bereitstellen. Die Quelldateien bleiben bei ihren Herausgebern. Die hier gespeicherten Skripte und Koordinaten ermöglichen die Reproduktion aus diesen PDFs.

| Automat | Quelle | Untersuchtes Anzeigeformat |
|---|---|---|
| LÖWEN HB10 | [Technische Anleitung, 03/2022, S. 29](https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf#page=29) und [S. 30](https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf#page=30) | Je eine Statistikansicht und Ranglistenansicht in X01 und Cricket. Vier Bildausschnitte. |
| LÖWEN HB8 | [Technische Anleitung, 05/2019, S. 35–36](https://www.kickerkult.de/media/78/40/d5/1707734756/784163f58a40f3a8a88b237e834add2a.pdf#page=35) | Siebensegmentcodes aus der X01- und Cricket-Erfolgsstatistiktabelle. |
| LÖWEN HB9 | [Technische Anleitung, 06/2016, S. 34–35](https://www.dartprofi.at/media/products/TA155807_6_HB9_aus.pdf#page=34) | Siebensegmentcodes aus der X01- und Cricket-Erfolgsstatistiktabelle. |
| Cyberdine | [Dart Tournament, S. 16](https://www.dartprofi.at/media/products/4190000017%20Cyberdine%20manual_en.pdf#page=16) und [deutsche Anleitung, S. 36](https://wirsindspiele.de/media/products/Cyberdine%20Ligadart_4190000017_de_saxxot.pdf#page=36) | Schaubild der Anzeige und Dokumentation der Statistikfunktion; keine geeigneten tatsächlichen Spielerstatistikwerte. |
| Radikal | [GAELCO-Radikal-Handbuch, S. 36](https://media.recreativas.org/manuales/201810/radikal-darts-pf25-gaelco-manual.pdf#page=36) und [offizielle Anleitung für Spieler](https://www.radikaldarts.com/en/tutoriales/) | Turnierranglisten und aggregierte Ratings; keine geeignete Abbildung einer abschließenden Spielerstatistik zu einer einzelnen Partie. |

Die Suche umfasste außerdem Herstellerinformationen, Händlerabbildungen und Suchbegriffe für Statistikbilder nach Spielende, PPD und MPR. Die ältere HB10-Ausgabe 03/2022 konnte vollständig heruntergeladen werden. Die spätere offizielle [Ausgabe 10/2022](https://obs-ledevops-storage.obs.otc.t-systems.com/marketing/Produktwebseite/Benutzerhandbuch_V2.pdf#page=31) bestätigt den Ablauf, aber der direkte PDF-Abruf lieferte HTTP 403. Herstellerbilder und Firmwarestände können sich unterscheiden.

### HB10

Manuelle Sichtung der Originalseiten bei 180 dpi. Die nachfolgenden Sollwerte wurden vor der OCR-Auswertung erfasst. Der Test zählt 26 fachlich relevante Werte (Modus, Rundenzahl, Rang je Spieler, Kennzahlen und Restpunkte) sowie neun zusätzliche Spielerbeschriftungen zur Zuordnungsprüfung. Die Beschriftungen zählen nur als Voraussetzung der zugehörigen Kennzahlen, damit ihre Erkennung die fachliche Quote nicht künstlich erhöht.

| Bild | Sichtbare Sollwerte | Anzahl |
|---|---|---:|
| X01 Rangliste, S. 29 oben | 301 Double In; Runde 3; Plätze 1–4 für Spieler 4, 2, 1, 3 | 6 |
| X01 Statistik, S. 29 unten | 301 Double In; Runde 3; Spieler 4 PPD 37,6 und AVG 100,3; Restpunkte Spieler 1: 100, 2: 98, 3: 119, 4: 0 | 8 |
| Cricket Rangliste, S. 30 oben | Cricket (25 Runden); Runde 3/25; Plätze 1–4 für Spieler 4, 2, 1, 3 | 6 |
| Cricket Statistik, S. 30 unten | Cricket (25 Runden); Runde 3/25; MPR Spieler 1: 3,00, 2: 5,33, 3: 4,33, 4: 7,00 | 6 |

Weitere Bildinformation, um deren mögliche Relevanz das Datenmodellticket entscheiden kann:

- X01-Statistik: letzte Runde des angezeigten Spielers mit T20 = 60, T12 = 36, drittem Pfeilsymbol ohne Punktzahl, Rundensumme 96; zentral 0 (doppelt zum Restpunktwert). Die Rundenanzeige gibt nicht die Zahl tatsächlich geworfener Darts an.
- Cricket-Statistik: farbige belegte Segmente je Spieler, letzte Wurfanzeigen T18 = 54, T17 = 51, D20 = 40, Spieler 4 hervorgehoben. Die farbigen Felder allein bilden nicht alle erzielten Treffer einer Partie ab. Der Bedeutung der Hervorhebung wird kein automatischer Sieg unterstellt.
- Die Ranglisten verdecken jeweils andere Spielinformationen. Dort werden keine teilweise überdeckten Werte übernommen. Gezeigte Rangfolge und sichtbare Kennzahl werden bei den Tests aus verschiedenen Bildschirmbildern ausgewertet.

Das Handbuch beschreibt für X01 einen automatischen Wechsel des angezeigten Spielers alle zwei Sekunden, die Erfolgsstatistik bleibt zehn Minuten zugänglich. Deshalb sollte ein einziges Foto für die Kennzahlen den persönlichen X01-Detailbildschirm während der richtigen Anzeige aufnehmen. Cricket zeigt die MPR der vier Spieler gleichzeitig. Die Ranglisten liefern die Platzierungen, verdecken jedoch die entscheidenden Leistungskennzahlen. Für das vereinbarte Ein-Foto-Verfahren sind die beiden Statistikansichten besonders relevant. Die Platzierung beziehungsweise Sieg/Niederlage muss soweit nicht eindeutig aus der fotografierten Statistik ableitbar durch den Nutzer ergänzt werden.

Der Hersteller erläutert PPD als Punkte pro Dart, nennt AVG im Handbuch sprachlich Punkte pro Spiel. Die Beispielwerte 37,6 PPD und 100,3 AVG sind kein ausreichend belastbarer Beleg einer konkreten AVG-Berechnungsregel. AVG daher zunächst als dargestellten Zahlenwert mit Herkunft erhalten und die Semantik separat verifizieren. Für Cricket zählen Treffer auf bereits von allen Spielern geschlossene Segmente laut Handbuch nicht zur MPR. Quellen: [HB10 S. 29](https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf#page=29), [HB10 S. 30](https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf#page=30).

## HB10-Versuchsaufbau

Vier jeweils 818 × 461 Pixel große Ausschnitte der gerenderten Herstellerseiten wurden ohne Training neuer Modelle geprüft. Das Labor nimmt bereits zugeschnittene Bildschirmbilder und ein vorab bekanntes Anzeigeformat an. Rechteckige Annotationsregionen, Typen und die exakten Sollwerte sind im [Benchmarkskript](ocr/hb10_benchmark.py) hinterlegt.

- Standard-OCR A: Windows.Media.Ocr auf Bildschirmbild, Sprache de-DE, mit Wortpositionen.
- Standard-OCR B: RapidOCR 1.4.4 mit PP-OCRv4-Erkennungsmodell, Textdetektion, Ausrichtung, Textpositionen und Konfidenzen. ONNX Runtime verarbeitet die Bilder lokal auf der CPU.
- Layoutspezifische Alternative für beide Engines: Die gleiche Annotationsregion wird vorher ausgeschnitten, in Graustufen konvertiert, kontrastgestreckt, invertiert und dreifach vergrößert. Die Schnitte werden je Feld separat erkannt. RapidOCR nutzt hier sein Erkennungsmodell ohne Textdetektion.
- Layoutparser: OCR-Ausgaben werden positionsbezogen den Feldern zugeordnet. Muster für SPIELER und Nummer, Rang, Spielmodus, Runde, Dezimalzahl und Ganzzahl erlauben nur die erwartete Syntax. Für jeden PPD-, AVG-, MPR- oder Restpunktwert muss außerdem die passende Spielerbeschriftung erkannt sein. Das Ergebnis enthält tatsächlich gelesene Spielerkennung und Wert. Sollwerte fließen nur in den Vergleich ein.
- Konfidenzvariante: zusätzlich mindestens 0,90 für alle verwendeten RapidOCR-Ausgaben eines Felds (auch die zugehörige Spielerbeschriftung). Dieser Schwellenwert ist eine erprobte Einstellung und noch keine kalibrierte Fehlerwahrscheinlichkeit.

Jede Methode erhielt die vier identischen Originale und zwei Varianten pro Original. Dunkel/unscharf simuliert geringere Auflösung (530 × 299 Pixel), Helligkeit 50 %, Gauß-Weichzeichnung Radius 0,8 und Rückskalierung. Die Perspektivvariante verformt das Bild per Homographie und entzerrt es mit den bekannten ursprünglichen Ecken. Sie isoliert Resampling-Verluste durch eine korrekte Entzerrung; automatische Eckenerkennung wurde nicht untersucht.

Erkennungsquote = korrekt erkannte und zugeordnete Werte geteilt durch alle sichtbaren ausgewählten Sollwerte. Korrektheit der übernommenen Werte = korrekt erkannte und zugeordnete Werte geteilt durch tatsächlich übernommene Werte. Fehlende Werte zählen als nicht erkannt, falsche Werte als Fehler der Übernahme. Bei null übernommenen Werten ist die Korrektheit nicht definiert. Verglichen wird auch die vom OCR-Parser gelesene Spielerkennung.

## Messergebnisse HB10

Gezählt werden die 26 fachlichen Felder, unabhängig von den neun Hilfsbeschriftungen. Jede Zelle enthält korrekt erkannt / sichtbar. Für jede Methode und Bedingung waren alle übernommenen Werte korrekt (100 %, sofern mindestens ein Wert übernommen wurde). Alle Abweichungen sind fehlende Felder; die Fehlübernahmezahl war jeweils 0. Die genaue Feld-, Ausfall- und Konfidenzliste steht in [hb10-fields.csv](ocr/hb10-fields.csv), der vollständige Vergleich in [hb10-metrics.csv](ocr/hb10-metrics.csv).

| Methode | Original | Dunkel/unscharf | Verzerrt, entzerrt |
|---|---:|---:|---:|
| Windows OCR ganzes Bild | 16/26 (61,5 %) | 5/26 (19,2 %) | 14/26 (53,8 %) |
| Windows OCR Feldausschnitte | 25/26 (96,2 %) | 6/26 (23,1 %) | 19/26 (73,1 %) |
| RapidOCR ganzes Bild | 26/26 (100 %) | 13/26 (50,0 %) | 26/26 (100 %) |
| RapidOCR ganzes Bild, ≥ 0,90 | 26/26 (100 %) | 12/26 (46,2 %) | 26/26 (100 %) |
| RapidOCR Feldausschnitte | 19/26 (73,1 %) | 12/26 (46,2 %) | 20/26 (76,9 %) |
| RapidOCR Feldausschnitte, ≥ 0,90 | 13/26 (50,0 %) | 9/26 (34,6 %) | 15/26 (57,7 %) |

Gesonderte Ergebnisse für die beiden Spiele und jeweils beide Anzeigeformate (RapidOCR ganzes Bild, ≥ 0,90):

| Anzeigeformat | Original | Dunkel/unscharf | Verzerrt, entzerrt |
|---|---:|---:|---:|
| HB10 X01 Rangliste | 6/6 | 3/6 | 6/6 |
| HB10 X01 Statistik | 8/8 | 3/8 | 8/8 |
| HB10 Cricket Rangliste | 6/6 | 2/6 | 6/6 |
| HB10 Cricket Statistik | 6/6 | 4/6 | 6/6 |

In allen Varianten blieben die sechs eigentlichen PPD-, AVG- und MPR-Zahlen mitsamt Spielerzuordnung bei RapidOCR ganzes Bild (auch mit Schwelle 0,90) korrekt. Die sechs Kennzahlen stammen aus zwei Beispielpartien. Bei der dunklen Variante scheiterten insbesondere kleinere Spielerbeschriftungen und Rundenzahlen. Einige Fehlerbeispiele der nicht übernommenen Rohdaten:

- X01 Spieler 3 als `PIELER3`; Restpunkte 119 wurden korrekt gelesen, mangels Namenszuordnung aber verworfen.
- Cricket-Kopfzeile als `Cricket （25 Rumden）`; Rundenzahl teilweise als `Euumc! 3/25`. Beides wird dem Nutzer zur Ergänzung überlassen.
- Windows OCR erkannte im Original eine Reihe der Rangnummern nicht (` . SPIELER 4`, ` . SPIELER 2`), ferner den kleinen Restpunktwert 0 und die vierte Cricket-Spielerbeschriftung. Die Feldvorverarbeitung half bei der Rangfolge, blieb aber für den kleinen Restpunktwert erfolglos.

RapidOCR erkennt die ausgewählten Leistungswerte auf dieser Pilotbasis gut. Die positionsbasierte Zuordnung ist an das konkrete HB10-Layout gebunden. Die strikte Annahmelogik verhindert in diesen Fällen, dass falsch gelesene Beschriftungen zu den falschen Spielern durchgereicht werden. Sie kann plausible falsch erkannte Zahlen und zufällig gültige falsche Spielerkennungen nicht grundsätzlich ausschließen. Deshalb bleibt die verpflichtende Kontrolle und Korrektur vor dem Speichern relevant.

## HB8/HB9 und weitere Automaten

### HB8 und HB9

Beide Anleitungen beschreiben den Ablauf gleich. Nach Ende der Partie wird die Statistik mit der Optionen-Taste aktiviert. Die Kennzahlencodes erscheinen für je sechs Sekunden, die Statistik ist insgesamt zwei Minuten lang verfügbar. X01 bietet unter anderem PPD, den PPR der ersten drei Runden, Gewinn und Anzahl geworfener Darts. Cricket bietet MPR, Gewinn und Trefferereignisse. Damit zeigt ein einzelnes Foto normalerweise nur eine aktuelle Kennzahl für die Spieler, und PPR ist semantisch nicht automatisch mit AVG oder einem allgemeinen Dreidartdurchschnitt vergleichbar. [HB8 S. 35–36](https://www.kickerkult.de/media/78/40/d5/1707734756/784163f58a40f3a8a88b237e834add2a.pdf#page=35), [HB9 S. 34–35](https://www.dartprofi.at/media/products/TA155807_6_HB9_aus.pdf#page=34).

Die Handbuchillustrationen wurden als ergänzende Zeichenprobe verwendet. Getestet wurden pro Modell neun abgebildete X01-Kennzahlencodes (PPd, PPr, 6do–9do, 10d–12d) und der Cricket-MPR-Code. Der kleine [Siebensegment-Versuch](ocr/hb8_hb9_segment_codes.py) tastet sieben feste geometrische Positionen je Zeichenzelle ab und vergleicht die binären Segmentmuster mit Zeichenmasken. Er vergleicht denselben Ausschnitt separat mit RapidOCR im Erkennungsmodus. Die MPR-Sonderform wurde anhand der Handbuchdarstellung als Muster aufgenommen. Daraus ergeben sich folgende reine Diagramm-Ergebnisse:

| Modell und Spielart | RapidOCR, exakte Codeübereinstimmung | Siebensegmentdecoder |
|---|---:|---:|
| HB8 X01 | 6/9 | 9/9 |
| HB8 Cricket | 0/1 | 1/1 |
| HB9 X01 | 6/9 | 9/9 |
| HB9 Cricket | 0/1 | 1/1 |

RapidOCR las z. B. `7d6` statt `7do`, `L0d` statt `10d`, `118` statt `11d` und `nnr` statt des speziellen MPR-Codes. Auch nach naheliegender Gleichsetzung dieses letzten Codes bleiben drei X01-Zeichenfehler. Alle Ergebnisse stehen in [hb8-hb9-segment-codes.csv](ocr/hb8-hb9-segment-codes.csv).

Diese Prüfung verwendet gedruckte identische Diagrammformen zur Maskenentwicklung und zur Messung, keine unabhängigen LED-Fotos. Es gibt keine Messung real angezeigter numerischer Statistikwerte oder Spielerzuordnungen. Eine segmentbasierte Auswertung mit OpenCV, Helligkeitsschwellen, registrierten Anzeigen und Segmentmustern ist hier das naheliegende Verfahren. Die sequentielle Anzeige und die Anforderung eines einzigen Fotos begrenzen die erfassbare Datenmenge. Eine MVP-Freigabe für HB8/HB9 lässt sich aus dieser Probe nicht ableiten.

### Cyberdine

Die Anleitung belegt eine konfigurierbare Statistik nach Spielende mit einer Anzeigedauer von etwa zwei Minuten. Das Anzeigediagramm zeigt getrennte Punktedisplays für Spieler 1–8 und ein zentrales Anzeigefeld für Zusatzinformation. Die gefundene Abbildung stellt den Anzeigeaufbau dar, nicht die tatsächlichen X01- oder Cricket-Abschlusswerte. Deshalb fehlen Sollwerte für einen echten OCR-Versuch. Zuerst wird je Spielart mindestens ein vollständiges Statistikfoto benötigt. Ein segment- beziehungsweise layoutspezifisches Verfahren erscheint ähnlich wie beim HB8/HB9 sinnvoll; die konkreten Regeln bleiben offen. Quellen: [Anzeigediagramm](https://www.dartprofi.at/media/products/4190000017%20Cyberdine%20manual_en.pdf#page=16), [Statistikfunktion](https://wirsindspiele.de/media/products/Cyberdine%20Ligadart_4190000017_de_saxxot.pdf#page=36).

### Radikal

Radikal dokumentiert PPD für X01 und MPR für Cricket. Seine offiziellen Ratings basieren auf mindestens 25 entsprechenden Wettbewerbspartien. Die gefundenen Handbuchtabellen beziehen sich auf Turnierranglisten mit mehreren Partien. Diese aggregierten Werte gehören nicht automatisch zu einer einzelnen Partie und eignen sich daher nicht als Sollwerte für Dart Progress. Für beide Spielvarianten fehlt ein ausreichend lesbares und datierbares Bild einer einzelnen abgeschlossenen Partie am Automaten. Quellen: [Spieleranleitung](https://www.radikaldarts.com/en/tutoriales/), [Herstellerhandbuch S. 36](https://media.recreativas.org/manuales/201810/radikal-darts-pf25-gaelco-manual.pdf#page=36).

## Bibliotheken und technische Eignung

| Verfahren | Lizenz/Kosten | Android-Eignung und Wartung | Ergebnis |
|---|---|---|---|
| RapidOCR / PP-OCR / ONNX Runtime | RapidOCR Apache-2.0, kostenlose lokale Inferenz; Modellattribution separat berücksichtigen. | Python ist nur das Versuchssystem. Der Hersteller des OCR-Projekts bietet Android-/ONNX-Beispiele. Die Kombination aus ONNX Runtime und OpenCV mit JVM-/Native-Integration erfordert mehr Integration und Modellpflege; ein Android-Test der genauen Modellversion steht aus. | Bester Pilotstand im HB10-Test. |
| Tesseract | Apache-2.0, Leptonica BSD-2-Clause, weitere Abhängigkeiten prüfen. | Offline und über Tesseract4Android ab API 21 nutzbar. Training-Dateien müssen gebündelt werden. Ein möglicher zweiter offener OCR-Kandidat, hier nicht gemessen. | Kein Messergebnis. |
| Google ML Kit Text Recognition v2 | Kostenloses mobiles SDK, proprietäre SDK-Nutzungsbedingungen, keine Open-Source-Lizenz. | Gebündeltes Modell sofort offline verfügbar, alternativ Modell-Download via Google Play Services. Modellinput und Resultate bleiben auf dem Gerät; SDK-Metriken werden laut Anbieter verarbeitet. Geringerer Integrationsaufwand, Android und iOS. | Auf Android zu erproben, hier nicht gemessen. |
| OpenCV / Segmentdecoder | OpenCV ab 4.5 Apache-2.0, kostenlose Bibliothek. | Android-AAR und SDK verfügbar; Segmenterkennung und Layoutregistrierung brauchen pro Anzeigeformat gepflegte Regeln. | Diagrammprobe HB8/HB9 positiv. |
| Windows.Media.Ocr | Bestandteil von Windows, keine zusätzliche OCR-Lizenz gekauft. | Windows-spezifische Runtime, geeignet als Vergleichsreferenz. | Unter RapidOCR in diesem Versuch. |

Offizielle Dokumentation und Lizenzquellen:

- [RapidOCR README und Modellherkunft](https://github.com/RapidAI/RapidOCR/blob/main/README.md), [RapidOCR Lizenz](https://github.com/RapidAI/RapidOCR/blob/main/LICENSE), [Modelllizenzen](https://github.com/RapidAI/RapidOCR/blob/main/python/MODEL_LICENSES.md), [RapidOcrAndroidOnnx](https://github.com/RapidAI/RapidOcrAndroidOnnx), [PaddleOCR Android-Beispiel](https://github.com/PaddlePaddle/PaddleOCR/blob/main/docs/version3.x/inference_deployment/cross_platform/android_deployment.en.md).
- [Tesseract Lizenz und Beschreibung](https://github.com/tesseract-ocr/tesseract), [Tesseract4Android Anleitung](https://github.com/adaptech-cz/Tesseract4Android).
- [ML Kit Übersicht](https://developers.google.com/ml-kit/guides), [Android Texterkennung](https://developers.google.com/ml-kit/vision/text-recognition/v2/android), [Nutzungsbedingungen und Datenschutz](https://developers.google.com/ml-kit/terms).
- [OpenCV Lizenz](https://opencv.org/LICENSE/), [Android-Integrationsoptionen](https://opencv.org/opencv4android-usage-models/).

Die geprüfte RapidOCR-Version bündelt die PP-OCRv4-Detektions- und Erkennungsmodelle sowie ein v2.0-Ausrichtungsmodell. Die aktuell dokumentierte PaddleOCR-Android-Integration verwendet ein neueres PP-OCRv6-Modell. Die Ergebnisse von hier sind deshalb nicht direkt auf dieses SDK übertragbar. Bei Auswahl des Android-Frameworks sind zusätzlich die exakten inkludierten Modelle und deren Lizenzhinweise, Installationsgröße, Laufzeit auf Zielgeräten, Datenschutz und Offlinefähigkeit zu verifizieren. Für eine belastbare Entscheidung können RapidOCR und gebündeltes ML Kit auf identischen Handyfotos gegeneinander geprüft werden, unter der Voraussetzung, dass die proprietären ML-Kit-Nutzungsbedingungen für dieses Projekt akzeptabel sind.

## Empfehlung für die nächste Entscheidung

- Vorläufig HB10 X01-Statistik (301 Double In) und HB10 Cricket-Statistik (25 Runden) als erste Kandidaten auswählen. Die Ranglisten sind separat erkennbare, aber für eine Leistungsstatistik wenig ergiebige Anzeigeformate. Weitere X01- und Cricket-Varianten erst nach Prüfung tatsächlicher Bilder aufnehmen.
- Die Statistikaufnahme für X01 muss den gewünschten Spieler während des Anzeigewechsels treffen, die Cricket-Statistik erlaubt die anschließende Spielerauswahl. Fehlende Spielvariante, Runde, Platzierung oder andere relevante Kennzahlen werden manuell ergänzt. Unbekannte Werte bleiben fehlend.
- Erkennung und Layoutparser trennen. Aus einer Aufnahme zuerst ein korrekt ausgerichtetes Bildschirmbild sowie das konkrete Anzeigeformat bestimmen. Dann Texte und Werte erfassen, Spielerzuordnung überprüfen und unsichere Werte verwerfen. Ein freier numerischer Textparser darf keine Werte ohne belastbares Anzeigeformat und Zuordnung übernehmen.
- HB8, HB9 und Cyberdine als spätere Kandidaten für segmentbasierte Erfassung anhand authentischer Bilder behandeln. Einzelne sequenziell angezeigte Kennzahlen können für den MVP auch manuell erfasst werden. Radikal erst nach Vorliegen eines geeigneten Partiestatistikbildes erneut bewerten.

Die spätere Validierungsstichprobe sollte verschiedene echte Partien, Spieleranzahlen, anonyme und gegebenenfalls benannte Spieler, 301/501 und Cricket-Varianten, unterschiedliche Abstände, Winkel, Licht, Spiegelungen, Bewegungsunschärfe sowie unterschiedliche Handys und Softwarestände enthalten. Auch Nicht-Statistikbilder und Zwischenstände sind als negative Beispiele notwendig. Die Erkennungsquote und Korrektheit je Anzeigeformat sind auf dieser neuen, nicht zur Parserentwicklung verwendeten Stichprobe separat zu messen, einschließlich der Erkennung des richtigen Spielers und des vollständigen Fotos. Bei wenigen Fällen ist auch 100 % beobachtete Korrektheit keine Garantie.

## Reproduktion

Auf Windows getestet mit Python 3.12.14, Poppler 26.11.0, Windows Build 26300 und Sprache de-DE. Voraussetzung für den Windows-Vergleich ist ein verfügbares Windows-OCR-Sprachpaket. In der Sandbox benötigte Windows Runtime für den Zugriff auf die Bilddateien einen erneuten Lauf außerhalb der Sandbox. Die OCR-Rohdaten bleiben lokal generierbar, die Feldresultate werden als CSV bereitgestellt.

Aus dem Repository-Stamm ausführen. Die temporären PDFs/Bilder und die Testumgebung werden im Ordner `.ocr-lab` gehalten:

```powershell
New-Item -ItemType Directory -Force .ocr-lab | Out-Null
Invoke-WebRequest 'https://automatenwagner.de/mediafiles/Sonstiges/Anleitung%20HB10.pdf' -OutFile .ocr-lab/hb10.pdf
Invoke-WebRequest 'https://www.kickerkult.de/media/78/40/d5/1707734756/784163f58a40f3a8a88b237e834add2a.pdf' -OutFile .ocr-lab/hb8.pdf
Invoke-WebRequest 'https://www.dartprofi.at/media/products/TA155807_6_HB9_aus.pdf' -OutFile .ocr-lab/hb9.pdf
pdftoppm -f 29 -l 30 -r 180 -png .ocr-lab/hb10.pdf .ocr-lab/hb10-page
pdftoppm -f 35 -l 36 -r 120 -png .ocr-lab/hb8.pdf .ocr-lab/hb8-page
pdftoppm -f 34 -l 35 -r 120 -png .ocr-lab/hb9.pdf .ocr-lab/hb9-page
python -m venv .ocr-lab/venv
.ocr-lab/venv/Scripts/python -m pip install rapidocr_onnxruntime==1.4.4 onnxruntime==1.32.0 opencv-python==5.1.0.95 numpy==2.5.5 Pillow==13.0.0
.ocr-lab/venv/Scripts/python docs/research/ocr/hb10_benchmark.py .ocr-lab
.ocr-lab/venv/Scripts/python docs/research/ocr/hb8_hb9_segment_codes.py .ocr-lab
```

SHA-256 der verwendeten Quellen:

| PDF | SHA-256 |
|---|---|
| HB10 | 6BCF32B8E34246A34151968933107D90EE9E27C9AF9D653CB134A7D4BD585CF9 |
| HB8 | 8802AB6B9C0F62B13650EA305000A2345002D791327DEC8D3F090C8DD50D2620 |
| HB9 | 391E3D5341CE31DDE9CFA0FEB9327964D0BD6C3D8403F1D3274C9F7DB56C40C7 |
| Cyberdine (Englisch) | 2554C3F58DA3CE2FE859BC1BD3D2A91ABAB5CAC6589E57506E3527805E8DB91B |
| Radikal | E15E9D9EA4FCF09995621E09F9750659481617B7DFAA903B7E7E116DF2FBEA1D |

Modell-SHA-256 (in RapidOCR 1.4.4 enthalten):

| Modell | SHA-256 |
|---|---|
| ch_PP-OCRv4_det_infer.onnx | D2A7720D45A54257208B1E13E36A8479894CB74155A5EFE29462512D42F49DA9 |
| ch_PP-OCRv4_rec_infer.onnx | 48FC40F24F6D2A207A2B1091D3437EB3CC3EB6B676DC3EF9C37384005483683B |
| ch_ppocr_mobile_v2.0_cls_infer.onnx | E47ACEDF663230F8863FF1AB0E64DD2D82B838FCEB5957146DAB185A89D6215C |

Die vorbereiteten Ausschnitte und die Sollwerte können bei unveränderten PDFs mit den im Benchmarkskript hinterlegten Pixelkoordinaten reproduziert werden. Die Dateien `fields.csv`, `rapid-raw.json`, `win-raw.json` und `segment-codes.csv` werden im Arbeitsordner generiert. Mit `--reuse` kann der HB10-Parser erneut auf den gespeicherten Rohdaten ausgeführt werden, ohne die OCR wiederholen zu müssen.
