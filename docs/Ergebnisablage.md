# Ergebnisablage

Wie CLI und App Ergebnisse in einer SQLite-Datenbank ablegen, fortsetzen und prüfen, und wie
die Datenbank aufgebaut ist. Die Bedienung in der App steht in der [Anleitung](Anleitung.md),
die Optionen der CLI in `man eulerziegel`.

## Ablegen und fortsetzen

Ein gewöhnlicher Suchlauf nutzt die Datenbank nur mit `--store`.
`--store` legt die primitiven Ziegel jedes abgeschlossenen Bereichs in einer
SQLite-Datenbank ab und rechnet beim nächsten Aufruf nur die fehlenden Bereiche:

```sh
export EULERZIEGEL_STORE=~/Documents/EulerZiegel/ziegel.sqlite  # Datenbank für --store ohne Pfad
eulerziegel --ranges 1-5000000 --store                   # legt 1...5.000.000 ab
eulerziegel --ranges 1-10000000 --store                  # rechnet nur 5.000.001...10.000.000
eulerziegel --algo gaussian --ranges 1-10000000 --store  # zweite Ergebnisreihe in derselben Datenbank
eulerziegel --series                                # Reihen mit Abdeckung, Lücken und Prüfstand
eulerziegel --gaps 3                                # Lücken der Reihe 3, Format wie --ranges
eulerziegel --stats 3                               # Bestand und Zählreihe der Reihe 3
eulerziegel --stats                                 # Bestand und Zählreihe aller Ziegel
eulerziegel --continue 2 --ranges 1-20000000 --tune # Reihe 2 mit ihrem Grundprofil erweitern
eulerziegel --check 1 --algo gaussian               # Reihe 1 mit Gauß nachrechnen und vergleichen
eulerziegel --check 1 --algo euclid --workers 4 --recheck  # Selbstprüfung als Wiederholungsmessung
eulerziegel --ranges 1-500000 --store eigene.sqlite      # andere Datei als EULERZIEGEL_STORE
eulerziegel --store --backup Sicherung.sqlite            # Kopie der Datenbank, auch während eines Laufs
```

## Sichern und Ort

`--backup <Datei>` sichert die Datenbank mit der Online-Sicherung von SQLite: Die Kopie
zeigt einen Stand zwischen zwei Transaktionen, ist mit `integrity_check` geprüft und
kommt ohne `-wal`-Datei aus. Eine vorhandene Zieldatei wird nicht überschrieben. Die App ersetzt
sie nach Rückfrage, aber nur, wenn kein anderes Programm sie offen hat; sonst bleibt sie
unverändert, mit Meldung. Beim Öffnen stellt die Ablage eine Sicherung wieder auf WAL. Laufende
Suchläufe erscheinen in der Kopie als unerwartet beendet und lassen sich dort fortsetzen.
Die Sicherung übernimmt freie Seiten der Datei und verkleinert sie nicht.
Als Ziel die geöffnete Datei selbst gelingt ohne Kopie: Jede Transaktion ist schon
festgeschrieben, die Ablage schreibt nur die WAL in die Datei zurück.

`--stats` und die Statistik der App nennen die Größe der Datei und ihren freien Platz. Frei werden Seiten, wenn eine
Migration Zeilen vereinigt, etwa Schema 11 die Prüfzeilen; die Datei kann dabei vorübergehend
sogar wachsen. Ist mindestens ein Viertel frei, schlägt `--stats` den passenden Befehl vor; die App
kopiert ihn mit „Befehl kopieren“.
Verkleinern lässt sich die Datei mit SQLite selbst, bei geschlossener App und CLI:

```sh
sqlite3 Datei.sqlite "VACUUM INTO 'Datei-kompakt.sqlite'"
```

Die kompakte Kopie in App oder CLI öffnen und prüfen, dann das Original durch sie ersetzen.
`sqlite3 Datei.sqlite "VACUUM"` verkleinert die Datei an Ort und Stelle, braucht kurz Platz für
eine zweite Kopie und scheitert mit `database is locked`, solange ein anderer Prozess sie offen
hat. Im laufenden Betrieb ist das nicht nötig: Die Ablage löscht kaum und nutzt freie Seiten wieder.

