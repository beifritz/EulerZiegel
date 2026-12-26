# Paketzeiten – Ziegel/s je Suchweg über der größten Kante [VI]

Geplant, noch nicht begonnen. Aus M17 Schritt 4 herausgelöst, weil die Ablage dafür ein
neues Schema braucht.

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

- Summe der Paketzeiten je Lauf stimmt mit der Laufdauer ohne Pausen überein
  (Abweichung nur durch Vorbereitung).
- Summe der Funde je Lauf stimmt mit `findings` des Laufs überein.
- Die Kurven sind für mindestens drei Suchwege mit gleicher Auswahl vergleichbar.
