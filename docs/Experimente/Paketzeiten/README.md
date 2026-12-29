# Paketzeiten – Ziegel/s je Suchweg über der größten Kante [VI]

Durchgeführt am 26.12.2026 auf `experiment/paketzeiten` (M18 Schritt 6). Aus M17 Schritt 4
herausgelöst, weil die Ablage dafür ein neues Schema braucht. Am 26.12.2026 nach `develop` übernommen [VI].

## Ziel

Für jeden Suchweg soll sichtbar werden, wie sich Ziegel/s und Kanten/s mit wachsender
größter Kante `a` entwickeln. Vermutung [VI]: Die Rate fällt mit wachsender Kante,
ungleichmäßig. Der Abstand der Funde in Kanten hängt nicht vom Suchweg ab, die Rechenzeit
schon.

## Voraussetzungen

- Befund vom 26.12.2026: `ranges` taugt dafür nicht. `SQLiteStore.insertJoined` vereinigt
  angrenzende Bereiche desselben Laufs und addiert ihre Rechenzeit; in der Dev-Datenbank
  hat eine Reihe 1–8 Zeilen, Reihe 1 (Euklid SidePairs bis 10⁹) etwa 200 Mio. Kanten je
  Zeile, ältere Zeilen ohne `seconds`.
- Jedes gelieferte Teilstück kennt seine Kanten, seine Funde und seine Rechenzeit
  (`EulerCore.Batch.elapsed`); `HeldSearch` verteilt sie heute schon anteilig auf Lücken.

## Umfang

- Schemaänderung: eigene Tabelle für Paketzeiten je Lauf (Kanten, Rechenzeit, Funde),
  ohne die Vereinigung in `ranges` zu ändern. Deshalb eigene Datenbank
  (`--store <Datei>` bzw. `EULERZIEGEL_STORE`), nicht `Daten/dev.sqlite`.
- Die Paketzeit ist ein Ausführungsparameter der Laufdaten; der Suchvertrag bleibt gleich.
- Core unverändert.
- Darstellung über `a`; die Rechenzeit eines Pakets linear auf seine Kanten verteilt, damit
  der gesammelte Fundzeitpunkt von SidePairs nicht stört.

## Vorgehen

1. Ausgangsstand auf `develop` committen, Branch `experiment/paketzeiten` anlegen.
2. Tabelle und Schreibweg in `SQLiteStore`/`WriteBuffer` bzw. `HeldSearch` ergänzen,
   Schemaversion erhöhen, Migration mit Test.
3. Je Suchweg einen Lauf mit gleicher Auswahl in die Experiment-Datenbank schreiben.
4. Ziegel/s und Kanten/s über `a` auswerten (Skript oder GUI-Diagramm) und im
   Forschungslog festhalten.
5. [VI] entscheidet über Übernahme nach `develop`, Archiv oder Verwerfen.

## Prüfung

- Summe der Paketzeiten je Lauf stimmt mit der Summe der Rechenzeiten in `ranges` überein
  (beides Workerzeit; die Wandzeit des Laufs ist bei W Workern etwa ein W-tel davon).
- Summe der Funde je Lauf stimmt mit `findings` des Laufs überein.
- Die Kurven sind für mindestens drei Suchwege mit gleicher Auswahl vergleichbar.

## Umsetzung

- Tabelle `package_times(run_id, start_edge, end_edge, seconds, bricks)`, Schemaversion 10.
- `StoredSearch` puffert `Delivery` (Batch plus Paketzeiten); `joinedAdjacent` vereinigt die Batches
  für `ranges` und behält die Paketzeiten einzeln. `SQLiteStore.record(_:packages:run:)` schreibt
  beides in derselben Transaktion.
- Im Experiment schrieben nur Suchläufe über `StoredSearch` Paketzeiten (siehe Nachfolge).
- Test `StoreSQLiteTests.packageTimes`; Auswertung mit [`auswerten.py`](auswerten.py).

## Durchführung

Release-CLI auf MacBookPro18,1 (M1 Pro), Datenbank `Daten/paketzeiten.sqlite` (nicht in git):

```sh
eulerziegel --store Daten/paketzeiten.sqlite --name Paketzeiten --algo <Verfahren> --mode <Modus> \
    --ranges 1-1000000 --workers 8 --range-size 10000          # alle sechs Suchwege
eulerziegel --store Daten/paketzeiten.sqlite --name Paketzeiten-1e8 --algo <Verfahren> --mode <Modus> \
    --ranges 1000001-100000000 --workers 8 --range-size 1000000  # Euklid SidePairs, Gauß beide
python3 -I docs/Experimente/Paketzeiten/auswerten.py Daten/paketzeiten.sqlite 2
```

Euklid direkt bis 10⁸ wurde nach 10 min abgebrochen und hat nichts gesichert; der Lauf fehlt.

## Ergebnis

