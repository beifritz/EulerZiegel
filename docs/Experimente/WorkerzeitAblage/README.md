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
ScanViewModel, StoreViewModel, StoredCheck und SQLiteStore werden aus den
Projektquellen kompiliert. StoredSearch stammt aus diesem Ordner und
verhält sich ohne `STORE_MS` wie die Projektdatei. Es wird kein App-Fenster geöffnet.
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

## Speicherintervalle mit identischen Teillieferungen

Nach dem Bauen den Versuch mit folgender Option starten.

```sh
TICK_MS=20 "$wd/versuch" --puffer
```

Vier Worker bearbeiten 1–49.970 und 50.101–100.037 in Paketen zu höchstens
5.000 Kanten. Pro Suchweg wird einmal aufgezeichnet. Danach werden dieselben
Lieferungen in Ankunftsreihenfolge in je eine frische temporäre Datenbank
eingespielt. Fenster ab Suchstart in der Reihenfolge sofort, 100, 500,
1.000 ms und zurück. Nur unmittelbar benachbarte Teile innerhalb eines
Fensters werden vor dem Schreiben vereinigt. Jede zusammenhängende Gruppe
erhält ihre eigene Transaktion. Am Ende wird der Rest geschrieben.

Die Intervalle sind simuliert. Die Schreibzeit umfasst Sortieren, Bündeln
und Speichern ohne Wartezeit auf die Suche. Laden umfasst das erneute Öffnen
mit StoredSearch und Einlesen der Abdeckung bei warmem Systemcache.
Prüfen umfasst Planung, Gauß-Suche und Ablage der Prüfergebnisse. Die
Spalte „Puffer“ zeigt die höchste Zahl gemeinsam ausstehender Kanten direkt
vor dem Schreiben. Sie ist kein gemessener Datenverlust. Bei sofortiger
Ablage steht höchstens die aktuelle Lieferung aus.

Messung am 19.12.2026 auf demselben Mac. Zeiten in ms, Mittel aus zwei
Einspielungen je Zustand. Ein einzelner Suchlauf je Weg liefert die Daten.

| Weg | Fenster ms | Bereiche | Puffer in Kanten | Schreiben | Laden | Prüfen |
|---|---:|---:|---:|---:|---:|---:|
| Direkt | sofort | 605 | 3.108 | 63,02 | 1,16 | 37,00 |
| Direkt | 100 | 130 | 14.248 | 7,51 | 0,67 | 9,48 |
| Direkt | 500 | 34 | 40.246 | 2,46 | 0,53 | 8,44 |
| Direkt | 1.000 | 17 | 57.780 | 1,60 | 0,48 | 8,35 |
| SidePairs | sofort | 268 | 5.000 | 20,51 | 0,78 | 15,48 |
| SidePairs | 100 | 62 | 25.354 | 3,87 | 0,62 | 8,50 |
| SidePairs | 500 | 14 | 61.848 | 1,28 | 0,51 | 9,20 |
| SidePairs | 1.000 | 9 | 88.256 | 0,95 | 0,48 | 9,35 |

Alle 16 Datenbanken enthielten dieselben Treffer wie die jeweilige
Aufzeichnung, exakt 99.907 abgedeckte Kanten und keine Überbrückung der
Lücke. Die Summe der ans Schreiben übergebenen Paketzeiten blieb exakt
erhalten. Gauß bestätigte alle gespeicherten Bereiche. Größere Fenster
senkten die Schreibkosten weiter, beschleunigten die Prüfung aber kaum
oder gar nicht. Aus dem kurzen Versuch folgt kein optimaler Produktivwert.

## Pause innerhalb eines Pakets

Ab Version 0.18.0 übergeben `StoredSearch` und `StoredCheck` eine
`RunControl` an `forEachBatch`. Die Versuchsfunktion in Takt.swift nimmt
diese Steuerung entgegen und reicht sie im festen Fall an `fixedBatches`
weiter. Im Taktfall reserviert sie jedes Teilstück einzeln und bestätigt
es nach der Übernahme. Fortsetzungen begonnener Originalpakete haben
Vorrang vor neuen Paketen. Bei Pause wartet ein einzelner Task auf die
Fortsetzung. Eine Pause greift daher nach dem nächsten Takt und nicht
erst am Ende des Originalpakets.

