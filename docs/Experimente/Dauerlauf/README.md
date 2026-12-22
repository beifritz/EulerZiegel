# Dauerlauf

## Ziel

Automatisch prüfen, dass ein CLI-Lauf mit Ablage Pause, Abbruch mit `kill -9`
und Neustart ohne Lücken oder Doppelzählung übersteht. Das Skript war Teil der
Prüfung von Meilenstein M2 (Version 0.20.0, siehe [Changelog](../../../CHANGELOG.md)).

## Voraussetzungen

Release-Build der CLI (Schema „EulerZiegelCLI (Release)“) und `sqlite3`.
Die CLI pausiert mit `kill -USR1 <pid>` und setzt mit `kill -USR2 <pid>` fort;
die Zeilen „Pause angefordert“, „Pausiert“ und „Fortgesetzt“ stehen auf stderr.
Jeder Aufruf nutzt einen neuen temporären Ordner; die Dev-Ablage bleibt unberührt.

```sh
docs/Experimente/Dauerlauf/dauertest.sh <Pfad>/eulerziegel
```

Weitere Argumente ersetzen die Standardsuche
(`--algo brute-force --mode direct --ranges 1-400000 --workers 4 --range-size 1000`).
`PAUSE_S`, `KILL_AFTER_S` und `KILLS` steuern Pause, Abstand und Zahl der Abbrüche.

## Vorgehen

1. Ein Kontrolllauf rechnet die Suche ungestört in eine eigene Ablage.
2. Der Testlauf pausiert nach 1 s. Nach der bestätigten Pause darf sich die
   gesicherte Abdeckung `PAUSE_S` Sekunden lang nicht ändern.
3. Nach dem Fortsetzen bricht `kill -9` den Lauf nach `KILL_AFTER_S` Sekunden ab,
   die CLI startet mit denselben Argumenten neu. Das wiederholt sich `KILLS`-mal.
   Der Abstand liegt über der Sicherungsfrist von 10 s, damit jeder Lauf vor
   dem Abbruch etwas gesichert hat.
4. Der letzte Lauf rechnet die fehlenden Bereiche zu Ende.

## Prüfung

- Gesicherte Kanten wie im Kontrolllauf, keine Überlappung und keine Lücke.
- Dieselben Funde (`a`, `b`, `c`) wie im Kontrolllauf.
- Jeder Abbruch hinterlässt einen Lauf `running` (gelesen „unerwartet beendet“),
  genau ein Lauf ist abgeschlossen.

Das Skript endet mit Exitcode 0, wenn alle Prüfungen bestehen. Sonst bleibt
der Arbeitsordner zur Auswertung erhalten.

## Ergebnis

22.12.2026, MacBookPro18,1 (M1 Pro), Release, `develop` nach `101a53a`:
Alle Prüfungen bestanden. Die Pause hielt die Abdeckung bei 59.000 Kanten,
die Abbrüche trafen bei 187.000 und 259.000 gesicherten Kanten. Am Ende
400.000 Kanten und 138 Funde wie im Kontrolllauf, Gesamtdauer 1:52 min.
Den Ruhezustand prüft [VI] von Hand.