Kanten/s (K/s) und Ziegel/s (Z/s) je Worker, zwei Klassen je Dekade; die erste Klasse fasst das
erste Paket bis 10.000 zusammen:

| a bis | brute-force/direct | brute-force/side-pairs | euclid/direct | euclid/side-pairs | gaussian/direct | gaussian/side-pairs |
|---|---|---|---|---|---|---|
| 10.000 | 8.24e+04 K/s · 157 Z/s | 1.5e+05 K/s · 284 Z/s | 3.17e+04 K/s · 60.2 Z/s | 5.35e+05 K/s · 1.02e+03 Z/s | 9.82e+05 K/s · 1.87e+03 Z/s | 9.69e+05 K/s · 1.84e+03 Z/s |
| 31.622 | 2.2e+04 K/s · 18.6 Z/s | 3.47e+04 K/s · 29.3 Z/s | 3.09e+04 K/s · 26.2 Z/s | 5.72e+05 K/s · 484 Z/s | 8.82e+05 K/s · 746 Z/s | 8.66e+05 K/s · 733 Z/s |
| 100.000 | 6.75e+03 K/s · 2.74 Z/s | 1.17e+04 K/s · 4.75 Z/s | 3.1e+04 K/s · 12.6 Z/s | 5.82e+05 K/s · 236 Z/s | 8.61e+05 K/s · 349 Z/s | 8.18e+05 K/s · 331 Z/s |
| 316.227 | 2e+03 K/s · 0.501 Z/s | 3.89e+03 K/s · 0.972 Z/s | 3.25e+04 K/s · 8.09 Z/s | 6.06e+05 K/s · 151 Z/s | 8.6e+05 K/s · 214 Z/s | 8.16e+05 K/s · 203 Z/s |
| 1.000.000 | 616 K/s · 0.111 Z/s | 1.24e+03 K/s · 0.223 Z/s | 3.29e+04 K/s · 5.93 Z/s | 6.2e+05 K/s · 112 Z/s | 9.32e+05 K/s · 168 Z/s | 9.04e+05 K/s · 163 Z/s |
| 3.162.277 | – | – | – | 1.11e+06 K/s · 91.1 Z/s | 1.73e+06 K/s · 142 Z/s | 1.63e+06 K/s · 134 Z/s |
| 10.000.000 | – | – | – | 1.04e+06 K/s · 43.4 Z/s | 1.51e+06 K/s · 62.9 Z/s | 1.31e+06 K/s · 54.7 Z/s |
| 31.622.776 | – | – | – | 9.45e+05 K/s · 19 Z/s | 1.4e+06 K/s · 28.3 Z/s | 1.2e+06 K/s · 24.2 Z/s |
| 100.000.000 | – | – | – | 7.96e+05 K/s · 8.66 Z/s | 1.3e+06 K/s · 14.2 Z/s | 1.07e+06 K/s · 11.6 Z/s |

Prüfung: Für alle neun gesicherten Läufe stimmen Summe der Paketzeiten und Rechenzeit in `ranges`
sowie Paketfunde und `findings` exakt überein (242 Ziegel bis 10⁶, 1.642 von 10⁶ bis 10⁸).

Beobachtungen:

- Ziegel/s fällt bei allen Suchwegen mit wachsender Kante, wie vermutet [VI]. Bei Euklid und
  Gauß liegt das fast nur an der Funddichte: Ihre Kanten/s bleiben von 10⁴ bis 10⁸ zwischen
  0,6 und 1,7 Mio. je Worker, während die Funde je Kante sinken.
- Brute Force verliert zusätzlich Kanten/s, etwa um den Faktor 3,3 je halbe Dekade (also ∝ 1/a),
  weil die Arbeit je Kante mit a wächst; SidePairs ist dabei doppelt so schnell wie direkt.
- Euklid direkt bleibt bei etwa 3·10⁴ K/s, rund zwanzigmal langsamer als Euklid SidePairs.
- Der Sprung bei 10⁶ (0,6 → 1,1 Mio. K/s für Euklid SidePairs) fällt mit dem Wechsel der
  Paketgröße von 10⁴ auf 10⁶ zusammen: Kleine Pakete kosten Vorbereitung je Paket. Für
  Vergleiche über `a` gehört die Paketgröße daher zur Auswahl.
- Ungleichmäßig sind die Raten nur in den unteren Klassen mit wenigen Funden; ab 10⁶ verlaufen
  die Ziegel/s der schnellen Wege glatt und parallel.

## Nachfolge

- App 0.42.0 bis 0.43.0 zeigten in „Statistik“ das Diagramm „Ziegel/s je Suchweg“; mit M20 entfällt
  es wieder, die Auswertung bleibt bei `auswerten.py`. `package_times` wird weiter geschrieben,
  und `HeldSearch` legt die Zeiten seiner zugeschnittenen Stücke ebenfalls ab.