Mit gesetztem `TICK_MS` prüft der Standardaufruf zusätzlich je Suchweg
ein einzelnes Paket 1–50.000 mit einem Worker. Nach der ersten Lieferung
fordert er die Pause an und wartet auf die Bestätigung. Danach erwartet
er 200 ms lang keine weitere Lieferung und eine einzige offene Lücke bis
50.000. Nach Fortsetzung und weiterer Lieferung folgt Stop. Die Lücke
muss kleiner geworden sein. Die Wiederaufnahme muss alle Treffer der
normalen Suche mit festen Paketen liefern.

Messung am 19.12.2026, MacBookPro18,1, Swift 6.4.4, Core 0.18.0, 20 ms Takt:

| Weg | Pause bestätigt nach ms | Bestätigt bis Kante | Treffer |
|---|---:|---:|---:|
| Direkt | 18,6 / 18,7 | 6.208 / 6.176 | 46 |
| SidePairs | 18,2 / 18,7 | 8.569 / 8.616 | 46 |

Zwei Durchläufe. Ohne Takt bestanden die bisherigen Prüfungen ebenfalls.
Pause und Fortsetzen wurden nur im GUI-Modell ohne Fenster geprüft.

## Lange Pakete mit 1 s und 10 s Takt

```sh
LANG_SIZE=40000 python3 -I docs/Experimente/WorkerzeitAblage/lang.py "$wd/versuch"
```

`versuch --lang` scannt 1–400.000 in Paketen zu 40.000 Kanten mit dem
GUI-Modell. Mit Ablage zählt er danach die Bestandsbereiche, misst das
erneute Öffnen mit StoredSearch und prüft alle Bereiche mit Gauß.
lang.py vergleicht vier Varianten in eigenen Prozessen, jeweils hin und
zurück: fest, Einzelkanten ohne Schnitt (Takt 1 h), 1 s und 10 s Takt.
Die Variante „Einzelkanten“ ruft die Suche wie im Taktfall je Kante auf,
liefert aber nur ganze Pakete. Sie trennt die Kosten der Einzelaufrufe
vom Takt. Rohdaten: [lang-2026-12-19.txt](lang-2026-12-19.txt).

Messung am 19.12.2026, MacBookPro18,1 (8 P- und 2 E-Kerne), Swift 6.4.4,
Core 0.18.0, Netzbetrieb. Vor dem Start Load-Average 2,75 und sichtbare
Last durch WindowServer. Mittel aus zwei Läufen, Zeiten in s,
Laden in ms. Bereiche nur mit Ablage.

