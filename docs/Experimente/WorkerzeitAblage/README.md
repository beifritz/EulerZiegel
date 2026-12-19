# Workerzeit mit GUI-Modell und SQLite

## Ziel

Vollständig berechnete Teilstücke früher abliefern und nur bestätigte
Teilstücke bei der Wiederaufnahme überspringen. Das Experiment prüft
beide Brute-Force-Wege. Es ändert keine Dateien im Produktivcode.

## Voraussetzungen

Mac mit Swift 6, Python 3 und Git. Aus dem Projektverzeichnis ausführen.
Das Skript baut ein optimiertes separates Modul. In einer temporären Kopie
von EulerCore.swift wird der normale Einstieg in fixedBatches umbenannt.
Takt.swift stellt unter dem Originalnamen die Versuchsvariante bereit.
Für die Kontrolle und andere Verfahren ruft sie den normalen Einstieg auf.
ScanViewModel, StoreViewModel, StoredSearch, StoredCheck und SQLiteStore
werden aus den Projektquellen kompiliert. Es wird kein App-Fenster geöffnet.
Jeder Prozess verwendet eine neue temporäre Datenbank oder keine Ablage.

```sh
wd=$(mktemp -d)
bash docs/Experimente/WorkerzeitAblage/build.sh "$wd"
TICK_MS=20 "$wd/versuch"
python3 docs/Experimente/WorkerzeitAblage/messen.py "$wd/versuch"
```

## Vorgehen

1. Ein Timer erhöht eine gemeinsame Generation. Jeder Task prüft sie nach
   einer abgeschlossenen Kante. Er gibt bei einem Wechsel oder am Ende
   ein zusammenhängendes Stück zurück. Der nächste Task für denselben
   Auftrag startet erst nach erfolgreicher Übernahme. Damit warten höchstens
   so viele Ergebnisse wie Worker. Die spätere Tabellenaktualisierung und
   die gespeicherten Zeilen haben einen eigenen Speicherbedarf.
2. Die Übernahme addiert Treffer und Zähler des Teilstücks genau einmal.
   Der Fortschritt wird bei der Übergabe auf den Originalauftrag bezogen.
   Erst das letzte Stück schließt ihn ab. Seine Paketzeit summiert die
   Rechenzeiten der Teile. Das Signal hält keine einzelne Kante an.
3. Im Test mit 20 ms Takt läuft zunächst ein kurzer Auftrag mit zwei
   Treffern, dann a = 500.000.001 auf einem Worker. Nach 60 ms Wartezeit
   ruft das GUI-Modell Stop auf. Status, fehlende Kante, bestätigte Treffer
   und Ergebnis nach Wiederaufnahme werden mit der normalen Suche verglichen.
4. Ein SQLite-Trigger verwirft den zweiten Schreibversuch. Prüfen, dass
   der Lauf als fehlgeschlagen endet und nur die erste bestätigte Lieferung
   gemeldet wurde. Trigger entfernen und die Lücke nachrechnen.
5. Einen gespeicherten Gauß-Bereich mit Brute Force prüfen. Die erste Prüfung
   beim ersten Teilstück abbrechen. Der ganze Bereich muss offen bleiben.
   Beim zweiten Versuch den Empfänger je Teil um 25 ms verzögern. Erst bei
   30.000 vollständig gerechneten Kanten genau eine Übereinstimmung erwarten.
6. In der Messreihe je Variante feste Pakete, Takt, Takt, feste Pakete
   in eigenen Prozessen ausführen. Gleiche vollständige Trefferlisten über
   alle Prozesse, lückenlose Ablage und 21 abgeschlossene Originalpakete
   prüfen. Auswahl 1–100.037, Paketgröße 5.000, letztes Paket 37 Kanten.
   Die 100 ms sind ein Stresstest für die Übergabe, keine Zielvorgabe.

## Messgrößen

- Gesamtzeit vom Start bis zum Abschluss im Scan-Modell inklusive
  Tabellenübernahme und gegebenenfalls Neuladen der Ablage.
- Erste Zeile im Modell der sichtbaren Tabelle, alle 5 ms abgefragt.
  Das ist keine Messung des tatsächlichen Renderns in SwiftUI.
- Wartezeit von der Fertigstellung eines Teilstücks bis zum Beginn der
  Übernahme im Task-Group-Empfänger. Nur im Taktversuch instrumentiert.
- Maximaler residenter Speicher des gesamten Prozesses über getrusage.
  Die Messlisten selbst wachsen im Versuch mit der Zahl der Lieferungen.

## Ergebnisse vom 19.12.2026

MacBookPro18,1, Swift 6.4.4, optimierter Versuch auf Basis von 0.17.1.
Mittelwerte aus zwei Durchläufen je Zustand, jeweils fest → Takt.
Fest kamen 21 Lieferungen. Warten ist das Mittel der beiden Maxima im Takt.

| Weg | Worker | SQLite | Dauer s | Erste Zeile ms | Lieferungen Takt | Warten ms | RSS MiB |
|---|---:|---|---|---|---:|---:|---|
| Direkt | 4 | aus | 3,476 → 3,490 | 35,7 → 36,1 | 139 | 0,087 | 9,52 → 9,56 |
| Direkt | 4 | an | 3,477 → 3,491 | 35,6 → 34,3 | 139 | 0,446 | 10,99 → 11,07 |
| Direkt | 10 | aus | 2,048 → 2,007 | 202,9 → 101,2 | 134 | 0,976 | 9,68 → 9,68 |
| Direkt | 10 | an | 2,000 → 2,035 | 184,4 → 133,2 | 140 | 7,035 | 11,09 → 11,23 |
| SidePairs | 4 | aus | 1,493 → 1,506 | 22,7 → 23,2 | 71,5 | 0,147 | 10,61 → 9,70 |
| SidePairs | 4 | an | 1,495 → 1,512 | 22,1 → 24,0 | 71,5 | 0,558 | 11,93 → 11,23 |
| SidePairs | 10 | aus | 0,894 → 0,905 | 106,9 → 55,6 | 77 | 0,635 | 11,81 → 9,88 |
| SidePairs | 10 | an | 0,848 → 0,919 | 90,3 → 61,2 | 77,5 | 3,773 | 13,23 → 11,35 |

Alle 32 Läufe lieferten dieselben 65 Treffer. Stop, Schreibfehler und
Teilprüfung bestanden für beide Suchwege. Mit künstlich verlangsamter
Übernahme lagen die höchsten beobachteten Wartezeiten bei rund 60 ms.

## Einordnung

Bei zehn Workern standen erste Zeilen früher im Modell. Bei vier Workern
war das erste feste Paket bereits vor dem ersten Takt fertig. SidePairs
mit zehn Workern und SQLite benötigte im Mittel rund 8,4 % länger.
Die Stichprobe reicht nicht zur Festlegung eines optimalen Takts.

Der Versuch hat zwei wichtige Grenzen. Die feinen Zwischenmeldungen aus
der b-Schleife sind beim Taktversuch deaktiviert. Der normale Vergleich
verwendet außerdem den regulären RangeExecutor mit anderer Pufferung.
Daher lässt sich die Laufzeitdifferenz nicht allein dem Takt zuschreiben.
In SQLite bleibt jedes Teilstück ein eigener Bestandsbereich. Viele kleine
Bereiche können spätere Prüfungen und das Laden der Reihe verteuern.
Vor einer Übernahme diese Kosten und die Fortschrittsanzeige prüfen.