Einen festen Ort gibt es nicht; Ort und Namen der Datei wählst du selbst.
`--store <Datei>` nennt die Datenbank. `--store` ohne Pfad und die Befehle der Ablage
(`--series`, `--gaps`, `--stats` usw.) nutzen die Datei aus der Umgebungsvariable
`EULERZIEGEL_STORE`; fehlt sie, bricht die CLI mit einem Hinweis ab. Die Variable schaltet die
Datenbank nicht ein. Die App öffnet beim Start diese Datei statt der zuletzt geöffneten. Für `develop` setzen die Schemes
`EulerZiegelCLI`, `EulerZiegelApp` und ihre Release-Varianten sie auf die
Dev-Datenbank `$(PROJECT_DIR)/Daten/dev.sqlite` (von git ausgenommen); im Terminal z. B.
`export EULERZIEGEL_STORE="$PWD/Daten/dev.sqlite"` im Projektordner. Eine Datenbank enthält beliebig viele Ergebnisreihen aus
Suchweg, vollständigen Optionen und globaler Untergrenze (z. B.
`euclid/side-pairs generator=mn ab 1`). Eine größere Obergrenze setzt eine Reihe
fort; ein anderer Suchweg, andere Optionen oder eine andere Untergrenze bilden eine
neue Reihe. Je Lauf stehen Kennung, Art (`search`/`check`), Profilname, Suchvertrag
(mit Core-Version), Git-Stand des Builds, Start, Dauer und Status (`running`,
`finished`, `cancelled`, `failed`) sowie Ausführungsparameter und Rechner in der
Datenbank; jeder Bereich verweist auf seinen Lauf und trägt seine Rechenzeit und eine
Prüfsumme seiner Funde (Anzahl und ein von der Reihenfolge unabhängiger Hash, ab Schemaversion 8).
Passt die Prüfsumme nicht mehr zu den Funden, etwa nach Bearbeitung in einem
Datenbankbetrachter, melden `--series` und „Reihen“ die betroffenen Bereiche. Nach einem
gespeicherten Lauf gibt die CLI Rechner und Rechenzeit der Bereiche (Anzahl, Summe,
längster) aus. Nach einem Abbruch (Ctrl-C) bleiben gelieferte Bereiche gültig, der nächste
Aufruf ergänzt die Lücken. Ein laufender Lauf hält eine Sperrdatei im Ordner
`<Ablage>-runs/` neben der Datenbank. Endet der Prozess unerwartet, gibt das System
die Sperre frei, und der Lauf erscheint trotz `running` als unerwartet beendet. Solange
ein Suchlauf seine Sperre hält, rechnen andere Suchläufe derselben Reihe, auch aus CLI
und GUI zugleich, seine Auswahl nicht mit; Planen und Eintragen des Laufs geschehen dafür in
einer Schreibtransaktion.
`--store` rechnet nur die
fehlenden Teile dieser Bereiche. Vor der Ablage prüft die Datenbankanbindung alle drei Flächendiagonalen,
Primitivität und Bereichszugehörigkeit. Ein ungültiger Fund verwirft den
gesamten aktuellen Batch einschließlich seiner Bereichsmarkierung.

## Suchlauf auf bestehender Reihe