| Weg | Worker | Takt | Dauer frei | Dauer SQLite | Erste Zeile frei | Lieferungen | Bereiche | Laden | Prüfen |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|
| Direkt | 4 | fest | 67,37 | 67,03 | 1,91 | 10 | 10 | 0,42 | 0,043 |
| Direkt | 4 | Einzelkanten | 67,28 | 67,00 | 1,88 | 10 | 10 | 0,41 | 0,043 |
| Direkt | 4 | 1 s | 67,39 | 67,03 | 1,01 | 212 | 210,5 | 0,62 | 0,037 |
| Direkt | 4 | 10 s | 67,64 | 67,08 | 1,86 | 28 | 28 | 0,40 | 0,037 |
| Direkt | 10 | fest | 40,96 | 41,17 | 2,38 | 10 | 10 | 0,41 | 0,026 |
| Direkt | 10 | Einzelkanten | 40,95 | 41,30 | 2,37 | 10 | 10 | 0,41 | 0,026 |
| Direkt | 10 | 1 s | 41,11 | 41,43 | 2,35 | 212,5 | 215,5 | 0,66 | 0,022 |
| Direkt | 10 | 10 s | 41,53 | 41,34 | 2,35 | 27,5 | 27 | 0,52 | 0,022 |
| SidePairs | 4 | fest | 27,23 | 27,21 | 0,84 | 10 | 10 | 0,40 | 0,043 |
| SidePairs | 4 | Einzelkanten | 27,23 | 27,23 | 0,85 | 10 | 10 | 0,50 | 0,043 |
| SidePairs | 4 | 1 s | 27,22 | 27,23 | 0,85 | 91 | 91 | 0,47 | 0,038 |
| SidePairs | 4 | 10 s | 27,24 | 27,21 | 0,85 | 16 | 16 | 0,41 | 0,039 |
| SidePairs | 10 | fest | 16,31 | 16,51 | 1,04 | 10 | 10 | 0,49 | 0,026 |
| SidePairs | 10 | Einzelkanten | 16,43 | 16,56 | 1,11 | 10 | 10 | 0,41 | 0,027 |
| SidePairs | 10 | 1 s | 16,43 | 16,47 | 1,07 | 94 | 95 | 0,48 | 0,021 |
| SidePairs | 10 | 10 s | 16,54 | 16,45 | 1,14 | 14 | 14 | 0,45 | 0,026 |

Lieferungen und erste Zeile aus den Läufen ohne Ablage. Feste Pakete
zählen im Versuch keine Lieferungen, dort steht die Paketzahl.

### Einordnung

- Alle Varianten liegen je Zustand innerhalb von 1,4 % der Gesamtdauer.
  Weder Einzelkantenaufrufe noch SQLite sind in dieser Größenordnung
  von der Streuung zu trennen.
- Der 1-s-Takt erzeugt 9- bis 22-mal so viele Bestandsbereiche. Laden
  bleibt unter 1 ms, die Gauß-Prüfung unter 50 ms. Mehr Bereiche verteilen
  sich bei der Prüfung eher besser auf die Worker. Die Fragmentierung
  kostet bei 400.000 Kanten also noch nichts Messbares.
- Eine frühere erste Zeile zeigte nur Direkt mit vier Workern bei 1 s Takt
  (1,0 statt 1,9 s). Bei zehn Workern blieb sie bei rund 2,4 s. Vermutung:
  Der Timer läuft auf derselben Prioritätsstufe wie die ausgelasteten
  Worker und meldet sich verspätet. Nicht geprüft.
- Bei SidePairs ist das erste Paket schneller fertig als der erste Takt.
- Für längere Läufe sind Fragmentierung und Prüfkosten erneut zu messen,
  bevor daraus ein Speicherintervall abgeleitet wird.

## Zeitgesteuerter Schreibpuffer

Übernommen am 21.12.2026 als `Sources/Storage/WriteBuffer.swift` (M2 Schritt 2).
Abweichend vom Versuch vereinigt der Puffer nur Teilstücke desselben Pakets.

```sh
"$wd/versuch" --ablage
TICK_MS=1000 STORE_MS=10000 "$wd/versuch" --lang 10 direct db 400000 40000
```

[StoredSearch.swift](StoredSearch.swift) ersetzt im Versuch die Projektdatei.
Mit `STORE_MS` nimmt ein `WriteBuffer` jedes berechnete Teil an und gibt
es sofort an `deliver` weiter. SQLite übernimmt die Teile erst später.
Vor dem Schreiben werden direkt benachbarte Teile vereinigt. Jede Gruppe
erhält eine eigene Transaktion. Geschrieben wird in folgenden Fällen:

- Das älteste Teil hat die Frist erreicht. Ein Wächter prüft das alle
  20 ms, auch wenn keine Folgelieferung kommt.
- Der Puffer enthält `STORE_MAX` Teile, Vorgabe 256. Der Lieferant schreibt
  dann selbst und wartet so auf SQLite.
- Die Pause ist bestätigt. Bei einer erst angeforderten Pause treffen noch
  Teile ein, die sonst in eigenen Bereichen landen würden.
