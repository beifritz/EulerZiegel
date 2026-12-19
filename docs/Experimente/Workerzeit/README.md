# Workerzeit – vollständige Teilbereiche im Takt liefern

## Ziel

Die Zeit bis zur nächsten Datenlieferung verkürzen, ohne bereits vergebene
Aufträge neu aufzuteilen. Die Messung betrachtet den Zeitpunkt der Übergabe
im Speicher. Die Anzeige und das Schreiben in SQLite kommen später.

## Voraussetzungen

Aus dem Projektverzeichnis mit Swift 6 und macOS 15 oder neuer starten.
Der Versuch kompiliert die vorhandenen Core-Quellen mit einem eigenen
Einstiegspunkt, damit er die interne Bereichsfunktion verwenden kann.
Er verändert weder das Xcode-Projekt noch die Datenbank.

```sh
wd=$(mktemp -d)
swiftc -module-cache-path "$wd/cache" -O -whole-module-optimization -swift-version 6 \
  -parse-as-library $(git ls-files 'Sources/Core/*.swift') \
  docs/Experimente/Workerzeit/Workerzeit.swift -o "$wd/workerzeit"
"$wd/workerzeit" --check
"$wd/workerzeit" --small --live
"$wd/workerzeit" --small
"$wd/workerzeit"
```

## Vorgehen

1. Beide Brute-Force-Wege mit Standardfiltern, Abbruchprüfung und
   Tripelzählung vorbereiten. Vier Tasks erhalten je ein festes Intervall.
   Der Kontrolllauf ruft die Bereichsfunktion einmal je Intervall auf.
2. Im Taktversuch dieselbe vorbereitete Funktion je a-Kante aufrufen.
   Ein externer Timer erhöht eine gemeinsame Generation. Jeder Task liest
   sie nach jeder abgeschlossenen Kante. Beim Wechsel oder am Bereichsende
   liefert er den zusammenhängenden Teil samt Treffern und Zählern an ein
   gemeinsames Journal. Danach setzt er direkt bei der nächsten Kante fort.
   Die Uhr wird nur zur Messung der Übergabe und des Gesamtlaufs gelesen.
3. Das Signal gilt für alle Worker. Verpasste Takte erzeugen keine nachträglichen
   Leerlieferungen. Eine einzelne teure Kante kann mehrere Takte benötigen.
   Das Intervall ist ein globaler Takt, kein individuelles CPU-Zeitbudget.
4. Ohne Live-Ausgabe feste und getaktete Läufe in der Reihenfolge A–B–B–A
   vergleichen. Mit `--live` je einen Kontroll- und Taktlauf ausgeben.
   Die längste Pause wird je Originalauftrag ab gemeinsamem Start bzw.
   voriger Übergabe bis zur nächsten Übergabe gemessen, einschließlich Rest.

## Prüfung

- `--check` prüft je Suchweg die Auswahl 1, 3–3.500 und 4.500–8.000 mit
  Filterstatistik. Für den Teilstand wird ein Signal erzwungen und jeder
  Task endet nach der ersten Lieferung. Die Wiederaufnahme nutzt
  `Configuration.remaining(after:)`. Zusammen ergaben sich dieselben
  16 Ziegel, Tripelzählungen und Filterstatistiken wie im Kontrolllauf.
  Das simuliert einen Teilstand, keinen Task-Abbruch mitten in einer Kante.
- In allen Messläufen kontrolliert `Coverage` Überschneidungen und Lücken.
  Jede Lieferung muss innerhalb ihres Auftrags liegen und alle enthaltenen
  Ziegel müssen zur Lieferung gehören. Die sortierten Treffer und Zähler
  werden mit dem ersten festen Lauf verglichen.

## Messwerte vom 19.12.2026

MacBookPro18,1, Swift 6.4.4, optimierter Versuch mit Core-Quellen 0.14.0.
Große Auswahl ab 1, 2, 4 und 6 Millionen plus eins mit je 1.200 Kanten.
Kleine Auswahl 1–40.000 mit je 10.000 Kanten. Alle Zeiten in Sekunden.
Die letzte Spalte zeigt jeweils die längste Pause über alle vier Aufträge
und beide getakteten Läufe.

| Suchweg | Takt | Dauer fest | Dauer getaktet | Lieferungen fest → getaktet | Längste Pause getaktet |
|---|---:|---|---|---:|---:|
| Direkt groß | 1 | 20,473 / 20,477 | 20,431 / 20,485 | 4 → 46 | 1,206 |
| SidePairs groß | 1 | 7,363 / 7,376 | 7,355 / 7,366 | 4 → 18 | 1,012 |
| Direkt klein | 0,1 | 0,815 / 0,815 | 0,818 / 0,821 | 4 → 21 | 0,105 |
| SidePairs klein | 0,1 | 0,356 / 0,357 | 0,363 / 0,362 | 4 → 10 | 0,105 |

Der erste Direktlauf der großen Auswahl lieferte fest nach 3,241 s und im
Takt nach 1,002 s. Bei kleinen SidePairs war der erste feste Auftrag schon
nach 0,052 s fertig. Der Takt darf eine reguläre Fertigstellung nie verzögern.
Zwei Messungen je Variante belegen keine allgemeine Leistungsneutralität.

## Grenzen und Übertragung

Die Einzelkantenaufrufe wiederholen Einrichtung und Abschluss der Hooks,
bei SidePairs auch die Tabellenverwaltung. Dieser Versuch umgeht den
produktiven RangeExecutor, den Fortschrittsmelder und die Ablage. Das Journal
behält alle Lieferungen zur Kontrolle. Die Laufzeit mit realer Verarbeitung
der zusätzlichen Lieferungen ist separat zu messen.

Bei Gauß bieten sich fertige Siebblöcke an. Bei Euklid direkt wird der
Graph durchlaufen, bei SidePairs die Liste primitiver Paare. Ein Zwischenstand
dieser Schleifen belegt keinen vollständigen zusammenhängenden a-Bereich.
Dort vorerst nur reguläre Paketabschlüsse verwenden.