`--continue <id|Name>`: Suchweg, Optionen und
kleinste Kante (Grundprofil) kommen aus der Datenbank, Bereiche und Ausführungsparameter
(`--ranges`, `--workers`, `--range-size`, `--tune`, `--priority`) aus den Argumenten.
Ohne `--ranges` gilt die Reihe bis zu ihrer größten gesicherten Kante; gerechnet werden nur
Lücken. `--algo`, `--mode`, `--option`, `--min-edge` und `--profile` sind dabei unzulässig.
Der Profilname kommt wie in der GUI aus dem jüngsten Suchlauf der Reihe, `--name` ersetzt ihn.
`--gaps <id|Name>` nennt die Lücken bis zur größten gesicherten Kante in einer Zeile, die sich
als `--ranges` übernehmen lässt, z. B. um nur einen Teil davon fortzusetzen.
`--stats [<id|Name>]` zeigt Pfad, Schemaversion und den Bestand der gesamten Datenbank
wie die GUI-Ansicht „Statistik“ (Reihen, verschiedene primitive Ziegel, Läufe insgesamt,
davon Prüfläufe und übereinstimmende Kanten), davor Dateigröße und freien Platz (siehe
[Sichern und Ort](#sichern-und-ort)). Die Auswahl beschränkt nur die Zählreihe.
Für eine gewählte Reihe zeigt sie die Anzahl primitiver Ziegel mit größter Kante
`a ≤ X` für X = 10, 20, 50, 100, … und an der vollständigen Grenze, bis zu der die Reihe
lückenlos ab ihrer Untergrenze abgedeckt ist. Dahinter wird nicht gezählt. Bei einer
Untergrenze L > 1 zählen nur Ziegel mit `c ≥ L`. Ohne Reihe zählt `--stats` alle verschiedenen
Ziegel der Datenbank (`bricks`) bis zur größten vollständigen Grenze einer Reihe ab 1.
Reihen, deren Optionen der heutige Core anders vervollständigt, lehnt `--continue` ab,
statt still eine neue Reihe zu beginnen. Brute-Force-Reihen aus der Zeit vor der Option
`lowerBound` erhalten beim Öffnen der Datenbank `lowerBound=off` (Schema 7) und werden mit
einer gleichnamigen Reihe zusammengeführt; abweichende Funde in gemeinsam abgedeckten Kanten
verhindern die Migration.

## Prüflauf

`--check <id|Name>`: Das Verfahren aus den Suchargumenten
(`--algo`, `--mode`, `--option`) rechnet die Abdeckung der Reihe nach und
vergleicht je Paket des Prüfers mit dem Bestand. Abgelegt wird nur das Ergebnis (`checks`,
Abweichungen in `check_differences`), nicht die Funde des Prüfverfahrens. Geprüft
werden Kanten, deren letzte Prüfung mit demselben Verfahren und denselben
Optionen fehlt oder abweicht; `--recheck` prüft die ganze Abdeckung erneut, etwa um eine
Selbstprüfung mit anderer Workerzahl als Wiederholungsmessung zu nutzen. `--ranges`
schneidet die Prüfung auf diese Bereiche zu, ohne Angabe gilt die ganze Abdeckung.
Worker und `--range-size` bestimmen die Prüfpakete, unabhängig von den abgelegten
Bereichen; die abgelegte Prüfdauer ist die Summe der Batch-Rechenzeiten eines Pakets.
Bestandene Pakete eines Prüflaufs vereinigt die Ablage je zusammenhängendem Bereich zu
einer Prüfzeile mit summiertem Bestand und summierter Prüfdauer; abweichende Pakete bleiben
eigene Zeilen mit ihren Ziegeln. Die
kleinste Kante stammt von der Reihe, ein
abweichendes `--min-edge` ist ein Fehler. Prüft das Verfahren seine eigene
Reihe, weist die CLI darauf hin (keine unabhängige Prüfung). Ausgabe je abweichendem
Paket mit den Ziegeln, Zusammenfassung `Prüfung: X Pakete, Y übereinstimmend,
Z abweichend`; Exit-Code 1 bei Abweichung. Abgebrochene Prüfläufe lassen sich
fortsetzen.

## Externer Abgleich

`--external <id|Name> --list <Datei> --source <Text> [--as-of <Text>]`: Vergleicht die Funde einer Reihe mit einer veröffentlichten Ziegelliste aus einer lokalen
Datei, ohne Netzabruf. Die Liste enthält eine Zeile je Ziegel mit drei Kanten in beliebiger
Reihenfolge, getrennt durch Leerzeichen, Tabulator, Komma oder Semikolon; `#` leitet einen
Kommentar ein, Vielfache werden übersprungen. Listen mit einer Kante je Datei lassen sich z. B.
mit `paste -d ' ' a.txt b.txt c.txt` verbinden. Die Liste gilt bis zu ihrer größten Kante als
vollständig, mit `--ranges <von>-<bis>` für genau diesen Bereich. Verglichen werden nur
abgedeckte Kanten und Ziegel mit `c` ab der Untergrenze der Reihe; das Ergebnis steht je Stück in
`external_checks` mit Quelle und Stand (ohne `--as-of` das Änderungsdatum der Datei). Je Quelle
zählt der jüngste Abgleich; übereinstimmende Kanten tragen das Siegel „extern“. Ausgabe je Stück
mit fehlenden und überzähligen Ziegeln, Exit-Code 1 bei Abweichung.

## Testreferenz

`--export <id|Name> --list <Datei> [--ranges <von>-<bis>]`: Schreibt die Ziegel
eines Bereichs im Listenformat mit Kopf (Bereich, Reihe, schwächste Stufe, Prüfsumme, Herkunft),
wenn jede Kante darin mindestens unabhängig bestätigt ist; sonst nennt die CLI das erste zu
schwach gesicherte Stück. Ohne `--ranges` gilt die ganze Reihe, eine vorhandene Datei bleibt
unverändert. Die Testsuite liest `Tests/Storage/Testreferenz/Euklid-bis-10-Mio.txt`.

## Schema

Schema (Version 10 in `PRAGMA user_version`, Kennung in `PRAGMA application_id`;
Spaltennamen und Typen auch für MariaDB gewählt, Fremdschlüssel aktiv). Dateien der
früheren Einzelablage (Schema 1 und 2) werden abgelehnt und neu gerechnet:

| Tabelle | Inhalt |
|---|---|
| `meta(key, value)` | Angaben zur Datenbank |
| `series(id, path, options, lower_edge)` | Ergebnisreihen, eindeutig über Suchweg, Optionen und Untergrenze; der Name (z. B. `euclid/side-pairs generator=mn ab 1`) wird daraus abgeleitet |
| `runs(id, kind, series_id, path, options, lower_edge, upper_edge, profile_name, core_version, git_revision, started_at, seconds, status, workers, range_size, selection, add_ons, build, host_model, host_cores, os_version, priority)` | Such- und Prüfläufe; bei `check` ist `series_id` die geprüfte Reihe, der Vertrag der des Prüfers. Ausführungsparameter (geplante Auswahl, z. B. `1...500,1001...2000`; Add-ons, z. B. `cancellation,sidePairCapacity=8`) sowie Build, Rechner und Priorität; NULL bei Läufen vor Schemaversion 4 bzw. 6 |
| `ranges(series_id, start_edge, end_edge, run_id, seconds, brick_count, brick_hash)` | abgeschlossene Bereiche größter Kanten je Reihe; angrenzende Bereiche desselben Laufs werden vereinigt, `seconds` ist die Summe ihrer Rechenzeiten im Worker (`EulerCore.Batch.elapsed`), `brick_count` und `brick_hash` die Prüfsumme der Funde |
| `bricks(a, b, c)` | primitive Ziegel, `a > b > c`, jeder einmal |
| `findings(series_id, a, b, c)` | Funde: welche Reihe welchen Ziegel gefunden hat; der Bereich folgt aus `a` |
| `checks(id, run_id, series_id, start_edge, end_edge, result, stored, missing, extra, seconds)` | Prüfergebnis (`matched`/`mismatch`) mit Rechenzeit des Prüfverfahrens; je Prüflauf eine Zeile je zusammenhängendem bestandenen Bereich und je abweichendem Prüfpaket, in der Abdeckung |
| `check_differences(check_id, a, b, c, kind)` | vom Prüfer zusätzlich gefunden (`missing`) bzw. nur im Bestand (`extra`) |
| `external_checks(id, series_id, start_edge, end_edge, source, as_of, checked_at, result, listed, stored, missing, extra)` | Abgleich mit einer veröffentlichten Liste je abgedecktem Stück |
| `package_times(run_id, start_edge, end_edge, seconds, bricks)` | Rechenzeit und Funde je geliefertem Paket eines Suchlaufs; `ranges` vereinigt die Pakete, hier bleiben sie einzeln ([Experiment Paketzeiten](Experimente/Paketzeiten/README.md)) |

Schemaversion 3 bis 9 werden beim Öffnen schrittweise auf 10 migriert; neu hinzugekommene
Spalten bleiben bei älteren Läufen NULL (unbekannt). Schema 5 legt `series`, `findings` und
`checks` neu an: Funde und Prüfungen verweisen nicht mehr auf einen Bereichsanfang, angrenzende
Bereiche desselben Laufs werden vereinigt. Schema 6 ergänzt `runs.priority`, Schema 7 führt
Brute-Force-Reihen ohne `lowerBound` zusammen (siehe oben), Schema 8 rechnet die Prüfsummen der
Bereiche aus den Funden nach, Schema 9 legt `external_checks` an, Schema 10 `package_times` (ältere Läufe ohne Paketzeiten), Schema 11 vereinigt bestandene Prüfzeilen eines Laufs je zusammenhängendem Bereich und legt den Index `checks_run` an (die Datei schrumpft erst nach `VACUUM`). Jeder Bereich und jedes Prüfergebnis wird in einer Transaktion geschrieben. Im WAL-Modus
können Datenbankbetrachter während eines Laufs lesen. Beim Öffnen prüft die Ablage
Kennung und Schemaversion, Läufe passend zu ihrer Reihe, überlappende
Bereiche je Reihe, Funde außerhalb ihres Bereichs, Prüfungen innerhalb der Abdeckung und passend zum
Prüflauf, fehlende Verweise und ob jeder Ziegel ein primitiver Euler-Ziegel ist;
Änderungen von Hand, die diese Regeln verletzen, werden so erkannt.

## Aufteilung im Code

Der Core liefert dafür nur den Suchvertrag (`EulerCore.Contract`) und die Konfiguration einer
Suche. Reihenname (`Contract.series`), Abdeckung (`Coverage`, `Configuration.remaining(after:)`),
Ablagefehler (`StoreError`) und Vergleich (`CheckResult`) liegen in Storage. Die Laufdaten
(`RunRecord`), die SQLite-Ablage (`SQLiteStore`, über das in macOS enthaltene `SQLite3`), der
Ablageort (`StoreLocation`) und die gemeinsamen Abläufe (`StoredSearch`, `StoredCheck`)
liegen in `Sources/Storage`. Erst eine zweite Speichertechnik, etwa MariaDB, erhält ein
gemeinsames Protokoll mit `SQLiteStore`.