- Der Lauf endet regulär. Nach Stop oder Fehler werden alle vollständig
  empfangenen Teile gesichert, danach wird der Lauf abgeschlossen.

Nach einem Schreibfehler bleiben die nicht geschriebenen Gruppen offen.
Das nächste Teil oder das Ende meldet den Fehler, der Lauf gilt als
fehlgeschlagen. Nach einem Absturz zählt für `Coverage` nur Geschriebenes.

`--ablage` prüft je Brute-Force-Weg sechs Fälle. Alle bestanden am
20.12.2026 in zwei Durchläufen.

| Fall | Erwartung | Beobachtung Direkt / SidePairs |
|---|---|---|
| Frist ohne Folgelieferung, 200 ms | nach 50 ms nichts, nach 400 ms 1–300 bestätigt, Lauf noch aktiv | erfüllt |
| Pause bei 60 s Frist | alle empfangenen Kanten bestätigt, höchstens ein Bereich je Paket | 63–64 Teile in 4 Bereichen |
| Stop nach Fortsetzen | alle empfangenen Kanten bestätigt, Status `cancelled` | 8 Bereiche, rund 32.000 / 54.500 Kanten |
| Voller Puffer, 8 Teile | nie mehr als 8 Teile ausstehend | höchstens 8, 407 / 216 Teile in 139 / 75 Bereichen |
| Schreibfehler per Trigger | nur der erste Bereich ab 1 bestätigt, Status `failed` | rund 12.000 / 17.000 von 17.000 / 24.000 Kanten |
| SIGKILL im Kindprozess, 150 ms Frist | bestätigt höchstens das Empfangene, Status `running` | rund 35.500 / 49.000 von 45.000 / 59.000 Kanten |

Nach jedem Fall außer der Frist ergänzt der normale Ablauf die Lücken. Der
Bestand muss danach der Suche ohne Ablage entsprechen. Diese Bedingung war
in allen Fällen erfüllt.

Messung im GUI-Modell am 20.12.2026, MacBookPro18,1, Swift 6.4.4.
Auftrag 1–400.000 in Paketen zu 40.000, 10 Worker, 1 s Liefertakt.
Load-Average vor dem Start 4,5. Mittel aus zwei Läufen, Reihenfolge
sofort, 1 s, 10 s und zurück. Rohdaten: [ablage-2026-12-20.txt](ablage-2026-12-20.txt).

| Weg | Speicherfrist | Dauer s | Erste Zeile s | Lieferungen | Bereiche | Laden ms | Prüfen ms |
|---|---|---:|---:|---:|---:|---:|---:|
| Direkt | sofort | 41,42 | 2,55 | 216 | 216 | 0,61 | 23,5 |
| Direkt | 1 s | 41,38 | 2,40 | 215 | 122,5 | 0,52 | 21,8 |
| Direkt | 10 s | 41,43 | 2,48 | 216 | 21 | 0,43 | 21,8 |
| SidePairs | sofort | 16,44 | 1,17 | 94 | 94 | 0,52 | 20,8 |
| SidePairs | 1 s | 16,49 | 1,17 | 94 | 55,5 | 0,45 | 19,9 |
| SidePairs | 10 s | 16,39 | 1,12 | 93,5 | 8 | 0,39 | 25,0 |

Alle zwölf Läufe lieferten dieselben 138 Ziegel.

### Einordnung

- Eine frühe Anzeige erfordert keine sofortige Ablage. Die erste Zeile
  erscheint unabhängig von der Speicherfrist.
- Eine Frist von 10 s verringert die Bestandsbereiche um den Faktor 10
  bis 12. Die Gesamtdauer ändert sich nicht messbar.
- `deliver` meldet in dieser Fassung berechnete und nicht mehr abgelegte
  Teile. Vor einer Übernahme beide Meldungen trennen, wie im
  [Architekturcheck](../../Architekturcheck.md) beschrieben.
- Nicht geprüft: langsame Ablage mit echter Wartezeit, StoredCheck mit
  Puffer, das echte App-Fenster.
