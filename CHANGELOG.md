# Changelog

Alle wesentlichen Änderungen an EulerZiegel werden in dieser Datei festgehalten.

## [Unreleased]

## [0.55.0] - 2026-12-31

- [VI] Anwendung 0.55.0 (Build 79), Core 0.24.0 (Build 30). Experiment Teilerverfahren als Suchweg übernommen: neues Verfahren `divisor` mit `divisor/direct`.
- [VI] Core: Neues Verfahren `divisor` (Teilerverfahren) mit dem Suchweg `divisor/direct`, bevorzugt für sein Verfahren; Standard bleibt `gaussian/direct`. Jeder primitive Ziegel hat genau eine Fläche (a, b) mit größter Kante a, ein skaliertes Kathetenpaar; die dritte Kante folgt aus den Teilern von a² bzw. b², gemeinsame Primzahlen mit der Skalierung liegen ganz auf einer Seite. Ohne Optionsachsen, Tripelzählung und Filterstatistik. Bis 10⁸ mit einem Worker 40,9 s gegenüber 59,2 s für `gaussian/direct`, mit `--tune` 6,6 gegenüber 9,5 s ([Experiment](docs/Experimente/Teilerverfahren/README.md#suchweg-im-core)).
- [CA] Tests: Suchwegtests laufen über `EulerCore.Path.all` statt über feste Paare aus Verfahren und Modus; neu `DivisorSearchTests` (Vergleich mit `gaussian/direct` in Ausschnitten, kleinen Paketen und mehreren Workern) und der Performancetest `testDivisorDirect` mit Baseline 0,078 s.
- [CA] Doku: README, Profilformat, Core-Schnittstelle, Glossar und Diagramm `Suchwege` nennen das Teilerverfahren; Experiment mit Optimierungsschritten und Messung bis 10⁸, Forschungslog, Backlog-Eintrag zum Speicher der Kathetenpaare.
- [VI] Doku: Experiment `docs/Experimente/Teilerverfahren/` mit C++-Prototyp, Prüf- und Messskript. Das Teilerverfahren bestimmt die ungerade Kante aus den Teilern einer geraden Kante und ist bis 10⁸ mit einem Worker etwa 6-mal so schnell wie `gaussian/direct`; als Experiment „Teilerverfahren als Suchweg“ in den Projektnotizen eingeplant; Vergleich mit dem Algorithmus von Butler/Matson (perfekter Quader) unter „Verwandte Arbeit“. Forschungslog: Teilerverfahren und Negativbefunde zur Trefferprognose.

## [0.54.0] - 2026-12-30

- [VI] Anwendung 0.54.0 (Build 78), Core 0.23.0 (Build 29) unverändert. Meilenstein M26 Storage abgeschlossen: sicher sichern, prozessübergreifend reservieren, Prüfzeilen bündeln, Schema 11.
- [VI] Storage: Sichern auf die geöffnete Datenbank selbst gelingt still statt mit Fehlermeldung; die Datenbank ist schon gesichert, die Ablage schreibt nur die WAL zurück (`wal_checkpoint(PASSIVE)`). Gilt für „Datenbank sichern…“ und `--backup`.
- [VI] GUI: Die Statistik nennt im Bereich „Datenbank“ Dateigröße und freien Platz; ab einem Viertel freien Platzes kopiert „Befehl kopieren“ den `sqlite3`-Befehl für `VACUUM INTO`. Ein Knopf zum Verkleinern in der App folgt erst bei Bedarf. Die Vorschau „Datenbank mit viel freiem Platz“ füllt die Vorschaudatenbank mit gelöschtem Ballast (M26, Schritt 4).
- [VI] CLI: `--stats` nennt Dateigröße und freien Platz der Datenbank (`SQLiteStore.fileSpace`) und schlägt ab einem Viertel freien Platzes den Befehl `sqlite3 … "VACUUM INTO …"` mit den Pfaden vor; `VACUUM` bleibt außerhalb der App. Nach der Migration auf Schema 11 wächst die große Datenbank zunächst auf 120 MB (98 % frei), die kompakte Kopie hat 2,8 MB (M26, Schritt 4).
- [CA] Storage: Prüfzeilen gebündelt, Schemaversion 11. Bestandene Prüfpakete eines Prüflaufs bilden je zusammenhängendem Bereich eine Prüfzeile mit summiertem Bestand und summierter Prüfdauer, unabhängig von Paketgröße und Lieferreihenfolge; abweichende Pakete bleiben einzeln. Die Migration vereinigt vorhandene Zeilen und legt den Index `checks_run` an. An einer Kopie der großen Datenbank: 830.160 → 193 Prüfzeilen bei 25 Prüfläufen, Migration einmalig 4,4 s, `--series` 1,2 s → 0,03 s, Ausgaben von `--series` und `--stats` gleich, Datei nach `VACUUM` 79 → 2,8 MB. Die Prüfansicht nennt statt der Zahl der Prüfpakete die Prüfläufe der Reihe (`Series.checkRuns`) [VI] (M26, Schritt 3).
- [CA] Storage: CLI und GUI rechnen dieselbe Reihe zugleich ohne doppelte Bereiche. Ein Suchlauf zieht beim Start die Auswahl aller laufenden Suchläufe seiner Reihe ab, deren Sperrdatei ein Prozess hält, und trägt sich in derselben Schreibtransaktion ein (`SQLiteStore.beginSearch`, `runningRanges`); ohne Schemaänderung. Unerwartet beendete Läufe reservieren nichts. Die Reservierung im Prozess (`SearchReservations`) bleibt. Ist alles Fehlende gerade anderswo reserviert, melden CLI und GUI „Fehlende Bereiche rechnet gerade ein anderer Lauf“ statt „vollständig“ (`StoredSearch.isReservedElsewhere`). Probe mit drei CLI-Prozessen auf derselben Reihe: 1–250.000, 250.001–300.000 und nichts zu rechnen, ohne Überlappung (M26, Schritt 2).
- [CA] Storage: Sichern ersetzt keine Zieldatei mehr, die ein anderes Fenster oder Programm offen hat; die Sicherung bricht mit Meldung ab und das Ziel bleibt unverändert, auch dessen WAL mit bestätigten Transaktionen. Erkannt wird das beim Umstellen des Ziels auf `journal_mode = DELETE`, das nur ohne andere Verbindung gelingt. Dafür öffnet die Ablage jede EulerZiegel-Datenbank im WAL-Modus, auch eine Sicherung (M26, Schritt 1).
- [VI] Doku: Im README stehen das Ziegelbild und die Statistik mittig; das Statistikbild zeigt die App 0.53.5.
- [VI] Projekt: Regeln für `main` und Tags. Nach `main` gehen Meilensteine und Patches nur bei Fehlern, die den `main`-Stand betreffen; jeder Code-Stand auf `main` erhält einen Tag. Reine Doku-Korrekturen gehen über `docs/<name>` von `main` aus ohne Version, Tag und Archiv; Doku-Änderungen erhöhen keine Version mehr. Über `main`, Tag und Archiv entscheidet der Agent, gepusht wird nur nach Freigabe.
- [CA] Storage: Reihenübersicht, Prüfstand und Prüfung beim Öffnen sind bei vielen Prüfzeilen deutlich schneller, bei gleichem Ergebnis. Das Prüfverfahren wird je Prüflauf einmal bestimmt statt je Teilstück, die Abdeckungsprüfung beim Öffnen sucht zuerst den Bereich, der die Prüfung enthält, und die Zählreihe aller Ziegel liest nur noch die Abdeckung. Gemessen an einer Datenbank mit 830.000 Prüfzeilen: `--stats` 1,6 s statt 10,6 s, `--series` 1,3 s statt 6,5 s.

## [0.53.5] - 2026-12-29

- [VI] Anwendung 0.53.5 (Build 77), Core 0.23.0 (Build 29) unverändert.
- [VI] Doku: Das README-Bild zeigt den Ziegel 240 × 117 × 44 flach liegend und durchsichtig, darin das Holzmodell seiner Ecke; je eine Fassung für hellen und dunklen Modus mit transparentem Hintergrund.

## [0.53.4] - 2026-12-29

- [VI] Anwendung 0.53.4 (Build 76), Core 0.23.0 (Build 29) unverändert.
- [VI] Projekt: EulerZiegel ist öffentlich auf GitHub unter `https://github.com/beifritz/EulerZiegel` (`main`, `develop`, Versionstags); das NAS bleibt `origin`, GitHub ist das zusätzliche Remote `github`. Entscheidungen zu Teil B im GitHub-Entwurf.
- [CA] CLI: Die Manpage nennt unter SIEHE AUCH die GitHub-Adresse des Projekts.

## [0.53.3] - 2026-12-29

- [VI] Anwendung 0.53.3 (Build 75), Core 0.23.0 (Build 29) unverändert.
- [CA] CLI: `--install` und `--uninstall` enden mit Exitcode 1, wenn ein Schreiben oder Entfernen scheitert; die GUI zeigt dann „Nicht ausgeführt“ statt „Erledigt“. `CommandLineSetup` liefert dafür einen `Report` mit Zeilen und Fehlschlag. Test `failedStep`.
- [CA] Storage: Beim Sichern über eine vorhandene Datei legt `backup(to:replacing:)` deren WAL- und SHM-Dateien vor dem Ersetzen unter freie Namen, bei einem Fehlschlag zurück; eine alte WAL kann so nie in die Sicherung eingespielt werden.
- [CA] Tests: `restartBruteForce` wartet nach 0,3 s höchstens 2 s auf ein sichtbares aktives Paket, ohne es zu verlangen.
- [CA] CLI: `--install` und `--uninstall` erkennen eigene Manpage und Vervollständigung nur noch an der Kennzeile an ihrer Stelle im erzeugten Text (Manpage Zeile 1, Vervollständigung Zeile 2 nach `#compdef`); eine Erwähnung an anderer Stelle gilt als fremd.

## [0.53.2] - 2026-12-29

- [VI] Anwendung 0.53.2 (Build 74), Core 0.23.0 (Build 29) unverändert.
- [VI] Doku: README beschreibt unter „Installieren“ das Selbstbauen mit Xcode und warum es noch keine fertige App zum Herunterladen gibt (ad hoc signiert, Gatekeeper); der GitHub-Entwurf stellt Release-Anhänge bis nach Feldversuchen zurück.
- [CA] GUI: „Neu laden“ merkt sich eine Datenbank aus `EULERZIEGEL_STORE` nicht mehr als Startdatenbank, und „Schließen“ vergisst die Startdatenbank nur, wenn sie die eigene ist (nicht bei der Dev-Datenbank, nicht für ein anderes Fenster). Test `environmentKeepsChosenDatabase`.
- [CA] CLI: `--install` und `--uninstall` lassen symbolische Links an der Stelle von Manpage und Vervollständigung stehen, auch mit fehlendem Ziel, und erkennen eigene Dateien beim Entfernen an derselben vollen Kennzeile wie beim Schreiben. Der CLI-Link wird atomar per `rename` ausgetauscht; ein gescheitertes Entfernen des Links wird gemeldet. Test `linksAndMentions`.
- [CA] Storage: Beim Sichern über eine vorhandene Datei entfernt `backup(to:replacing:)` deren WAL- und SHM-Dateien erst nach dem Ersetzen; ohne `replacing` ersetzt es auch eine während der Sicherung entstandene Zieldatei nicht.
- [CA] Doku: `--tsv` verspricht die Endzeile nur für Suchläufe (Optionstabelle, Manpage); das Profilformat zeigt die tatsächliche Ausgabe von `--capabilities -v` statt einer veralteten Markdown-Tabelle.
- [CA] Tests: `restartBruteForce` stoppt nach kurzer Wartezeit mitten im Lauf, statt auf die Anzeige eines aktiven Pakets zu warten, die unter Volllast ausbleiben kann.
- [CA] Doku: Befunde der Code-Reviews von Claude und Codex vom 29.12.2026 ohne Umsetzung im Backlog (CLI `--tsv` für Prüfläufe, Aktionsargumente, GUI-Aufruf der CLI, Sichern über eine offene Datenbank).

## [0.53.1] - 2026-12-29

- [VI] Anwendung 0.53.1 (Build 73), Core 0.23.0 (Build 29) unverändert.
- [CA] CLI: `--install` und `--uninstall` behandeln eine vorhandene, nicht als UTF-8 lesbare Datei als fremd und lassen sie stehen; bisher galt sie als fehlend und wurde überschrieben. Regressionstest `unreadableForeign`.
- [CA] Doku: README nennt Xcode 26 (Swift 6.2) als Voraussetzung, weil der Core `#bundle` verwendet; die Gegenprüfung im CLI-Schnellstart rechnet mit Euklid statt Brute Force.

## [0.53.0] - 2026-12-29

- [VI] Anwendung 0.53.0 (Build 72), Core 0.23.0 (Build 29) unverändert.
- [VI] GUI/CLI: Die App heißt nach außen wie das Projekt, `EulerZiegel.app` (Menüleiste, Dock, „Über EulerZiegel“); die CLI `eulerziegel` liegt dafür unter `Contents/Helpers/` statt `Contents/MacOS/`, weil macOS Groß- und Kleinschreibung im Dateisystem nicht unterscheidet. Modul, Targets, Schemes und Bundle-ID bleiben `EulerZiegelApp`; eine bestehende Befehlszeile einmal neu einrichten. README, Projektkontext und Experiment `docs/Experimente/AppName/` nachgezogen.
- [VI] Doku: Glossar „Laufanzeige“; Projektnotizen nennen M20–M25 als abgeschlossen, danach GitHub und Storage.

## [0.52.0] - 2026-12-29

- [VI] Anwendung 0.52.0 (Build 71), Core 0.23.0 (Build 29) unverändert.
- [VI] Doku: Diagrammliste verlinkt die SVGs (auf GitHub direkt sichtbar) und dahinter die Mermaid-Quelle; `index.html` bleibt die lokale Kachelübersicht. AGENTS.md: neue Diagramme beim Merge auch in `README.md` und `index.html` des Ordners eintragen.
- [VI] Doku: README-Bilder erneuert: Holzmodell ohne Küche, Zählreihe mit „Lauf“ in der Seitenleiste und `example.sqlite` statt der Dev-Datenbank.
- [VI] GUI: Der Bereich „Core“ in Scan und Prüfung heißt jetzt „Lauf“ wie das Menü, mit Tachonadel statt CPU-Symbol; im Code `ScanPane.run`, `RunPane` und `RunActivityView` (vorher `CorePane`, `CoreActivityView`); GUI-Diagramm neu gerendert. Anleitung, Glossar („Laufanzeige“) und README nachgezogen; „Core“ bleibt dem Framework vorbehalten.

## [0.51.0] - 2026-12-29

- [VI] Anwendung 0.51.0 (Build 70), Core 0.23.0 (Build 29) unverändert.
- [VI] CLI: `--manpage` zeigt die Manpage im Terminal formatiert mit `man` an; umgeleitet (Datei, Pipe) gibt es weiter den Quelltext im Format man(7) aus.
- [VI] CLI: `--help` verweist für die Bedienung auf `man eulerziegel` statt auf den nicht mehr vorhandenen README-Abschnitt CLI; das App-Archiv enthält kein README.
- [VI] Doku: README mit Abschnitt „Ergebnis“ (N(X) bis 10⁹, Prüfstand, Laufzeit bis 10⁸, Bild der Zählreihe), Holzmodell unter „Entstehung und Dank“ und „Weiterlesen“ in „Zum Benutzen“ und „Zum Mitdenken“ mit Hinweis auf die Doku als Lerntagebuch. Prinzipien: Regeln wachsen mit der Erfahrung, geänderte Grundsätze erhalten eine Changelog-Zeile. Forschungslog: schräge Fläche der Ecke 240 × 117 × 44 ist kein Heron-Dreieck.
- [VI] GUI: Die Ziegelliste im Scan sortiert vorgegeben nach a absteigend, neue Funde stehen oben; Aufwand je Übernahme unverändert. Die Tests `tableSorting`, `stopFlushesPendingRows` und `bufferedRowsArePublished` erwarten die neue Reihenfolge. Datenbank → Ziegel: 6 pt Abstand zwischen Pane-Kopf und Auswahl „Reihe“.
- [VI] GUI: Die Skizze in „Dimensionen“ führt alle drei Flächendiagonalen in die vordere obere rechte Ecke; README-Bild `docs/bilder/ziegel.png` neu gerendert.

## [0.50.1] - 2026-12-29

- [VI] Anwendung 0.50.1 (Build 69), Core 0.23.0 (Build 29) unverändert. Tests nach Bereichen wie `Sources/`: `Tests/Core/Unit`, `Configuration`, `Storage`, `CLI`, `GUI` und `Shared` bilden `EulerZiegelCoreTests`, `Tests/Core/Performance` bildet `EulerZiegelPerformanceTests`. Gemeinsame Testhilfen (`searchAll`, `projectRoot`, `temporaryFileURL`, `temporaryStoreURL`, `removeStore`) stehen in `Tests/Shared/TestSupport.swift`; die Testreferenz liegt unter `Tests/Storage/Testreferenz/`.
- [VI] Projektnotizen: Storage-Zeitfenster nach der Veröffentlichung auf GitHub; `restartBruteForce` unter C zur Beobachtung.
## [0.50.0] - 2026-12-29

- [VI] Anwendung 0.50.0 (Build 68), Core 0.23.0 (Build 29) unverändert. Datenbank in Eigenregie: Die zentrale Datenbank unter `~/Library/Application Support/EulerZiegel/` entfällt, weil sie im Dialog der GUI kaum erreichbar war. Die GUI wählt Ort und Namen in „Neu…“ und „Öffnen…“ und öffnet beim Start wie bisher `EULERZIEGEL_STORE` oder die zuletzt offene Datei. Die CLI braucht `--store <Datei>`; ohne Pfad gilt `EULERZIEGEL_STORE`, sonst bricht sie mit einem Hinweis ab (`StoreError.missingLocation`). `StoreLocation.central` heißt `fromEnvironment` und liefert nil ohne Variable. Eine vorhandene Datei unter Library verschiebt [VI] selbst.
- [VI] CLI: `--store` und `--stats` erkennen auch kurze Optionen wie `-q` als nächstes Argument; bisher wurde `--store -q` zur Datei `-q`. Neuer Fall im Test `cliStore`.
- [VI] Doku: README, Ergebnisablage, Anleitung, Manpage und Glossar ohne „zentrale Datenbank“; die Beispiele setzen `EULERZIEGEL_STORE` oder nennen eine Datei.
## [0.49.0] - 2026-12-29

- [VI] Anwendung 0.49.0 (Build 67), Core 0.23.0 (Build 29) unverändert; Meilenstein M25 „Tests sichten“, Befundliste `docs/Entwuerfe/Tests.md` alle wie empfohlen. Volle Suite dreimal hintereinander grün in je rund 94 s (vorher 93,8 s), 645 bestandene Fälle; Produktivcode unverändert.
- [VI] M25: Doppelte Vergleiche entfallen: `legPairsMatchIndependentEnumeration`, `boundedBricks` (D1, D2), `searchCounts`, `bruteForceFilterCombinations` (D3, D4) und `parallelAndBoundaries` (D5). `algorithmsAgree` übernimmt ihre fehlenden Grenzen und die unabhängige Gegenprobe (naive Ziegel- und Paarzählung bis 480), `boundedAndNarrowRanges` prüft kleine Bereiche zusätzlich mit Paketgröße 1 und 1.000.
- [VI] M25: Alle Tests tragen einen deutschen Anzeigenamen (L1). Gemeinsame Testhilfen `projectRoot` und `temporaryFileURL(prefix:extension:)` ersetzen vier bzw. acht gleiche Ketten (L2, L3).
- [VI] M25 R1: `restartBruteForce` war in 53 Läufen nicht reproduzierbar rot. Das Fehlerbild passt zu einem ersten Lauf, der endet, bevor die Anzeige ein aktives Paket meldet; der erste Lauf reicht jetzt bis 50.000 statt 12.000 und wird wie bisher beim ersten sichtbaren Paket gestoppt.
- [VI] README: Abschnitt „Entstehung und Dank“ nennt das Video von DorFuchs und dessen Python-Skript als Ausgangspunkt.
## [0.48.0] - 2026-12-28

- [VI] Anwendung 0.48.0 (Build 66), Core 0.23.0 (Build 29) unverändert; Meilenstein M24 „Profile sichten“, Befundliste `docs/Entwuerfe/Profile.md` alle wie empfohlen. Alle verbliebenen Profile laufen vollständig (Golden, Coverage und Vergleich je 5 Ziegel, 100mil-Release und Profiling je 1.884), Unit-Tests grün.
- [VI] M24: `CLI-Debug/Parallel.json`, `CLI-Release/Compare.json` und `CLI-Release/Benchmark.json` entfallen, weil sie niemand nutzte (P3–P5); parallele Läufe und den Vergleich aller Suchwege bis 1.000 prüfen die Unit-Tests. `CoreTests/vergleich.json` heißt `Vergleich.json` (P8).
- [VI] M24: Jedes Profil nennt seinen Zweck in `note`, der Profilname entspricht dem Dateinamen (`Coverage`, `100mil-Release`, `Vergleich`; N1, N2, P6). `docs/Profilformat.md` verweist darauf und auf die Ordner.
- [VI] Ideen-Eingang: Ort der zentralen Datenbank unter `~/Library/Application Support` nochmals besprechen.
## [0.47.0] - 2026-12-28

- [VI] Anwendung 0.47.0 (Build 65), Core 0.23.0 (Build 29) unverändert; Meilenstein M23 „Configuration sichten“, Befundliste `docs/Entwuerfe/Configuration.md` alle wie empfohlen. Debug und Release bauen ohne Warnung, Unit-Tests grün, alle Profile unter `Profiles/` laden unverändert.
- [VI] M23: Profile mit `run.minEdge` werden nicht mehr gelesen; das Feld gilt dort wie jedes unbekannte Feld als Fehler (C1). Kein hinterlegtes Profil nutzte es noch.
- [VI] M23: Die Einzelwert-Init von `RunProfile` liegt im Testtarget; die CLI beginnt mit `RunProfile()` (C2). `batchCount`, `tune` und `suggestParallelism` von `RunProfile.Run` stehen in `PackageTuning.swift`, `RunProfile.swift` enthält nur das Profilformat (C3). Übrige Typen behalten (C4–C8).
- [VI] Projekt: Die Skriptphase „Instruments-Profil“ des CLI-Targets kopiert `Profiles/CLI-Release/Profiling.json` neben die ausführbare Datei. Sie ersetzt die Phase „Copy Files“, die eine eigene Gruppe „Instruments-Profil“ im Navigator brauchte. Das Profil erscheint nur noch unter `Profiles`; die Aktion „Profile“ bleibt unverändert.

## [0.46.0] - 2026-12-28

- [VI] Anwendung 0.46.0 (Build 64), Core 0.23.0 (Build 29) unverändert; Meilenstein M22 „Datenbank sichten“. Prüfung: Kopien von `Daten/dev.sqlite`, `Daten/paketzeiten.sqlite` und `Daten/iMac14-2/dev.sqlite` (Version 4, migriert auf 10) öffnen ohne Befund. Die leere zentrale Datenbank aus 0.3.0 trägt Version 4 mit dem Aufbau von Version 3 und lässt sich nicht migrieren; sie bleibt unberührt bei [VI].
- [VI] M22 Schritt 4 (GUI): Die App findet ihre Datenbank wie die CLI. Beim Start öffnet ein Fenster `EULERZIEGEL_STORE`, sonst die Datenbank, die beim letzten Beenden offen war (`openStorePath`); nach „Schließen“ startet es ohne Datenbank. Eine Datenbank aus der Umgebung wird nicht gemerkt, damit die Release-App ohne Variable nicht die Dev-Datenbank öffnet. „Neu…“ schlägt den Ordner der zentralen Datenbank vor. Die Schemes `EulerZiegelApp` und `EulerZiegelApp (Release)` setzen `EULERZIEGEL_STORE` auf `Daten/dev.sqlite`, sodass Debug-App und `ezd` sie teilen. Neue Tests `launchReopensDatabase` und `launchUsesEnvironment`; Unit-Tests 651/651.
- [VI] M22 Umsetzung (Storage), Befundliste `docs/Entwuerfe/Storage.md` alle wie empfohlen. Die Protokolle `SearchStore` und `CheckStore` entfallen, ihre Doku steht an `SQLiteStore` (S1). Später andocken: ein gemeinsames Protokoll erst mit einer zweiten Ablage, etwa MariaDB. AGENTS.md sagt jetzt „Die Ablage bleibt außerhalb des Core“.
- [VI] M22: Reine Testhilfen entfallen oder liegen im Testtarget: `record(_:run:)`, `checksum(seriesID:edges:)`, `BrickList.header` (S2–S4). `Coverage.joined` ersetzt die beiden `joined` aus `HeldSearch` und `StoredCheck`, `HeldSearch.pieces` nutzt `Coverage.missing` (S7). `Contract.series` nutzt `SQLiteStore.optionsText` (S20). Die Meldungen von `StoreError` sind lokalisierbar (S16).
- [VI] M22: `SearchRun` heißt `RunRecord`, `SearchRunStatus` heißt `RunStatus`, Datei `RunRecord.swift` (S13). Der Typ beschreibt Such- und Prüfläufe; `Run` war mit `RunProfile.Run` schon vergeben. Das Schema bleibt gleich.
- [VI] M22: `SQLiteStore.swift` bleibt eine Datei, weil sonst private SQLite-Hilfen intern sichtbar würden (S17 gestrichen). Neu ist eine Inhaltsübersicht im Typkommentar; `finish(run:)` steht unter „Suchlauf ablegen“. Die Tabellenliste nennt jetzt auch `external_checks` und `package_times`.
- [VI] Glossar: „Lauftyp“ entfällt zugunsten von „Laufart“ (Suchlauf oder Prüflauf; die Nachprüfung ist ein Prüflauf mit Option). Regel [CA]: „-art“ benennt eine fachliche Wahl (Laufart, Ausführungsart), „-typ“ einen Swift-Typ (Filtertyp). Ideen eingeordnet: Datenbankort der GUI in M22, Plauderstunde Gauß in B, Prüfung mit „Double-Length“ verworfen.

## [0.45.0] - 2026-12-28

- [VI] Anwendung 0.45.0 (Build 63), Core 0.23.0 (Build 29); Meilenstein M21 „Core sichten“. Nächste Meilensteine M22 Datenbank, M23 Configuration, M24 Profile und M25 Tests sichten; die Idee „Tests sichten“ und der C-Eintrag zu `restartBruteForce` gehen in M25 auf.
- [VI] M21 Laufzeitwächter (Core): Das Target `EulerZiegelCore` richtet alle Funktionen auf 64 Byte aus (`OTHER_SWIFT_FLAGS = -Xllvm -align-all-functions=6`, Debug und Release). Anlass: `testBruteForceSidePairsParityResidues` brauchte nach K6/K7 0,30 statt 0,175 s, bei Byte für Byte gleichem Maschinencode, der nur 4 Byte versetzt lag. Mit dem Schalter sind alle 30 Wächter im Rahmen, und die Messungen hängen nicht mehr von fremdem Code ab, der davor liegt. Den Schalter übernimmt nur ein frischer Build; ein inkrementeller Build behielt die alte Lage ([Forschungslog](docs/Forschungslog.md)).
- [VI] M21 K21 (Core): Sichtbare Core-Texte sind lokalisierbar. Dazu gehören Fehlermeldungen, Titel von Verfahren und Ausführungsart, Zusammenfassungen und Phasen der Suchwege, Optionsachsen und Filterzähler. Sie stehen im String Catalog `Sources/Core/Localizable.xcstrings` des Frameworks und werden mit `String(localized:bundle: #bundle)` aufgelöst. Kanten erscheinen in Meldungen ohne Tausenderpunkte. Ausgenommen sind `preconditionFailure`-Texte.
- [VI] M21 K22 (Core): „Bereichsgröße“ heißt in der Meldung `invalidParallelConfiguration` und in den Kommentaren „Paketgröße“.
- [VI] M21 K1–K4 (Core, Storage): Ablagewissen liegt in Storage. `Coverage`, `StoreError` und `Contract.series` sind in `Sources/Storage/Coverage.swift` umgezogen. `EulerCore.Check` heißt jetzt `CheckResult` (`Sources/Storage/CheckResult.swift`). Das Diagramm `core/Uebersicht` und `anwendung/Uebersicht`, die Core-Schnittstelle, die Ergebnisablage und das Glossar sind nachgezogen.
- [VI] M21 K17 (Core): `firstPartner(of:minimum:)` und `countLowerBoundSkips` stehen im Namensraum `BruteForce`.
- [VI] M21 K19 (Core): `CoreGlobal` entfällt. Die Konstante samt Zahlenvertrag steht jetzt direkt an `EulerCore.maximumEdge`.
- [VI] M21 K9 (Core): `Brick.multiples(upTo:)` ist eine Testhilfe in `GaussianSearchTests.swift`. Die spätere Andockstelle steht beim Storage-Eintrag „Ableitung skalierter Ziegel“.
- [VI] M21 K6/K7 (Core): Die ungelesenen Fortschrittsfelder `Snapshot.longestRange` und `PackageTimes.lastSeconds` entfallen.
- [VI] M21 Schritte 1–2: Befundliste `docs/Entwuerfe/Core.md` mit K1–K23, alle entschieden: wie empfohlen, K13 Weg A (Anzeigenamen bleiben im Core).
- [VI] CLI und GUI nennen die Build-Konfiguration nur noch in Debug-Builds: `eulerziegel --version` endet dort auf „, Debug“, das Info-Fenster der App zeigt „Debug“; Release-Builds bleiben ohne Zusatz, damit „Release“ nicht verwirrt. Die Laufdaten in der Datenbank halten `debug` bzw. `release` weiter fest.
## [0.44.0] - 2026-12-28

- [VI] Anwendung 0.44.0 (Build 62), Core 0.22.0 (Build 28); Meilenstein M20 „Bedienung und Ausgabe sichten“.
- [VI] M20 Schritt 7: Diagramm `gui/Aufbau` auf den Stand gebracht (Fuß der Seitenleiste mit `StoreControls`, `CommandLinePanels`, `PaneStack`, `DimensionsScanPane`, `StoreView`); Glossar neu „Bereich der Ansicht“ und „Bereichsstapel“ [CA].
- [VI] M20 Schritt 6: Neu `docs/Prinzipien.md` mit gängigen Prinzipien für Code und App-Design in acht Familien (Entwurf und Abstraktion, Struktur und Sprache, Korrektheit und Daten, Performance, Nebenläufigkeit, Tests, Arbeitsweise, App-Design), je Zeile Einsatz, Grund, Stufe (Standard, Exot, verboten), Anker in AGENTS.md und Vorliebe [VI] (geschätzte mit [CA]). Aufgenommen sind die Dreierregel fürs Bündeln, „kleine Skripte zweckmäßig“, „Rahmen vom Entwurf, Maße von der Sprache“ und „Starrheit und Dynamik“; als verboten u. a. Sammeltypen für Maße, Schichten nach Technik, Combine und erzwungenes Auspacken. Der Mauerverband erscheint nur einmal als Bild [VI]. AGENTS.md: Abschnitt „Entwurfsprinzipien“ verweist auf die Datei und behält die Entscheidungen [VI]; die Dreierregel steht bei „Abstraktion nur mit konkretem Anlass“; Doku-Kanon ergänzt.
- [VI] M20 Schritt 5: AGENTS.md von 280 auf 261 Zeilen gekürzt, ohne Regel aufzugeben. Zusammengelegt: „Keine fachlich unabhängigen Änderungen“ und „Keine eigenmächtigen Umbauten“ (Arbeitsweise), „Korrektheit vor Struktur“ in die Projektregel zur Korrektheit, „Minimal-invasive Änderungen“ in „Aufräumen gehört zur Aufgabe“, die Abschnitte „VI“ und „CA“ zu „Kürzel“. Gestrichen als Doppelung oder Lehrbuch: CHANGELOG-Hinweise außerhalb des Doku-Kanons, „Außen flexibel, innen konkret“ (steht unter Architektur), SOLID-Einleitung, Git-Aufbau der Commit-Message, DocC-Gliederung. Prüfregel jetzt „Code bauen (GUI in Debug und Release) und betroffene Tests ausführen“. Die Entwurfsprinzipien wandern in Schritt 6 nach `docs/Prinzipien.md`.
- [VI] M20 (GUI): Das Mindestmaß 480 × 560 von Lauf- und Datenbankansicht entfällt; es war doppelt und wirkungslos, weil das Mindestfenster 960 × 620 neben der breitesten Seitenleiste mehr Platz lässt. Entscheidung [VI] zur Grenze zwischen Starrheit und Dynamik: wenige feste Zahlen am Ort ihrer Wirkung, erst streichen, dann benennen, keine Sammeltypen für Maße (Vorschlag `WindowLayout` verworfen); Regel bei M20 Schritt 6 für `docs/Prinzipien.md` vorgemerkt. Debug und Release ohne Swift-Warnung.
- [VI] M20 Schritt 4 (Doku, CLI): README als Einstieg von 541 auf 118 Zeilen: oben die Skizze des kleinsten Ziegels (`docs/bilder/ziegel.png`, aus `BrickSketch` gerendert) mit dem Satz zur offenen Raumdiagonale [CA], dann Ziele, Verfahren, Installieren, Schnellstart CLI und App, Weiterlesen, Entwicklung, Lizenz. Der überholte Satz „die dauerhafte Speicherung ist noch offen“ entfällt. Die Bedienung der App steht in neu `docs/Anleitung.md`, Ablage, Fortsetzen, Prüfen und Schema in neu `docs/Ergebnisablage.md` (beide aus der README übernommen), die Quellstruktur nur noch in AGENTS.md. CLI: Die Manpage trägt die ausführlichen Optionstexte der README (Feld `CLIOption.details`, Standardwerte aus dem Code: `CLIOptions.defaultRanges`, `CLIOptions.briefBrickEnds`, Core-Defaults) und die Abschnitte zu Fortschritt und Pause. AGENTS.md: Doku-Kanon und Regel „Bedienung in `docs/Anleitung.md`, CLI-Einzelheiten in der Optionstabelle“. Verweise in Fortschritt, Core-Schnittstelle, Profilformat, Projektnotizen, Glossar und Entwürfen nachgezogen. Unit-Tests 649/649.
- [VI] M20 Schritt 3, F6 (GUI) geprüft: „Scan erweitern“ bleibt. Ohne Datenbank ist es der einzige Weg, einen ungesicherten Scan um weitere Bereiche zu ergänzen, ohne die bisherigen neu zu rechnen; ein neuer Scan fragt „Verwerfen und starten“. „Fortsetzen“ leistet dasselbe erst mit Datenbank. Damit ist die Bedingung der Entscheidung (nichts geht verloren) nicht erfüllt.
- [VI] M20 Schritt 3, F2 (GUI): Der Fuß der Seitenleiste ist eine Zeile: Name der geöffneten Datenbank (sonst „Keine Datenbank“) als Menüknopf mit „Öffnen…“, „Neu…“, „Zuletzt geöffnet“ und „Schließen“, Pfad im Tooltip (das Untermenü `RecentStoresMenu` teilen Fuß und Menü „Ablage“, Wunsch [VI]: kurzer Mausweg); statt Überschrift, Name und drei Knöpfen. Das Menü „Ablage“ bleibt. Neue Vorschau „Fuß der Seitenleiste“. Debug und Release ohne Swift-Warnung.
- [VI] M20 Schritt 3, F15 (GUI): Die Reihen-Tabelle hat wie `--series` sieben Spalten: Reihe, Größte Kante, Abgedeckt, Lücken, Ziegel, Geprüft, Abweichend, mit festen Breiten, sodass sie in die Detailspalte des kleinsten Fensters (etwa 760 breit) passt (G2 damit erledigt). Entfallen: Bereiche und Kleinste Kante ab (stehen im Reihennamen), Offen (bei den Lücken) und die vier Prüfstufen, die jetzt der Tooltip bei „Geprüft“ nennt. Debug und Release ohne Swift-Warnung.
- [VI] M20 Schritt 3, F13 (GUI): „Fortsetzen…“ eines Suchlaufs bleibt neben dem der Reihe, weil es die geplante Auswahl übernimmt (etwa nach einem Zeitbudget). Ein gewählter Suchlauf nennt jetzt „Auswahl inzwischen vollständig“ oder „noch N Kanten offen“ (`StoreViewModel.openEdges`, gegen die heute abgedeckten Bereiche der Reihe, neu gelesen bei geändertem Bestand); „Fortsetzen…“ erscheint nur bei offenem Rest und nicht während der Lauf noch rechnet, statt nach dem Status. Der Status bleibt unverändert. „Wiederholen…“ bleibt. Test `StoreViewModelTests/openEdges`.
- [VI] M20 Schritt 3, F21 (GUI): „Dimensionen“ zeigt nur noch den gewählten Ziegel oder den größten Fund: Schrägbild mit Kanten a, b, c und gestrichelten Flächendiagonalen, daneben Kanten, Flächendiagonalen, Maße bei 1 mm je Kanteneinheit und Volumen mit einem Vergleichsobjekt als Text (Entscheidung [VI]: Name statt Smiley, eindeutig und lokalisierbar). Entfallen: Sammlung mit Gesamtvolumen und Würfelkante, Größenleiter samt Zeiger und Reichweitenstreifen (`SizeLadder`, `CollectionSummary`, `VolumeReference.ladderPosition`, `DimensionSummary.totalVolume`/`cubeEdge`/`pointer`), Glossar „Würfelkante“, Test der Größenleiter. Unit-Tests 648, davon `restartBruteForce` in der vollen Suite zeitweise rot (bekannt), einzeln grün.
- [VI] M20 Schritt 3, F19 (GUI): Laufanzeige verschlankt. Oben bleiben Zustand, Fortschritt, Restzeit, Ziegel, „gesichert“ und Pakete; Kanten/s, offene Kanten und die Balken je Worker stehen unter „Details“. Die Automatik der Balken entfällt samt Hase (`BarsMode`, `slowLatched`, `packagesFast`, `fastPackageSeconds`): ein Schalter „Balken je Worker“ an/aus, anfangs aus, bleibt über Läufe erhalten (`activityBarsShown`). Glossar: „Balken je Worker“ statt „Balkenschalter“ und „Drehzahlmesser“. Andockstelle der Automatik unter „Geparkt“. Debug und Release ohne Swift-Warnung.
- [VI] M20 Schritt 3, F10/F11 (GUI): Neue Karte „Erweitert“ in Scan und Prüfung (`AdvancedSection`) mit Workerzahl, Paketgröße, Priorität und Add-ons, anfangs eingeklappt mit einer Zeile der aktuellen Werte. Die Karte „Lauf“ bzw. „Ausführung der Prüfung“ behält „Automatisch abstimmen“ und „Zeitbudget“. Die beiden Add-on-Karten sind in `AddOnFields` aufgegangen; `ParallelismFields` ohne Abstimmungsschalter und ohne Parameter `sizeLabel`. Neue Vorschau für `ProfileEditor`. Debug und Release ohne Swift-Warnung.
- [VI] M20 Schritt 3, F1 (GUI): Die Datenbank besteht wie Scan und Prüfung aus Bereichen (Reihen, Läufe, Ziegel, Statistik) unter dem Titel „Datenbank“; die Seitenleiste schaltet sie ein und aus, ⌘-Klick nimmt weitere hinzu, die Regel aus G1 gilt auch hier, zu Beginn ist „Reihen“ offen. Der Bereichsstapel aus `ScanView` ist dafür allgemein geworden: `PaneStack` und `PaneLayout<Pane>` in `Shared/PaneStack.swift` mit dem Protokoll `StackPane` (Mindesthöhe, Anteil), `ScanPane` und das neue `StorePane` (ersetzt `StoreDestination`) bilden die Bereiche. `StoreView` ist der Rahmen der Datenbankansicht und liest den Bestand einmal für alle Bereiche neu. In „Reihen“ und „Läufe“ behält die Tabelle mindestens 120 Höhe; Abdeckung, Lücken und Laufdetails darunter rollen bei wenig Platz (`TableDetails`), die Knöpfe bleiben sichtbar (Sichtprüfung [VI]: die Laufdetails hatten die Tabelle verdrängt). Unit-Tests 649/649, Debug und Release ohne Swift-Warnung.
- [VI] M20 Schritt 3, G1 (GUI): Die Laufansicht startet nur mit offenem „Profil“. Reichen die Mindesthöhen der offenen Bereiche nicht für die Fensterhöhe, klappt das Öffnen eines Bereichs (Kopfzeile oder ⌘-Klick in der Seitenleiste) die übrigen zu (`ScanPaneLayout`, Höhe aus `ScanView`); keine feste Fenstergröße. Seitenleiste 160 bis 300 breit, anfangs 200 (Sichtprüfung [VI]; `.navigationSplitViewColumnWidth` wirkt nur nach `.toolbar(removing: .sidebarToggle)`, vorher galt das Systemminimum 140), damit „Bestand und Prüfung“ und „Abweichungen“ nicht abgeschnitten werden. Debug und Release ohne Swift-Warnung.
- [VI] Vervollständigung braucht nur zsh, nicht Oh My Zsh: `--install` nennt ohne `compinit` in `~/.zshrc` (und ohne Oh My Zsh) zusätzlich `autoload -Uz compinit && compinit`, weil das zsh von macOS Vervollständigungen sonst nicht lädt.
- [VI] Experimentskripte nach der CLI-Umstellung geprüft: Alle genutzten Optionen gibt es weiter. `Laufabstimmung.py`, `EuclidFortschritt.py` und `UnterkanteBruteForce/unterkante-vergleich.py` lasen `Euler-Bricks:` und `Brick(a: …)` und lesen jetzt `Ziegel:` und die Ziegelliste „a × b × c“ mit `-v` (Rechner, Tripel). Alte Referenzdateien von `EuclidFortschritt.py` außerhalb des Repos passen nicht mehr zum neuen Ziegelformat. Swift-Dateien unter `docs/Experimente/` nutzen den Core direkt und sind nicht betroffen.
- [VI] `--version` und `--help` nennen die Build-Konfiguration (Debug oder Release) wie das Info-Fenster der App.
- [VI] F28 in der GUI: Menü „EulerZiegelApp“ mit „Befehlszeile einrichten…“ und „Befehlszeile entfernen…“; beide fragen nach, rufen die CLI im App-Paket mit `--install` bzw. `--uninstall` auf und zeigen deren Meldungen (`CommandLinePanels`). Der Hinweis auf `PATH` entfällt auch, wenn `~/.zshrc` oder `~/.zprofile` `.local/bin` schon nennen, weil eine App den `PATH` der Shell nicht erbt. Unit-Tests 649/649, GUI in Debug und Release ohne Warnung.
- [VI] M20 Schritt 3, F28 Befehlszeile einrichten (CLI): `--install` verlinkt `~/.local/bin/eulerziegel` auf das aufrufende Binary (`ez --install` Release, `ezd --install` Debug, im Archiv die CLI im App-Paket) und schreibt Manpage `~/.local/share/man/man1/eulerziegel.1` und zsh-Vervollständigung als Kopie; eine eigene `_eulerziegel` in einem Oh-My-Zsh-Plugin wird aktualisiert statt verdoppelt. `--uninstall` entfernt nur, was eine Kennzeile „Erzeugt mit: eulerziegel“ trägt, und den Link nur auf ein Binary namens `eulerziegel`. Neu `--manpage`: Manpage im Format man(7), Optionsteil aus der Optionstabelle, dazu Beschreibung, Pause und Abbruch, Exitcodes, Umgebung, Dateien und Beispiele. Das Zuhause folgt `$HOME`; `~/.zshrc` bleibt unberührt. README: Abschnitt zur Vervollständigung durch „Befehlszeile einrichten“ ersetzt. Unit-Tests 649/649.
- [VI] M20 Schritt 3, Teil 2 (CLI-Ausgabe): Die Optionstabelle `CLIOptionTable` ist einzige Quelle für `--help` (Gruppen, höchstens 80 Spalten), die zsh-Vervollständigung und die Prüfung unbekannter Optionen; Fehler nennen die Option und verweisen auf `--help` (O1, O2). Gemeinsamer Tabellenschreiber `CLITable` für `--series`, `--stats` und `--capabilities`: ausgerichtet mit deutschen Zahlen und auf Terminalbreite gekürzt, mit `--tsv` als Tabulatortext mit Schlüsselköpfen, Dezimalpunkt und Sekunden; ein Suchlauf endet mit `--tsv` in einer Endzeile (`ergebnis`, `ziegel`, `dauer_s`, …; `kanten_s` nur mit Fortschritt). Ausgabestufen `-q` (Ergebnis, Ziegel, Dauer) und `-v` (Einstellungen, Tripel, Laufzeitanalyse, Rechenzeiten, Prüfspalten); Start- und Endblock im Standard auf wenige Zeilen gekürzt, die Prozesskennung steht nur noch mit `-v`; die Meldung nach Ctrl-Z nennt `fg` und `bg`. Ziegelliste erst ab mehr als zehn Ziegeln gekürzt (fünf vorn, fünf hinten). `--capabilities` in zwei Tabellen (Achsen, Add-ons des Suchwegs) (O3–O9). Messskripte `Suchraumanalyse/messen.sh` und `EuclidAddOnVergleich/ab-messung.py` lesen die Dauer aus der TSV-Endzeile; `ab-messung.py` las das alte Format schon nicht mehr. Läufe-Tabelle der GUI mit Status und Art gleich nach dem Start (G4). Manpage aus der Optionstabelle in F28 aufgenommen, die README soll darauf verweisen. Unit-Tests 645/645, Debug und Release ohne Swift-Warnung.
- [VI] M20 Schritt 3, Teil 1 (GUI aufräumen): Knopf „Neu laden“ entfällt, die Automatik alle 5 s genügt (F25). Titelzusatz „Debug/Release“ und die Bedingung `$(CONFIGURATION)` entfallen; Debug-Builds tönen die ganze App orange (`.tint`), das Über-Fenster nennt die Konfiguration (F26). Menü „Hilfe“ enthält nur noch die Befehlssuche des Systems (F27). „Übernehmen…“ bei den Lücken entfällt, „Fortsetzen…“ der Reihe rechnet ebenso nur die Lücken (F12). Statistik: Zählreihe oben, Pfad und Schemaversion unten; das Diagramm „Ziegel/s je Suchweg“ samt `SQLiteStore.packageRates` entfällt, die Auswertung bleibt bei `Paketzeiten/auswerten.py` (F18). Begriffe: GUI „Ausführungsart“ für `mode`, Glossar ohne „Ausführungsmodus“, neuer Eintrag „Abstimmung“ [CA], Vervollständigung `--algo` „Algorithmus“ (F9, F10). Unit-Tests 640/640, Debug und Release ohne Warnung.
- [VI] Befundliste `docs/Entwuerfe/Bedienung.md` vollständig entschieden (F1–F28, O1–O9, G1–G3) und auf Widersprüche geprüft. Wichtigste Entscheidungen: Datenbank ebenfalls aus Bereichen (F1); gemeinsame Tabellenausgabe der CLI mit `--tsv` für Skripte und Ausgabestufen `-q`/`-v` (O3, O9); Befehlszeile einrichten nach `~/.local/bin` mit Vervollständigung (F28); im kleinen Fenster nur ein offener Bereich (G1). Prinzipientabellen kommen in eine eigene Datei `docs/Prinzipien.md`.
- [VI] Meilenstein M20 „Bedienung und Ausgabe sichten“ (App 0.44.0, Core bleibt 0.22.0) geplant: GUI und CLI ohne neue Funktionen auf intuitive Benutzung, mehrfache Wege, Grundvollständigkeit und schlanke, größengerechte Ausgabe sichten; ABC-Einstufung je Funktion für spätere iPad- und iPhone-Entscheidungen; README für GitHub abspecken, nach Besprechung.

## [0.43.0] - 2026-12-27

- [VI] Anwendung 0.43.0 (Build 61), Core 0.22.0 (Build 28); Meilenstein M19 „Laufzeitwächter und Filterstatistik“.
- [VI] Rückbau der Anschauung der Suchmechanik nach Durchsicht am Zielbild [VI]; das Suchraumbild nahm im Bereich „Filterstatistik“ zudem zu viel Platz ein. Entfernt: Suchraumbild (`SearchSpaceMap`, `SearchSpaceMapView`), gewichtete Filterstatistik mit Speicherbalken (Hook `countCombinations`, `CombinationCause`, fünf `…Combinations`-Felder in `FilterStatistics`, `FilterStatisticsText.combinationSegments`) und `EulerCore.CombinationFates` mit der Fähigkeit `ClassifiesCombinations` und `Path.classifiesCombinations`, samt Tests, Texten im String Catalog, Glossar „Suchraumbild“, „Verworfene Kantenkombinationen“, „Schicksal“, README-Absätzen, CoreSchnittstelle und Diagrammen `Hooks`, `Suchwege`, `gui/Aufbau`. Die Core-Dateien stehen wieder wie vor `1a08504`; erhalten bleibt die `withFilter`-Korrektur (Unterkante nur bei `lowerBound=on`). Es bleiben die Filterstatistik im eigenen Bereich, das gemeinsame Raster der Zählerliste und die festen Stellen der Anteile (`combinationShareText`). Rückbau als neue Commits statt Reset, damit die Entscheidung nachvollziehbar bleibt [VI]. Unit-Tests 640/640, Laufzeitwächter 30/30 im Rahmen. Andockstelle in den Projektnotizen unter „Geparkt“; das Add-on „Spur“ ist dort aufgegangen.
- [VI] M19 abgeschlossen als „Laufzeitwächter und Filterstatistik“ statt „Suchraum verstehen“. Nach Durchsicht am Zielbild [VI]: Das Suchraumbild und die Filterdichten erklären die Suchmechanik, nicht die Ziegel, und bringen für Zählung N(X), Schranken und Formen wenig. Behalten: Laufzeitwächter und die Filterstatistik im eigenen Bereich; gewichtete Filterstatistik, `CombinationFates` und Suchraumbild anschließend zurückgebaut (siehe Rückbau-Eintrag). Verworfen: Abspielen wie Tetris, Schicht je a, 3D-Schacht (bei Bedarf extern in GeoGebra), Filterdichten in der Suchraumanalyse, `--stats` als CSV/JSON und bereichsweise Ausgabe großer Ergebnismengen (Ziegel sind selten, der Speicher reicht). Die Zählreihe wird zunächst extern per SQL in TablePro oder Python ausgewertet (Backlog B, Storage).
- [VI] Regel „Vorhandene Werkzeuge zuerst“ in `AGENTS.md`: Auswertungen, Exporte und Anschauungen zuerst mit vorhandener Software außerhalb der App erproben; erst wenn sie sich bewähren, entscheidet [VI] über eine Aufnahme in den Code, damit nicht zu viel Bewegung in den Code kommt.
- [VI] `docs/diagramme/index.html` zeigt alle acht Diagramme mit anklickbaren Vorschauen direkt im Browser ohne Webserver.
- [VI] M19 Schritt 1.1: Suchraumbild „Millimeterpapier“ im Bereich „Filterstatistik“ über dem Speicherbalken, zunächst als stehendes Bild (Entscheidung [VI]; Abspielen in a-Reihenfolge bleibt eigener Schritt). Configuration: `SearchSpaceMap` färbt je Paar (a, b) bis 250 die Säule aller c nach ihrem Schicksal; ein gescheitertes Paar zählt seine b − Untergrenze Kombinationen auf einmal, nur ganzzahlige Paare prüfen ihre c einzeln, daher entsteht das Bild ohne Lauf sofort. Ganzzahlige Paare erhalten die eigene Farbe „Paar ganzzahlig“ (Entscheidung [VI]), Ziegel grün mit Ring; dafür liefert der Core `CombinationFates.pairFate(a:b:)` (a6af12d). GUI: `SearchSpaceMapView` als `Canvas` mit einer Fläche je Farbe, Legende mit Feldanzahl, Hover-Zeile mit Feld, Schicksal und verworfenen Kombinationen, Hinweis „Ausschnitt bis 250“; andere Suchwege zeigen „Suchraumbild nur für …“ aus `Path.classifiesCombinations`. Berechnung außerhalb des MainActor bei Änderung von Untergrenze, Obergrenze, Suchweg oder Optionen. Test `SearchSpaceMapTests` gleicht Säulenfarben und Zählung je Schicksal mit `CombinationFates` ab; der Abgleich mit der Filterstatistik eines Laufs bleibt in `CombinationFateTests`, weil ein zweiter Satz Läufe die Suite nur verlängerte (die vermutete Verdrängung von `restartBruteForce` war es nicht, der Test scheitert unter Last auch ohne). README, Glossar „Suchraumbild“ [CA] und Diagramm `gui/Aufbau` nachgezogen.
- [VI] M19 Schritt 2: Schicksal je Kantenkombination statt Add-on „Spur“. Entscheidung [VI]: Bei Brute Force direkt folgt das Schicksal allein aus den Filteroptionen, eine Spur im Hotpath (neue Hook-Anforderungen in fünf Hook-Typen, Feld in `Batch`, Zusammenfügen im Executor, Kantengrenze) brächte erst bei SidePairs, Euklid und Gauß Neues; sie ist zurückgestellt mit Andockstelle. Core: `EulerCore.CombinationFates` berechnet für a > b > c ohne Lauf den ersten verwerfenden Filterschritt oder den Fund (`EulerCore.CombinationFate`), aus denselben Regeltypen wie die Suche (`BruteForce.Options.withFilter`); Fähigkeit `ClassifiesCombinations`, `Path.classifiesCombinations`, zunächst nur Brute Force direkt. `BruteForce.Filter` erbt `SendableMetatype` (wie `SearchPath`), weil die Berechnung den Filtertyp in einer `@Sendable`-Closure hält. Test `CombinationFateTests`: Zählung je Schicksal gleich der gewichteten Filterstatistik, Funde gleich den Ziegeln, alle acht Filterkombinationen bis 250. Hooks und Hotpath unverändert, Laufzeitwächter 30/30 grün. Glossar „Schicksal“ [CA], CoreSchnittstelle und Diagramm `Suchwege` nachgezogen; M19 Schritte 1 und 2 erledigt.
- [VI] Warnungen behoben (Debug und Release ohne Swift-Warnung). Drei lokalisierte Fehlermeldungen in Storage und Configuration setzten `Brick` bzw. Bereiche per Debug-Beschreibung ein; sie nennen nun die Zahlen selbst, z. B. „Ungültiger Fund (5, 4, 3) im Bereich 1–100“ statt „Brick(a: 5, …)“, und Bereiche mit Halbgeviertstrich („Bereich 300–200: …“). `AboutPanel.show` ist `@MainActor`, weil es `NSApp` nutzt.
- [VI] GUI: „offene Kanten N“ (vorher „offen N Kanten“) flackerte in der Laufanzeige. Der Wert pendelte zwischen Übernahme (0,1 s) und Sicherung oft zwischen 0 und N, bei 0 verschwand der Text samt Trennpunkt, und „Kanten“ wanderte mit der Stellenzahl. Der Text steht nun immer da, die Zahl am Ende; `ScanViewModel` und `CheckViewModel` sammeln den Sicherungsstand (`collectedSaveStatus`) und veröffentlichen ihn im Takt `DisplayCadence.activity`, nach dem Lauf sofort. Die Veröffentlichung heißt in beiden Modellen `publishCollected()` (in der Prüfung vorher `publishStatistics()`). Auffüllen mit Ziffernleerzeichen wieder verworfen.
- [VI] GUI: Die Anzeigetakte stehen gesammelt in `DisplayCadence` (Übernahme 0,1 s, Ergebnistabelle 0,3 s, Laufanzeige 0,5 s) statt als Zahlen in `ScanViewModel`, `CheckViewModel`, `RunControls`, `CorePane` und `CheckForm`. Zentral nur, was dieselbe Absicht hat; die 0,5 s Ruhezeit beim Tippen in `DimensionsPane`, `WriteBuffer` und CLI bleiben lokal. Die Filterstatistik wird nun wie „Dimensionen“ gesammelt und im 0,5-s-Takt veröffentlicht; vorher zeichnete der Bereich „Filterstatistik“ bis zu zehnmal je Sekunde neu.
- [VI] GUI: Pause der Prüfung wartete bei vielen kurzen Teilstücken lange („noch 136.291 Teilstücke offen“, Brute Force direkt, Paketgröße 1, 10 Worker). Die Prüfung lieferte jeden Batch und jedes Prüfergebnis einzeln per `await` auf den MainActor; der Core zählt ein Teilstück erst danach als geliefert, und während der Haupt-Thread zeichnete, staute sich der Rückstau. Wie beim Scan (`ScanInbox`, 0.39.0) nimmt nun `CheckInbox` ohne MainActor an; `CheckViewModel.drainInbox` übernimmt gebündelt alle 0,1 s, vor der Pausenbestätigung und am Ende. Test `CheckInboxTests`. Die CLI war nicht betroffen.
- [VI] GUI: Der neue Bereich heißt „Filterstatistik“ statt „Suchraum“ (`FilterStatisticsPane`, `ScanPane.filterStatistics`), weil „Filter“ in der GUI eingeführt ist und sich „Suchraum“ erst etablieren muss.
- [VI] GUI: „Fortsetzen…“ unter „Läufe“ auch für abgebrochene oder fehlgeschlagene Prüfläufe. Es wechselt zur Prüfung der Reihe und übernimmt Profilname, Prüfverfahren, Worker, Paketgröße, Priorität und die geplanten Bereiche als Einschränkung (`CheckViewModel.continueRun`), ohne Nachprüfung und automatische Abstimmung; `StoredCheck` lässt die bestandenen Pakete aus. Eine unterbrochene Nachprüfung setzt sich so nicht fort, weil die Laufdaten `recheck` nicht führen [CA]. Test `continueCheckRun`.
- [VI] GUI: Die Filterstatistik steht im eigenen Bereich zwischen Core und Ziegeln, in Scan und Prüfung gleich; er erscheint nur mit eingeschalteter Filterstatistik oder gelieferter Statistik und nimmt in M19 Schritt 3 das Suchraumbild auf. Die Karte „Filterstatistik“ in `CoreActivityView` entfällt, `CorePane` wird kürzer; die Zähler in „Details“ bleiben.
- [VI] Filterstatistik: Abschnitte des Speicherbalkens und Zähler teilen ein Raster (Bezeichnung, Wert, Anteil, Balken rechts), sodass die Zahlen untereinander stehen. „Nicht angefasst“ flackerte bei Brute Force direkt: Der Rest war Rundung getrennt summierter `Double`-Werte und gilt unter 10⁻⁹ aller Kombinationen nun als 0. Anteile an den Kantenkombinationen haben stets drei gültige Stellen, unter 0,01 % als Zehnerpotenz („2,41 · 10⁻¹³ %“, `FilterStatisticsText.combinationShareText`); vorher wechselte die Stellenzahl und mit ihr die Spaltenbreite.
- [VI] M19 Schritt 2a: gewichtete Filterstatistik. Core: Hook `countCombinations` und fünf `Double`-Felder in `FilterStatistics` zählen je Filterschritt die verworfenen Kantenkombinationen (Unterkante, Parität, Residuen, Quadratprüfung, Kathete ≡ 2 mod 4); ein gescheitertes Paar (a, b) verwirft b − Untergrenze. `FilterStatisticsText.combinationSegments` teilt alle Kantenkombinationen danach auf, Paarprüfungen der Tabelle zählen je eine, der Rest bleibt „nicht angefasst“. GUI: gestapelter Balken wie die Speicheranzeige von macOS über der Filterstatistik, darunter Legende mit genauen Zahlen. Brute Force direkt verteilt jede Kombination genau einmal (neue Tests, acht Filterkombinationen). BF SidePairs summiert die Gewichte je Kante lokal; ein Zähleraufruf je Partner kostete mit Statistik 11 %. Laufzeitwächter grün. Glossar „Verworfene Kantenkombinationen“ [CA], Diagramm `Hooks` nachgezogen.
- [VI] Core: `BruteForce.Options.withFilter` schaltet die Unterkante nur noch bei `lowerBound=on` ein; ein fehlender Schlüssel gilt wie dokumentiert als `off`. Betroffen waren nur direkte Aufrufe in Tests (`directParityCandidates` setzt die Option nun ausdrücklich).
- [VI] Laufzeitwächter: Streuungsgrenze der vier Euklid-SidePairs-Messungen von 10 bzw. 15 % auf 25 % angehoben, Rückschrittgrenze bleibt 15 %. Im Xcode-Build sprangen sie je Iteration zwischen 0,09 und 0,15 s (unter der Baseline 0,149 s); Bereich vergrößern oder Baseline aus diesem Lauf setzen hätte das nicht behoben. Ursache bleibt im C-Eintrag zu den Laufzeitniveaus.
- [VI] M19 Schritt 1: Laufzeitwächter. Die 30 XCTest-Baselines im Schema `EulerZiegelPerformance` bilden den Wächter; er fand bei Brute Force mit Add-ons +27 % (direkt) und +33 % (SidePairs) seit `ff277b6` (Forschungslog 26.12.2026). Core: Die Partnerschleife einer Kante läuft je nach Länge in zwei Fassungen; bis 2²⁰ Partner mit `WithoutInnerChecks` ohne `partner` und `checkpoint` (Abbruch und Fortschritt dann je Kante über `step`), darüber wie bisher. Ein Stop greift so innerhalb langer Kanten, ohne kurze zu bremsen; alle 30 Messungen wieder im Rahmen. Test `partnerProgress` nutzt bis 16 Kanten nun Kanten über der Schwelle. Diagramme `Hooks` und `SidePairs` nachgezogen.
- [VI] Begriffe abgestimmt: „Würfel“ steht nur noch für die Würfelkante. Die Karte „Filterstatistik“ zeigt „Kantenkombinationen im Bereich“ statt „Würfel im Bereich“; im Code heißen die Werte `combinations` (`FilterStatisticsText.combinations(in:minimum:)`, `Row.combinationShare`, `searchedCombinations`). Der Zuckerwürfel bleibt nur Vorstellungshilfe der Kantenkombination, das Kürzel „ZW“ entfällt (Glossar, README, Suchraumanalyse).
- [VI] M19 „Suchraum verstehen“ (App 0.43.0, Core 0.22.0) aus B und C gebildet, nach Durchsicht [CA]: Laufzeitwächter vor dem Core-Add-on „Spur“ (Koordinaten je Filterschritt), Suchraumbild zuerst in 2D, Filterdichten der Suchraumanalyse, `--stats` als CSV/JSON mit dem Export-Eintrag zusammengelegt; Lokalisierung der Core-Texte optional mitnehmen. Storage-Regeln im Schema nach „Geparkt“, weil ihr Anlass MariaDB zurückgestellt ist.
- [VI] Projekt: Gruppe „Recovered References“ in „Instruments-Profil“ umbenannt. Sie hält die Referenz der Kopierphase, die `Profiling.json` neben die CLI legt (`--profile @executable_path/Profiling.json` der Profile-Aktion), und muss bleiben.
- [VI] Diagramme: Die SVGs folgen der Systemdarstellung mit eigenem Dunkelmodus (Invertieren mit zurückgedrehtem Farbton, angehängt von `rendern.sh`), statt dass Safaris adaptiver Modus nur einzelne Diagramme abdunkelt.
- [VI] Diagramme `storage/Schema` und `anwendung/Uebersicht` auf Schemaversion 10 nachgezogen (Prüfsumme in `ranges`, `external_checks`, `package_times`); Doc-Kommentar von `checksTable` in `SQLiteStore` wieder an seiner Tabelle.
- [VI] Merge nach `main`: Schritt 3 gleicht alle Diagramme unter `docs/diagramme/` ab, nicht nur `core/`; der Doku-Kanon nennt `storage/`, `anwendung/` und `gui/` mit ihrem Anlass zum Mitziehen.

## [0.42.0] - 2026-12-26

- [VI] Anwendung 0.42.0 (Build 60), Core 0.21.0 (Build 27) unverändert.
- [VI] Ideen aus dem Experiment Paketzeiten umgesetzt: „Statistik“ zeigt „Ziegel/s je Suchweg“ als doppelt logarithmisches Diagramm mit Umschalter Ziegel/s / Kanten/s (`SQLiteStore.packageRates`, gleiche Klassen wie `auswerten.py`); der Abschnitt bleibt ohne Paketzeiten mit Hinweis stehen. `HeldSearch` legt beim Sichern je zugeschnittenem Stück eine Paketzeit ab, sodass auch GUI-Läufe mit gehaltener Aussage zählen. Diagramme `Uebersicht` und `Suchwege` nennen die Referenzfähigkeit. Vorschau „Statistik ohne Ablage“ mit `#if DEBUG` abgesichert.

## [0.41.0] - 2026-12-26

- [VI] Anwendung 0.41.0 (Build 59), Core 0.21.0 (Build 27).
- [VI] M18 „Qualitätssiegel und Paketzeiten“ abgeschlossen: Siegelstufen Referenz und extern, Prüfsumme je Bereich (Schema 8), externer Abgleich (Schema 9), Testreferenz bis 10 Mio. mit `--export`, Reichweite der Referenz gemessen, Experiment Paketzeiten übernommen (Schema 10). Core: nur `isReference` und der Priority-Kommentar.
- [VI] Experiment Paketzeiten nach `develop` übernommen: `package_times` (Schemaversion 10) hält Rechenzeit und Funde je Paket eines Suchlaufs, `StoredSearch` behält sie beim Vereinigen der Bereiche, `docs/Experimente/Paketzeiten/auswerten.py` wertet Ziegel/s und Kanten/s über `a` aus. Ergebnis: Ziegel/s fällt mit `a`, bei Euklid und Gauß nur durch die Funddichte, bei Brute Force zusätzlich durch Kanten/s ∝ 1/a. GUI-Diagramm und Paketzeiten in `HeldSearch` als Ideen [CA] im Ideen-Eingang.

- [VI] Core: Doc-Kommentar von `EulerCore.Priority` nennt „Hintergrund“ statt „Bildschirmschoner“; der C-Eintrag ist damit erledigt, gebündelt mit `isReference` im Core-Minor von M18. Die Lokalisierung der Core-Texte bleibt nach Entscheidung [VI] in C.

- [VI] M18 Schritt 5: Testreferenz. CLI `--export <Reihe> --list <Datei> [--ranges]` schreibt einen mindestens unabhängig bestätigten Ausschnitt mit Kopf und Prüfsumme (`SQLiteStore.testReference`, `BrickList.format`); zu schwach gesicherte oder nicht abgedeckte Kanten lehnt sie ab (`TestReferenceError`). `Tests/UnitTests/Testreferenz/Euklid-bis-10-Mio.txt` stammt aus Reihe 1 der Dev-Datenbank (Euklid SidePairs, unabhängig bestätigt), 704 Ziegel. `TestReferenceTests` prüfen Kopf und Prüfsumme, die Kontrollwerte des Glossars (704 bis 10 Mio., 29 bis 20.000) und die Suchergebnisse von Euklid und Gauß bis 100.000 sowie Brute Force direkt bis 5.000; die Grenzen halten Debug-Läufe unter wenigen Sekunden. `BrickList.ParseError` ist jetzt ein `LocalizedError`.

- [VI] M18 Schritt 4: externer Abgleich, Schemaversion 9. CLI `--external <Reihe> --list <Datei> --source <Text> [--as-of <Text>] [--ranges]` liest eine Ziegelliste (`BrickList`: eine Zeile „a b c“ je Ziegel, Kommentare mit `#`, Vielfache übersprungen) und legt je abgedecktem Stück das Ergebnis in `external_checks` ab (`SQLiteStore.compareExternal`). Siegelstufe `CoverageState.external` über Referenz, je Quelle zählt der jüngste Abgleich; Spalte „Extern“ und Türkis in der Vollständigkeitskarte, `--series` nennt die Kanten. Externe Abgleiche zählen nicht zu den Prüfungen je Kante. Probe an einer Kopie der Dev-Datenbank: Reihe 1 (Euklid) gegen die Funde von Brute Force direkt, 224 Ziegel bis 859.815, übereinstimmend. Nebenbei: Tippfehler in einem Doc-Kommentar von `rangeTimes` behoben.

- [VI] M18 Schritt 3: Prüfsumme je Bereich, Schemaversion 8. `ranges` trägt `brick_count` und `brick_hash` (`BrickChecksum`: Summe von SplitMix64-Mischwerten je Ziegel mod 2⁶⁴); `insertJoined` addiert sie beim Vereinigen. Die Migration 7 → 8 rechnet sie aus `findings` nach (Kopie der Dev-Datenbank: 13.942 Funde in 30 Bereichen, alle passend). `Series.damagedRanges` und `checksumMismatches(seriesID:)` melden Bereiche mit abweichender Prüfsumme in `--series` und unter „Reihen“; die Datenbank öffnet trotzdem, damit eine Prüfung den Verlust benennen kann. Glossar: „Prüfsumme“ [CA].

- [VI] M18 Schritt 2: Reichweite der Referenz gemessen (Forschungslog 26.12.2026). Brute Force direkt ohne Vorfilter braucht bis 1 Mio. 152 s und wächst etwa mit X², nicht mit X³ wie im Entwurf vermutet; eine Nacht reicht bis etwa 15 Mio. Entwurf korrigiert.

- [VI] M18 Schritt 1: Siegelstufe „Referenz“. Core: Fähigkeit `ReferenceSearchPath` mit `referenceOptions`, öffentlich `EulerCore.Path.referenceOptions` und `isReference(options:)`; Referenz ist nur Brute Force direkt mit `lowerBound`, `parity` und `residues` aus. Storage: `CoverageState.reference` zwischen unabhängig und abweichend, `Series.referenceEdges`; eine Reihe, die selbst mit dem Referenzweg gesucht wurde, bleibt bei Selbstprüfung „nur selbst“. GUI: Spalte „Referenz“ und kräftiges Grün in der Vollständigkeitskarte (unabhängig jetzt heller). CLI `--series` nennt die Referenzkanten. Alte Prüfungen von Brute Force direkt ohne Optionen (vor Schema 5) zählen als Referenz.

- [VI] M18 „Qualitätssiegel und Paketzeiten“ (App 0.41.0, Core 0.21.0) aus Backlog A gebildet: zuerst das Siegel auf `develop` mit allen Teilen des Entwurfs, danach das Experiment Paketzeiten; Abschluss nach beiden. Im Core nur `isReference`, die Core-Texte bleiben in C.

## [0.40.0] - 2026-12-26

- [VI] Anwendung 0.40.0 (Build 58), Core 0.20.0 (Build 26) unverändert.
- [VI] M17 „Daten sichtbar machen“ abgeschlossen: Filterstatistik als Balken mit Bezug „Würfel im Bereich“, Vollständigkeitskarte der Reihe, Zählkurve N(X) mit lokalem Exponenten und Referenzkurven, „Dimensionen“ als eigener Bereich des Scans, Entwurf „Qualitätssiegel und Testreferenz“ entschieden; Ziegel/s je Suchweg als Experiment „Paketzeiten“ ausgelagert. Ansichten von [VI] an der Dev-Datenbank geprüft.

- [VI] Entwurf „Qualitätssiegel und Testreferenz“ entschieden (M17 Schritt 5, nach den Empfehlungen [CA]): Referenz über die Core-Fähigkeit `isReference(options:)`, gebündelt mit der nächsten Core-Änderung; Selbstprüfung mit dem Referenzweg bleibt Stufe 2; Reichweite der Referenz erst messen; externer Abgleich in `external_checks` per CLI aus lokaler Datei; Anzahl und addierbarer 64-Bit-Hash je Bereich in `ranges`; Testreferenz als Datei im Testtarget ab Stufe 3; Stufen werden aus `checks` abgeleitet, nicht gespeichert.

- [CA] Entwurf „Qualitätssiegel und Testreferenz“ (`docs/Entwuerfe/Qualitaetssiegel.md`): Siegelstufen je Kante von Lücke bis extern abgeglichen, Stufen 0–4 aus `checks` ableitbar, sieben Fragen mit Empfehlung (Referenz als Core-Fähigkeit, ordnungsunabhängige Prüfsumme je Bereich, Testreferenz als Datei im Testtarget); Entscheidung durch [VI] offen.

- [VI] M17 Schritt 4 (Ziegel/s je Suchweg) herausgelöst und als Experiment „Paketzeiten“ geplant (`docs/Experimente/Paketzeiten/README.md`). Befund: `ranges` hält nach `insertJoined` nur einen Bereich je Lauf mit summierter Rechenzeit (Dev-Datenbank: 1–8 Zeilen je Reihe, ältere ohne `seconds`), eine Rate über `a` ist daraus nicht ableitbar. Entscheidung [VI]: Paketzeiten dauerhaft in einer eigenen Tabelle ablegen, als Experiment mit eigener Datenbank.

- [VI] GUI: „Dimensionen“ ist ein eigener Bereich der Scan-Ansicht zwischen Core und Ziegelliste (`ScanPane.dimensions`, Symbol Lineal), statt einer aufklappbaren Gruppe im Core-Bereich; „Dimensionen“ beschreibt die Funde, nicht den Lauf. Nur im Scan: `ScanPane.panes(checking:)` liefert die Bereiche je Modus für Ansicht, Seitenleiste und Höhenaufteilung (`ScanPaneLayout` rechnet mit der Zahl der angezeigten Bereiche). Entscheidung [VI]: Lage näher am Laufgeschehen, Umbau vor M17 Schritt 4 eingeschoben.

- [VI] M17 Schritt 3 abgeschlossen: Formvergleich der Zählkurve. Gestrichelt liegen c · X^α mit angepasstem c und α und c · √X über den gezählten Punkten, angepasst nach kleinsten Quadraten von ln N gegen ln X (`SQLiteStore.CountSeries.powerFit(exponent:)`); die Legende nennt die Werte, z. B. 0,037 · X^0,68 für die Beispieldaten bis 20.000. Entscheidung [VI]: Formvergleich heißt Kurvenform gegen Referenzkurven.

- [VI] M17 Schritt 3 (Teil): „Statistik“ zeigt die Zählreihe zusätzlich als Zählkurve N(X), doppelt logarithmisch (Swift Charts, Stützstellen ohne Fund entfallen), und je Stützstelle den lokalen Exponenten α = ln(N₂/N₁) / ln(X₂/X₁) (`SQLiteStore.CountSeries.localExponents`), ausdrücklich als Beobachtung gekennzeichnet. Formvergleiche noch offen. Glossar: „Lokaler Exponent“ [CA].

- [VI] M17 Schritt 2: Vollständigkeitskarte unter „Reihen“. Die gewählte Reihe erscheint als Balken über der größten Kante von der Untergrenze bis zur größten gesicherten Kante, eingefärbt nach Lücke, ungeprüft, nur selbst, unabhängig und abweichend, mit Kanten je Stand. `SQLiteStore.coverageMap(series:)` nutzt dieselbe Zerlegung (`sweep`) und dieselbe Rangregel wie der Prüfstand in `series()`; die Rangregel liegt jetzt in `SQLiteStore.state(of:own:)` mit `CoverageState`. Ohne Schemaänderung. Glossar: „Vollständigkeitskarte“ [CA].

- [VI] M17 Schritt 1b: Karte „Filterstatistik“ mit Bezug „Würfel im Bereich“, alle a > b > c ≥ Untergrenze der gelieferten Bereiche (`FilterStatisticsText.cubes`, C(e − m + 1, 3) − C(s − m, 3)); sie bilden den vollen Balken, jede Zeile zeigt rechts ihr Verhältnis. Scan und Prüfung summieren die Würfel je Lieferung mit Statistik (`ScanInbox`, `CheckViewModel`), sodass der Bezug auch im laufenden Lauf stimmt. Befund: Auch Brute Force direkt prüft Paare, nicht Würfel (1–2.000: 3,35 Mio. Kandidaten gegen 1,33 Mrd. Würfel, etwa 0,25 %). Vorschauen von Filterstatistik und Dimensionen mit `#if DEBUG` abgesichert. Korrektur: Die Bezugszeile zeigte „1 %“ statt „100 %“ (`Int` mit `.percent` wird nicht mit 100 multipliziert). Glossar: „Würfel im Bereich“ [CA].

- [VI] M17 Schritt 1: Filterstatistik grafisch. Neue Cockpit-Karte „Filterstatistik“ (Scan und Prüfung) mit einem Balken je Zähler in der Reihenfolge des Suchwegs, logarithmische Länge, Wert und Anteil; Gruppen mit Überschrift (z. B. „Primitiv“) beginnen mit eigener Zeile. Grundlage ist `FilterStatisticsText.rows`, aus dem auch die einzeilige CLI-Zusammenfassung entsteht (Ausgabe unverändert). Swift Charts verworfen: Die Achsenbeschriftung lag in den Balken; ein Grid mit eigenen Balken bleibt ausgerichtet. Core unverändert.

- [VI] M17 „Daten sichtbar machen“ (App 0.40.0) aus der A-Gruppe gebildet: Filterstatistik grafisch, Vollständigkeitskarte, Zählkurve N(X), Ziegel/s je Suchweg, Entwurf Qualitätssiegel; die Umsetzung des Siegels bleibt in A. Ideen [CA] eingetragen: Vollständigkeitskarte in M17, Zählreihen als CSV/JSON in B (CLI), Laufzeitwächter in C (Core).

- [VI] Backlog nach ABC-Analyse [CA] geordnet: A (Qualitätssiegel und Testreferenz, Zählreihen, Filterstatistik grafisch, Ziegel/s je Suchweg), B, C (nur mitnehmen) und „Geparkt“; je Eintrag steht der Bereich der Quellstruktur vorn. Regel in AGENTS.md angepasst.

- [VI] Projektnotizen nach M16 bereinigt, kein neuer Meilenstein. Ideen-Eingang entschieden: Suchraumbild und „Hilfe im Menü“ in den GUI-Backlog, Suchraumanalyse und „andere äußere Ordnungsachse“ (IntBrick64, ij-Raster, a < b < c zusammengeführt) unter Mathematik und Forschung, Drehzahlmesser Bereich 3 unter Core, Qualitätssiegel und externer Abgleich mit der Testreferenz zu einem Storage-Eintrag zusammengeführt; CLI auf Linux/Raspberry Pi und Search Game zurückgestellt. Regel „neue Oberflächentexte glossartreu und lokalisierbar“ in AGENTS.md. Zählreihen verweisen auf `--stats`; Entwürfe Ergebnisablage und Paketraster als umgesetzt gekennzeichnet.

## [0.39.0] - 2026-12-25

- [VI] Anwendung 0.39.0 (Build 57), Core 0.20.0 (Build 26) unverändert.
- [VI] M16 „Aufräumen und Dimensionen“ abgeschlossen. Sperrfehler im Storage-Test behoben, Diagrammrolle von `step` vereinheitlicht, „Dimensionen“ mit Größter Fund, Sammlung und Größenleiter im festen 0,5-s-Takt; Nachlauf bei Gauß ab 10⁸ von [VI] geprüft.
- [VI] GUI: „Dimensionen“ übernimmt den Ist-Stand fest alle 0,5 s, im selben Takt wie die Aktivitätsanzeige; der Regler „Aktualisierung“ und die gespeicherte Einstellung entfallen.

- [VI] GUI: „Vorwärts immer, rückwärts nimmer“ für den Zeiger der Größenleiter verworfen; `DimensionSummary.pointer` folgt direkt dem Gesamtvolumen. Test `pointerForward` entfällt, `ladderPosition` bleibt geprüft.

- [CA] GUI: Nachlauf bei Gauß ab 10⁸ behoben. Der Core zählt ein Teilstück erst nach der Lieferung als erledigt; die GUI lieferte jeden Batch einzeln per `MainActor.run`. Bei vielen kurzen Teilstücken stauten sich die Batches, während der Haupt-Thread zeichnete, und Pause wie Laufende zählten diesen Rückstau erst herunter. Jetzt nimmt ein Eingang je Lauf (`ScanInbox`, `Mutex`) die Lieferungen ohne MainActor an; `ScanViewModel.drainInbox` übernimmt sie gebündelt im 0,1-s-Takt, vor der Pausenbestätigung, bei Stop und am Laufende. Core unverändert.

- [VI] M16 Schritt 4: „Dimensionen“ zeigt nur den Ist-Stand im Takt eines Reglers „Aktualisierung“ (0,5–2 s, Standard 1 s, in den Einstellungen der App gespeichert); die 2-s-Dämpfung `DampedLargest` entfällt, „Größter Fund“ ist der bisher größte Fund der Sammlung. Zeigeranimation 0,4 s, kürzer als der kleinste Takt. Vergleichsobjekte beginnen beim Mauerziegel (Dünnformat DF 240 × 115 × 52 mm nach DIN 105, etwa 1,44 l, nahe am ersten Euler-Ziegel); Zuckerwürfel und Literkarton entfallen, die Leiter beginnt bei 1 l.

- [VI] M16 Schritt 4 nachgebessert: Die Anzeige hinkte bei vielen Paketen dem Lauf hinterher, weil jedes Paket Ansicht und Größenleiter neu zeichnete und sich die Lieferungen auf dem MainActor stauten. `ScanViewModel` sammelt jetzt ungesehen und übernimmt „Dimensionen“ im 0,5-s-Takt, am Laufende sofort. „Vorwärts immer, rückwärts nimmer“ auch für den Quader: „Größter Fund“ (`DampedLargest`) ersetzt „Letzter Fund“ und wechselt nur zu größerem Volumen; die doppelte Zeile „Größter Ziegel“ entfällt. Die Größenleiter ist immer sichtbar und zeigt die Reichweite des Profilbereichs (Untergrenze³ bis Obergrenze³), beim Bearbeiten erst nach 0,5 s Ruhe neu gezeichnet.

- [VI] M16 Schritt 4: „Dimensionen“ beruhigt und eingeordnet. „Letzter Fund“ wechselt höchstens alle 2 s zum jeweils neuesten Fund (`DampedLatest`, vom 0,1-s-Takt des Scans weitergeschaltet, am Laufende sofort). Neue „Größenleiter“ (Swift Charts): Vergleichsobjekte als Kurve über dem Volumen (logarithmisch), Zeiger auf das Gesamtvolumen, „vorwärts immer, rückwärts nimmer“ (`DimensionSummary.pointer` als Maximum, Vorwärtsbewegung animiert). Tests für Dämpfung, Leiterposition und Zeiger.

- [VI] Glossar: „Würfelkante“ bestätigt.

- [VI] Projekt: Xcode hat die in M15 von Hand angelegte Kopierphase für `Profiling.json` normalisiert (Gruppe „Recovered References“); übernommen, ⌘I in beiden CLI-Schemes zweimal geprüft.

- [CA] M16 Schritt 3: GUI-Sektion „Dimensionen“ im Core-Bereich des Scans (erster Schritt des Entwurfs): gewählter oder zuletzt empfangener Ziegel bei 1 mm je Kanteneinheit mit Kantenlängen, Schrägbild, Volumen und Vergleich; Sammlung mit Anzahl, Gesamtvolumen, größtem Ziegel und Würfelkante. `ScanViewModel` schreibt `DimensionSummary` je übernommenem Paket fort; Vergleichsobjekte mit Quelle in `VolumeReference` (Zuckerwürfel bis Erde). Rechnung in `Scan/Dimensions.swift` (im Testtarget), Ansicht in `Scan/DimensionsPane.swift`; neue `DimensionsTests`. Glossar-Vorschlag „Würfelkante“. Maßstabswahl und Meilenstein-Leiste als „Später andocken“ im Backlog.

- [CA] M16 Schritt 2: Diagramme ordnen `step` einheitlich als `control` ein (Abbruch und Fortschritt); GaussDirekt angepasst und neu gerendert, Regel in der Rollentabelle von `docs/diagramme/README.md`.

- [CA] M16 Schritt 1: Storage gab die Verbindung eines Laufs erst verspätet frei. Der Beobachter-Task in `WriteBuffer.drive` hielt Puffer und Ablage und wurde nur abgebrochen, nicht abgewartet; ein direkt folgender Zugriff auf dieselbe Datei scheiterte gelegentlich mit „database is locked“ (reproduziert in `migratesVersion6` und `executionData`). `drive` wartet den Beobachter jetzt ab. Neuer Test `runReleasesStore`; Store- und Puffertests 60-mal wiederholt ohne Befund.

## [0.38.0] - 2026-12-25

- [VI] Anwendung 0.38.0 (Build 56), Core 0.20.0 (Build 26) unverändert.
- [VI] M15 „Profil-Aktion und CLI-Statistik“ abgeschlossen. `--stats` bestätigt. Nach Xcode-Neustart liefen alle vier Schemes und beide CLI-Profile-Aktionen mit ⌘I erfolgreich. Die Scheme-Dateien blieben unverändert.
- [VI] M15: `--stats [<id|Name>]` ersetzt `--count` ohne Alias. Pfad, Schemaversion und Bestand gelten wie in der GUI für die gesamte Datenbank. Die Auswahl beschränkt nur die Zählreihe. Hilfe, zsh-Vervollständigung und GUI-Verweis angepasst.
- [CA] Beide CLI-Schemes starten die Profile-Aktion mit `--profile @executable_path/Profiling.json`. Der CLI-Build kopiert das Profil neben die ausführbare Datei. Damit entfällt die Abhängigkeit von `MacroExpansion`, das im Debug-Scheme bereits fehlte. Der genaue Auslöser der Entfernung ist ungeklärt.

## [0.37.1] - 2026-12-25

- [VI] Anwendung 0.37.1 (Build 55), Core 0.20.0 (Build 26) unverändert.
- [VI] Meilenstein M14 „GitHub vorbereiten – ohne Account“ abgeschlossen: Lizenz, englischer README-Absatz, Durchsicht auf private Angaben und bereinigte Historie liegen vor; Teil B (Account, Veröffentlichung) ruht im Backlog.
- [VI] Umzug auf die bereinigte Historie: Das Arbeitsrepository und `origin` auf dem NAS enthalten jetzt die umgeschriebene Historie (neue Commit-Kennungen, Projektadresse als Autor). Das bisherige Repository liegt als `EulerZiegel-Archiv.git` auf dem NAS und lokal als `EulerZiegel-Archiv` ohne Push-Ziel. Die Zuordnung alter zu neuen Kennungen liegt unversioniert unter `misc/GitHub/commit-map.txt`, etwa für Git-Stände in der Dev-Datenbank.
- [CA] M14: Bereinigte Kopie der Historie mit `git filter-repo` erzeugt und geprüft: ohne `docs/InternetSuche/`, `mixes/`, `misc/`, `Profiles/Misc/`, `docs/S58.pdf` und eine alte Dateiliste mit Kontopfaden; Vorname und Heimatpfad ersetzt; alle Autoren, Committer und Tagger auf die Projektadresse; nur `main`, `develop` und 17 Versionstags; 664 Commits. Prüfskript bestanden, App (Debug, Release) und CLI gebaut, Tests grün. Skripte und Listen liegen unversioniert unter `misc/GitHub/`. In der Dev-Datenbank gespeicherte Git-Stände verweisen weiter auf die alten Kennungen; sie bleiben im Archiv nachvollziehbar.
- [VI] M14: Doku und Quellen auf private Angaben durchgesehen (alle versionierten Dateien, Commit- und Tag-Texte). `docs/Projektkontext.md` nennt [VI] statt des Vornamens; „Created by Fritz Chen“ bleibt, der Name ist fiktiv. Alte Stände mit Vorname oder Heimatpfad ersetzt die bereinigte Kopie per `--replace-text`. NAS-Erwähnungen ohne Adressen und Rechnermodelle in Messungen bleiben.
- [VI] Signposts in Instruments bestätigt: `prepare` und `range` erscheinen mit `Profiling.json` unter Points of Interest. Ursache der leeren Spuren war der fehlende Lesezugriff des Standardkontos auf `/private/var/db/diagnostics`; eine Lese-ACL mit Vererbung behebt das. Hinweis in `docs/Profilformat.md`, offene Sichtprüfung aus den Projektnotizen entfernt.
- [VI] CLI-Schemes: Die Aktion „Profile“ löst `$(PROJECT_DIR)` jetzt auf (`MacroExpansion` auf das CLI-Target); vorher fand Instruments das Profil nicht.
- [VI] Neues Profil `Profiles/CLI-Release/Profiling.json` für Instruments (Euklid SidePairs bis 100 Mio., 4 Worker, 20 Pakete, Signposts an, etwa 17 s); Startargument der Aktion „Profile“ in beiden CLI-Schemes.
- [VI] CLI-Schemes auf das Minimum bereinigt: `EulerZiegelCLI` (Debug) startet mit `Profiles/CLI-Debug/Golden.json`, `EulerZiegelCLI (Release)` ohne Argumente; beide behalten `EULERZIEGEL_STORE` für die Dev-Datenbank. Profiling-Argumente entfernt. Alle versionierten Profile bleiben, weil Doku oder Tests sie nennen.
- [VI] Profile: lokale Spielprofile aus `Profiles/Misc/` liegen jetzt im ignorierten `misc/Profiles/`; die CLI-Schemes verweisen dorthin. `100mil-Release.json` liegt unter `Profiles/CLI-Release/`, weil das Experiment EuclidFortschritt es nutzt. Die bereinigte Historie entfernt auch `Profiles/Misc/`.
- [VI] `LICENSE` mit BSD-3-Clause („Fritz (beifritz.de)“); README mit kurzem englischem Absatz oben und Abschnitt „Lizenz“ (M14 Schritt 1).
- [CA] Doku: Der einmalige Architekturcheck liegt jetzt beim Experiment [WorkerzeitAblage](docs/Experimente/WorkerzeitAblage/Architekturcheck.md) statt zwischen der dauerhaften Doku; Verweise nachgezogen. GitHub-Entwurf: `Profiles/` werden veröffentlicht (Frage 5).
- [VI] Entscheidung GitHub-Entwurf Frage 2a: `docs/Entwuerfe/` und `docs/Experimente/` werden veröffentlicht und vorher mit Frage 7 auf private Angaben durchgesehen.
- [VI] Entscheidung GitHub-Entwurf Frage 2: Historie einmalig mit `git filter-repo` bereinigen; die Kopie wird das neue Arbeitsrepository (auch auf dem NAS), das bisherige bleibt schreibgeschütztes Archiv; danach nur noch normale Pushes.
- [VI] Entscheidung GitHub-Entwurf Fragen 3 und 4: Autoradresse wird die Projektadresse `eulerziegel@` unter der eigenen Domain (statt GitHub-`noreply`), getrennt von der späteren Anmeldeadresse des GitHub-Accounts; die Bundle-IDs `de.beifritz.*` bleiben.
- [VI] Entscheidung GitHub-Entwurf Fragen 5–9: `misc/`, `Daten/`, `build/` bleiben lokal, `Profiles/` wird veröffentlicht; Doku Deutsch mit englischem README-Absatz; AGENTS.md wird nach Durchsicht veröffentlicht; nur `main`, `develop` und Versionstags; zu jedem Versionstag das Universal-Archiv als Release-Anhang (ad hoc signiert, ohne Notarisierung).
- [VI] Entscheidung GitHub-Entwurf Frage 10: Hinweise willkommen, Beiträge ohne Zusage, keine eigene Beitragsanleitung. Copyright-Zeile der Lizenz: „Fritz (beifritz.de)“, wie in den Commits. Teil A damit vollständig entschieden.
- [VI] Die Kürzel [VI] und [CA] bleiben auch in der veröffentlichten Fassung unverändert.
- [VI] Entscheidung GitHub-Entwurf Frage 1: Lizenz BSD-3-Clause (gleichwertig zu MIT, zusätzlich keine Werbung mit dem Namen; ein späteres Lockern bleibt möglich).
- [CA] Entwurf [„GitHub vorbereiten“](docs/Entwuerfe/GitHub.md) mit 16 Fragen und je einer Empfehlung: Teil A ohne Account (u. a. MIT-Lizenz, bereinigte Historie ohne Fremdmaterial, `noreply`-Adresse), Teil B mit Account ruht. [VI]: zuerst alles ohne GitHub vorbereiten; M14 entsprechend neu gefasst.

## [0.37.0] - 2026-12-25

- [VI] Anwendung 0.37.0 (Build 54), Core 0.20.0 (Build 26) unverändert.
- [VI] Meilenstein M13 „Mehrsprachigkeit vorbereiten“ abgeschlossen: Systemmenüs und Oberfläche durchgehend Deutsch, GUI und CLI von Hand geprüft. Nächster Meilenstein M14 „GitHub vorbereiten“ (Entwurf).
- [CA] Glossar: englischer Fachbegriff bei allen deutschen Begriffen (Vorlage für die Übersetzung); reine Codenamen ohne Zusatz. Projektnotizen: Core-Texte für die nächste Core-Änderung und ein einmal flatternder Migrationstest im Backlog.
- [CA] GUI: Restliche Texte als `String` (Scan-Ergebnis, Laufdetails in „Läufe“) über `String(localized:)` als ganze Sätze statt verketteter Teile; „Debug“/„Release“ als feste Texte. Katalog 374 Schlüssel, ohne veraltete Einträge und ohne Befund.
- [CA] Storage: Fehlermeldungen der Datenbank und der Sicherung sowie die Kurztexte zu Ausführung und Rechner über `String(localized:)` im Katalog; die Sicherungsfehler nennen jetzt ganze Sätze statt Satzteilen. Wortlaut und CLI-Ausgabe bleiben gleich.
- [CA] Configuration: In der GUI sichtbare Texte (Add-on-Beschriftungen, an/aus, Hinweise, Profil- und Zeitbudgetfehler) über `String(localized:)` im Katalog; CLI-Formate (`--capabilities`, `on|off`), Profildaten wie „Standard“ und Core-Texte bleiben unverändert. Die CLI-Ausgabe ändert sich nicht.
- [CA] GUI: String Catalog `Sources/GUI/Localizable.xcstrings` (Quellsprache Deutsch) im App-Target; Xcode übernimmt beim Bauen die Texte aus GUI, Configuration und Storage (309 Schlüssel, ohne Befund). Übersetzungen folgen später.
- [CA] GUI: Entwicklungssprache Deutsch (`developmentRegion = de`, Regionen `de` und `Base`), damit die Systemmenüs („Ablage“, „Bearbeiten“, „Fenster“) zur deutschen Oberfläche passen; Englisch kommt erst mit der Übersetzung dazu. Das App-Target extrahiert lokalisierbare Texte (`SWIFT_EMIT_LOC_STRINGS`, String Catalogs bevorzugt).
- [VI] Glossar: „Zählreihe“ bestätigt. README nennt die Spalte „Nr.“ der Ziegeltabellen.

## [0.36.0] - 2026-12-25

- [VI] Anwendung 0.36.0 (Build 53), Core 0.20.0 (Build 26) unverändert.
- [VI] Meilenstein M12 „Zählreihen primitiver Ziegel“ abgeschlossen. Nach M12 kurzfristig eingeplant: M13 „Mehrsprachigkeit vorbereiten“ (String Catalog, Entwicklungssprache Deutsch [CA], Glossar englisch) und M14 „GitHub vorbereiten“ als Entwurf mit Empfehlungen; die zugehörigen Backlog- und Ideenzeilen sind darin aufgegangen.
- [VI] Projektnotizen: Vorhaben „Projekt für GitHub bereitmachen“ und „Mehrsprachigkeit der App“ im Ideen-Eingang angekündigt; beide vor einer Einplanung zu besprechen.
- [VI] Projektnotizen: Ideen „Qualitätssiegel“ (Stufen je Kante bis zur Referenz Brute Force ohne Filter, Prüfsumme je Bereich) und „Externer Abgleich“ im Ideen-Eingang; ein gespeicherter Vorgänger je Ziegel ist nicht nötig, er folgt aus der Ordnung a > b > c.
- [VI] GUI: Die Ziegeltabellen in Scan, Prüfung und „Datenbank“ → „Ziegel“ zeigen die Spalte „Nr.“, die Zeilennummer in der aktuellen Sortierung über alle Seiten.
- [VI] CLI: `--count` ohne Reihe gibt die Zählreihe aller verschiedenen Ziegel der Datenbank (`bricks`) aus, vollständig bis zur größten vollständigen Grenze einer Reihe ab 1 (`SQLiteStore.countAll()`).
- [VI] GUI: Abschnitt „Zählreihe“ in „Statistik“ mit Reihenwahl, vollständiger Grenze und den Zählwerten wie `--count`; liest bei geändertem Bestand neu.
- [VI] CLI: `--count <id|Name>` gibt die Zählreihe einer Reihe aus (größte Kante ≤ X | Ziegel), mit vollständiger Grenze und Hinweis bei Untergrenze > 1; nicht kombinierbar mit `--check`, `--series`, `--continue`, `--gaps`, `--backup` und `--time-limit`.
- [VI] Storage: `SQLiteStore.countSeries(series:)` liefert die Zählreihe einer Reihe, N(X) an den Stützstellen 1·, 2·, 5·10^k und an der vollständigen Grenze; hinter der ersten Lücke wird nicht gezählt.
- [VI] Meilenstein M12 „Zählreihen primitiver Ziegel“ eingeplant; Glossar-Vorschlag „Zählreihe“ [CA]; erledigte Backlog-Zeile „Ablage sichern“ gestrichen (seit M8 umgesetzt).
- [VI] Festlegungen zum Entwurf „Profil als Ausgangspunkt“ bestätigt: Laufart über die Seitenleiste, Herkunftszeile, Befehle füllen nur das Profil, „Wiederholen…“ mit Add-ons aus den Laufdaten, ohne Datenbank und Abstimmung, Notiz und Zeitbudget leer, beide neuen Laufaktionen nur für Suchläufe.
- [VI] Backlog-Zeile „Benachbarte Bereiche in SQL verlängern“ gestrichen: `insertJoined` erfüllt sie, der Puffer vereinigt bewusst zusätzlich.
- [VI] Festlegungen [CA] und Handprüfungen aus M7–M10 bestätigt, darunter Glossar (Lücke, Bereichsreservierung, Sicherung, Zeitbudget), Exitcode 3 beim Zeitbudget, Schließen eines Fensters ohne Nachfrage und 20 angezeigte Lücken; Liste „Offen für [VI]“ geleert. Die prozesslokale Bereichsreservierung steht als „Später andocken“ im Backlog unter Storage.

## [0.35.0] - 2026-12-25

- [VI] Anwendung 0.35.0 (Build 52), Core 0.20.0 (Build 26) unverändert.
- [VI] Meilenstein M11 „Profil als Ausgangspunkt“ abgeschlossen; Entwurf als umgesetzt gekennzeichnet.
- [VI] Projektnotizen: Idee „Search Game“ im Ideen-Eingang.
- [VI] M11 Schritte 1–4: Spalte „Profilname“ in „Läufe“ und CLI `--name`; „Fortsetzen…“ übernimmt den Profilnamen aus dem Lauf bzw. dem letzten Suchlauf der Reihe (GUI und `--continue`); Herkunftszeile im Profil mit „bearbeitet“; Such- und Prüflauf teilen Profilname, Notiz, Suchweg, Priorität und Add-ons, Worker, Paketgröße und Zeitbudget führt jede Laufart selbst; Profildaten und Add-ons als gemeinsame Karten in Scan und Prüfung.
- [VI] GUI: Neue Aktionen nach dem Entwurf „Profil als Ausgangspunkt“: „Übernehmen…“ bei den Lücken einer Reihe (Lücken als Auswahl), „Wiederholen…“ und „Als Profil sichern…“ für Suchläufe in „Läufe“. [CA] „Wiederholen…“ übernimmt auch die Add-ons aus den Laufdaten, schaltet automatische Abstimmung und Datenbank aus und rechnet die ganze Auswahl neu; Notiz und Zeitbudget fehlen in den Laufdaten und bleiben leer.
- [VI] GUI: „Details“ und „Laufeinstellungen“ der Laufanzeige sind aufklappbare Karten wie im Profil und stehen nebeneinander, wenn die Breite reicht (Laufeinstellungen vorn, Details mit fester Wunschbreite 540 pt dahinter); die geringere Höhe soll das Zucken durch ein- und ausblendende Scrollleisten vermeiden.
- [VI] GUI: Die Prüfung hält während des Laufs die zuletzt gelesene Momentaufnahme; bei belegtem Arbeitsstand fielen Laufzeitanalyse und Phasen unter „Details“ sonst kurz weg (Zucken bei kleinen Paketen).
- [VI] GUI: Die Datenbankansichten lesen den Bestand alle 5 s still neu (nur bei aktiver App, nicht während eines eigenen Laufs, ohne Ladeanzeige) und haben einen Knopf „Neu laden“ neben dem Titel; der bisherige Knopf in „Statistik“ entfällt. „Ziegel“ liest nur bei geändertem Bestand neu und behält die Sortierung.
- [VI] Zeitbudget auch für Prüfläufe: Feld „Zeitbudget“ im Prüfformular (eigenes Budget je Laufart) und `--check … --time-limit` in der CLI, Exitcode 3 wie beim Suchlauf.
- [VI] Entscheidung zum [Entwurf „Profil als Ausgangspunkt“](docs/Entwuerfe/ProfilAlsAusgangspunkt.md): ein Profilformular mit Laufart „Suchlauf“/„Prüflauf“; das JSON-Profil bleibt ein Suchprofil (CLI prüft weiter mit `--check`); „Fortsetzen…“ übernimmt den Profilnamen aus dem Lauf bzw. dem letzten Suchlauf der Reihe. Als Meilenstein M11 eingeplant; Glossar um „Laufart“ ergänzt.

## [0.34.1] - 2026-12-25

- [VI] Anwendung 0.34.1 (Build 51), Core 0.20.0 (Build 26) unverändert.
- [VI] GUI: Die Core-Anzeige zuckt bei schnellen Paketen (z. B. Brute Force mit kleinen Kanten und Paketgröße 1) nicht mehr: Filterzähler, Tripel und Drehzahlmesser haben feste Zahlenbreiten, der Hase einen reservierten Platz, die Laufzeitanalyse zwei feste Zeilen.
- [VI] Projektnotizen: Idee „Profilname und Laufname“ im Ideen-Eingang, zeitnah zu besprechen.

## [0.34.0] - 2026-12-25

- [VI] Anwendung 0.34.0 (Build 50), Core 0.20.0 (Build 26) unverändert.
- [VI] Entscheidung: Die Priorität `idle` heißt sichtbar „Hintergrund“ statt „Bildschirmschoner“; macOS rechnet bei `.background` nur auf den Effizienzkernen, der Hilfetext nennt das. Profilwert `idle` und `--priority idle` bleiben.
- [VI] Configuration/CLI/GUI: „Automatisch abstimmen“, die Prüfung und `--tune` stimmen bei „Hintergrund“ auf die Zahl der Effizienzkerne ab (`PackageTuning.processors(for:)`), sonst wie bisher auf alle aktiven Kerne; die GUI stimmt beim Wechsel der Priorität neu ab.

## [0.33.0] - 2026-12-24

- [VI] Anwendung 0.33.0 (Build 49), Core 0.20.0 (Build 26) unverändert. Meilenstein M10 Zeitbudget abgeschlossen.
- [VI] Configuration: Profilfeld `run.timeLimit` (Sekunden, nur geschrieben wenn gesetzt) und `TimeBudget` mit Textform (`90m`, `8h`, `1h30m`) und Wächter über die aktive Laufzeit ohne bestätigte Pausen.
- [VI] CLI: `--time-limit <Dauer>` beendet einen Suchlauf nach dem Budget wie Ctrl-C; Ausgabe „Ergebnis unvollständig (Zeitbudget erreicht)“, Exitcode 3. Die Laufzeile nennt das Budget.
- [VI] GUI: Feld „Zeitbudget“ im Scanprofil; nach Ablauf endet der Scan wie mit „Stop“ und meldet „Zeitbudget erreicht – Ergebnis unvollständig“.
- [CA] Entscheidung: Das Zeitbudget gilt nur für Suchläufe und gehört nicht zu den Laufdaten; Prüfläufe und Übernahme beim „Fortsetzen…“ eines Laufs bleiben offen für [VI].

## [0.32.0] - 2026-12-24

- [VI] Anwendung 0.32.0 (Build 48), Core 0.20.0 (Build 26) unverändert. Meilenstein M9 Lücken je Reihe zeigen abgeschlossen (Backlog-Punkt erledigt).
- [VI] Storage: `SQLiteStore.gaps(series:)` liefert die Lücken einer Reihe bis zur größten gesicherten Kante; die Lückenzahl der Reihenliste nutzt dieselbe Berechnung.
- [VI] CLI: `--gaps <id|Name>` nennt Lücken und offene Kanten einer Reihe und listet die Lücken in einer Zeile im Format von `--ranges`.
- [VI] GUI: „Reihen“ zeigt unter der Tabelle die Lücken der gewählten Reihe (die ersten 20) mit Zählung; „Kopieren“ übernimmt alle im Format von `--ranges`.

## [0.31.0] - 2026-12-24

- [VI] Anwendung 0.31.0 (Build 47), Core 0.20.0 (Build 26) unverändert. Meilenstein M8 Datenbank sichern abgeschlossen.
- [VI] Storage: `SQLiteStore.backup(to:replacing:)` sichert die Datenbank im laufenden Betrieb über die Online-Sicherung von SQLite in eine eigenständige Datei ohne WAL, geprüft mit `integrity_check`; Ziel gleich der Quelle oder (ohne `replacing`) vorhanden wird abgelehnt.
- [VI] CLI: `--backup <Datei>` zusammen mit `--store` sichert die Datenbank und nennt Reihen, Läufe und Ziegel der Kopie.
- [VI] GUI: „Datenbank sichern…“ im Menü „Ablage“ mit Vorschlagsnamen `<Datenbank>-<Datum>.sqlite` und Bestätigung.
- [CA] Entscheidung: Angrenzende Bereiche desselben Laufs verlängert die Ablage schon in SQL (`insertJoined`); der Schreibpuffer vereinigt weiter, um Transaktionen zu sparen.

## [0.30.0] - 2026-12-24

- [VI] Anwendung 0.30.0 (Build 46), Core 0.20.0 (Build 26) unverändert. Meilenstein M7 Mehrere Fenster abgeschlossen.
- [VI] GUI: Jedes Fenster hat eigenen Scan, eigene Prüfung und eigene Datenbank (`AppWindow` hält `ScanViewModel` und `StoreViewModel`); die Laufsperre gilt je Fenster. Löst die frühere Entscheidung ab, dass alle Fenster Datenbank, Profil, Prüfauftrag und Ergebnisse teilen.
- [VI] GUI: Beim Beenden fragt die App einmal für alle Fenster mit ungesicherten Ergebnissen nach und bietet „Sichern“ nur an, wenn alle sichern können; Schließen eines Fensters stoppt seinen Lauf.
- [CA] Storage: `SearchReservations` reserviert die Bereiche laufender Suchläufe je Datenbankdatei und Reihe im Prozess; `StoredSearch` rechnet nur nicht reservierte fehlende Bereiche und gibt die Reservierung am Ende, auch nach Abbruch, frei. CLI und GUI zugleich stimmen sich nicht ab (offen für [VI]).

## [0.29.0] - 2026-12-24

- [VI] Anwendung 0.29.0 (Build 45), Core 0.20.0 (Build 26) unverändert.
- [VI] GUI: „Fortsetzen…“ in „Reihen“ übernimmt wie `--continue` das Grundprofil einer Reihe und ihre Kanten bis zur größten gesicherten Kante in den Scan und schaltet das Sichern in die Datenbank ein; der Scan rechnet nur die Lücken.
- [VI] GUI: „Fortsetzen…“ in „Läufe“ übernimmt einen abgebrochenen, fehlgeschlagenen oder unerwartet beendeten Suchlauf mit Profilname, Grundprofil, geplanter Auswahl, Workern, Paketgröße und Priorität; die Add-ons bleiben wie eingestellt (Backlog-Punkt erledigt).
- [VI] Entscheidung: Profil und CLI nennen den Suchweg weiter zweiteilig (`algorithm`/`mode`, `--algo`/`--mode`). Eine Variante mit `search.path` bzw. `--path` wie in der Datenbank wurde verworfen: Die Reihe ist schon über `UNIQUE (path, options, lower_edge)` und die Prüfung beim Fortsetzen eindeutig, zwei Schreibweisen brächten nur Pflegeaufwand.
- [VI] Configuration: `RunProfile.continueSeries` bündelt die Übernahme einer Reihe für CLI und GUI, einschließlich der Ablehnung von Reihen, die der heutige Core anders benennt; `CLIOptions.continuing` nutzt sie.
## [0.28.1] - 2026-12-24

- [VI] Anwendung 0.28.1 (Build 44), Core 0.20.0 (Build 26) unverändert.
- [VI] GUI: Das Fenster „Über EulerZiegelApp“ zeigt unter der App-Version die Core-Version und den Git-Stand wie `eulerziegel --version`, z. B. „Core 0.20.0 (26)“ und „v0.28.0“.
## [0.28.0] - 2026-12-24

- [VI] Anwendung 0.28.0 (Build 43), Core 0.20.0 (Build 26) unverändert. Release nach `main` mit Tag `v0.28.0`; umfasst 0.22.0 bis 0.28.0 mit den Meilensteinen M4, M5 und M6.
- [VI] Release-Ablauf: Beim Merge nach `main` entsteht vom getaggten Stand ein Archiv mit GUI und CLI unter `build/EulerZiegel-x.y.z-n/` (`AGENTS.md`, Schritt 7); das alte Probe-Archiv 0.7.0 ist entfernt.
- [VI] Testpflege vor dem Release: `progressPath` in Scan- und Prüfmodell entfernt (nur aus einem Test gelesen); `Brick.multiples(upTo:)` bleibt als dokumentierte Core-API. Keine Tests ohne Prüfung, keine deaktivierten Fälle; gleichnamige Testfunktionen prüfen verschiedene Einstiege.
- [VI] CLI/GUI: Die Reihenliste (`--series`, Tabelle „Reihen“) zeigt die abgedeckten Kanten mit ihrem Anteil an der Kantengrenze, die Zahl der Lücken bis zur größten Kante und die dort offenen Kanten (`SQLiteStore.Series.gaps`, `openEdges`).
## [0.27.3] - 2026-12-24

- [VI] Anwendung 0.27.3 (Build 42), Core 0.20.0 (Build 26) unverändert.
- [VI] GUI: Bei „Pause angefordert“ zählen Kopfzeile und Core-Anzeige von Scan und Prüfung wie die CLI die offenen Teilstücke herunter („noch 2 Teilstücke offen“), bis „Pausiert“ erscheint; in der Core-Anzeige an Stelle der Restzeit.
- [VI] Arbeitsweise: Helfer (Subagenten) nur auf Wunsch für abgegrenzte Nebenarbeiten, je Auftrag in eigenem Worktree auf `task/<name>` (`AGENTS.md`, „Helfer“); Projektnotizen bei jedem Themenwechsel nachziehen.
## [0.27.2] - 2026-12-24

- [VI] Anwendung 0.27.2 (Build 41), Core 0.20.0 (Build 26) unverändert.
- [VI] CLI: `SIGTERM` (`kill <pid>`, `kill %n`) bricht wie Ctrl-C kooperativ ab, sichert Empfangenes und schließt den Lauf als abgebrochen ab; bisher endete der Prozess sofort.
- [VI] CLI/GUI: Die Restzeit ist grob gerundet (höchstens zwei Einheiten, ab zwei Tagen Tage und Stunden, ab einem Jahr Jahre), z. B. „noch ca. 12 Jahre“ statt „105.361h 28m 53,647s“.
## [0.27.1] - 2026-12-24

- [VI] Anwendung 0.27.1 (Build 40), Core 0.20.0 (Build 26) unverändert.
- [VI] CLI/Storage: Ctrl-Z hält erst an, wenn der Schreibpuffer die bestätigte Pause gesichert hat (`pauseSaved` von `StoredSearch`/`StoredCheck`). Bisher konnte `SIGSTOP` mitten in die Schreibtransaktion treffen; der angehaltene Job hielt die Sperre, ein zweiter Lauf scheiterte mit „database is locked“ (gefunden von [VI] mit `--range-size 1`).
- [VI] Storage: Eine belegte Datenbank (`SQLITE_BUSY`/`SQLITE_LOCKED` nach 5 s Wartezeit) meldet „Datenbank belegt …“ statt „Datenbank widersprüchlich“.
## [0.27.0] - 2026-12-24

- [VI] Anwendung 0.27.0 (Build 39), Core 0.20.0 (Build 26).
- [VI] Core: `RunControl.outstandingChunks` nennt die vergebenen, noch nicht gelieferten Teilstücke, auf die eine angeforderte Pause wartet.
- [VI] Core: Die Prognosefelder `lastPrediction`, `absoluteError` und `comparedSeconds` von `EulerCore.Progress.PackageTimes` entfallen (aus dem Backlog mit dieser Core-Änderung mitgezogen).
- [VI] CLI: Bei angeforderter Pause zählt die Statuszeile die offenen Teilstücke herunter („Pause angefordert, noch 2 Teilstücke offen“), dann „Pausiert“; während der Anforderung alle 0,1 s aktualisiert, auch in der Prüfung.
## [0.26.1] - 2026-12-24

- [VI] Anwendung 0.26.1 (Build 38), Core 0.19.0 (Build 25) unverändert.
- [VI] CLI: Ctrl-Z pausiert kooperativ wie `USR1` und hält den Prozess erst nach bestätigter Pause an (Schreibpuffer gesichert, Pause nicht in der Laufzeit); zweites Ctrl-Z hält sofort an, `fg`/`bg` setzt fort. Im Hintergrund entfällt die überschreibende Fortschrittszeile.
## [0.26.0] - 2026-12-23

- [VI] Anwendung 0.26.0 (Build 37), Core 0.19.0 (Build 25) unverändert. GUI-Arbeitsblock: Seitenleiste mit Scan, Prüfung und Datenbank, Core-Anzeige mit Drehzahlmesser und Balkenschalter, ruhige Anzeige am Laufende; Aufräumen, neue Diagramme und Experiment Suchraumanalyse. 594 Tests grün, App in Debug und Release gebaut.
- [VI] Doku: Diagramme für Anwendung (Übersicht der Bereiche), Storage (SQLite-Schema als ER-Diagramm) und GUI (Aufbau mit Seitenleiste, Bereichen und ViewModels); neue Rolle `ui` (Bedienung) in Legende und Stil.
- [VI] Glossar: Einträge Paketzeit, Drehzahlmesser und Balkenschalter.
- [VI] GUI: Die Ergebniszeile unter der Core-Anzeige zeigt nur noch Statusmeldungen (Abbruch, Erweiterung, bereits gesichert); Profilname und Bereiche stehen bereits im Profilbereich.
- [VI] Experiment Suchraumanalyse: Zählmodell der Prüfschritte je Suchweg (`suchraum.py`, exakt gegen die Filterstatistik von Brute Force), Messskript und Hochrechnung der Laufzeit; Gauß direct mit eigener Zählung (exakt gegen die Filterstatistik) und Laufzeitmodell je Kante und Schritt; Zählung bis 10⁸ und Hochrechnung bis 10¹² mit Fehlerklammer (`hochrechnung.py`); Kennzahl Suchraumleistung (Kantenkombinationen/s, Spitzname Zuckerwürfel) mit Glossareinträgen. Filterdichten folgen.
- [VI] Aufräumen vor dem Versionssprung: veraltete Kommentare zu Kalibrierung und Zeitlimits, README (Eintrag „Zuletzt“, Spalte `runs.priority`, Migration bis Schema 7), Architekturcheck und Projektnotizen (`findings.range_start` gibt es seit Schema 5 nicht mehr) nachgezogen; Changelog-Zeilen dieser Version zum Endstand zusammengefasst. Die Übernahme des alten UserDefaults-Schlüssels `lastStoreURL` (seit 0.24 erledigt) entfällt samt Testfall.
- [VI] GUI: Die Seitenleiste gliedert sich in „Scan“, „Prüfung“ und „Datenbank“. Die Einträge von Scan und Prüfung öffnen die zugehörigen Bereiche (⌘-Klick für mehrere) und ersetzen den Umschalter „Modus“; das Einklappen über die Kopfzeilen bleibt und folgt der Auswahl. Der Abschnitt „Datenbank“ ist ohne geöffnete Datenbank ausgegraut; „DB-Stats“ heißt dort „Statistik“. `AppDestination` heißt jetzt `StoreDestination`.
- [VI] GUI: `ScanView` ordnet nur noch an. Die Bereiche liegen in eigenen Dateien (`ProfilePane` mit `ProfileActions`, `CorePane`, `BricksPane`), die Laufsteuerung (`RunTarget`, `RunHeaderControls`, `RunControls`, `UnsavedResults`) in `RunControls.swift`; Verhalten unverändert.
- [VI] GUI: Kanten/s steht als Drehzahlmesser in der Ziegelzeile der Core-Anzeige. Die Balken je Worker steuert ein Schalter am Ende der Zeile „Pakete“ mit „auto“, „an“ und „aus“ (Klick reihum; feste Wahl farbig und über Läufe gemerkt; sichtbar erst, wenn Balken möglich sind). „auto“ beginnt ohne Balken, damit kurze Scans nicht aufblitzen, und rastet bis zum Laufende auf Balken ein, sobald ein aktives Paket 1 s überschreitet oder nach der ersten vollen Welle (so viele Pakete wie Worker) die mittlere Paketzeit ≥ 1 s ist; sonst zeigt ein Hase schnelle Pakete. Anlass: Ein erstes Randpaket mit einer Kante (0,3 s) schaltete die Balken bei 36 s langen Paketen ab, und um 1 s schaltete die Automatik hin und her. Ein dritter Bereich (Fortschritt innerhalb einer Kante) steht im Ideen-Eingang.
- [VI] GUI: Ein Scan ohne Ablage hält die Zeile „Nicht gesichert“ in der Core-Anzeige frei, damit die Anzeige am Laufende nicht springt.
- [VI] GUI: Die Core-Anzeige von Scan und Prüfung zeigt unter „Laufeinstellungen“ die Startwerte des laufenden oder letzten Laufs (Reihe, gerechnete Auswahl ohne gesicherte Kanten, Worker, Paketgröße, Pakete, Priorität, Add-ons). Spätere Änderungen im Editor wirken erst beim nächsten Start. `RunSettings` ersetzt den gespeicherten `progressPath` der ViewModels.
- [VI] GUI: Die Vorschauen der Core-Anzeige stehen in einem `#if DEBUG`-Block und nutzen eigene Einstellungen (`defaultAppStorage`: Balkenschalter „an“, Details und Laufeinstellungen aufgeklappt); „Laufzeitanalyse“ zeigt einen laufenden Stand mit Balken je Worker und einen beendeten.
- [VI] KISS: Prognosefehler und „Letztes Paket: erwartet / gemessen“ aus GUI und CLI entfernt; die Core-Felder folgen bei der nächsten fachlichen Core-Änderung (Core-Backlog). Der Eintrag „Zuletzt: …“ in der Seitenleiste entfällt, das Menü „Zuletzt geöffnet“ bleibt (`lastStoreURL`, `reopenLastStore` entfernt).
- [VI] Paketlogik verschlankt: Kalibrierung („Jetzt messen“/„Neu messen“, `CalibrationSession`), Regler „Zielzeit je Paket“, Paketgrößen-Vorschlag der Laufzeitanalyse (GUI und CLI) und das Auswahl-Raster „Pakete“ entfernt. Dem Suchlauf ist die Paketgröße weitgehend egal; der Aufwand diente vor allem der Anzeige. Die Automatik („Automatisch abstimmen“, `--tune`) bleibt bei etwa vier Paketen je Kern, höchstens 100.000 Kanten, für Brute Force mit der Grenze nach der höchsten gewählten Kante. Die Auswahl zeigt Bereiche in Kanten („Bereich hinzufügen“, Raster „frei“ und „1-2-5“). Durchsatz und Restzeit bleiben. Entwurf `Paketzeiten.md`, Backlog „Zwei Modi der Paketgröße“ und Idee „Pakete gleicher Arbeit“ verworfen. Speicher je Paket mit einem Worker ist kein Grund für einen Deckel: euclid/side-pairs 759 → 821 MB von 100.000 bis 10 Mio. Kanten, gaussian/side-pairs 26 → 60 MB bis 4 Mio., gaussian/direct 24 → 29 MB.

## [0.25.0] - 2026-12-22

- [VI] Anwendung 0.25.0 (Build 36), Core 0.19.0 (Build 25). Meilenstein M6 „Reihe als Grundprofil“ umgesetzt: `lowerBound` standardmäßig `off` (Suchvertrag, Core-Minor), `minEdge` im Profilblock `search`, Scan-Editor mit Abschnitt „Grundprofil (Reihe)“, CLI `--continue <id|Name>`, Schema 7 führt Brute-Force-Reihen aus der Zeit vor `lowerBound` zusammen. 596 Tests grün; Migration einer Kopie der Dev-Datenbank geprüft. Offen für [VI]: Handprüfung (Editor, alte Profile, `--continue` an der echten Datenbank nach Sicherungskopie).
- [VI] Projektnotizen: M6 entfernt; Glossar „Grundprofil“ ergänzt.
- [VI] M6 Schritt 4, Storage: Schema 7. Brute-Force-Reihen aus der Zeit vor der Option `lowerBound` rechneten ohne dynamische Unterkante und erhalten beim Öffnen `lowerBound=off`, ihre Suchläufe ebenso. Gibt es diese Reihe schon, werden beide zusammengeführt: Funde vereinigt, Läufe und Prüfungen umgehängt, überlappende Bereiche gekürzt, ganz überdeckte entfernt. Weichen Funde in gemeinsam abgedeckten Kanten ab, bricht die Migration ab. Dev-Datenbank (Kopie): Reihen 3+9 und 5+10 zusammengeführt, 4 und 6 umbenannt, Funde in den Überlappungen identisch.
- [VI] M6 Schritt 3, CLI: `--continue <id|Name>` rechnet auf einer bestehenden Reihe der Datenbank. Grundprofil (Suchweg, Optionen, kleinste Kante) aus der Datenbank, Bereiche und Ausführungsparameter aus den Argumenten; ohne `--ranges` bis zur größten gesicherten Kante. Angaben zum Grundprofil oder `--profile` daneben sind ein Fehler. Reihen, deren Optionen der heutige Core anders vervollständigt (z. B. Brute-Force-Reihen aus der Zeit vor der Achse `lowerBound`), werden abgelehnt statt still eine neue Reihe zu beginnen. Hilfe, zsh-Vervollständigung und README ergänzt.
- [VI] M6 Schritt 2: `minEdge` gehört im Profil zum Block `search` (Grundprofil: Suchweg, Optionen, kleinste Kante); frühere Profile mit `run.minEdge` werden weiter gelesen, beide Angaben zugleich sind ein Fehler. Der Scan-Editor zeigt die kleinste Kante im Abschnitt „Grundprofil (Reihe)“, getrennt von den Ausführungsparametern unter „Lauf“. `--series` bleibt unverändert, weil es die Optionswerte bereits zeigt.
- [VI] M6 Schritt 1, Core: Die Brute-Force-Option `lowerBound` hat den Standard `off`. Weil der Standard zum Suchvertrag gehört, ergeben Aufrufe ohne Angabe eine Reihe mit `lowerBound=off`; bestehende Reihen behalten ihren Wert. Die Brute-Force-Profile unter `Profiles/` nennen `lowerBound=on` jetzt ausdrücklich und bleiben in ihren Reihen.
- [VI] Handprüfung von M5 bestanden: Priorität in Scan, Prüfung und Kalibrierung, kein Flackern bei Paketgröße 10, Menü „Zuletzt geöffnet“, zsh-Vervollständigung mit Oh My Zsh. Gegenprüfung der Prioritätsanhebung mit Instruments folgt später (Core-Backlog).
- [VI] Neuer Meilenstein M6 „Reihe als Grundprofil“ aus den Ideen „Grundprofile“ und „`lowerBound` standardmäßig aus“: `minEdge` in den Suchblock des Profils, CLI-Suchlauf direkt auf eine Reihe der Datenbank, `lowerBound` Standard `off`, Repo-Profile behalten ausdrücklich `on`.
- [VI] README: Vorlage für die `README.md` im Oh-My-Zsh-Plugin-Ordner (`omz plugin info eulerziegel`).

## [0.24.0] - 2026-12-22

- [VI] Anwendung 0.24.0 (Build 35), Core 0.18.0 (Build 24). Meilenstein M5 „Lange Läufe“ umgesetzt: Priorität „Vordergrund“, „Nebenher“ und „Bildschirmschoner“ in Core, Profil, CLI, GUI und Laufdaten (Schema 6), Kalibrierung je Priorität, Aktivitätsanzeige ohne Flackern, Menü „Zuletzt geöffnet“, zsh-Vervollständigung. 593 Tests grün; Migration einer Kopie der Dev-Datenbank geprüft (99 Läufe, Schema 6, Integrität ok). Offen für [VI]: Handprüfung der GUI (Priorität, Flackern bei Paketgröße 10, Menü „Zuletzt geöffnet“).
- [VI] Projektnotizen: Nebenhermodus, Flackern und Idee „Zuletzt“ erledigt; neue Idee CLI auf Linux/Raspberry Pi als „Bildschirmschoner“.
- [VI] M5 Schritt 5, GUI: Menü „Ablage“ → „Zuletzt geöffnet“ mit den letzten fünf Datenbanken und „Liste löschen“. `StoreViewModel.recentStoreURLs` ersetzt `lastStoreURL` als gespeicherte Angabe (Schlüssel `recentStorePaths`, der alte Schlüssel wird übernommen); „Zuletzt“ in der Seitenleiste bleibt. Fehlende Dateien werden gemeldet und aus der Liste genommen.
- [CA] M5 Schritt 4, GUI: Die Aktivitätsanzeige vergibt die Plätze der Pakete beim Zeichnen (`SlotAssigner`) statt per `onChange(of: activeRanges)`, und `onGeometryChange` meldet nur noch die Spaltenzahl statt der Breite. Ziel: keine Meldungen „tried to update multiple times per frame“ und „cycling between duplicate values“ bei Paketgröße 10; Handprüfung durch [VI] steht aus.
- [VI] M5 Schritt 3, GUI: Auswahl „Priorität“ in den Laufeinstellungen von Scan und Prüfung; Scan, Prüfung und Kalibrierung rechnen mit der gewählten Stufe, Sortieren und Sichern bleiben bei `.userInitiated`. Kalibrierwerte gelten je Priorität (`PackageTuning.Key`). „Läufe“ zeigt die Priorität, ältere Läufe „–“. `StoredCheck` übernimmt die Priorität des Prüfers.
- [VI] CLI: `--completion zsh` gibt eine zsh-Vervollständigung aus, erzeugt aus Verfahren, Modi, Optionsachsen, Prioritäten und Add-on-Katalog; Einbindung über `fpath`, `source` oder Oh-My-Zsh-Plugin im README.
- [VI] M5 Schritt 2: Profilfeld `run.priority` (nur abweichend vom Standard geschrieben), CLI-Option `--priority` (auch zusammen mit `--profile`), Kopfzeile nennt die Stufe. Schema 6: `runs.priority` hält die Priorität in den Laufdaten (`SearchRun.Execution.priority`); ältere Läufe bleiben ohne Angabe, die Migration 5 → 6 ergänzt nur die Spalte. Glossar „Priorität“.
- [VI] M5 Schritt 1, Core: neuer Ausführungsparameter `EulerCore.Priority` mit drei Stufen, sichtbar „Vordergrund“ (`.userInitiated`, Standard), „Nebenher“ (`.utility`) und „Bildschirmschoner“ (`.background`). `RangeExecutor` startet die Rechentasks mit der gewählten Stufe; der Suchvertrag bleibt unverändert, `remaining(after:)` übernimmt Priorität und Liefertakt.
## [0.23.0] - 2026-12-22

- Anwendung 0.23.0 (Build 34), Core 0.17.1 (Build 23) unverändert. Release-Build und alle 584 Tests bestanden.
- M5 „Lange Läufe“ untersucht Scan und Prüfung mit vier und zehn Workern bei drei Task-Prioritäten. Reproduzierbare Messungen, Rohdaten und Auswertung unter `docs/Experimente/LangeLaeufe/`.
- [CA] Zehn Worker mit `.utility` sind ein Kandidat für einen Nebenhermodus. Prioritäten, Profile, Datenbankschema und Zeitbasis bleiben unverändert. CPU-Zeit wird nur im Experiment erhoben.

## [0.22.1] - 2026-12-22

- [VI] Anwendung 0.22.1 (Build 33), Core 0.17.1 (Build 23). Patch: Core-Fehlertexte „Datenbank“, GUI-Backlog Modi der Paketgröße.
- [VI] GUI-Backlog: zwei Modi der Paketgröße (fest oder „automatisch“ mit Zielzeit) verständlich darstellen; Dynamik nur für Brute Force und endlose Läufe.
- [VI] Core: Fehlermeldungen von `EulerCore.StoreError` sagen „Datenbank“ statt „Ablage“ und „gesicherten“ statt „abgelegten Bereich“; nachgezogen, solange Core 0.17.0 noch nicht nach `main` übernommen ist.

## [0.22.0] - 2026-12-22

- Anwendung 0.22.0 (Build 32), Core 0.17.0 (Build 22). M4 „Pakete als Bedieneinheit“.
- Scan und Prüfung zeigen unter „Auswahl (größte Kante)“ die Paketnummern und die Anzahl. Kanten stehen im Tooltip und bleiben direkt editierbar. Die Laufdetails zeigen die geplante Paketzahl ab Core 0.17.0.
- Paketbildung, Fortschritt und Prüfplan verwenden das Raster ab Kante 1. Auswahlgrenzen und Lücken kürzen Pakete. Fortgesetzte Scans behalten die Paketgröße aus dem Editor. Gespeicherte Prüfergebnisse und das Datenbankschema bleiben unverändert.
- [CA] Die automatische Abstimmung rundet die Paketgröße auf 1, 2 oder 5 je Zehnerpotenz ab. Manuelle Angaben bleiben frei.
- App-Tests und Release-Dauertest bestanden. Nach Pause und zwei Abbrüchen waren alle 400.000 Kanten lückenlos und ohne Überlappungen gesichert, alle 138 Funde identisch mit dem Kontrolllauf.
- [VI] GUI-Handprüfung für M4 bestanden.
- [VI] Reihenfolge: M4 „Pakete als Bedieneinheit“ vor „Lange Läufe“, weil M4 direkt auf dem Paketraster aus M3 aufbaut.

## [0.21.1] - 2026-12-22

- [VI] Anwendung 0.21.1 (Build 31), Core 0.16.0 (Build 21) unverändert. Patch mit Textänderung „Datenbank“ statt „Ablage“ und Doku nach der Handprüfung von M3.
- [VI] Begriff: Sichtbar steht nur noch „Datenbank“ (engl. *database*) statt „Ablage“, weil das macOS-Menü *File* auf Deutsch „Ablage“ heißt; „Ablage“ (engl. *store*) bleibt Fachbegriff in Doku und Code. GUI (Menü, Seitenleiste, Hinweise, Dialoge, DB-Stats), CLI-Ausgabe und -Hilfe sowie die Bedienteile des README umgestellt; Glossar angepasst. Fehlermeldungen aus `EulerCore.StoreError` nennen noch „Ablage“; sie folgen mit der nächsten fachlichen Core-Änderung.
- [VI] Regel: Sichtbare Texte im Core nur zusammen mit einer fachlichen Core-Änderung anpassen (AGENTS.md), um eigene Core-Versionssprünge zu vermeiden.
- [VI] M3 von Hand geprüft: App läuft wie geplant (Sichern, Verwerfen, Erweitern, Beenden mit Nachfrage); CLI mit `USR1`/`USR2` und ^C auch mit `--store` in Ordnung. Rückmeldungen in die Projektnotizen übernommen: Flackern der Aktivitätsanzeige bei Paketgröße 10 (GUI-Backlog), `lowerBound` standardmäßig aus, Menüsprache und „Zuletzt“ im Menü „Ablage“ (Ideen-Eingang).

## [0.21.0] - 2026-12-22

- [VI] Anwendung 0.21.0 (Build 30), Core 0.16.0 (Build 21) unverändert. Meilenstein M3 „Sichern nach Abschluss“ abgeschlossen: Schema 5 nach Entwurf Paketraster, ungesicherter Scan mit Sichern (⌘S), Verwerfen, Erweitern und Nachfrage beim Beenden; Sichern übernimmt nur fehlende Bereiche. 582 Tests grün, Dauertest mit Release-CLI bestanden (400.000 Kanten, 138 Funde wie im Kontrolllauf). Offen für [VI]: Bedienung in der GUI von Hand prüfen (Sichern, Verwerfen, Erweitern, Beenden mit Nachfrage).
- [VI] M3 Schritt 3: Ein ungesicherter Scan lässt sich um weitere a-Bereiche derselben Reihe erweitern („Erweitern“ im Hinweis, „Lauf“ → „Scan erweitern“). Gerechnet wird nur, was der Lauf noch nicht hält; bisherige Ergebnisse bleiben sichtbar, die Laufzeit wird summiert. Andere Reihe (Suchweg, Optionen, `minEdge`) → Hinweis „neuer Scan nötig“. `HeldSearch.extend` übernimmt die neue Obergrenze und vereinigt die Auswahl; das Sichern vereinigt die Stücke über Kanten statt über `Batch.joined`, weil sich der Vertrag in der Obergrenze unterscheidet.
- [VI] M3 Schritt 2 (F3): `HeldSearch.save` schneidet gehaltene Aussagen auf die Lücken der aktuellen Abdeckung zu; parallel Abgelegtes bleibt unverändert, ohne Fehlendes entsteht kein Lauf („bereits vollständig gesichert“). Entscheidungen [VI]: Zuschneiden nur in Storage (`SQLiteStore.record(edges:bricks:seconds:run:)`), Core unverändert; Rechenzeit eines Stücks anteilig nach Kanten. Prüfergebnisse werden wie bisher immer angehängt.
- [CA] M3 Schritt 1c: Beenden der App mit ungesichertem Scan fragt „Sichern / Nicht sichern / Abbrechen“ (`AppDelegate.applicationShouldTerminate`); „Sichern“ nur mit geöffneter Ablage und ohne laufenden Scan. README beschreibt Sichern und Verwerfen.
- [CA] M3 Schritt 1b: Ein Scan ohne Ablage hält seine Batches (`ScanViewModel.held`) und zeigt „Nicht gesichert“ mit Kanten- und Ziegelzahl. „Sichern“ (⌘S, Menü „Ablage“ und Hinweis) legt sie als Lauf in der geöffneten Ablage ab, „Ergebnisse verwerfen“ lässt die Ablage unverändert; ohne Ablage nennt der Hinweis „Ablage öffnen…“. Ein neuer Scan fragt vorher, ob ungesicherte Ergebnisse verworfen werden. Ein Fehler beim Sichern behält die Ergebnisse.
- [VI] M3 Schritt 1a: Neuer Typ `HeldSearch` (Storage) hält die berechneten Aussagen eines ungesicherten Suchlaufs im Arbeitsspeicher; `save(to:)` legt den Lauf erst beim Sichern an, vereinigt angrenzende Batches und schreibt nichts, wenn eine Aussage schon in der Abdeckung liegt (Zuschneiden folgt mit F3). Ein unvollständiger Lauf wird als `cancelled` gesichert. Entscheidung [VI]: eigener Typ statt `StoredSearch`; „Sichern“ (⌘S) nur mit geöffneter Ablage.
- [VI] Experiment `ablage-aussagen` nach `develop` übernommen; M3 Schritt 1 (Schema nach Entwurf Paketraster) abgeschlossen. Neue Ablagen und migrierte Bestände sind Schema 5; die Dev-Ablage migriert beim nächsten Öffnen.
- [CA] Glossar: „Kantengrenze (engl. *maximum edge*)“ für `EulerCore.maximumEdge` ergänzt.
- [VI] Glossar: Einträge nennen künftig den englischen Fachbegriff neben dem deutschen; beide gelten im Gespräch gleichwertig, die Oberfläche bleibt deutsch, der Code englisch. Vorbereitung für Mehrsprachigkeit, Nachtrag der bestehenden Einträge im GUI-Backlog.
- [VI] Experiment `ablage-aussagen`: Die GUI-Prüfauswahl („Prüfauswahl (größte Kante)“) wählt Bereiche größter Kanten wie beim Scan statt Bereichsnummern; eine Auswahl bleibt bei neuen Bestandsbereichen erhalten. Nummernzählung, „Anzahl (offen)“ und die Nummernskala des Reglers entfallen samt Tests.
- [CA] Experiment `ablage-aussagen`, Schritte 2 und 3: Angrenzende Bereiche desselben Laufs werden beim Ablegen vereinigt (`insertJoined`, Schreibpuffer `joinedAdjacent` ohne Paketbezug); die Migration 4 → 5 vereinigt bestehende Bereiche verlustfrei. Der Prüfer vergleicht je eigenem Paket, Prüfergebnisse liegen nur noch in der Abdeckung. Offene Kanten und Prüfstand der Reihe zählen in Kanten (jüngste Prüfung je Prüfverfahren und Kante); `partiallyCovered` entfällt, `--ranges` schneidet die Prüfung zu. GUI und CLI zeigen Kanten statt Bereichen, „Paketgröße“ des Bestands entfällt. Dev-Kopie: 83.929 → 36 Bereiche bei gleicher Abdeckung, Funden und Prüfungen; Paketgröße 1 und 10.000 ergeben dieselbe Ablage; Dauertest bestanden.
- [CA] Experiment `ablage-aussagen`, Schritt 1: Schemaversion 5. Reihen sind eindeutig über `UNIQUE (path, options, lower_edge)`, der Name wird abgeleitet und nicht mehr gespeichert. Funde verlieren `range_start` und gehören über `a` zu ihrem Bereich, Prüfungen verweisen nicht mehr per Fremdschlüssel auf einen Bereich. Migration 4 → 5 legt `series`, `findings` und `checks` neu an; die Kopie der Dev-Ablage migriert verlustfrei in 1,5 s.
- [VI] Entwurf Paketraster entschieden: F1 freie Bereichsgrenzen, angrenzende Stücke desselben Laufs vereinigt, Funde an Reihe und a; F2 Bedienraster ab 1; F3 Suchlauf schneidet auf Lücken zu, Prüfergebnisse werden immer angehängt; F4 andere `minEdge` bleibt eigene Reihe; F5 ungesicherter Lauf hält berechnete Aussagen. Neu F6: Reihe eindeutig über `UNIQUE (path, options, lower_edge)`, Name abgeleitet. M3 beginnt mit der Schemaänderung; Glossar um „Aussage“ und „Bestätigt“ ergänzt.
- [CA] Entwurf `docs/Entwuerfe/Paketraster.md`: Aussagen des Core und ihre Gültigkeit in der Ablage (berechnet, gesichert, bestätigt). Bestandsaufnahme, Eigenschaften „Aussagen sind in a teilbar und in `minEdge` einschränkbar“ und Fragen F1–F5 mit Empfehlungen; Entscheidung durch [VI] steht aus.
- [VI] Leitgedanke für den Entwurf Paketraster: Core und Ablage bleiben getrennte Konzepte. Der Core erzeugt Aussagen über a-Bereiche unter einem Suchvertrag, die Ablage verwaltet deren Gültigkeit (berechnet, gesichert, bestätigt); die Paketgröße gehört nicht in die Schnittstelle.
- [VI] Projektnotizen: Der Entwurf Paketraster wandert aus M4 als Schritt 1 „Grundfragen klären“ in M3 und klärt dort auch „nur fehlende Bereiche“ bei Prüflauf und Nachprüfung, die `minEdge`-Regel und das Halten von Paketen im ungesicherten Lauf. Der Code von M4 folgt nach M3.
- [VI] GUI: Menüleiste. Das Systemmenü „Ablage“ erhält „Neue Ablage…“ (⇧⌘N), „Ablage öffnen…“ (⌘O) und „Ablage schließen“, das neue Menü „Lauf“ Start (⌘R), „Pause/Fortsetzen“ (⌥⌘P) und Stop (⌘.). Die Befehle wirken über `focusedSceneValue` auf das aktive Fenster. Kopfzeile und Menü teilen den Laufzustand über `RunTarget`, Seitenleiste und Menü die Dialoge über `StorePanels`; „Öffnen…“ nutzt dafür `NSOpenPanel` statt `fileImporter`. „Pause/Fortsetzen“ entscheidet beim Aufruf, weil `RunControl` nicht beobachtbar ist.
- [VI] M3 beginnt mit der Menüleiste als neuem Schritt 1 (Menüs „Ablage“ und „Lauf“, Befehle über `FocusedValue` je Fenster); weitere Meilensteine ergänzen ihre Befehle. „Menüleiste“ kommt nicht ins Glossar.
- [CA] Projektnotizen: Ideen-Eingang nach Abschluss von M2 eingeordnet (Auftrag [VI]). Neuer Meilenstein M4 „Pakete als Bedieneinheit“ nach M3 mit Paketraster, Bedienung in Paketen, Bezeichnung „Auswahl (größte Kante)“ und Fortsetzungen auf dem Raster (ersetzt den Backlog-Punkt). Backlog: Diagrammrolle für `step` (Core), „Fortsetzen“ in „Läufe“ (GUI), Delta-Laufzeit zum vorherigen Fund (Forschung).
- [VI] AGENTS.md: Beim Merge nach `main` fassen Merge-Commit und annotierter Tag die übernommenen Versionen, Meilensteine und wichtigsten Änderungen in Stichpunkten zusammen; jeder Merge erhält einen Tag. Der Changelog bleibt die ausführliche Quelle.

## [0.20.1] - 2026-12-22

- [VI] Anwendung 0.20.1 (Build 29), Core 0.16.0 (Build 21) unverändert. Patch mit Anzeigeänderung in „Reihen“.
- [VI] GUI: „Reihen“ zeigt die Untergrenze der kleinsten Kante als eigene Spalte „Kleinste Kante ab“; der Reihenname bleibt die Kennung.

## [0.20.0] - 2026-12-22

- [VI] Anwendung 0.20.0 (Build 28), Core 0.16.0 (Build 21). Meilenstein M2 „Dauerlauf“ abgeschlossen: Dauertest-Skript bestanden (Pause, zwei `kill -9`, Neustart), Ruhezustand von [VI] in der GUI geprüft (Reihe 10, Brute Force SidePairs: zwei unterbrochene Läufe und ein Stop, Fortsetzungen ohne Überlappung, offen nur die beim Stop laufenden Pakete). 574 Tests grün.
- [VI] Projektnotizen: Idee „GUI in Paketen denken, Ablage mit fester Paketgröße“ in den Ideen-Eingang aufgenommen. Kommentare im Bereichseditor nennen „Paketgröße“ statt „Bereichsgröße“.
- [VI] Forschungslog: doppelten Eintrag „Brute Force bis Kante 1.000.000 auf dem iMac14,2“ entfernt.
- [CA] Experiment Dauerlauf: `docs/Experimente/Dauerlauf/dauertest.sh` prüft Pause, zwei `kill -9` mit Neustart und den Abschluss eines CLI-Laufs mit Ablage gegen einen Kontrolllauf (Kanten, Lücken, Überlappung, Funde, Laufstatus). Auf dem M1 Pro bestanden (400.000 Kanten, 138 Funde, 1:52 min).
- [CA] CLI: `kill -USR1 <pid>` pausiert einen Such- oder Prüflauf, `kill -USR2 <pid>` setzt fort; „Pause angefordert“, „Pausiert“ und „Fortgesetzt“ stehen je als Zeile auf stderr, die Prozesskennung beim Start. Die CLI rechnet damit immer mit `RunControl` und im Liefertakt.
- [VI] Projektnotizen: Ideen „Paketraster“ und „Ziegel/s je Suchweg“ in den Ideen-Eingang aufgenommen.
- [VI] GUI: Die Paketansicht zeigt je Worker einen festen Platz, freie Plätze bleiben als „frei“ sichtbar (z. B. Nachläufer vor einer Pause). Ein Paket behält seinen Platz, die Ansichten hängen am Platz statt am Paket. Die Aktivitätsanzeige liest den Core alle 0,5 s statt alle 0,1 s (Scan) bzw. 0,2 s (Prüflauf). Zustand, Prozent, Restzeit und Paketzähler reservieren ihre Breite, damit wechselnde Textlängen den Balken nicht verschieben.
- [CA] Tests: `manipulate` wartet wie `SQLiteStore` bis 5 s auf Sperren anderer Verbindungen; im parallelen Lauf scheiterte `StoredScanTests/check()` sonst gelegentlich mit „database is locked“.
- [CA] Core: Die Dauer aktiver Pakete (`Progress.Snapshot.activeDurations`) zählt bestätigte Pausen nicht mehr mit. Im Liefertakt reicht ein Paket über eine Pause; seine Dauer misst jetzt eine Laufuhr ohne Pausen (`RunControl.elapsed`) statt der Wanduhr.
- [CA] GUI: „offen n Kanten“ blieb nach dem Lauf manchmal stehen. Storage übergibt ein Ergebnis zuerst dem Schreibpuffer und meldet es dann als berechnet; eine frühere Sicherung lief so in die Untergrenze 0. `SaveStatus` summiert berechnete und gesicherte Kanten jetzt getrennt, „offen“ ist die Differenz. Die Reihenfolge in Storage bleibt, damit nach Stop alles Empfangene gesichert ist.
- [VI] GUI: Die Aktivitätsanzeige zeigt oben Zustand (Läuft, Pause angefordert, Pausiert, Vorbereitung, Beendet, Bereit), Fortschritt mit Restzeit, Ziegel, mit Ablage „gesichert hh:mm:ss · offen n Kanten“ sowie Paketpunkte und aktive Pakete. Phasen, Tripel, Filterzähler, Kanten/s und Laufzeitanalyse liegen unter „Details“ (Zustand bleibt über Läufe erhalten). Scan und Prüfung werten dafür `saved` des Schreibpuffers aus (`SaveStatus`).
- [CA] CLI: Die Fortschrittszeile auf stderr überschreibt sich im Terminal an Ort und Stelle (Wagenrücklauf und ANSI „Zeile löschen“) und wird auf die Fensterbreite gekürzt; jede andere Ausgabe schließt sie zuvor ab. Umgeleitet bleibt es bei einer Zeile je Meldung. Gilt für Such- und Prüflauf; der Endblock bleibt die Zusammenfassung.
- [CA] Storage/GUI: Läufe, die nach Absturz oder `kill -9` als `running` stehen bleiben, erscheinen als „unerwartet beendet“ (↯, `SearchRunStatus.interrupted`, nur gelesen). Erkennung über eine `flock`-Sperrdatei je Lauf in `<Ablage>-runs/` (`RunLock`): `begin` sperrt vor dem Eintrag, `finish` gibt frei, bei Prozessende gibt das System die Sperre frei. So zählt auch ein Lauf eines anderen Prozesses (CLI neben der App) als laufend; Schema unverändert. Gewählt statt eines Lebenszeichens in SQL (Schemaänderung, verzögert) und statt einer prozesslokalen Liste (falsch bei parallelem CLI-Lauf). Neue `RunLockTests`.
- [CA] Storage: Scheiterte `SQLiteStore.init` nach dem Öffnen (fremde Datei, alte Schemaversion, widersprüchlicher Bestand), schloss es die Verbindung und `deinit` ein zweites Mal. Das führte im Testlauf zu `os_unfair_lock is corrupt` in `sqlite3Close`; jetzt schließt nur `deinit`. Backlog-Eintrag zu diesem Absturz entfernt.
- [CA] GUI und CLI: Während eines Such- oder Prüflaufs verhindert eine `ProcessInfo`-Aktivität (`userInitiated`, `idleSystemSleepDisabled`) den Ruhezustand bei Untätigkeit und App Nap; der Bildschirm darf ausgehen. In der GUI hält `RunActivity` die Aktivität, solange `isScanning` bzw. `isRunning` gilt. Geprüft mit `pmset -g assertions` während eines CLI-Laufs.
- [CA] Core: Im Liefertakt läuft der Fortschritts-Hook des Suchwegs wieder. `EulerCore.Progress` rechnet Meldungen eines Teilbereichs über `Configuration.package(containing:)` auf das Paket um; ein Bereich über eine Paketgrenze zählt wie bisher selbst. Die Anzeige bewegt sich so auch innerhalb einer langen Kante. Neue Tests `partialProgress` und `hookInsidePackage`, `sameBricks` mit Fortschritt. 571 Tests grün.
- [VI] Glossar: Partner, Block (Siebblock), Teilstück sowie berechnet/gesichert ergänzt; Bestandsbereich an den Schreibpuffer angepasst. Diagramm Hooks: Der Brute-Force-Hook `partner` gilt je b-Kandidat.
- [VI] Storage: Such- und Prüfläufe mit Ablage melden Ergebnisse sofort als berechnet (`computed`) und sichern sie über den gemeinsamen `WriteBuffer` (Frist 10 s, Obergrenze 256, bei bestätigter Pause, am Ende; nach Stop oder Fehler alles Empfangene). `saved` meldet die gesicherten Bereiche. Der Puffer vereinigt nur Teilstücke desselben Pakets, ein Bereich bleibt höchstens ein Paket groß. Ein Schreibfehler in der Pause setzt den Lauf fort, damit er als fehlgeschlagen endet statt zu hängen. Core: `Batch.joined(with:)` und `Configuration.package(containing:)`. Neue `WriteBufferTests`; Speicher-Suites mit Zeitlimit 1 min. 569 Tests grün.
- [VI] Doku: Diagramm-SVGs bleiben neben der `.mmd` und gelten in git als erzeugt (`.gitattributes`: kein Textdiff, bei Konflikt neu rendern). Ein versionierter Pre-commit-Hook (`.githooks/pre-commit`) prüft gestagte Diagrammänderungen mit `rendern.sh -c`. Die App übernimmt die Diagramme später per Build-Schritt.
- [VI] Doku: Diagramme weisen ihren Knoten die Rollen selbst zu, statt global über Knoten-IDs in `legend.mmd`. Die Legende enthält je Diagramm nur genutzte Rollen, Rauten gelten ohne Rolle als Entscheidung. `rendern.sh -c` meldet Knoten ohne Rolle. Doppelte Farbangaben aus `mermaid.css` entfernt. Rollen der bisher grauen Knoten [CA].
- [VI] Doku: Diagramme werden mit `docs/diagramme/rendern.sh` als SVG gerendert und in git geführt. Legende, Stil und Konfiguration gelten gemeinsam für alle Diagramme. Das Skript rendert nur Veraltetes (Hash der Eingaben in der SVG) und prüft mit `-c` vor dem Merge nach `main`.
- [VI] Experiment iMac14,2 durchgeführt und die Laufdaten in die lokale Dev-Ablage übernommen. Acht benannte Nachprüfungen vergleichen Gauß und Brute Force mit der Euklid-Reihe bis Kante 1.000.000. Die historischen Varianten laufen ohne `lowerBound`, drei Vergleichsläufe mit `--tune`. Die Transportkopie der Ablage bleibt lokal unter `Daten/`.
- [VI] Core: Mit `RunControl` liefert der `RangeExecutor` Pakete in Teilstücken im Liefertakt (`Configuration.tick`, Standard 1 s, kein Teil des Suchvertrags). Aufrufe wachsen ab einer Kante, bis einer ein Viertel Takt dauert, weil einzelne Kantenaufrufe bei Euklid bis 1.257-mal und bei Gauß bis 27-mal teurer sind. Eine Pause greift nach dem laufenden Teilstück. Ohne Steuerung bleibt es bei einem Batch je Paket. Neue Tests in `DeliveryTickTests`. `repeatedPause` nutzt 60 s Takt, damit jedes Paket ein Teilstück bleibt (unter Last hing der Test sonst). Pausen-Suites haben ein Zeitlimit von 1 min. Core-Version folgt am Ende von M2.
- [VI] M2 festgelegt: Arbeit direkt auf `develop`, Versionen am Ende. Liefertakt als `tick` in `RangeConfiguration` (Standard 1 s), nur mit `RunControl` aktiv. Der Puffer vereinigt Bereiche. Die SQL-Optionen kommen in den Backlog Storage. Ein Dauertest-Skript prüft Pause, Abbruch und Neustart.
- [VI] README: Bedienung von CLI und GUI gestrafft (601 → 345 Zeilen). Die CLI hat eine Optionstabelle, die vollständige Liste zeigt `--help`. Die GUI hat je Ansicht einen Absatz. Fortschrittsmeldung, Abstimmung, Kalibrierung und Laufzeitanalyse stehen unverändert in `docs/Fortschritt.md`, das jetzt im Doku-Kanon steht.
- [VI] Glossar: Oberbegriff „Lauftyp“ mit Suchlauf, Prüflauf und Nachprüfung. „Nachprüfung“ ersetzt „Recheck“ in Texten, `--recheck` und der Bezeichner `recheck` bleiben. „Laufart“ in Entwurf, Architekturcheck und Notizen ersetzt.
- [VI] AGENTS.md: Abschnitt „Begriffe und Glossar“. Agenten weisen [VI] auf falsch oder missverständlich verwendete Begriffe hin und nennen den Glossarbegriff.

## [0.19.0] - 2026-12-20

- [VI] Anwendung 0.19.0 (Build 27), Core 0.15.0 (Build 20). Meilenstein M1 „Bestand klären“ abgeschlossen.
- [CA] Sichtung M1: Kein Code war außerhalb seiner Deklaration unbenutzt. `Brick.multiples` bleibt öffentlich für die geplante Ablage skalierter Ziegel. Die Laufreihenfolge der GUI bleibt in Swift (`reversed()` statt SQL-`DESC`).
- [VI] Sichtbare Begriffe vereinheitlicht: `rangeSize` heißt in GUI, CLI und README „Paketgröße“, der Fortschritt zählt „Pakete“, die GUI spricht von der „Ablage“ statt „Datenbank“ (Dateibefehle ausgenommen), „Prüfbereich“ wird zu „Bereich“. Das Glossar ergänzt Paketgröße, Bestand, Kalibrierung, Ablage und die Kurzform „Reihe“. Die Core-Fehlermeldung „Workerzahl und Bereichsgröße …“ bleibt bis zur nächsten Core-Version.
- [VI] README gestrafft (832 → 601 Zeilen): Profilformat nach `docs/Profilformat.md`, Suchwege, Vertrag des Core und asynchrone Schnittstelle nach `docs/CoreSchnittstelle.md`. Inhalt unverändert übernommen, Links angepasst, beide Dateien im Doku-Kanon von `AGENTS.md`.
- [VI] `ScanView.swift` geteilt: Die mit `CheckForm` gemeinsamen Felder liegen in `Shared/RunSettingsFields.swift`, der Profileditor in `Scan/ProfileEditor.swift`. Code unverändert verschoben. `ProfileExport` (7 Zeilen) bleibt bei `ScanView`, eine eigene Datei lohnt nicht.
- [VI] GUI-Dateien nach Fachlichkeit in `Scan`, `Check`, `Store` und `Shared` gegliedert. Testtarget-Ausnahmen und `build.sh` des Workerzeit-Versuchs angepasst, 553 Tests grün.
- CLI: Die Fußzeile mit `--store` liest Ziegel- und Bereichszahl aus der Reihenübersicht in SQL, statt alle Ziegel und Bereiche der Reihe zu laden.
- Experiment workerzeit-pause nach `develop` übernommen. Produktivcode unverändert, 553 Tests grün.
- [VI] Reihenfolge M1 → M2 → M3 → Lange Läufe festgelegt. M3 erweitert nur um a-Bereiche, die Erweiterung einer kleineren `minEdge` bleibt offen. Bei „Sichern nach Abschluss“ entsteht der Lauf-Eintrag erst beim Speichern. Bestätigt: CLI nur mit `--store` oder ohne Ablage, „Dimensionen“ klein starten, mehrere Fenster ohne Reservierung, ANSI-Fortschrittszeile in M2.
- [VI] Projektnotizen auf Meilensteine umgestellt: M1 Bestand klären, M2 Dauerlauf, M3 Sichern nach Abschluss. Der Backlog folgt der Quellstruktur, neue Ideen kommen zuerst in einen Ideen-Eingang. Lange Läufe und Paketzeiten stehen als Entwürfe unter `docs/Entwuerfe/`.
- [CA] Verworfener Umfang mit Andockstelle: Reservierungen für mehrere Clients (bei Bedarf in der Berechnung fehlender Bereiche in `StoredSearch`), „Fortschritt auf Anforderung“ als eigenes Vorhaben (später als Option des Liefertakts), Entscheidungsdialog und CLI-Modus für „nach Abschluss“ (ersetzt durch das Dokumentmodell). Die ANSI-Fortschrittszeile der CLI ist Teil von M2.
- [VI] Ergebnisablage in zwei Modi festgelegt: nach Abschluss (verwerfen, speichern, erweitern) und während des Laufs. Erweitern setzt denselben Lauf fort, Speichern übernimmt nur fehlende Bereiche, Pause schreibt im ersten Modus nichts, Beenden mit ungesichertem Lauf fragt nach. Keine künstliche Speichergrenze. Entwurf unter `docs/Entwuerfe/Ergebnisablage.md`.
- Experiment workerzeit-pause: Zeitgesteuerten Schreibpuffer in einer Versuchsfassung von `StoredSearch` erprobt. Geschrieben wird bei Fristablauf, vollem Puffer, bestätigter Pause, Ende, Stop und Fehler. Eine Speicherfrist von 10 s senkte die Bestandsbereiche bei 1–400.000 um den Faktor 10 bis 12, ohne messbaren Laufzeitunterschied.
- Experiment workerzeit-pause: Langen Taktvergleich mit `versuch --lang` und `lang.py` ergänzt. Fester Abschluss, Einzelkanten, 1 s und 10 s Takt unterschieden sich bei 1–400.000 um höchstens 1,4 %.
- Experiment workerzeit-pause: Der Taktversuch unterstützt die Pausensteuerung. Jedes Teilstück wird einzeln vergeben, eine Pause greift nach dem nächsten Takt.
- Projektplanung konsolidiert und die Entwürfe „Dimensionen“ und „Blumenstrauß“ separat verlinkt.
- [VI] Gemeinsame Laufsteuerung mit drei Fenstern manuell geprüft. Die Bedienung funktioniert wie erwartet.
- [VI] Den Vergleich von Task-Priorität und CPU-Zeit nach der Workerzeit und vor unabhängigen Fensterläufen eingeplant. Für den Liefertakt bleibt die aktive Laufzeit maßgeblich.

## [0.18.0] - 2026-12-19

- [VI] Anwendung 0.18.0 (Build 26), Core 0.15.0 (Build 20).
- [VI] Die Kopfzeile „Core“ bündelt Scan, Prüfen, Pause, Fortsetzen und Stop
  sowie die aktive Laufzeit. Die Bedienung bleibt auch eingeklappt erreichbar.
- [CA] `EulerCore.forEachBatch` akzeptiert eine optionale `RunControl` je Lauf.
  Pause sperrt neue Pakete, lässt vergebene Pakete auslaufen und wartet auf die
  Übernahme der Ergebnisse. Fortsetzen kann die Anforderung vorzeitig aufheben.
- [CA] Bestätigte Pausen bleiben bei Laufzeit, Durchsatz, Restzeitschätzung und
  gespeicherter Dauer unberücksichtigt. Die CLI und das SQLite-Schema bleiben unverändert.

- [VI] 27 Dateien in eigene Experimentordner überführt, die [Übersicht](docs/Experimente/README.md) ergänzt und Verweise einschließlich historischer Pfade aktualisiert.

- [VI] Regelmäßige Testpflege bei größeren Änderungen und vor Meilensteinen in `AGENTS.md` festgehalten.
- [CA] Den nur von Tests verwendeten Einstieg `RangeExecutor.batches` entfernt. Die Tests verwenden wie der Core `RangeExecutor.start`.
- [CA] Doppelte Grenz- und Referenzprüfungen zusammengeführt. Der Worker-Test prüft zehn Pakete bei drei Workern auf vollständige Lieferung und die Parallelitätsgrenze.

- [CA] Prüfpläne außerhalb des MainActors erstellen, überholte Eingaben verwerfen und die gelesene Auswahl für die automatische Abstimmung wiederverwenden.
- [CA] Gespeicherte Scans und Prüfungen melden Fehler beim Laufabschluss zusammen mit der ursprünglichen Ursache. Ein später Stop erhält den bestätigten Erfolg.
- [CA] SQLite-Zugriffe auf derselben Verbindung über vollständige Transaktionen und Statusänderungen hinweg gesperrt.

- [VI] Für jedes Experiment einen eigenen Ordner mit allen zugehörigen Dateien unter `docs/Experimente/` festgelegt.

- [CA] Architekturcheck für Scan und Prüfung dokumentiert. Risiken bei parallelen Lesezugriffen, Laufabschluss und Teillieferungen priorisiert.

- [VI] Projektkontext für neue Chats und Agenten dokumentiert und als Einstieg in `AGENTS.md` verankert.
- [VI] Vor der produktiven Integration der Workerzeit zuerst Laufsteuerung,
  Nebenläufigkeit und Zuständigkeit für die gepufferte Ablage prüfen.
- [CA] Im separaten SQLite-Versuch dieselben Teillieferungen sofort und
  gebündelt gespeichert und alle entstandenen Bereiche mit Gauß geprüft.
- [CA] Workerzeit im separaten Versuch mit ScanViewModel und temporärer
  SQLite-Ablage geprüft, einschließlich Stop, Wiederaufnahme, Schreibfehler,
  langsamer Übergabe und Unterbrechung einer Prüfung.
- [VI] Separater Versuch zur Workerzeit bei Brute Force mit externem Takt,
  vollständigen Teilbereichen und Kontrolle der Wiederaufnahme.
- [CA] Reproduzierbarer Release-Versuch zur Paketzeit beider Brute-Force-Wege
  mit vier und zehn Workern. Die Messung läuft separat von der Automatik.

## [0.17.1] - 2026-12-19

- [CA] Anwendung 0.17.1 (Build 25), Core 0.14.0 (Build 19) unverändert.
- [VI] In Scan und Prüfung lässt sich die Zielzeit je Paket mit einem Regler
  in 5-Sekunden-Schritten von 10 bis 60 Sekunden wählen.

## [0.17.0] - 2026-12-19

- [CA] Anwendung 0.17.0 (Build 24), Core 0.14.0 (Build 19).
- [VI] Laufzeitanalyse in GUI und CLI für Scan und Prüfung mit aktivem
  Fortschritt. Der Beobachtungsmodus schätzt die Restzeit und empfiehlt
  eine Paketgröße für dieselbe Auswahl, ohne die Ausführung zu ändern.
- [CA] Der Core fasst vorhandene Paketzeiten je Lauf zusammen. Ab dem
  zweiten Messwert vergleicht er Vorhersage und tatsächliche Laufzeit
  unter Berücksichtigung der Paketlänge. Keine zusätzlichen Zeitabfragen.

## [0.16.0] - 2026-12-19

- [CA] Anwendung 0.16.0 (Build 23), Core 0.13.0 (Build 18).
- [VI] Alle Suchwege melden auch bei weniger als 256 äußeren Schritten
  Zwischenstände. Beide Brute-Force-Wege nutzen bei bis zu 16 Schritten
  zusätzlich die b-Position. Das gemeinsame Budget bleibt bei höchstens
  256 Zwischenständen je Paket plus Abschluss. Keine Uhr im Suchpfad.
- [CA] Beim Lesen des Fortschritts zählen abgeschlossene Pakete ganzzahlig.
  So ergibt ein vollständiger Lauf trotz Rundung der Zwischenstände exakt 100 %.
- [CA] Abbruchkontrollen bleiben unabhängig vom Meldeabstand. Tripel und
  Filterstatistik werden weiterhin je Paket ausgewertet.

## [0.15.0] - 2026-12-19

- [CA] Anwendung 0.15.0 (Build 22), Core 0.12.0 (Build 17) unverändert.
- [VI] Scan und Prüfung teilen die optionale Kalibrierung je App-Sitzung.
  Die Zielzeit von 10 bis 60 Sekunden gilt je Paket. Proben schreiben keine
  Ergebnisse und ändern keinen Prüfstand.
- [CA] Die Automatik in GUI und CLI begrenzt Brute-Force-Pakete abhängig
  von Build und höchster ausgewählter Kante bis hinunter zu einer Kante.

## [0.14.1] - 2026-12-19

- [CA] Anwendung 0.14.1 (Build 21), Core 0.12.0 (Build 17) unverändert.
- [VI] Offene Bereiche lassen sich vom Start oder Ende abzählen. „Ganzer Abschnitt“
  erfasst verstreute Reste ohne Änderung der gespeicherten Grenzen und Prüfhistorie.
- [VI] Bei ausgeschalteter Wiederholungsprüfung überspringen „Anzahl“ und
  Schrittregler bereits bestandene Bereiche des gewählten Prüfers. Der Schalter
  aktualisiert Anzahl und Prüfplan gemeinsam, ohne die Grenzen zu verschieben.
- [VI] Die Seitenleiste zeigt laufende Scans und Prüfungen und führt per Klick zurück.
  Die Prüfauswahl nutzt die Kartenbreite für Regler und Eingaben.
- [VI] Der Bestand zeigt bestandene, abweichende und offene Bereiche mit offenem
  Anteil sowie die Zahl der Bereichsprüfungen insgesamt und je Bereich.

## [0.14.0] - 2026-12-19

- [VI] Anwendung 0.14.0 (Build 20), Core 0.12.0 (Build 17) unverändert.
- [VI] Scan und Prüfung teilen sich die dreigeteilte Scan-Ansicht. „Prüfen…“ unter
  „Reihen“ wählt die Reihe aus. Der Start erfolgt im Prüfmodus neben dem Prüfplan.
- [VI] Alle Fenster teilen Prüfauftrag, Ergebnisse und Laufsperre. Navigation, Modus
  und Bereichshöhen bleiben je Fenster erhalten. Ein anderes Fenster kann den Lauf
  beobachten und stoppen. Ein Seitenwechsel oder Fensterschluss unterbricht ihn nicht.
- [CA] Eine neue Reihe erhält eine eigene Kopie des Scan-Profils. Änderungen der
  Bereichsnummerierung setzen die Prüfauswahl zurück. Ein Datenbankwechsel
  verwirft den bisherigen Prüfauftrag.

## [0.13.0] - 2026-12-18

- [VI] Anwendung 0.13.0 (Build 19), Core 0.12.0 (Build 17).
- [VI] Die GUI teilt aktive Pakete in fertige und noch in Arbeit befindliche Pakete auf.
- [CA] Die CLI beendet die Fortschrittsausgabe bei Erfolg, Stop und Fehler einheitlich.
  Die GUI übernimmt Zeit und letzten Arbeitsstand einmal je Scan.
- [VI] In Scan und Prüfung drehen sich die Kreispfeile der aktiven Phase auch
  ohne neue Fortschrittsmeldungen, sofern „Bewegung reduzieren“ ausgeschaltet ist.
- [CA] Scan und Prüfung leiten Stop über `EulerCore.forEachBatch` direkt an den
  Rechentask weiter, auch wenn GUI, CLI oder Ablage gerade ein Ergebnis übernehmen.
- [CA] Brute Force prüft Stop auch in den inneren Partnerschleifen. Der
  RangeExecutor überspringt bei Abbruch noch nicht gestartete Pakete.
- [CA] Die Paketlaufzeit stoppt beim ersten Erreichen von 100 %. Die GUI rundet
  laufende Pakete nicht vorzeitig auf 100 % auf.
- [VI] GUI und CLI stimmen die Paketgröße ohne 99er-Ziel ab. Die Automatik
  zielt auf vier Pakete je aktivem Kern mit höchstens 100.000 Kanten je Paket.
- [CA] Core liefert die Fortschrittswerte aktiver Pakete im Snapshot. Scan und Prüfung
  zeigen eine breitenabhängige Kreisreihe und bei mehreren Paketen einzelne Balken
  mit Laufzeit im flexiblen Raster. Beim Verkleinern schließen hintere Pakete
  die Lücken. Die GUI zeigt den mittleren Durchsatz und gruppiert Stop und Gesamtlaufzeit in der Kopfzeile.
  Die CLI ergänzt den Scanfortschritt im Terminal um einen Gesamtbalken.

## [0.12.1] - 2026-12-18

- [VI] Anwendung 0.12.1 (Build 18), Core 0.11.0 (Build 16) unverändert.
- [VI] Entscheidung: `gaussian/direct` bleibt Standard für Gauß;
  `gaussian/side-pairs` bleibt als Vergleichsweg erhalten.
- [CA] Tests: `StoredScanTests/stop()` wartet bis zu 60 s statt 5 s auf den ersten
  abgelegten Bereich und meldet ein Ausbleiben gesondert. Unter Last im Gesamtlauf lief
  die kurze Frist ab, bevor ein Bereich in SQLite stand.
- [CA] CLI: Kompakte Fortschrittszeile, z. B. `Suche 38 % | Bereiche 21/60 | Ziegel 959 | 3,009s`.
  Die doppelte Laufzeit und der Phasenanteil entfallen in der laufenden Zeile; die Zeile
  „Dauer“ im Endblock nennt dafür einmal Dauer und Anteil der Vorbereitung.
- [CA] Doku: `docs/ProjectNotes.md` aufgeräumt. MariaDB steht unter „Zurückgestellt“,
  das Zielbild nennt SQLite als aktuelle Ablage; Befund zu Signposts ergänzt
  (Standardkonto ohne Lesezugriff auf den Log-Speicher).

## [0.12.0] - 2026-12-18

- [VI] Anwendung 0.12.0 (Build 17), Core 0.11.0 (Build 16).
- [CA] Core: Das Fortschritts-Add-on begrenzt alle Suchwege auf höchstens
  256 Zwischenmeldungen je Arbeitspaket plus Abschluss. Die Sonderregel
  in Euklid SidePairs entfällt. Der Abbruch wird weiter alle 256 Schritte
  geprüft. Messungen unter `docs/Experimente/EuclidFortschritt/README.md`.

## [0.11.0] - 2026-12-17

- [VI] Anwendung 0.11.0 (Build 16), Core 0.10.0 (Build 15). Beide Versionslinien
  und Buildnummern werden getrennt geführt. `--version` und `--help` nennen beide
  sowie den gemeinsamen Git-Stand. Die Datenbank speichert weiterhin die Core-Version.

- [VI] GUI: Prüfbereiche werden ab 1 nach aufsteigenden Kanten nummeriert.
  Auswahl über Regler, Nummern, Anzahl oder Liste. Der Prüfer stimmt Worker und
  Paketgröße unabhängig vom Scan ab. Die Kreisreihe zählt Bestandsbereiche,
  die Vorschau nennt zusätzlich die Zahl der Rechenpakete.

- [VI] GUI und CLI: Die Automatik strebt weniger als 100 Pakete an. [CA] Dafür
  vergrößert sie Pakete auf höchstens 200.000 Kanten, wenn mindestens vier
  Pakete je aktivem Kern bleiben. Ab 100 Bereichen entfällt die Kreisreihe.
- [VI] GUI: Scan und Prüfung teilen Bereichseditor und Ausführungsfelder.
  Der Prüfregler rastet an gespeicherten Bereichsgrenzen ein. Bestandswerte
  bleiben schreibgeschützt. Ungültige Zwischeneingaben sperren den Prüfstart
  und erzeugen keinen ungültigen Swift-Bereich mehr.

## [0.10.0] - 2026-12-17

- [CA] Experiment Laufabstimmung: 144 Release-Läufe auf zehn Kernen. Kleinere
  Pakete halfen Brute Force, verteuerten aber Euklid SidePairs. Die allgemeine
  Abstimmung bleibt unverändert. Messwerte und Skript unter `docs/Experimente/`.

- [VI] GUI: „Reihe prüfen…“ öffnet den Prüfmodus direkt im Scanner. Bestandswerte sind
  schreibgeschützt. „Automatisch abstimmen“ folgt der Bereichsauswahl und berücksichtigt
  bei der Ausführung offene Lücken bzw. die ausgewählten Prüfbereiche.
- [CA] Storage: Pro Bereich und Prüfer gilt das jüngste Ergebnis. CLI und GUI zählen
  aktuelle Abweichungen vor unabhängigen Erfolgen und reinen Selbstprüfungen.
  Frühere Prüfungen bleiben gespeichert. Das Schema bleibt unverändert.
- [VI] Storage: Ungültige, skalierte oder bereichsfremde Ziegel verwerfen die gesamte
  Batch-Transaktion. Negativtests sichern Rollback und widersprüchliche Rechecks ab.

- [CA] GUI: Vorschauen mit Beispieldaten werden wie `previewStore` nur im Debug-Build
  kompiliert. Damit baut die App auch in Release.

- [CA] GUI: `CoreActivityView` zeigt in Scan und Prüfung Phasen, Laufzeit, Fortschritt,
  Ziegel, Tripel und die zum Suchweg passenden Filterzähler. Unter 80 Bereichen zeigen
  Kreise den Arbeitsstand. `Progress.Snapshot` liefert aktive Bereichsanfänge,
  `StoredCheck` meldet auf Wunsch jeden berechneten Batch. Stop bleibt bei
  eingeklappter Core-Anzeige erreichbar.

- [VI] CLI: `--tune` schlägt Worker und Bereichsgröße wie die GUI-Automatik vor;
  ausdrückliche `--workers`/`--range-size` haben Vorrang, mit `--check` nur zusammen mit `--ranges`.
  `batchCount` und `suggestParallelism` liegen dafür in `Configuration/RunProfile.swift`
  statt in der GUI. Die Startausgabe markiert abgestimmte Werte mit `(--tune)`.

## [0.9.1] - 2026-12-17

- GUI: Previews mit Beispiel-Datenbank für Reihen, Läufe, Ziegel, DB-Stats und das Prüf-Sheet.
  `.previewStore(model)` (nur Debug, `PreviewStore.swift`) legt je Preview eine eigene temporäre
  Ablage an (Euklid und Gauß direkt bis 20.000, eine Prüfung; 29 Ziegel, 3 Läufe) und zeigt
  Lade- oder Fehlerzustand.
- GUI: Previews (`#Preview`) für Canvas: Bereichseditor, Ziegeldetails, Ziegeltabelle,
  abweichende Prüfbereiche, Aktivitätsanzeige (ohne Lauf, läuft) sowie Reihen, Läufe, Ziegel
  und DB-Stats ohne Datenbank. Previews brauchen das Debug-Schema `EulerZiegelApp`.
- [VI] Algorithmen-Typen stehen in Namensräumen je Verfahren: `BruteForce.DirectSearch`,
  `.SidePairSearch`, `.Options`, `.Filter`, `.FilterWork`, `.CombinedFilter`, Regeln
  (`.ParityRule`, `.LowerBoundRule` …); `Euclid.DirectSearch`, `.AllN`, `.OddStep`,
  `.BerggrenTree`, `.Parameters`, `.LegPairGenerator` …; `Gaussian.DirectSearch`, `.Strategy`,
  `.StrategyWork`, `.CombinedStrategy` (vorher `CombinedGaussian`), `.MaskRule`, `.HalfMasks` ….
  Dateinamen und `GaussInt` bleiben. Verhalten und öffentliche API unverändert.
- [VI] Add-on-Typen des Core stehen im internen Namensraum `AddOns` (`AddOns.Cancellation`,
  `.Progress`, `.TripletCount`, `.SidePairCapacity`, `.FilterCountingHooks`, `.FilterCounter`,
  `.RuntimeHooks`); Dateien in `Core/AddOns` ohne Suffix `AddOn` (`Cancellation.swift`,
  `Progress.swift`, `TripletCount.swift`, `SidePairCapacity.swift`, `FilterStatistics.swift`).
  Algorithmen behalten das Verfahrenspräfix im Dateinamen, weil gleichnamige Dateien in einem
  Modul nicht bauen. Verhalten und öffentliche API unverändert.

## [0.9.0] - 2026-12-17

- [VI] Präfix `Brick`/`BrickSearch` entfällt in API, Storage und Dateinamen. Öffentliche
  Core-Typen stehen im Namensraum `EulerCore` (`EulerCore.Configuration`, `.Path`, `.Options`,
  `.Progress`, `.Batch`, `.Contract`, `.Coverage`, `.Check`, `.Error`, `.StoreError` …);
  Dateien in `Core/API` heißen wie der Typ (`Configuration.swift`, `Path.swift`, `Batch.swift`,
  `Contract.swift`, `Coverage.swift`, `FilterGroup.swift`). Storage: `SQLiteStore`,
  `SearchStore`, `CheckStore`, `SearchRun`, `SearchRunStatus` in `SQLiteStore.swift`,
  `SearchStore.swift`, `SearchRun.swift`. `Brick` und `Edge` bleiben. Suchvertrag,
  Reihenkennungen, Schema und Profilformat sind unverändert; ältere Abschnitte nennen die
  alten Namen.
- CLI: `--version` gibt Core-Version, Build und Git-Stand aus; `--help` beginnt mit
  derselben Zeile.
- Brute Force bietet die dynamische Unterkante als Option `lowerBound` an
  (Standard `on`). Direkt und SidePairs zählen übersprungene Partner als
  Kandidaten und weisen sie unter „Unterkante“ aus. Die vollständigen Optionen
  ergeben neue Reihenkennungen. Ältere Reihen bleiben lesbar.

- Im Scan ist die kleinste Kante unter „Lauf“ wie bei `--min-edge` editierbar.
  Die GUI weist auf Werte außerhalb von 1 bis zum ersten Bereichsstart hin.
- Die DB-Verwaltung merkt sich die letzte Datei zum manuellen Wiederöffnen.
  Leere Datenbankansichten verweisen auf die Seitenleiste.
- Die Seitenleiste bündelt Öffnen, Anlegen und Schließen der Datenbank für
  alle Ansichten. Neue Ablagen überschreiben keine vorhandenen Dateien.
- Im Raster 1-2-5 ist die maximale Core-Kante der letzte Rastpunkt.
- Im Scan schlägt „Lauf abstimmen“ Workerzahl und Bereichsgröße für die Auswahl
  vor. Paketanzahl und mögliche Parallelität folgen den eingestellten Werten.
- Der Bereichseditor verteilt das Blockraster nach der Bereichsgröße und gibt
  großen Kanten im Raster 1-2-5 mehr Platz. Beide Griffe nutzen den festen Balken
  als Bezugspunkt. Tests decken Skalen, Einrasten und Laufvorschläge ab.

- Das Prüfskript für die dynamische Unterkante untersucht mit `--abstaende`
  beide Partnerrollen bis zur Core-Grenze und gleicht die Treffer mit SQLite ab.

- Für Ziegel mit zwei primitiven Flächen ist die Teilbarkeit des dritten
  Skalierungsfaktors durch 120 bewiesen. Die Flächenanalyse prüft diese Regel.

- Die Untersuchung zur dynamischen Unterkante dokumentiert sichere Grenzen je
  Partnerparität und zählt entfallende Brute-Force-Kandidaten außerhalb des Core.

- Die Auswertung `docs/Experimente/LegPairFlaechen/legpair-flaechen.py` bestimmt die drei
  Flächenpaare je gespeichertem Ziegel, ihre Grundformen und Skalierungsfaktoren
  außerhalb der Suche. Der Tripelzähler bleibt unverändert.

- Im Scan lassen sich Profil, Core und Ziegelliste einzeln einklappen und
  über Trenner in der Höhe anpassen. Die Profilkarten und der Fortschrittsbalken
  nutzen die verfügbare Breite. Das App-Fenster lässt sich bis auf eine
  Mindestgröße von 960 × 620 Punkten verkleinern.

- GUI: Scan-Einstellungen als gruppiertes Formular mit eigenem Abschnitt „Bereiche“. [VI]
  Entscheidung: Bereichsliste mit Anlegen/Entfernen, logarithmischer Doppelregler
  (1 … `EulerCore.maximumEdge`) mit Start/Ende-Feldern und umschaltbarem Raster
  (frei / 1-2-5 / Bereichsgröße, Sitzungszustand); Textfeld im `--ranges`-Format bleibt.
- GUI: Prüf-Sheet folgt der Inhaltsgröße (`presentationSizing(.fitted)`) und ist
  vergrößerbar; vorher schnitt die feste Formularbreite die Aktivitätsanzeige ab.
- GUI: Gemeinsame Aktivitätsanzeige `RunActivityView` für Scan und Prüf-Sheet. [VI]
  Entscheidung: Raster mit festen Zeilen je Phase (Status, Fortschritt, Dauer, Anteil),
  Batches und Laufzeit, darunter ein Ergebnisblock mit festen Feldern (Scan: Ziegel, Tripel,
  Filter; Prüfung: geprüft, übereinstimmend, abweichend, übersprungen); „–“ für Unbekanntes.
- GUI: „Prüfen…“ öffnete ein leeres Sheet, weil Reihe und Modell als getrennte Zustände
  gesetzt wurden und das Sheet das Modell noch nicht sah; beide liegen jetzt in einem Wert.
- [VI] Nach jedem Tag wird `main` nach `develop` zurückgeführt (Schritt 6 beim Merge nach
  `main`). Bisher lagen `v0.3.0` bis `v0.7.0` nur auf `main`; Läufe von `develop` trugen
  daher `v0.2.2-…` als Git-Stand. Einmalig nachgeholt, inhaltlich neutral.

## [0.8.0] - 2026-12-17

- [VI] Versionierung: Versionen werden auf `develop` vergeben (Minor bei abgeschlossenem
  Arbeitsblock, Schemaänderung oder geändertem Verhalten von Suche, Prüfung oder Ablage;
  Patch bei Fehlerbehebungen), Tags nur beim Merge nach `main`. Build-Nummer steigt mit
  jedem Versionssprung und Archiv-Build. Regel in `AGENTS.md`. Version 0.8.0 (Build 12).
- GUI: Prüfläufe (`--check`/`--recheck`) über „Reihen → Prüfen…“ (`CheckSheet`,
  `CheckViewModel`): Prüfverfahren, Worker, Bereichsgröße und Add-ons aus dem Scan-Profil
  vorbelegt; Recheck, Bereichseinschränkung, Vorschau der zu prüfenden und teilweise
  erfassten Bereiche, Selbstprüfungs-Hinweis; Ergebnis als Zähler und Tabelle abweichender
  Bereiche (`CheckResultsTable`), Ziegel bei Auswahl. Suchweg-Picker als gemeinsame
  `SearchPathSection` für Scan und Prüfung.
- [VI] Entscheidung: Prüfen als Sheet in „Reihen“ statt Modus-Umschalter im Scan; der Scan
  bleibt reine Suche. Reihe, Recheck und Einschränkung bleiben außerhalb des Profils.
- Prüfläufe zerlegen abgelegte Bereiche in Batches der Prüfer-Bereichsgröße (`--range-size`,
  Profil); Vergleich und Ablage bleiben je abgelegtem Bereich, die Prüfdauer ist die Summe der
  Batch-Rechenzeiten. Workerzahl wirkt damit auch bei wenigen großen Bereichen (Reihe 3 in
  `dev.sqlite`, Brute Force direkt, 4 Worker, Bereichsgröße 10.000: 2,6 s statt 8,3 s
  Rechenzeit). Abgelegte Bereiche, die `--ranges` nur teilweise erfasst, meldet die CLI als
  übersprungen (`StoredCheck.partiallyCovered`). README: Schemaversion 4 korrigiert.
- [VI] Bereichsbegriffe getrennt: Bereichsauswahl (was gerechnet wird), Batch
  (Ausführungseinheit mit Bereichsgröße) und abgelegter Bereich (Einheit für Funde,
  Abdeckung und Prüfung) im Glossar. Raster für Batch-Grenzen als offener Punkt vermerkt.
- CLI-Ausgabe überarbeitet: Startblock einmal vor dem Lauf (mit Rechner, Ablage und
  Abdeckung), Endblock nur mit Ergebnis, Dauer und Ablagebestand statt wiederholter
  Einstellungen; Ablagezeilen erscheinen nicht mehr zwischen den Fortschrittszeilen.
  Ziegelliste nummeriert, ohne `--all` die ersten und letzten drei. Der Prüflauf zeigt
  die tatsächlich geprüften Bereiche und die angepasste Bereichsgröße.
- Reproduzierbare Performancevergleiche abgeschlossen: CLI und GUI-Laufdetails zeigen
  Ausführungsparameter, Rechner und Rechenzeit der Bereiche (`BrickStoreSQLite.rangeTimes`).
  `--check … --recheck` prüft auch bestandene Bereiche erneut; Selbstprüfungen mit
  unterschiedlicher Workerzahl sind so als Wiederholungsmessungen vergleichbar.
- Ablage-Schemaversion 4: `runs` speichert Workerzahl, Bereichsgröße, geplante Auswahl,
  Add-ons, Build-Konfiguration, Mac-Modell, Kernzahl und macOS-Version
  (`BrickSearchRun.Execution`, `BrickSearchRun.Host`); `ranges` und `checks` speichern die
  Rechenzeit je Bereich. Migration 3 → 4 ergänzt die Spalten, ältere Läufe bleiben NULL.
  `Daten/dev.sqlite` ist migriert.
- `BrickSearchBatch.elapsed` liefert die Rechenzeit eines Bereichs im Worker; `RangeExecutor`
  misst sie ohne Wartezeit und ohne Verarbeitung beim Empfänger. Noch nicht abgelegt.
- [VI] Performancevergleiche: Wiederholungen laufen als Selbstprüfung ohne neue Laufart;
  zusätzlich zur Gesamtdauer wird die Dauer je abgelegtem Bereich erfasst; Build-Konfiguration
  und Hardware (Mac-Modell, Kernzahl, macOS-Version) werden beim Laufbeginn gespeichert.
- [VI] Die Dauer je Bereich misst der Core im Worker (`BrickSearchBatch.elapsed`);
  die öffentliche Core-API wird dafür erweitert.
- Die Ergebnisablage liegt in `Sources/Storage` (`BrickStoreSQLite`, `BrickSearchStore`,
  `StoredSearch`, `StoredCheck`, `StoreLocation`); `BrickSearchRun` und
  `BrickSearchRunStatus` stehen in eigener Datei. `Sources/Configuration` behält Profile,
  Add-on-Katalog und Darstellungshilfen. Beide Ordner sind in CLI, GUI und Unit-Tests
  eingebunden; Verhalten, SQLite-Schema und Profilformat sind unverändert.
- [VI] Configuration und Storage sollen unabhängig voneinander auf den Core
  zugreifen. CLI und GUI verbinden die beiden Bereiche.
- [VI] Gespeicherte Laufdaten sollen reproduzierbare Performancevergleiche
  ermöglichen. Die Ausführungsparameter bleiben vom Suchvertrag getrennt.

- Der GUI-Umbau ist abgeschlossen. `AppDestination` steuert die Seitenleiste der
  `NavigationSplitView`. Neben `ScanView` stehen `SeriesListView`, `RunsListView`,
  `BricksListView` und `StatsView` bereit. Das beobachtbare `StoreViewModel`
  verwaltet Öffnen, Neuladen, Reihen und Läufe unabhängig vom `ScanViewModel`.
  Scan und Ziegelliste nutzen die ausgelagerte Ansicht `BrickDetails`.

- GUI-Scans können fehlende Bereiche in der geöffneten SQLite-Ablage speichern.
  Die App aktualisiert den Bestand nach Abschluss oder Abbruch. Der Schalter
  „In Datenbank ablegen“ wird beim Profil- und Datenbankwechsel zurückgesetzt.

- „Ziegel“ zeigt gespeicherte Reihen mit derselben sortierbaren Tabelle,
  Seitennavigation und Detailansicht wie „Scan“. „DB-Stats“ zeigt den Bestand
  und lädt ihn auf Anfrage neu. Die Gesamtzahl stammt aus der Tabelle `bricks`,
  damit Funde aus mehreren Reihen nur einmal zählen.

- [VI] Die Mindestbreite des App-Fensters beträgt für die Tabellen 1.980 Punkte.

- „Läufe“ zeigt gespeicherte Such- und Prüfläufe mit Status und Dauer an.
  Die Auswahl einer Zeile zeigt UUID, Core-Version, Git-Stand, Suchweg,
  Optionen und bei Prüfungen die geprüfte Reihe.

- Die macOS-App öffnet unter „Reihen“ auf Anfrage eine SQLite-Ablage und zeigt
  Abdeckung, Ziegelzahl und Prüfstand je Reihe. Scheitert ein Wechsel, bleibt
  die bisherige Ablage mit ihren Daten erhalten.

- [VI] Für `testEuclidSidePairsAddOns` und `testEuclidSidePairsStep` steigt die
  zulässige relative Standardabweichung von 10 auf 15 %. Die Vergleichszeiten
  und die Grenzwerte für Laufzeitverschlechterungen bleiben unverändert.

- `AGENTS.md` enthält eine projektweite Orientierung für Ablage, Namen und Stil.
  Die genaue Abgrenzung der sechs Bereiche und ihre Stilregeln bleiben offen.

- Das Schema für Markdown-Anweisungen steht in `AGENTS.md`. Die GUI-Aufgaben
  folgen diesem Aufbau. Für Schritt 5 gilt die Entscheidung [VI], `storesResults`
  nur im GUI-Zustand zu halten und das Profilformat unverändert zu lassen.

- `SidePairTable.add` benötigt für die Reservierung nur noch das interne Protokoll
  `SidePairReservation`. Die Such-Hooks und das Kapazitäts-Add-on erfüllen diesen Vertrag.

- Die macOS-App zeigt „Scan“ in einer Seitenleiste und die bestehende
  Suchoberfläche im Detailbereich. Jedes Fenster verwaltet seine eigene Auswahl.

## [0.7.0] - 2026-12-15

- Version 0.7.0 (Build 11) bündelt die Änderungen an der öffentlichen Core-API,
  die Filterzähler je Suchweg und die Bereinigung der Testhilfen.

- Das App-Archiv enthält GUI und CLI für Intel und Apple Silicon. Beide verwenden
  das Core-Framework in der App.
- Vier interne Testhilfen bereinigt [VI]. Brute Force direkt erhält immer einen
  Bereich. Tests mit eigenen Workern verwenden `RangeExecutor.batches` direkt.
  Nur `FilterCountingHooks` liefert die Statistik. Die SQLite-Tests lesen
  Prüfergebnisse und Abweichungen unabhängig vom produktiven Speicherzugriff.

- Coverage der 429 Unit-Tests mit 144 CLI-Aufrufen verglichen. Vier interne Stellen
  mit ausschließlich Testaufrufern identifiziert. [Befund und Skript](docs/Experimente/CoverageZweige/README.md)
  dokumentieren die Abgrenzung zu GUI, öffentlicher API und Fehlerpfaden.

- Die Suchwege beschreiben ihre Filterzähler über `BrickSearchPath.filterGroups`.
  CLI und GUI verwenden die Gruppen, Bezugsgrößen und Fortschrittszähler des
  gestarteten Laufs. Brute Force SidePairs unterscheidet Flächentreffer und Ziegel,
  Euklid SidePairs benennt die übersprungenen Skalierungen.

- Die Laufzeitregression bei Euklid SidePairs mit Add-ons gegenüber v0.5.0
  ist vorläufig akzeptiert [VI]. Die Suchschleife bleibt unverändert.

- Die Seitenpaar-Reservierung bleibt mit Standard 0 erhalten [VI]. Euklid und Gauß
  profitieren in den Messläufen von vorab reservierten Plätzen. CLI, Profil und Suche
  verwenden dieselbe Prüfung in `BrickSearchAddOns.validate()` im Core.

- Euklid SidePairs mit v0.5.0 je Add-on verglichen. Die zusätzlichen Instruktionen
  betreffen die gemeinsame Schleife mit `RuntimeHooks`. Vier Varianten des
  Indexzugriffs brachten keinen verlässlichen Zeitgewinn im Standardlauf.
  Messwerte und Kontrolllauf stehen im Forschungslog.

- Produktivcode nur für Tests entfernt [VI]: `BrickSearchContract.canContinue`
  (Tests vergleichen `series`), `EuclidSidePairSearch.primitivePairs(maxEdge:)` ohne
  Quelle, `BrickStoreSQLite.allBricks()` (Test liest `bricks` per SQL),
  `AddOnCatalog.jsonKey` und `ScanViewModel.totalBrickCount`.
- Gauß-Analysewerkzeug ins Test-Target verschoben [VI]: `GaussianFaceGenerator`,
  `Brick.gaussianFaceGenerators`, `GaussianPrimePower` und die `GaussInt`-Teile
  `conjugate`, `norm`, `legPair(scale:)`, `dividedExactly`, `generator(of:)`,
  `primeFactors()` liegen in `Tests/UnitTests/GaussianAnalysis.swift`; im Core bleiben
  Produkt, Quadrat und `isPrimitiveGenerator`. `docs/Experimente/Gauss/GaussAuswertung.swift`
  bindet die Datei beim Bau ein.

- `BrickSearchConfiguration` und `Brick(a:b:c:)` prüfen die Kantengrenzen [VI].
  Brute Force direkt behält die positive Untergrenze als Vorbedingung für die
  optimierte Schleife. Die Obergrenze und beide Grenzen bei Euklid direkt werden
  intern nur im Debug-Build geprüft. `Brick.isPrimitive` und `multiples` setzen
  positive Kanten voraus.
- `Triplet` und `Brick.triplets` entfallen; `Brick(a:b:c:)` prüft Grenzen und Flächen
  direkt über `Side.perfectFaceDiagonal`.
- Bereichsauswahl nur noch im Core geprüft [VI]: `BrickSearchError.invalidSelection`
  wird zu `emptySelection`, `selectionOutsideEdges(_:edges:)` und
  `overlappingSelection(_:_:)` mit den betroffenen Bereichen; `invalidEdgeRange` nennt
  Start und Ende. Das Profil prüft nur noch `start ≤ end` je Bereich und gibt die
  Core-Meldungen weiter.

- Core-Vertrag festgelegt und in der README beschrieben [VI]: Der Core nimmt Konfiguration
  und Add-ons an und liefert Bereichsergebnisse mit primitiven Ziegeln, Rohzahlen,
  Fortschritt, Suchweg-Beschreibungen, Suchvertrag, Abdeckung und Vergleich.
- Ablage-Protokolle `BrickSearchStore` und `BrickSearchCheckStore` sowie die Laufdaten
  `BrickSearchRun` und `BrickSearchRunStatus` liegen jetzt in `Sources/Configuration`
  (`BrickSearchStore.swift`); der Core nutzte sie nie selbst. Im Core bleiben
  `BrickSearchCoverage`, `BrickSearchCheck`, `BrickSearchStoreError`, `series` und
  `remaining(after:)` (Datei `BrickSearchCoverage.swift`).
- `Brick.volume` entfällt; die GUI berechnet das Volumen selbst (`BrickRow.volume`).
  Die Detailzeile „Primitiv/Skalierung“ entfällt, weil alle Ziegel primitiv sind; ebenso
  der Primitiv-Filter beim Ablegen und in `BrickSearchCheck`.
- `BrickSearchCoverage.missing(in:)` und `BrickSearchAddOns.isSwitchedOn` sind
  intern. `BrickSearchConfiguration.isPartial` entfällt.

## [0.6.0] - 2026-12-15

- Version 0.6.0 (Build 10) für den geprüften Meilenstein vorbereitet [VI]. Minor-Sprung,
  weil öffentliche API (`primitiveOnly` entfällt), CLI (`--primitive` entfällt),
  Profilformat (`search.primitiveOnly` wird abgelehnt) und die Bedeutung der Tripelzahl
  sich ändern. Diagramme unter `docs/diagramme/core/` mit dem Code abgeglichen und
  aktualisiert (Übersicht, Suchwege, SidePairs, Gauß direkt, Hooks).
- Prüfung 0.6.0: Alle vier App- und CLI-Schemes bauen ohne Warnungen; Unit-Tests grün;
  Perf-Suite mit neuen Baselines grün. Kontrollwerte bis 10 Mio. für Euklid und Gauß
  (je direct und side-pairs) 704 Ziegel und 20.107.366 Tripel; Brute Force bis 20.000
  29 Ziegel in beiden Modi.
- Der Core meldet nur noch primitive Ziegel [VI]. Wer Vielfache braucht, bildet sie
  selbst (neu `Brick.multiples(upTo:)`). Entfallen: `BrickSearchConfiguration.primitiveOnly`,
  Profilfeld `search.primitiveOnly` (alte Profile mit dem Feld werden abgelehnt),
  CLI `--primitive`, GUI-Schalter „Nur primitive Ziegel“, der Zweig „alle Ziegel“ in
  Gauß direct und den SidePairs-Wegen, `BrickSelectionRule`, `SidePairSource`,
  `SidePairTable.scan` und die zeilenweise Tripelzählung.
- Es gibt nur noch eine Seitenpaartabelle (`SidePairTable`, bisher
  `PrimitiveSidePairTable`) mit nach Parität getrennten Partnern; `add` ruft
  `hooks.reserve`, `sidePairCapacity` bleibt wirksam.
- Brute Force side-pairs nutzt den Primitiv-Schnellpfad (Kanten und Partner
  `≡ 2 (mod 4)` entfallen) und zählt Paarprüfungen und Treffer der Tabelle. Euklid direct
  und Brute Force direct suchen weiter alle Ziegel und filtern; sie bleiben die
  unabhängige Gegenprobe.
- Die Tripelzahl zählt auf allen Suchwegen die Seitenpaare ohne Kathete `≡ 2 (mod 4)`.
  Kontrollwerte bis 10 Mio.: 704 Ziegel, 20.107.366 Tripel (bisher 180.953 bzw.
  26.809.924 für alle Ziegel).
- Tests auf primitive Referenzen umgestellt; neu prüft ein Test, dass die Vielfachen der
  primitiven Ziegel bis 3.000 alle 39 Ziegel ergeben. Perf-Tests: Ziegelzahlen in
  `MeasurementRange` primitiv, Baselines neu eingemessen [VI].
- Bekannt [CA]: Euklid side-pairs mit Add-ons ist gegenüber v0.5.0 5–7 % langsamer
  (+0,9 % Instruktionen, gleiche Zyklen); ohne Add-ons und alle Gauß-Wege unverändert.

## [0.5.0] - 2026-12-15

- Version 0.5.0 (Build 9) für den geprüften Meilenstein vorbereitet [VI]. Minor-Sprung,
  weil sich Standard-Suchweg (`gaussian/direct`), CLI (`--primitive`) und Profilformat
  (`search.primitiveOnly`) ändern. Diagramme unter `docs/diagramme/core/` mit dem Code
  abgeglichen, keine Änderung nötig.
- Prüfung 0.5.0: Alle vier App- und CLI-Schemes bauen ohne Warnungen; 421 Unit-Tests
  grün; Perf-Suite grün. Kontrollwerte bis 10 Mio. für Euklid und Gauß (je direct und
  side-pairs) mit `--primitive off` 180.953 Ziegel und 26.809.924 Tripel, mit
  `--primitive on` 704 Ziegel; Brute Force bis 20.000 320 Ziegel, davon 29 primitiv.
  Offen [CA]: Euklid side-pairs primitiv mit `--add-ons off` ist gegenüber `3891862`
  6–9 % langsamer (+3,5 % Instruktionen), Ursache noch nicht geklärt.
- Die CLI zeigt im Fortschritt für Euklid SidePairs und Gauß Paarprüfungen und Treffer.
  Euklid berechnet die Untergrenze für übersprungene Skalierungen nur bei aktiver Filterstatistik.
- Die Filterstatistik erfasst auch Euklid SidePairs und weist bei der Primitivsuche
  übersprungene Kanten und Paare, gesparte Paarprüfungen und verworfene Treffer aus.
- Gauß direkt ist Standard. Euklid und Brute Force bevorzugen SidePairs.
  Die Seitenpaar-Reservierung ist standardmäßig aus.
- „Nur primitive Ziegel“ ist für alle Suchwege standardmäßig aktiv (`--primitive on|off`,
  `search.primitiveOnly`). Gauß und Euklid SidePairs nutzen Parität und ggT direkt
  in der Suche. Die übrigen Wege filtern je Bereich. Ergebnisreihen bleiben unverändert.

- Xcode-Projekt: `Sources` ist eine normale Gruppe mit vier synchronisierten Ordnern und
  festen Standard-Targets (`Core` → Core, `CLI` → CLI, `GUI` → App, `Configuration` →
  CLI/App/CoreTests); CoreTests erhält zusätzlich `CLIOptions.swift` und `ScanViewModel.swift`.
  Neue Dateien landen damit ohne Ausnahmelisten im richtigen Target.

## [0.4.0] - 2026-12-15

- Version 0.4.0 (Build 8) für den geprüften Meilenstein vorbereitet [VI]. Minor-Sprung,
  weil CLI und Profilformat inkompatibel geändert sind (`--start`/`--end` entfallen,
  `run.ranges` Pflicht). Diagramme unter `docs/diagramme/core/` mit dem Code abgeglichen,
  keine Änderung nötig.
- Prüfung 0.4.0: Alle vier App- und CLI-Schemes bauen ohne Warnungen; 401 Unit-Tests
  grün; Kontrollwerte bis 10 Mio. für Euklid und Gauß (je direct und side-pairs) 180.953
  Ziegel und 26.809.924 Tripel, Brute Force bis 20.000 320 Ziegel wie Euklid.
  Perf-Suite: alle Tests in ihrer Toleranz außer `testEuclidSidePairsBerggren` (+16 %,
  erlaubt 15 %); die Release-CLI ist gegenüber dem Baseline-Stand `22398fb` bei allen drei
  Euklid-Erzeugern bis 10 Mio. gleich schnell (±0,5 %), also Messstreuung im Testlauf.

- Testordner unter `Tests/` [VI]: `CoreTests` → `Tests/UnitTests`,
  `EulerZiegelPerformanceTests` → `Tests/PerformanceTests`; Target- und Scheme-Namen
  unverändert. Tests, die den Projektordner über `#filePath` bestimmen, gehen eine Ebene
  weiter hinauf. Prüfung: 401 Tests grün, Perf-Tests, CLI und App bauen.

- Zentrale Datenbank standardmäßig unter `~/Library/Application Support/EulerZiegel/
  EulerZiegel.sqlite` [VI]: Bisher lag sie im Projektordner, den die Build-Phase als
  `EZProjectDirectory` ins Binary schrieb; auf einem anderen Rechner (z. B. hier gebaut,
  auf dem iMac ausgeführt) zeigte das ins Leere. `EZProjectDirectory` entfällt. Für
  `develop` setzen die CLI-Schemes `EULERZIEGEL_STORE=$(PROJECT_DIR)/Daten/dev.sqlite`;
  im Terminal muss die Variable selbst gesetzt werden.

- Deployment-Ziel macOS 15.0 statt 27.0 [VI], damit das Projekt auch auf älteren Macs
  (z. B. iMac mit macOS 15 und Xcode 16.4) läuft. Der Code nutzt keine neueren APIs;
  Testbau mit Ziel 15.0 ohne Fehler und Warnungen. `SearchPath` erbt über
  `SearchPathMetatype` von `SendableMetatype` nur ab Swift 6.2; Swift 6.1 kennt den Typ
  nicht. Laufzeit unverändert (siehe Forschungslog), 401 Tests grün, Kontrollwerte bis
  10 Mio. unverändert. Bau mit Xcode 16.4 hier nicht prüfbar.

- Perf-Baselines gesetzt [VI]: `testBruteForceDirectFilterStatistics`,
  `testGaussianDirectFilterStatistics`, `testGaussianSidePairsFilterStatistics` und alle
  `BruteForceVariantPerformanceTests`; bestehende Werte unverändert (nur von Xcode neu formatiert).

- Filterstatistik auch für Gauß (direct und side-pairs) [VI]:
  - Dasselbe Add-on (`--filter-stats`, GUI „Filterstatistik“), eigene Felder in
    `BrickSearchFilterStatistics`: Skalierungen `k | a` und davon unbrauchbare, Masken und
    davon verworfene, Partner, erzeugte Gegenkatheten `b > a` („größer als a“), Partner unter
    der Untergrenze, Paarprüfungen der dritten Flächendiagonale und Treffer. Die Ausgabe zeigt
    jede Gruppe, die der Suchweg gefüllt hat; CLI/GUI unterscheiden nicht nach Verfahren.
  - Paarprüfungen und Treffer werden nach dem Bereich gezählt (`n(n−1)/2` je Kante bzw.
    Ziegelzahl), nicht in `SidePairTable.add`, damit der gemeinsame Hotpath mit Euklid
    unverändert bleibt. Invarianten: Skalierungen = Σ τ(a), Partner = Tripel,
    Treffer = Ziegel; direct und side-pairs liefern dieselbe Statistik.
  - `FilterCounter` zählt in einem Feld je `FilterEvent` (Index `rawValue`) statt per
    `switch`: Mit 14 Fällen wurde der `switch` zur indirekten Sprungtabelle, und
    Brute-Force-SidePairs mit Statistik lief ~20 % langsamer. Mit dem Feld sind
    Brute-Force-Direct mit Statistik ~10 % und SidePairs ~3 % schneller als zuvor.
  - Ohne Statistik bleibt die Laufzeit gleich (Gauß bis 10 Mio. ±0,3 %); mit Statistik
    kostet Gauß etwa 8–11 %. Neue Tests in `GaussianSearchTests`, Perf-Tests
    `testGaussianDirectFilterStatistics` und `testGaussianSidePairsFilterStatistics`.

- Filterstatistik der direkten Brute Force zählt Paritätsablehnungen [VI]:
  - Bisher stand bei `brute-force/direct` mit `parity=on` immer „Parität 0“, weil die
    Schrittweite ungerade Partner überspringt, statt sie zu prüfen. Jetzt zählen die
    übersprungenen Paare als Kandidat und Paritätsablehnung (Hook `countFilter(_:times:)`);
    Kandidaten = Parität + Residuen + Quadratprüfungen wie bei SidePairs.
  - Ungerade `b` werden nach der Suche in einer eigenen Schleife gezählt; im ersten Versuch
    innerhalb der Hauptschleife kostete die Änderung ohne Statistik ~1,7 % (Codeerzeugung,
    nicht die Zählung). `FilterCounter.record(_:)` bleibt ein einzelner Aufruf (eine
    Weiterleitung an `record(_:times:)` kostete mit Statistik +18 %).
  - Neue `BruteForceVariantPerformanceTests` (parity/residues je Modus) und
    `testBruteForceDirectFilterStatistics`. Prüfung: 396 Tests grün; Laufzeit unverändert
    (siehe Forschungslog).

- `--start`/`--end` entfallen [VI]: `--ranges` deckt sie ab (`--ranges 1-1000000` statt
  `--end 1000000`). Profile nennen nur noch `run.ranges` (Pflicht) und optional
  `run.minEdge`; alle Profile unter `Profiles/` umgestellt, alte Felder `start`/`end` im
  Block `run` werden als unbekannt abgelehnt. GUI: Textfeld „Bereiche (größte Kante)“ im
  Format von `--ranges`. Prüfung: 395 Tests grün, Kontrollwerte bis 10 Mio. unverändert.

- `--start`/`--end` beziehen sich auf die größte Kante [VI]:
  - Bisher begrenzten `--start`/`--end` alle Kanten; `--start 1000 --end 2000` lieferte nur
    Ziegel mit `c ≥ 1000` (4 statt 13). Jetzt wählen sie den Bereich von `a`; die
    Untergrenze aller Kanten heißt `--min-edge` bzw. `run.minEdge` (Standard 1).
  - `--ranges` steht statt `--start`/`--end` (beides zusammen ist ein Fehler, `--ranges all`
    entfällt); die Obergrenze folgt aus der Auswahl. Profile nennen entweder
    `run.start`/`run.end` oder `run.ranges`; `Bereichsauswahl.json` angepasst.
  - Genauere Meldungen für überlappende oder unter `minEdge` liegende Bereiche.
  - `--store` und `--check` arbeiten mit beliebigen Bereichen von `a` (bisher nur mit
    `--end`); `StoredCheck` begrenzt über `within:`.
  - GUI: Start/Ende als größte Kante beschriftet, bei Bereichsauswahl gesperrt.
  - Core unverändert: Profil und CLI bilden `minEdge` auf `from:` und den Bereich auf
    `selection` ab. Prüfung: 393 Tests grün, Kontrollwerte bis 10 Mio. unverändert.

- Zentrale Dev-Datenbank (Schema 3) und Prüfläufe [VI]:
  - Entscheidungen [VI]: eine zentrale Datenbank für `develop` und Experimente im
    Projektordner, nicht in git; bestehende Einzelablagen werden nicht übernommen, sondern
    neu gerechnet; ein Prüfverfahren rechnet abgelegte Bereiche nach und vergleicht direkt
    mit dem Bestand, nur das Ergebnis wird abgelegt; ohne `--store` läuft alles ohne
    Datenbank.
  - Festlegungen [CA]: Ort `<Projekt>/Daten/dev.sqlite` (`/Daten/` in `.gitignore`); die
    Build-Phase heißt jetzt „Build-Info“ und schreibt zusätzlich `EZProjectDirectory`;
    `EULERZIEGEL_STORE` ersetzt nur den Ort. Geprüft werden Bereiche ohne bestandene
    Prüfung durch dasselbe Verfahren mit denselben Optionen; die Untergrenze stammt von
    der Reihe. Prüfung der eigenen Reihe ist erlaubt und wird als Hinweis gemeldet.
  - Core: `BrickSearchCheck` (Vergleich je Bereich: fehlende/überzählige primitive Ziegel),
    Protokoll `BrickSearchCheckStore`, `BrickSearchRun.checkedSeries`.
    `BrickSearchStore` bleibt unverändert.
  - SQLite-Schema 3: Tabellen `series`, `runs` (mit `kind`), `ranges` je Reihe, `bricks`
    (jeder Ziegel einmal), `findings`, `checks`, `check_differences`; Fremdschlüssel aktiv;
    erweiterte Prüfung beim Öffnen. Schema 1 und 2 werden abgelehnt; die Migration 1 → 2
    entfällt, das Migrationsgerüst bleibt.
  - Configuration: `StoreLocation`, `StoredCheck`; CLI `--store` mit optionalem Pfad,
    `--check <id|Name>` (Exit-Code 1 bei Abweichung), `--series`.
  - AGENTS.md: Regel zur zentralen Dev-Datenbank und zu Schema-Experimenten.
  - Prüfung: 389 Tests grün (u. a. neue `CheckTests`: Abweichung nach gelöschtem Fund,
    Abbruch und Fortsetzung, Ablehnungen); Release-Kontrollwerte bis 10 Mio. unverändert;
    zentrale Datenbank bis 20 Mio. mit zwei Reihen gefüllt und gegenseitig geprüft
    (siehe Forschungslog). Brute Force als Prüfer ist bei Bereichen zu 1 Mio. zu
    langsam; in den Tests prüft Brute Force direkt bis 700.

- Git-Stand je Lauf [VI]:
  - Build-Phase „Git-Stand“ im Core-Target schreibt `git describe --tags --always
    --dirty` als `EZGitRevision` in das Info.plist des Frameworks (nach dessen
    Erzeugung, als Eingabe deklariert); `ENABLE_USER_SCRIPT_SANDBOXING` ist dafür nur im
    Core-Target aus. Ein erzeugtes Swift-Quellfile als Skriptausgabe übersetzte Xcode
    nicht mit; daher der Weg über das Info.plist wie bei `EulerCore.version`.
  - `EulerCore.gitRevision` und `BrickSearchRun.gitRevision`; SQLite-Schema 2 mit Spalte
    `runs.git_revision` und schrittweiser Migration beim Öffnen (1 → 2, alte Läufe leer).
  - Entscheidungen [VI]: Bis auf Weiteres nur SQLite, MariaDB erst bei ruhigem Schema;
    als Nächstes Prüfläufe gegen den Bestand.
  - Prüfung: Tests für Git-Stand und Migration; reale Ablage aus Schema 1 (bis 10 Mio.)
    migriert und auf 20 Mio. fortgesetzt, `PRAGMA integrity_check` ok; App-Signatur gültig.

- Ergebnisablage in SQLite [VI]:
  - Entscheidung [VI]: SQLite statt JSON, weil sich der Bestand mit Datenbankbetrachtern
    (TablePro) ansehen lässt und ein späterer Wechsel zu MariaDB naheliegt. Die
    JSON-Ablage `BrickStoreFile` entfällt; es gibt nur eine Speicherart.
  - `BrickStoreSQLite` setzt `BrickSearchStore` über das in macOS enthaltene `SQLite3` um:
    Tabellen `meta`, `runs`, `ranges`, `bricks` (Schemaversion 1, MariaDB-taugliche
    Spaltennamen), eine Transaktion je Bereich, WAL-Modus, Prüfung beim Öffnen.
    `StoredSearch` liegt in eigener Datei und nutzt die SQLite-Ablage.
  - Speicherexperiment abgeschlossen: Branch `experiment/datenspeicherung` als Tag
    `archive/datenspeicherung` gesichert und gelöscht; offene Punkte in den ProjectNotes.
  - Prüfung: `StoreTests` gegen SQLite (u. a. Ablehnung manipulierter Datenbanken,
    Schemaregeln); Release-CLI bis 10 Mio. gleich dem Gesamtlauf, Abbruch und
    Fortsetzung bis 60 Mio., Lesen während eines Laufs. Messwerte im Forschungslog.

- Ergebnisablage [VI]:
  - Core: Protokoll `BrickSearchStore` (`coverage`, `begin`, `record`, `finish`),
    `BrickSearchCoverage` (abgeschlossene Bereiche, Lücken), `BrickSearchRun`
    (Kennung, Profilname, Suchvertrag, Start, Dauer, Status),
    `BrickSearchContract.series`/`canContinue` und
    `BrickSearchConfiguration.remaining(after:)`. Der Core speichert selbst nichts.
  - Configuration: `BrickStoreFile` (eine JSON-Datei je Ergebnisreihe, atomar nach
    jedem Bereich, Prüfung beim Laden) und `StoredSearch` als gemeinsamer Ablauf für
    CLI und später GUI. CLI-Option `--store <Datei.json>` rechnet nur fehlende Bereiche.
  - Entscheidungen [VI]: JSON-Datei als erste Ablage; nur primitive Ziegel; Metadaten
    ohne Git-Stand.
  - Festlegungen [CA]: Fortsetzbar bei gleichem Suchweg, gleichen Optionen und
    gleicher Untergrenze, die Obergrenze darf wachsen; vorerst nur CLI, nicht mit
    `--ranges` kombinierbar; abgebrochene Läufe behalten ihre Bereiche (`cancelled`).
  - Prüfung: neue Tests `StoreTests` (Abdeckung, Fortsetzbarkeit, Teillauf und
    Fortsetzung für alle sechs Suchwege gegen den Gesamtlauf, Abbruch, Ablehnung
    widersprüchlicher Dateien, CLI). Release-CLI bis 10 Mio. in zwei Etappen gleich den
    primitiven Ziegeln des Gesamtlaufs; Abbruch mit Ctrl-C und Fortsetzung bis 60 Mio.;
    ohne Ablage unveränderte Kontrollwerte. Messwerte im Forschungslog.

- Öffentliche Bereichsauswahl [VI]:
  - `BrickSearchConfiguration(…, selection:)` sucht nur ausgewählte Bereiche
    größter Kanten, bei fester globaler Untergrenze. Ungültige Auswahlen werfen
    `BrickSearchError.invalidSelection`.
  - Suchvertrag und Vorbereitung bleiben global. `RangeExecutor` und
    `BrickSearchProgress` arbeiten auf denselben Arbeitsbereichen (`WorkRanges`,
    schrittweise je Auswahl in Stücken zu `rangeSize`).
  - Profilfeld `run.ranges`, CLI-Option `--ranges 201-300,801-1000` bzw. `all`.
    Die GUI zeigt die Auswahl an, ihr Fortschritt bezieht sich auf die
    ausgewählten Kanten. Beispielprofil `Profiles/Misc/Bereichsauswahl.json`.
  - Entscheidung [VI]: Die Auswahl liegt in der Konfiguration, nicht als
    Parameter von `batches`; die GUI bietet vorerst keine eigene Eingabe.
  - Prüfung: neue Tests `SelectionTests` (alle sechs Suchwege mit allen
    Optionskombinationen, Untergrenzen 1 und 44, `rangeSize` 37, `(240, 117, 44)`
    enthalten); Release-CLI mit Auswahl gleich dem gefilterten Gesamtlauf für
    alle Suchwege. Ohne Auswahl identische Ergebnisse (u. a. 180.953 / 26.809.924
    bis 10 Mio.), Laufzeit −0,2 % bis +2,6 %.
  - Eine erste Fassung mit faulem `flatMap`/`stride` hing im Release-Build
    trotz grüner Debug-Tests; ersetzt durch einen expliziten Iterator. Release-CLI-
    Läufe gehören daher zur Prüfung von Änderungen am Bereichsablauf.

- Aufräumen, Teil D (Repo-Hygiene) [VI]: `.gitignore` um `*.profraw`, `*.trace`,
  `__pycache__/`, `*.pyc` und `*.sqlite` ergänzt; die vier noch getrackten
  Dateien unter `misc/` aus dem Index genommen (lokal erhalten, wie im Kanon
  vorgesehen); leerer Ordner `EulerZiegelCoreTests/` entfernt; Profilnotizen
  verweisen nicht mehr auf den gelöschten Branch `experiment/addons`.

- Aufräumen, Teil C (Projektkonfiguration) [VI]:
  - CLI-Target synchronisiert nur noch `Sources/`; `docs/` und `misc/` gehören
    keinem Target mehr an (das CLI-Target hat ohnehin keine Ressourcenphase).
    Leere CopyFiles-Phase (man1) und veralteter Ausschluss `IntBrick64.c` entfernt.
  - Template-Reste entfernt (Module Verifier, `MTL_*`, iOS/visionOS-Einstellungen);
    `BUILD_LIBRARY_FOR_DISTRIBUTION` aus (keine externen Abnehmer; Playgrounds
    nutzen weiter die öffentliche API).
  - Einstellungen zentral auf Projektebene: macOS 27.0, Debug `-Onone` mit
    `DEBUG`, Release `-O`. Zuvor übersetzte das CLI-Target im Debug den eigenen
    Code mit `-O` und ohne `DEBUG`. Die App behält `$(CONFIGURATION)` als
    Bedingung, `#if Debug` in `ScanView` bleibt daher gültig.
  - PerformanceTests wie die übrigen Targets: Swift 6, strikte Concurrency,
    Build 7. Produktnamen an die Targets angeglichen; CoreTests hängen nicht
    mehr von der App ab.
  - Schemata: Profiling-Profil über `$(PROJECT_DIR)` statt `$HOME`-Pfad;
    CoreTests im App-Schema nur für Tests gebaut; veraltete xcbaseline entfernt.
  - Prüfung: Tests grün; App (Debug/Release), Core und Performance-Target bauen
    ohne Warnungen. Release-CLI gegenüber dem Stand vor Teil C mit identischen
    Ergebnissen für alle sechs Suchwege, Laufzeit −0,4 % bis +0,4 %;
    Performance-Schema −5,1 % bis +3,9 %.

- Aufräumen, Teil B (Code und Tests) [VI]:
  - Zombies: Code, den nur Tests oder niemand nutzten, entfernt bzw. in die Tests
    verschoben: `GaussianSidePairSearch.partners(of:…)`, der Typ `Partner` mit
    `scale`/`generator` (im Hotpath mitgeführt, nur von Tests gelesen;
    `forEachPartner` liefert jetzt `Side`, die Erzeugerprüfung bleibt als
    `assert`), die `forEachPartner`-Überladung ohne Maskentyp, die Euklid-
    Überladungen ohne Erzeugungsquelle, `ScanViewModel.init(search:)`,
    `RunProfileStore.save` und `CLIOptions.strategyName`.
  - Profilformat: Die drei `LegacyKeys`-Listen und `--filters` entfallen. Jeder
    Profilblock lehnt unbekannte Felder mit den erlaubten Feldern ab
    (`Decoder.rejectUnknownKeys`); zuvor wurden unbekannte Felder still ignoriert.
  - Ohne Handwissen: GUI-Picker, CLI-Hilfe und -Fehlermeldungen leiten
    Verfahren und Ausführungsarten aus `allCases` ab (neu `title` an
    `BrickSearchAlgorithm`/`BrickSearchMode`); die CLI gibt die Tripelzahl aus,
    wenn Bereiche sie liefern. Options-Weichen nennen jeden Wert ausdrücklich
    (`preconditionFailure` statt stillem Rückfall). `RunDurationFormat.share`
    ersetzt zwei `timeText`-Kopien.
  - Tests: Hilfen über `SearchPath` statt Fallunterscheidung je Verfahren;
    Fähigkeiten über `path.addOns` statt `bruteForce && direct`; Hook-Tests über
    alle Suchwege und Optionskombinationen; Gauß in Add-on-, Fortschritts- und
    Direktbereichstests; Profiltest liest alle Dateien unter `Profiles/`
    (jetzt auch `Addons-GaussDirect.json`). `mnUpperBoundary` und doppelte
    Residuenprüfungen entfernt.
  - Kommentare: falsche Verweise, Historie (Commits, „bisher“), veraltete
    Dateiköpfe und Tabs bereinigt; fehlende DocC an öffentlichen APIs ergänzt.
  - Prüfung: Core-Tests grün; Release-CLI gegen den Stand vor Teil B mit
    identischen Ziegeln und Tripeln für alle sechs Suchwege (u. a. 180.953 /
    26.809.924 bis 10 Mio.); Laufzeit (fünf abwechselnde Läufe, Median)
    −1,0 % bis +0,7 %.

- Aufräumen, Teil A (Regeln und Doku) [VI]: AGENTS.md mit einheitlicher DocC-Regel
  (öffentliche APIs und nicht offensichtliche interne Algorithmen), Regel für
  pausierte Experimente, CHANGELOG-Format und Rolle [CA]; Doku-Kanon um
  `docs/Forschungslog.md` und `docs/Experimente/` ergänzt. Forschungslog neu
  angelegt. README (Ziele, Verfahren, Phasen, Performance-Tests, Add-on-Hauptschalter,
  Golden/Release), Glossar (Pfade, Gauß nicht mehr experimentell, `SearchPath`,
  `SidePairTable`, `SidePairSource`, `…Work`-Muster) und ProjectNotes („Nächstes“:
  Bereichsauswahl im Core; offene Entscheidung Gauß-Standardmodus) angeglichen.
  `GaussAuswertung.swift` und `GaussMessung.swift` kompilieren wieder (Hooks statt
  `countTriplets:`); veraltete „Offen“-Abschnitte verweisen auf die ProjectNotes.

- Core-Diagramme unter `docs/diagramme/core/` in Übersicht, Suchwege, Hooks,
  SidePairs und Gauß direkt aufgeteilt. Der Diagrammindex verlinkt alle fünf Ansichten.

- Identität, Bereichsabdeckung und Wiederaufnahme: Ergebnisse aus dem pausierten
  `experiment/datenspeicherung` in `docs/Experimente/Datenspeicherung/README.md`
  zusammengefasst. Entscheidung [VI]: erster Umsetzungsschritt ist eine
  öffentliche Bereichsauswahl im Core bei fester globaler Untergrenze.

- GUI manuell geprüft [VI]: Auswahlwerte und Menüs der Suchoptionen aller sechs
  Suchwege sowie die Phasennamen im Lauf sind in Ordnung.

- Laufzeitniveaus von Euklid SidePairs untersucht: Ursache ist die
  Registerbelegung der äußeren Skalierschleife (Tabellenzeiger und Index im
  langsamen Build auf dem Stack), die der Optimierer je Build unterschiedlich
  wählt; kein Ausrichtungseffekt. `@inline(__always)`/`@inline(never)` an
  `SidePairTable.init` ändern das Niveau nicht (Experiment verworfen).
  Auswertung in `docs/Experimente/EuclidSidePairsLaufzeitniveaus/README.md`.

- `docs/ProjectNotes.md` neu gegliedert [VI]: oben „Nächstes“ (nummeriert),
  dann Backlog nach Themen (GUI, CLI und Ausgabe, Core und Performance, Daten und
  Speicherung, Mathematik und Forschung), „Zurückgestellt“ und am Ende das
  Zielbild. Rückblicke auf übernommene Experimente entfallen (stehen hier im
  Changelog); Experimente und Messungen gehören künftig in ein eigenes
  Forschungslog.

- `experiment/search-structure` nach `develop` übernommen [VI]. Abschlussprüfung
  gegen `develop` (`2f1fab7`): Core-Tests grün, CLI und App (Release) bauen;
  Euklid/Gauß SidePairs und Euklid direkt bis 10 Mio. mit identischen Ziegeln
  (180.953) und Tripeln (26.809.924), Brute Force SidePairs bis 30.000 identisch.
  CLI-Laufzeit (ein Worker, fünf Läufe, Median): Euklid SidePairs +0,4 %,
  Gauß +0,0 %, Brute Force −0,2 %. Performance-Schema (je zwei abwechselnde
  Läufe): Standardwege −1,1 % bis +1,8 %, Varianten bis +3,2 %
  (Euklid direkt Berggren), Euklid SidePairs Berggren −8,3 %.
  Core-Framework 530.048 → 535.008 Byte (+0,9 %), Spezialisierungen 172 → 169.
  Laufzeitniveaus von Euklid SidePairs als eigene Untersuchung offen.
  Hotpath-Diagramm um `GaussianPartners<S>.collect` ergänzt.

- Aufräumen nach „Protokolle im Core, Daten an der Grenze“ [VI]:
  Phasennamen für Fortschrittsanzeigen beschreibt jeder Suchweg selbst
  (`SearchPath.preparationPhase`/`searchPhase`, öffentlich über
  `BrickSearchPath`); die doppelte Fallunterscheidung nach Verfahren und Modus
  in CLI und GUI entfällt, die GUI merkt sich `progressPath`.
  `BrickSearchAddOns.isSwitchedOn(_:)` ersetzt das handgeschriebene Wörterbuch
  in `ineffective(for:)`; der vollständige `switch` erzwingt einen Fall je neuem
  Add-on. Veralteter Verweis auf `BrickSearchCapabilities` im Add-on-Katalog
  korrigiert, README nennt sechs statt vier Suchwege. Neuer Test `phaseNames`.

- `experiment/search-structure`, Stammordner [VI]: Verfahren liegen unter
  `Core/Algorithms/` (`Euclid`, `BruteForce`, `Gaussian`), einschließlich der
  verfahrensspezifischen Mathematik (`EuclidParameters`, `EuclidLegPairGenerator`,
  `GaussInt`, `GaussianFaceGenerator`). `AddOns/` liegt direkt unter `Core/`.
  `Search/` enthält nur noch Gemeinsames, `Math/` nur verfahrensübergreifende
  Zahlentheorie (`SegmentedFactorSieve` bleibt dort). AGENTS.md und README angepasst.
  Core-Tests grün, CLI und App bauen, Ergebnisse unverändert.
  Beobachtung: Euklid SidePairs zeigt je Build zwei stabile Laufzeitniveaus
  (bis 10 Mio., ein Worker: ≈ 2,4 s bzw. ≈ 2,6 s). Schritt 2 und 3 lagen
  zufällig auf dem schnelleren, der neue Stand liegt wie `develop` vor dem
  Experiment bei 2,61 s. Reine Dateiverschiebungen verändern also die
  Codeanordnung bzw. das Inlining (eine Spezialisierung mehr: 171 → 172).
  Der Vorteil von −8,8 % aus Schritt 2 ist damit nicht dem Gerüst zuzuschreiben.

- `experiment/search-structure`, Schritt 3: Suchwege in Ordnern je Verfahren
  (`Search/Euclid/`, `Search/BruteForce/`, `Search/Gaussian/`), jeweils
  Direkt, SidePairs und Optionsachsen; `Search/Filters/` entfällt. Gemeinsames
  bleibt in `Search/`. Nur Dateien verschoben, `project.pbxproj` nachgezogen.
  Core-Tests grün, CLI und App bauen; Ergebnisse und Laufzeit gegenüber
  Schritt 2 unverändert, gleiche Spezialisierungen und Segmentgrößen.

- `experiment/search-structure`, Schritt 2: Gemeinsames SidePairs-Gerüst
  `SidePairTable.scan` mit Paarquelle je Verfahren (`SidePairSource`:
  `EuclidScaledPairs`, `BruteForcePairs<F>`, `GaussianPartners<S>`).
  `SidePairCollector` geht in `SidePairTable` auf (`Rows`, `add`).
  Core-Tests grün; Ergebnisse vor/nach identisch (Euklid und Gauß SidePairs
  bis 10 Mio.: 180.953 Ziegel, 26.809.924 Tripel; Brute Force bis 30.000).
  Release-Performance-Schema (je zwei abwechselnde Läufe) für alle
  SidePairs-Tests innerhalb ±3,5 %. CLI-Vergleich (ein Worker, fünf Läufe,
  Median): Euklid −8,8 %, Gauß −0,2 %, Brute Force +0,2 %.
  Core-Framework 533.792 → 531.808 Byte, 173 → 171 Spezialisierungen.

- `experiment/search-structure`, Schritt 5.1: Die Hook-Auswahl für
  `NoHooks` und `RuntimeHooks` ist gemeinsam. Nur Suchwege mit
  `CountsFilterSteps` erzeugen einen Worker mit `FilterCountingHooks`.
  Euklid direkt hat damit wieder zwei statt drei Hook-Spezialisierungen.
  `SearchPath` verwendet `SendableMetatype` für die Bereichs-Closures.
  Core-Tests grün; bis 10 Mio. stimmen die 180.953 sortierten Ziegel
  und 26.809.924 Tripel von Euklid direkt mit `develop` überein.
  Gezielte Release-XCTest-Nachmessung für `mn-step` mit deterministischem
  Hashing: im Mittel −0,1 % gegenüber `develop` (30 Iterationen je Stand).

- GUI und CLI zeigen Gesamt- und Phasenlaufzeiten mit Swifts lokalisiertem
  `Duration.UnitsFormatStyle` und drei Nachkommastellen an. SwiftUI formatiert
  Dauer und Prozentanteil direkt in `Text`.
- Teil B (`experiment/addon-modules`) nach `develop` übernommen [VI].
  Die gemessene Zunahme der Core-Framework-Dateigröße um 59,4 % ist akzeptiert.

- Baselines der vier `testEuclidSidePairs…`-Tests mit `maxPercentRegression` 15 %
  statt 10 %: Euklid SidePairs streut mit 2–6 % (Gauß 0,3 %), unabhängig von
  Bereich (600.000, 1 Mio.) und Bereichsgröße (100.000). Unter `xcodebuild`
  liegen diese Tests zusätzlich 16–27 % über den in Xcode gesetzten Baselines.

- Performance-Tests auf etwa 0,2 s je Iteration eingestellt (gemessen 0,16–0,23 s,
  `xcodebuild`, Release): Euklid direkt 150.000, Euklid SidePairs 600.000,
  Brute Force direkt 15.000, Brute Force SidePairs 20.000, Filterstatistik 10.000,
  Gauß direkt 500.000, Gauß SidePairs 400.000, Gauß-Varianten 300.000/400.000.
  `MeasurementRange` um 15.000, 150.000, 400.000, 500.000 ergänzt; 50.000 und
  2 Mio. entfallen (15 Zeilen). Varianten und Standard liegen teils auf
  verschiedenen Bereichen, Vergleiche dann je Ziegel bzw. Kante. Baselines
  neu setzen [VI].

- Performance-Tests: Messbereiche als Tabelle `MeasurementRange` (13 Zeilen
  1.000 … 10 Mio. mit Ziegelzahl, ermittelt mit `euclid/side-pairs`, bis 1 Mio.
  gegengeprüft mit `gaussian/direct`). Jeder Test wählt seine Zeile per Verweis
  (z. B. `.upTo600k`); die losen Tupel entfallen, Zuordnungen unverändert.
  Baselines für `EuclidVariantPerformanceTests` gesetzt [VI].

- `experiment/addon-modules` Schritt 4 [VI: ohne Rücksicht auf bestehende API]:
  Suchwege als Typen mit `SearchPath` und Fähigkeitsprotokollen
  (`CountsTriplets`, `UsesSidePairTable`, `CountsFilterSteps`), Liste
  `SearchPaths.all`. Öffentlich `BrickSearchPath` mit Optionsachsen je Verfahren
  (Euklid `generator`, Brute Force `parity`/`residues`, Gauß `masks`/`factors`),
  `BrickSearchOptions` und Suchvertrag `BrickSearchContract` (Codable, an jedem
  Batch). Entfallen: `BrickSearchCapabilities`, `BrickSearchFilters`, SPI
  `GaussianVariant`. CLI `--option <Achse>=<Wert>` statt `--filters`, GUI-Auswahl
  je Achse, Profil `search.options` (18 Profile konvertiert, `filters` wird mit
  Meldung abgelehnt). Alle Varianten bis 10 Mio. mit gleichem Hash; Standardwege
  unverändert. Binärgröße kumuliert +59 % (Schwelle +50 % überschritten),
  Entscheidung [VI]. Neue `EuclidVariantPerformanceTests` (Baselines setzt [VI]).

- `experiment/addon-modules` Schritt 3e: Euklid-Erzeugung als Typen
  (`EuclidAllN`, `EuclidOddStep`, `BerggrenTree`); gleiche primitive Paare.

- Baselines gesetzt [VI]: `GaussianVariantPerformanceTests` (DirectAllMasks 0,305 s,
  DirectTrialFactors 0,376 s, SidePairsAllMasks 0,361 s, SidePairsTrialFactors
  0,421 s); `testEuclidSidePairs` 0,149 → 0,169 s. In Xcode gemessen; unter
  `xcodebuild` liegt derselbe Test bei ~0,19 s.

- `experiment/addon-modules` Schritt 3b/3c: Gauß-Masken (`HalfMasks`/`AllMasks`)
  und Zerlegung (`SieveFactors`/`TrialFactors`) als Typen, Auswahl je Bereich über
  `GaussianVariant.withStrategy`; von außen nur per `@_spi(Experiments)`.
  Standardwege unverändert (0,239/0,286 s), AllMasks +29–31 %, Probedivision
  +50–60 %. Neue Tests (Partner je Maskenregel, 4 Varianten × 2 Modi gegen
  Euklid) und `GaussianVariantPerformanceTests` (Baselines setzt [VI]).
  Explosionsmaß kumuliert: Zeilen +25 %, Binary +38 %, Build unverändert.

- `experiment/addon-modules` Schritt 3a: Brute-Force-Filter als Typen
  (`ParityRule` × `ResidueRule` → `CombinedFilter`), Auswahl je Bereich über
  `withBruteForceFilter`. Gleiche Ziegel (Hash, alle 4 Filter × 2 Modi bis
  30.000); Performance-Schema BF direct −46 %, BF side-pairs −30 %,
  Filterstatistik −16 %. Lehre: geöffnete Existentials spezialisieren nicht.

- `experiment/addon-modules` Schritt 2: Add-ons je Datei unter
  `Sources/Core/Search/AddOns/`; `RuntimeHooks` setzt sich aus
  `CancellationAddOn`, `ProgressAddOn`, `TripletCountAddOn` und
  `SidePairCapacityAddOn` zusammen, die Filterstatistik liegt in
  `FilterStatisticsAddOn.swift`. Verhalten und Laufzeit unverändert
  (Performance-Schema vorher/nachher ±3 %).
- Euklid/SidePairs 31–33 % über der Baseline geklärt: Sechs Stände von
  `5a6e37d` (Baseline gesetzt) bis `ff86fb3` messen unter gleichen Bedingungen
  alle 0,190–0,202 s. Keine Code-Regression, sondern abweichende
  Messbedingungen; neue Baseline setzt [VI].

- `experiment/addon-modules`, Vorarbeit und Schritt 1: Kennzahlen und „Kandidat“
  je Suchweg in `docs/Experimente/AddonModules/README.md`;
  `Sources/Configuration/AddOnCatalog.swift` beschreibt alle Add-ons einmal.
  CLI-Einlesen, `--help`, Einstellungsübersicht und GUI-Abschnitte leiten sich
  daraus ab; Profilformat und Ausgaben unverändert, Core unberührt. Tests
  `AddOnCatalogTests` (Abdeckung, JSON-Schlüssel, CLI-Optionen, Texte).

- Experiment `experiment/rename-sieve`: Das segmentierte Sieb des Eratosthenes
  heißt `SegmentedFactorSieve` (bisher `GaussianFactorSieve`). 233 Core-Tests
  bestanden. Beide Gauß-Wege liefern für `1…10.000.000` wie auf `develop`
  180.953 Ziegel mit identischem SHA-256 der sortierten Ziegellisten und
  26.809.924 Tripel. Release ohne Add-ons, ein Worker, Bereichsgröße 100.000,
  je drei abwechselnde Läufe pro Stand: Median direkt 5,867 → 5,846 s,
  Seitenpaare 6,773 → 6,773 s. Die Abweichungen liegen in der beobachteten Streuung.
  In `experiment/addon-modules` heißt auch das Protokoll für die
  Faktorisierungsquelle `FactorSource` (bisher `GaussianFactorSource`).

- Teil A abgeschlossen und aus `docs/ProjectNotes.md` entfernt; die Erkenntnis
  zu den Gauß-„Filtern“ steht in der Einleitung von `experiment/addon-modules` [VI].

- GUI: Die Tripelzahl der Batches wird summiert und im Statusbereich als
  „Tripel:“ angezeigt; bisher verwarf der `BatchHandler` sie. Test
  `guiTripletCount` ergänzt.

- Eigenständige Optimierung `experiment/gauss-bounds` ab `develop` (`1f49b22`):
  Beide Gauß-Wege berechnen bei der unitären Zerlegung nur eine Maske pro
  Komplementpaar. 233 Xcode-Tests bestanden. Für `1…10.000.000` stimmen die
  180.953 sortierten Ziegel und 26.809.924 Tripel beider Modi mit `develop`
  überein, für `44…500` ebenso (3 Ziegel, 382 Tripel).
  Release-CLI, `1…10.000.000`, 1 Worker, Bereichsgröße 100.000, Add-ons aus,
  je fünf abwechselnde Läufe pro Stand:
  direkt 7,647 → 5,831 s (−23,7 %; Spannen 7,642–7,746 → 5,792–6,192 s),
  Seitenpaare 8,685 → 6,750 s (−22,3 %; 8,661–8,775 → 6,728–6,785 s).
  `docs/Hotpath.mmd` nachgezogen (beide Gauß-Knoten). `docs/EulerCore.mmd`
  um die Kanten `GAUSS → DIRECT_G` und `DIRECT_G → PAIRS_G` (gemeinsame
  Partnererzeugung) ergänzt.
  Nach erfolgreichem Release-Build und 233 bestandenen Core-Tests in `develop`
  übernommen [VI].

- Teil A `experiment/gauss-filter` [VI]: `parity`, `residues` und
  `filterStatistics` für die dritte Fläche beider Gauß-Wege erprobt. Bis 10 Mio.
  identische Ziegel, mit Filtern 3–6 % längere Laufzeit. Verworfen und unter
  `archive/gauss-filter` archiviert. Die Übertragung der Brute-Force-Filter
  beruhte auf einem Missverständnis. Die Filterorganisation für Teil B,
  Schritt 3, geht von der Struktur jedes Algorithmus aus [VI].

- Plan für `experiment/gauss-filter` und die Lernübung `experiment/addon-modules`
  in `docs/ProjectNotes.md` unter „Nächstes“ festgehalten [VI].

- Experiment-Skripte `docs/Experimente/Gauss/GaussAuswertung.swift` und `GaussMessung.swift`
  von `.swift.txt` nach `.swift` umbenannt [VI] und aus dem CLI-Target ausgenommen;
  Verweise angepasst.

## [0.3.0] - 2026-12-12

- Version 0.3.0 (Build 7) für den geprüften Meilenstein vorbereitet.

- `AGENTS.md`: Diagramme `docs/EulerCore.mmd` und `docs/Hotpath.mmd` in den
  Doku-Kanon aufgenommen; beim Merge nach `main` mit dem Code abgleichen [VI].
- `docs/Hotpath.mmd` um den Zweig `gaussian/direct` ergänzt: Partner puffern,
  paarweise Diagonalprüfung mit `hooks.checkpoint`, Abschluss mit
  `hooks.finish(count:)`, ohne Seitenpaartabelle und `reserve`.

- Experiment `experiment/gauss-direct` nach `develop` übernommen [VI]; Standard bleibt
  Euklid/side-pairs, `gaussian/direct` ist explizit wählbar. Vor der Übernahme alle
  Schemas grün (233 Core-Tests, Performance-Tests: Gauß direkt 0,316 s gegenüber
  Gauß-Seitenpaaren 0,369 s).

- Lernbeispiel `docs/Experimente/ProtocolLesson/CapabilityLesson.swift` [VI]: Fähigkeiten je
  Suchweg als Protokolle (`CountsTriplets`, `UsesSidePairTable`, `AcceptsFilters`);
  Tabelle aus Konformitäten, Compiler-Fehler bei Reservierung für Wege ohne
  Seitenpaartabelle. Aus dem CLI-Target ausgenommen; in ProjectNotes als Variante
  für Schritt 4 von `addon-modules` vermerkt.

- Experiment `experiment/gauss-direct` [VI]: neuer Suchweg `gaussian/direct`
  (`GaussianDirectSearch`) ohne Seitenpaartabelle; die Partner je Kante werden in
  einem wiederverwendeten Puffer paarweise geprüft. Fähigkeiten: allgemeine
  Add-ons und Tripelzahl, keine Filter. Gleiche Ziegel und Tripelzahlen wie alle
  anderen Wege (Tests, Hash bis 100 Mio.). Release, Median aus 3:
  1…10 Mio./1 Worker 8,83 → 7,79 s, Speicherspitze 98 → 41 MB;
  100 Mio./100 Worker 16,57 → 14,04 s, 842 → 318 MB. Performance-Test 1…600.000
  0,369 → 0,316 s; neue Tests `testGaussianDirect`/`…AddOns`, Baselines setzt [VI].
  Auswertung in `docs/Experimente/GaussDirekt/README.md`.

- Experiment `experiment/addons` nach `develop` übernommen [VI]. Kernpunkte
  (Details in den folgenden Einträgen und `docs/Experimente/Addons/README.md`):
  - Add-ons über `SearchHooks` in allen fünf Suchwegen; `NoHooks` ergibt die
    Grundfunktion, `RuntimeHooks` die Add-ons mit Laufzeitschaltern,
    `FilterCountingHooks` die Brute-Force-Filterstatistik.
  - Fähigkeitstabelle je Suchweg (`BrickSearchCapabilities`); Profilformat mit
    Blöcken `search`, `run`, `addOns.general`/`path`; CLI `--capabilities`,
    gruppierte Hilfe; GUI-Formular in Abschnitten.
  - Neue Add-ons: Abbruch innerhalb eines Bereichs, Filterstatistik, Signposts
    („Points of Interest“).
  - Performance-Tests getrennt in Hauptwege und Add-ons; vor der Übernahme alle
    Schemas grün, Messungen innerhalb der Baselines.
  - Keine messbaren Kosten der Hooks gegenüber dem vorherigen Stand. Lehre: In
    der innersten Schleife braucht jedes Add-on einen eigenen Typ, schon eine
    Laufzeitprüfung je Kandidat kostete bis zu 50 %.

- Lernbeispiel `docs/Experimente/ProtocolLesson/ProtocolLesson.swift` [VI]: Protokolle für Add-ons,
  Filter und Suchwege, vereinfacht nach EulerZiegel; aus dem CLI-Target
  ausgenommen. Messung n = 6.000: generisch ~0,026 s, `any` mit zur Laufzeit
  gewähltem Filter ~0,047 s; wird der konkrete Typ direkt übergeben, optimiert
  der Compiler auch `any` auf gleiche Laufzeit.

- Diagramme aktualisiert: `docs/EulerCore.mmd` um Fähigkeitstabelle,
  `BrickSearchAddOns`, `SearchHooks` (NoHooks, RuntimeHooks, FilterCountingHooks),
  Filter, Signposts und Filterstatistik im Batch; `docs/Hotpath.mmd` um die Wahl
  der Hook-Variante je Lauf und die Einhängepunkte `step`, `reserve`, `finish`.

- GUI-Lebenszyklustests stabilisiert: gemeinsame Wartefrist 30 s statt 5 s
  (`lifecycleTimeout`); unter Last paralleler Rechentests wurden 5 s
  überschritten. Drei volle Testläufe hintereinander grün.
- Modulare Add-ons und Filter als Option in `docs/ProjectNotes.md` vorgemerkt [VI],
  nicht umgesetzt.

- Fähigkeiten je Suchweg klar organisiert [VI]:
  - Core: `BrickSearchCapabilities`/`BrickSearchAddOn` als einzige Tabelle für
    Filter und Add-ons je Suchweg; die Konfigurationsprüfung nutzt sie,
    `BrickSearchAddOns.ineffective(for:)` meldet wirkungslose Add-ons.
  - Profilformat mit Blöcken `search`, `run`, `addOns.general`/`addOns.path`;
    harter Bruch, alle 17 Profile migriert, Altformate abgelehnt.
    `RunProfile.coreAddOns` übersetzt für CLI und GUI an einer Stelle.
  - CLI: gruppierte `--help`, `--capabilities`, Einstellungen nach Suchweg/Lauf/
    Add-ons und „Hinweis: wirkungslos bei …“.
  - GUI: Formular in Abschnitten Profil, Suchweg, Lauf, Add-ons allgemein und des
    Suchwegs; Verfügbarkeit aus der Tabelle, wirkungslose Add-ons mit Hinweis.
  - Ziegellisten (Hash) für Euklid, Gauß, BF/SidePairs und Euklid/Direkt
    unverändert. In vollen Testläufen scheitern sporadisch zeitkritische
    GUI-Lebenszyklustests (5-s-Frist), einzeln grün.

- Filterstatistik in CLI und GUI sichtbar [VI]: gemeinsame Formatierung
  `FilterStatisticsText` (Configuration) mit Anteilen an den Kandidaten. CLI zeigt
  Kandidaten und Treffer laufend in der Statuszeile, am Ende die volle Zeile; bei
  anderen Algorithmen den Hinweis „nur bei Brute Force verfügbar“. GUI: Schalter
  „Filterstatistik erfassen (Brute Force)“ und „Signposts für Instruments“,
  Statuszeile „Filter: …“ je Bereich aufsummiert; `BatchHandler` reicht die
  Statistik weiter. Beispiel BF 1…30.000, beide Filter: Parität 25 %,
  Residuen 31 %, Quadratprüfungen 44 %, 49.309 Treffer.

- Performance-Tests aufgeteilt [VI]: `SearchPathPerformanceTests` (fünf Hauptwege
  ohne Add-ons) und `AddOnPerformanceTests` (Add-on-Varianten, Filterstatistik),
  gemeinsame Basis `SearchPerformanceTestCase`. Baselines auf die neuen
  Klassennamen übertragen; alle 11 Tests grün, Messwerte unverändert
  (z. B. BF/SidePairs 0,712 s, Gauß/SidePairs 0,368 s).

- Signposts auf Kategorie „Points of Interest“ umgestellt [VI]: Mit der eigenen
  Kategorie `Search` erschienen die Intervalle im Time-Profiler-Template nicht.

- `EulerZiegelPerformanceTests` um Add-on-Varianten aller fünf Suchwege und
  BF/SidePairs mit Filterstatistik ergänzt (`runSearch(..., addOns:)`).
  Vergleich develop (Worktree, zwei Läufe) gegen `experiment/addons`, Release,
  10 Iterationen: Grundfunktion und Add-ons an innerhalb der Streuung gleich
  (z. B. Gauß/SidePairs 0,372 / 0,374 / 0,372 s, BF/SidePairs 0,319 / 0,318 /
  0,317 s); Filterstatistik 0,760 s. Tabelle in `docs/Experimente/Addons/README.md`.
- Brute-Force-Performance-Tests auf 1…30.000 (492 Ziegel) angehoben, da 1…20.000
  zu stark schwankte [VI]; Baselines neu gesetzt. develop (lokal gleiche Grenze)
  gegen Experiment: BF/Direkt 1,259 / 1,256 s, BF/SidePairs 0,714 / 0,715 s,
  mit Add-ons 1,256 / 0,714 s, Filterstatistik 1,708 s.

- Experiment `experiment/addons`, Schritt 3 [VI]:
  - Euklid/Direkt und Brute Force/Direkt auf `SearchHooks`; `SearchHooks` um
    `checkpoint`, `countsTriplets`, `finish(count:)` ergänzt. Der Dispatcher
    reicht Add-ons an alle fünf Suchwege weiter. Euklid/Direkt prüft Abbruch
    jetzt alle 256 statt 1024 Einträge.
  - Filterstatistik (`BrickSearchFilterStatistics`, Profil `addOns.filterStatistics`,
    CLI `--filter-stats`) als beobachtendes Brute-Force-Add-on. Erster Ansatz mit
    Laufzeitprüfung je Kandidat in `RuntimeHooks` verlangsamte BF/SidePairs mit
    Add-ons von 0,34 auf 0,50–0,54 s (auch bei ausgeschalteter Statistik); daher
    eigener Dekorator `FilterCountingHooks`, danach 0,337 s wie develop.
    Eingeschaltet: BF/SidePairs 0,80 s, BF/Direkt 1,45 s (1…20.000).
  - Signposts (`addOns.signposts`, CLI `--signposts`) für `prepare` und je Bereich
    im `RangeExecutor`. In dieser Umgebung nicht per xctrace verifiziert
    (Log-Datenstrom-Fehler, `log stream` ohne Adminrechte).
- Messung Release, Median aus 3, develop → Experiment, Add-ons aus / an:
  - 1 Worker: Euklid/SidePairs 4,64 → 4,65 / 4,69 → 4,70 s; Gauß 8,76 → 8,81 /
    8,81 → 8,82 s; BF/SidePairs 0,337 → 0,337 s (an); Euklid/Direkt 1…2 Mio.
    5,74 → 5,62 / 5,74 → 5,73 s; BF/Direkt 0,572 → 0,577 s (an).
  - 100 Mio., 100 Worker: Euklid 12,00 → 11,95 / 13,38 → 13,39 s; Gauß
    16,42 → 16,32 / 16,50 → 16,79 s.
  - Ziegellisten (Hash) aller fünf Wege identisch mit develop. Messprofile
    `Misc/Addons-EuclidDirect.json`, `Misc/Addons-BruteForceDirect.json`.
- Tests: Hook-Tests über alle fünf Suchwege; die direkte Brute Force dort auf
  1…700 begrenzt, weil die größere Variante parallel laufende MainActor-Tests
  mit 5-s-Frist verzögerte (`liveResultsAndStop` sporadisch rot).

- Experiment `experiment/addons`, Schritt 2 [VI]: Euklid- und Brute-Force-SidePairs
  auf `SearchHooks` umgestellt; `SidePairCollector` hat nur noch die Hook-Variante
  von `addPair`, Zählung liegt in `RuntimeHooks`. Filter bleiben Suchvertrag;
  Abbruch in der Euklid-Vorbereitung bleibt fest. Einheitlicher Takt `& 255`:
  Euklid prüft Abbruch häufiger (bisher je 1024 Paare), Brute Force seltener
  (bisher je Kante). Hook-Tests über alle SidePairs-Wege, BF mit allen Filtern.
- Messung Release, 1 Worker, Median aus 3 abwechselnden Läufen (develop → Experiment):
  Euklid 1…10 Mio. aus 4,60 → 4,55 s, an 4,60 → 4,69 s (Nachmessung an 4,62 s
  gegenüber develop 4,63 s; Streuung ±3 %); Brute Force 1…20.000 aus 0,344 → 0,344 s,
  an 0,347 → 0,343 s; Gauß aus 8,78 → 8,75 s, an 8,72 → 8,71 s. Ziegellisten und
  Tripelzahlen aller drei Wege identisch mit develop. Messprofile
  `Misc/Addons-Euclid.json`, `Misc/Addons-BruteForce.json`.

- Experiment `experiment/addons`, Schritt 1 (Gauß/SidePairs) [VI]: Add-ons über
  `SearchHooks` statt einzeln durchgereichter Parameter. `NoHooks` = Grundfunktion,
  `RuntimeHooks` = alle Add-ons mit Laufzeitschaltern; die eigentliche Arbeit liegt
  in nicht eingebetteten Methoden und erscheint im Time Profiler als eigene Frames
  unter `searchSidePairs`. Abbruch innerhalb eines Bereichs ist neues Add-on
  `cancellation` (`BrickSearchAddOns`, CLI `--cancellation on|off`, GUI immer an);
  zwischen Bereichen prüft `RangeExecutor` weiterhin. Euklid und Brute Force
  unverändert; Filter bleiben vorerst außerhalb der Add-ons.
- Profilformat: Add-ons als Block `addOns` (`enabled`, `cancellation`, `progress`,
  `tripletCount`, `sidePairCapacity`); das flache Altformat wird abgelehnt
  (harter Bruch, alle Profile migriert). Neues Messprofil `Misc/Addons-Gauss.json`.
- Messung Release, Gauß 1…10 Mio., 1 Worker, Bereiche zu 1 Mio., Median aus 3
  abwechselnden Läufen: develop aus 8,74 s / an 8,71 s; Experiment `NoHooks` 8,71 s,
  alle an 8,68 s, `RuntimeHooks` ohne Add-on 8,74 s, nur Abbruch 8,75 s, nur
  Fortschritt 8,73 s, nur Tripelzahl 8,84 s, nur Reservierung 8,57 s.
  Unterschiede ≤ ~2 %; keine messbaren Kosten der Hooks. Alle Varianten liefern
  dieselben 180.953 Ziegel. Auswertung in `docs/Experimente/Addons/README.md`.

- Seitenpaare als `LegPair` weitergeben: `SidePairCollector.addPair(_:)` erhält das
  Paar statt `high`/`low`, neu ist `Brick(uncheckedPair:c:)`. Euklid-, Gauß- und
  Brute-Force-Seitenpaarsuche umgestellt; Direktsuchen bleiben bei
  `Brick(uncheckedA:b:c:)`, da sie keine Paare bilden. Core-Tests grün.
  Laut [VI] in `EulerZiegelPerformanceTests` vorher/nachher ohne nennenswerten
  Laufzeitunterschied (keine protokollierten Zahlen).
- `EulerZiegelPerformanceTests`: `testGaussianSidePairs` ergänzt, gleiche Grenze
  wie `testEuclidSidePairs` (1...600.000, 10.655 Ziegel) für direkten Vergleich.
  Erster Lauf (1 Worker, Mittel aus 10): Gauß 0,370 s, Euklid 0,157 s.
  Gauß-Lauf bis maxA mit diesem Stand (Profil `maxA-Release-Gauss`, 4 Worker,
  Bereiche zu 2.000.000, Tripelzählung an, Reservierung 4): 31.869.489 Ziegel,
  weiterhin identisch mit der MN-Array-Referenz. Einzellauf, 766 s; nicht direkt
  mit der Referenz (593,5 s inkl. CSV-Export, anderes Programm) vergleichbar.

- Experiment `experiment/gauss` geprüft nach `develop` übernommen (Build und alle
  180 Tests grün) und der Branch gelöscht; die folgenden Gauß-Einträge stammen daraus.
  Diagramme `docs/EulerCore.mmd` und `docs/Hotpath.mmd` um den Gauß-Suchweg ergänzt.

- Gauß bis maxA = 1.753.413.056 (Profil `Profiles/Misc/maxA-Release-Gauss.json`,
  CLI Release, 100 Worker, Bereiche zu 2.000.000): 31.869.489 Ziegel, identisch mit dem
  vollständigen MN-Array-Referenzlauf (`misc/Archiv/docs/MN-Array/MESSUNGEN.md`).
  Damit stimmen zwei unabhängige Verfahren über den gesamten Bereich überein.
  Einzelner Lauf; keine Laufzeitmessung und kein Vergleich mit der Referenz (dort 4 Worker).

- Experiment `experiment/gauss`: interne Seitenpaarsuche auf Grundlage Gaußscher
  Zahlen. `GaussInt` bildet Kathetenpaare als `k·w²` ab; `GaussianSidePairSearch`
  bestimmt die Partner jeder größten Kante aus ihren Teilern und liefert den
  Erzeuger `(k, w)` mit. Keine globale Vorbereitung, jeder Bereich ist für sich
  vollständig. Ziegel und Seitenpaarzahlen stimmen in Tests mit Euklid und Brute
  Force überein (u. a. `1...1000`, `44...500`, mehrere Bereichsgrößen).
  Entscheidung [VI]: neue Strategie im bestehenden Core statt eigener Gauss-Core;
  öffentliche Auswahl (`BrickSearchAlgorithm`, CLI, GUI) noch nicht angebunden.
  Das Speicherexperiment ist dafür auf `experiment/datenspeicherung` pausiert.

- Gauß-Suche einmalig gegen Euklid/SidePairs eingeordnet
  (`docs/Experimente/Gauss/GaussMessung.swift`, Core-Quellen mit `swiftc -O`, nicht
  der Xcode-Release-Build; Stand `71631a2`, Swift 6.4.2, M1 Pro, 16 GB). Ein Worker,
  ein Bereich, Tripelzählung aus, Median aus drei Messungen nach Aufwärmlauf;
  Euklid einschließlich Vorbereitung der primitiven Paare.
  `1...100.000`: Euklid 12,7 ms, Gauß 254,8 ms, je 1714 Ziegel.
  `1...1.000.000`: Euklid 364,0 ms, Gauß 4410,6 ms, je 17.873 Ziegel.
  Ziegellisten jeweils identisch. Gauß ist hier 20- bzw. 12-mal langsamer; der
  Abstand sinkt mit der Grenze (Faktor 17 statt 29 bei zehnfacher Grenze). Ursache
  vermutlich die Probedivision je Kante. Keine allgemeine Leistungsaussage.

- Gauß-Suche auf segmentiertes Sieb (`FactorSieve`, Blöcke zu 65.536 Kanten) und
  unitäre Zerlegung umgestellt: Erzeuger entstehen direkt aus der Primfaktor-
  zerlegung, ohne Probedivision und ohne gcd-Ausschuss; je primitiver Kathete
  `a'` genau `2^(ω(a')−1)` Erzeuger (Test gegen Brute-Force-Zählung bis 200).
  Gleiche Messbedingungen wie oben: `1...100.000` 228,8 ms (vorher 254,8 ms),
  `1...1.000.000` 2.859,5 ms (vorher 4.410,6 ms); Ziegellisten identisch.
  Aufteilung bis 1 Mio.: Sieb 0,02 s, Partnererzeugung 2,9 s, Eintragen kaum
  messbar. Die Probedivision war damit nicht die Hauptursache; vermutet werden
  die Arrays, die je Kante und Teiler neu angelegt werden.

- Gauß-Partner ohne neue Arrays je Kante und Teiler: wiederverwendbarer
  `PartnerWorkspace`, Übergabe der Partner per Closure direkt an
  `SidePairCollector`, Teiler mit `a/k ≡ 2 mod 4` werden sofort übersprungen.
  Gleiche Messbedingungen (Stand `6edb456` plus diese Änderung):
  `1...100.000` Gauß 50,5 ms (vorher 228,8 ms), Euklid 11,8 ms;
  `1...1.000.000` Gauß 693,3 ms (vorher 2.859,5 ms), Euklid 381,3 ms.
  Ziegellisten identisch. Die Vermutung zu den Arrays ist damit bestätigt;
  Gauß liegt bis 1 Mio. noch beim Faktor 1,8 hinter Euklid.

- Erzeuger je Ziegelfläche: `GaussInt.generator(of:)` bestimmt `(k, w)` direkt aus
  der Hypotenuse, `primeFactors()` zerlegt `w` in Gaußsche Primzahlen bis auf eine
  Einheit; `Brick.faceGenerators` (intern, `FaceGenerator`) liefert alle drei
  Flächen. Tests rekonstruieren Flächen und Erzeuger für alle Ziegel bis 1000.
  Erste Auswertung (`docs/Experimente/Gauss/README.md`, Beobachtungen):
  bis 1 Mio. 242 primitive Ziegel mit 726 Flächen, aber nur 459 verschiedenen
  Erzeugern (`22+17i` 14×); nur 76 Flächen primitiv. Abweichungen gegenüber allen
  primitiven Paaren beim Primzahlanteil sind wegen deutlich kleinerer Erzeuger-
  normen noch nicht fair verglichen.

- Gauß-Hilfstypen eindeutig benannt: `FactorSieve` → `GaussianFactorSieve`,
  `FaceGenerator` → `GaussianFaceGenerator`, `Brick.faceGenerators` →
  `Brick.gaussianFaceGenerators` (Dateien entsprechend). `PrimePower` bleibt.

- Entscheidung [VI]: Gauß als dritte öffentliche Strategie `BrickSearchAlgorithm.gaussian`
  (`--algo gaussian`, GUI „Gauß“, Profilwert `"gaussian"`). Nur `side-pairs` ohne Filter;
  sonst `BrickSearchError.unsupportedGaussianConfiguration`, in der GUI sind „Direkt“
  und Filter deaktiviert. Euklid bleibt Standard. Vergleichstests über alle
  Seitenpaar-Suchwege um Gauß erweitert; CLI bis 1000: 10 Ziegel, 1.034 Tripel wie Euklid.

- Experiment Seitenpaarzeilen nach Teilbarkeit durch 11 getrennt verworfen und
  unter `archive/seitenpaare-zwei-listen` aufbewahrt. Grundlage: Jeder
  Euler-Ziegel hat eine durch 11 teilbare Kante (Quadratreste mod 11); nicht
  teilbare Partner werden nur bei durch 11 teilbarem `high` oder `low` geprüft.
  Bis 200.000 entfielen 47,8 % der Partnerprüfungen. Release-Mediane aus je drei
  abwechselnden Läufen: 10 Mio./1 Worker 5,02 → 5,89 s, 100 Mio./100 Worker
  12,38 → 13,04 s, bei höherem Speicherbedarf. Ergebnislisten und Tripelzahlen
  identisch; die zweite Liste je Zeile kostet mehr als die eingesparten Prüfungen.

- Zielbild für eine nachvollziehbare Sammlung primitiver Tripel und Ziegel mit
  Herkunft, Prüfungen, Bereichsabdeckung und späterer Wiederaufnahme festgehalten.
  Speichertechnik und Umgang mit skalierten Daten bleiben offen.

- Brute-Force-Filter im Release-Build über `1...20.000` mit einem Worker,
  Bereichsgröße 20.000 und ausgeschalteten Add-ons verglichen: je ein Aufwärmlauf
  und drei Messungen, Median der CLI-Dauer. Direct: keine Filter 573,9 ms,
  Parität 426,7 ms, Residuen 635,3 ms, beide 486,7 ms. SidePairs: keine
  Filter 340,8 ms, Parität 317,0 ms, Residuen 361,8 ms, beide 340,4 ms.
  Alle acht vollständigen Ergebnislisten enthielten dieselben 320 Ziegel.
  Ergebnisse gelten für diese Eingabe und Messbedingungen; kein allgemeiner
  Leistungsvorteil für andere Suchbereiche abgeleitet.

- Git-Ablauf für Experimente und deren Übernahme oder Archivierung in AGENTS ergänzt.

## [0.2.3] - 2026-12-08

- Version 0.2.3 (Build 6) für den geprüften Meilenstein vorbereitet.

- Projektdokumentation, Diagramme und Codekommentare auf Aktualität geprüft;
  historische Performance-Messstände gekennzeichnet, Wurzelvorfilter im
  Hotpath ergänzt und CLI-/Profilhinweise zu Add-ons berichtigt.

- Euklid/SidePairs misst über `1...600.000` (10.655 Ziegel); Euklid/Direkt
  bestätigte die Ergebniszahl. Drei Release-Messreihen: 145,10–151,21 ms,
  relative Standardabweichung 2,1–6,5 %. Die Baseline wurde auf den Mittelwert
  der zweiten Reihe (149,197 ms) gesetzt; die übrigen Bereiche und Baselines
  bleiben erhalten. Bei 1...1.000.000 lagen die Mittelwerte bei 323–352 ms und
  die Streuung bei 2,4–6,7 %. Die kleinere Konfiguration hält den Gesamtlauf
  näher an 20 Sekunden; Schwankungen über 5 % bleiben möglich.

- Vorheriger Messstand: Euklid `1...300.000` und Brute Force
  `1...20.000`; damals verwendeten die Modi eines Algorithmus denselben Bereich.
  Drei Release-Messreihen mit je zehn Wiederholungen: Euklid/Direkt
  530,81–532,65 ms, Euklid/SidePairs 49,27–49,89 ms, Brute Force/Direkt
  549,86–551,52 ms und Brute Force/SidePairs 319,36–319,70 ms. Euklid/SidePairs
  streute innerhalb der Reihen um 5,5–9,9 %; die übrigen um höchstens 1,7 %.
  Alle Baselines aus der zweiten Messreihe aktualisiert. Die Bereiche ergaben
  jeweils 5.268 beziehungsweise 320 Ziegel; ein Testlauf dauerte unter 20 s.

- Früherer Messstand: beide Euklid-Wege über `1...100.000` und beide
  Brute-Force-Wege über `1...10.000`, jeweils mit einem Worker und
  einem Bereich. Drei Release-Messreihen mit je zehn Wiederholungen: Euklid
  direkt 128,69–130,44 ms, SidePairs 11,06–11,51 ms; jeweils 1.714 Ziegel.
  Euklid-Baselines aus der dritten Messreihe aktualisiert (129,796 / 11,487 ms);
  Brute-Force-Baselines unverändert. SidePairs streute innerhalb der drei
  Messreihen um 6,5–7,4 % (relative Standardabweichung).

- Performance-Baseline untersucht: lokale Baseline-Datei vom 07.12.2026,
  ohne zugeordneten Quellstand. Ein Release-Testlauf am 08.12. über 1...10.000
  zeigte gegenüber der Baseline Euklid/Direkt 7,50 statt 7,41 ms,
  Euklid/SidePairs 0,970 statt 0,923 ms, Brute Force/Direkt 133,15 statt
  145,62 ms und Brute Force/SidePairs 79,84 statt 104,05 ms (Mittelwerte aus
  je zehn Messungen). Ursache der Euklid-Abweichung nicht nachgewiesen;
  insbesondere bei kurzen Läufen sind Messschwankungen relevant.

- Performance-Tests besitzen je einen eigenen Messaufruf, damit Xcode die
  Ergebnisse den vier Suchwegen direkt im Editor zuordnen kann.

- `Side` in eine eigene Datei verschoben; die mathematischen Typaliasnamen
  bleiben gemeinsam in `MathTypes.swift`.

- Zahlenvertrag für Suchkanten, Quadratsummen und Euklid-Zwischenwerte in
  CoreGlobal dokumentiert; der Core setzt mindestens 64 Bit breite Ints voraus.

- Ganzzahlige Double-Wurzel bis einschließlich 2^53 als Vorfilter vor der
  exakten Quadratprüfung. Release-Vergleich bis 10 Mio. mit einem Worker:
  Median aus je drei Läufen 4,79 s vorher und 4,49 s danach; alle 180.953
  Ziegel stimmen überein. Kurze XCTest-Messungen für Brute Force/SidePairs
  zeigten 96,5 ms vorher und 79,9 ms danach (je Median aus drei Messreihen).

- Binären ggT experimentell mit dem euklidischen Algorithmus verglichen und
  verworfen: Profil bis 10 Mio. mit einem Worker, je drei Release-Läufe,
  Median der Core-Laufzeit 4,73 s vorher und 4,80 s mit binärem ggT. Alle
  180.953 Ziegel stimmen überein; kein Laufzeitvorteil nachgewiesen.

- Exakte Bool-Quadratprüfung ohne abschließende Int-Umwandlung experimentell
  mit der bisherigen Wurzelprüfung verglichen und verworfen: je drei Release-
  Messungen mit zehn Wiederholungen über 1...10.000 zeigten keinen eindeutigen
  Laufzeitvorteil; die vier Suchwege lieferten jeweils 151 Ziegel.

- Reservierungsgröße pro SidePair-Zeile als ganzzahliges Add-on für Core,
  Profil, GUI und CLI einstellbar; ältere Profile verwenden 4.

- Performance-Messungen warten über eine XCTest-Expectation auf den Suchlauf;
  der ausführende Task erhält explizit die Priorität `userInitiated`.

- Separates Release-Schema für XCTest-Laufzeitmessungen aller vier Suchwege;
  je zehn Messungen ohne Add-ons und Code Coverage.

- Alle vier Suchwege für begrenzte und schmale Bereiche bis 100.002 verglichen;
  für `100...1000` sind die sieben Ziegel zusätzlich fest vorgegeben.
- Euklid/Direkt verwendet dieselbe mathematisch begrenzte m-Grenze wie SidePairs.
  Release-Vergleich bis 100.000 mit 100 Workern, Bereichsgröße 10.000 und
  Fortschritt: Median aus drei Läufen 28,10 s vorher und 0,072 s danach.
  Alle 1.714 Ziegel stimmen mit dem bisherigen Stand und einer unabhängigen
  Brute-Force-Direktsuche überein; deren einzelner Vergleichslauf dauerte 3,81 s.

- Abbruchprüfungen im Core direkt auf `Task.checkCancellation()` umgestellt;
  die bisherigen Prüfintervalle bleiben erhalten. Ein Add-on wurde verworfen:
  Bei 100 Mio., 100 Workern,
  Fortschritt und Tripelzahl an lagen die Mediane aus je drei Release-Läufen
  bei 14,51 s mit und 15,05 s ohne Abbruchprüfung; vollständige Ziegellisten
  und Tripelzahlen stimmen. Kein Laufzeitvorteil nachgewiesen.
  Die vereinfachte direkte Prüfung erreichte im Anschluss einen Median von
  14,59 s; die vollständigen Ergebnislisten blieben gleich.
- Offene Vorhaben in ProjectNotes unter „Nächstes“ zusammengeführt und an den
  aktuellen Stand von Fortschritt, Filtern und Ergebnisdarstellung angepasst.

- Abbruchprüfungen beim Euklid-Skalieren auf jedes 1.024. Paar und bei der
  Seitenpaarzählung auf jede 4.096. Zeile reduziert; Fortschrittsmeldungen bleiben
  bei jedem 256. Paar. Release-Vergleich bis 100 Mio., 100 Worker, Fortschritt
  und Tripelzahl an: Median aus drei Läufen 13,74 s vorher und 14,24 s danach;
  vollständige Ziegellisten und Tripelzahlen stimmen. Kein Vorteil nachgewiesen.

- Abbruchprüfungen in Seitenpaarzählung und direkter Euklid-Suche gebündelt.
  Release-Vergleich bis 100 Mio., 100 Worker, Fortschritt und Tripelzählung an:
  Mediane aus drei Läufen 14,06 s vorher und 13,74 s danach; vollständige
  Ziegellisten und Tripelzahlen stimmen überein. CLI-Ctrl-C-Stichproben in
  Euklid-Vorbereitung, Euklid-Suche und Brute-Force-SidePairs beendeten den
  Prozess mit Status 130 innerhalb von 26 ms; keine allgemeine Zeitgarantie.

- Core-Add-ons bündeln optionalen Fortschritt und Tripelzählung; der Hauptschalter
  deaktiviert beide. Profil, GUI und CLI erhalten entsprechende Einstellungen;
  bestehende Profile behalten ihr Verhalten. Der Core startet ohne Add-ons.
- Tripelzählung bei 100 Mio., 100 Workern und eingeschaltetem Fortschritt im
  Release verglichen: Median aus je drei Läufen 13,94 s mit und 14,06 s ohne
  Zählung; vollständige Ziegellisten stimmen überein. Kein Vorteil nachgewiesen.
- Core gibt Ziegel pro Bereich ohne Sortiergarantie zurück; CLI und GUI sortieren
  ihre Ansichten. Release-Vergleich bis 100 Mio. mit Fortschritt und 100 Workern:
  Mediane aus drei Läufen 13,55 s vorher und 13,99 s danach; vollständige
  Ergebnislisten und Tripelzahlen stimmen überein. Kein Laufzeitvorteil nachgewiesen.

- Fortschrittserfassung im Profil und in der GUI einstellbar; CLI-Option
  `--progress on|off` kann auch die Einstellung eines Profils überschreiben.
- GUI fasst Fortschritt und Zeit der Suchphase in einer Zeile zusammen; die CLI
  gibt für jeden Statusstand die aktive Phase in einer eigenen Zeile aus.
- GUI aktualisiert ihren Status über den Main-Runloop und liest Fortschrittsstände
  ohne Wartezeit auf die Core-Sperre, auch bei vielen rechenintensiven Workern.
- Vorbereitung und Bereichssuche zeigen ihre Dauer und ihren Anteil an der
  globalen Core-Laufzeit in CLI und GUI; die Vorbereitung wird näher benannt.
- Core-Suchwege erzeugen ohne Fortschrittsobjekt keine Fortschritts-Callbacks;
  CLI und GUI erfassen den Fortschritt weiterhin wie bisher.

- Swift-DocC-Kommentare an Filtervertrag, Abbruch, Fortschritt und aktuelle
  Suchwege angepasst; mathematische Voraussetzungen ergänzt.

- Hotpath-Diagramm, Glossar und README an aktuelle Quadratprüfung und Filter
  angepasst; Brick-Tests verwenden gültige Ziegel statt ungültiger Testwerte.

- Redundante Euklid-Filter entfernt; Euklid akzeptiert derzeit nur `none`.
  Paritäts- und Residuenfilter bleiben für Brute Force verfügbar.

- Paritätsvorfilter für die dritte Fläche untersucht: Bis 100 Mio. sind
  743.277.713 von 5.512.440.813 Partnerpaaren beidseitig ungerade (13,48 %).
  Vorfilter verworfen: Release-Mediane 10 Mio./1 Worker 5,14 → 5,26 s,
  100 Mio./100 Worker 13,86 → 14,14 s; je drei Läufe mit gleichen Ergebnissen.

- 100-Millionen-Profil: 5.512.440.813 Prüfungen der dritten Fläche, davon
  1.815.841 Treffer und 5.510.624.972 Nichttreffer; aus Partnerlisten gezählt.
  Die temporäre Messausgabe wurde entfernt.

- Zwei statt vier reservierte Partnerplätze erprobt und zurückgenommen:
  Release-Mediane aus je drei Läufen 10 Mio./1 Worker 5,14 → 5,46 s und
  100 Mio./100 Worker 13,86 → 14,16 s; Ergebniszahlen blieben gleich.

- Partnerlisten-Verteilung für Euklid/SidePairs bis 100 Mio. untersucht:
  54.319.675 belegte Zeilen, davon 39.836.892 mit höchstens vier Partnern;
  Maximum 1.032 Partner bei a = 98.017.920. Temporäre Messausgabe entfernt.

- Core-Fortschrittserfassung mit und ohne Progress-Objekt verglichen: Mediane
  aus je drei Release-Läufen bei 10 Mio./1 Worker 5,13 s zu 5,10 s und bei
  100 Mio./100 Worker 13,91 s zu 12,53 s. Ausgabe und Ergebnisse unverändert;
  Fortschritts-Callbacks bleiben auch ohne Objekt teilweise bestehen.

- Laufendes Mitzählen der Seitenpaare erprobt und zurückgenommen: Median bei
  10 Mio./1 Worker 5,14 → 4,76 s, bei 100 Mio./100 Worker 13,86 → 14,26 s;
  je drei Release-Läufe, identische Ergebnislisten und Tripelzahlen.

- Euklid-Skalierung überspringt primitive Paare oberhalb des Bereichs vor den
  Faktorgrenzen. Release-Mediane aus je drei Läufen: 10 Mio./1 Worker
  5,18 → 5,14 s und 100 Mio./100 Worker 14,40 → 13,86 s; vollständige
  Ergebnislisten und Tripelzahlen stimmen überein.

- Nach erneuter Profilaufnahme Wiederverwendung des Kantenquadrats erprobt und
  wegen kleinem, schwankendem Vorteil zurückgenommen: Release-Mediane aus je
  drei Läufen 10 Mio./1 Worker 5,18 → 5,13 s, 100 Mio./100 Worker 14,40 →
  14,09 s. Ergebnislisten und Tripelzahlen waren identisch.

- Exakte Quadratprüfung verwendet eine gerundete Wurzelschätzung und prüft
  deren Quadrat mit Überlauferkennung; die allgemeine Integer-Wurzel bleibt.
  Release-Mediane aus je drei Läufen: 10 Mio./1 Worker 5,70 → 5,18 s;
  100 Mio./100 Worker 15,90 → 14,40 s. Ergebnislisten und Tripelzahlen stimmen.

- Archivierte Brute-Force-Releaseprofile mit aktuellem Stand wiederholt:
  SidePairs bis 2.000 etwa 0,0236 s und 8,96 MiB, direkt bis 1.000 etwa
  0,0161 s und 8,88 MiB (je zwei Reihen à sechs Messläufe nach Aufwärmen).
  Vollständige Ergebnislisten und Counts waren innerhalb der Wiederholung gleich.

- Experiment eines modulo-16-Vorfilters vor der Quadratwurzel verworfen:
  Release-Mediane aus je drei Läufen 10 Mio./1 Worker 5,70 → 5,98 s und
  100 Mio./100 Worker 15,90 → 15,73 s; kein belastbarer Gesamtvorteil.
  Vollständige Ergebnislisten und Tripelzahlen stimmten überein.

- Time-Profiler-Bestandsaufnahme des Array-Stands mit dem Ein-Worker-Profil:
  Quadratwurzel und Double-Konvertierung gehören zu den häufigen CPU-Stellen;
  der Logging-Datenstrom meldete einen Fehler, der CPU-Aufrufbaum war lesbar.

- Belegte Seitenpaarzeilen reservieren zunächst Platz für vier Partner.
  Release-Mediane aus je drei Läufen: 10 Mio./1 Worker 5,99 → 5,70 s;
  100 Mio./100 Worker 16,10 → 15,90 s. Ergebnislisten blieben identisch.

- Seitenpaare bereichslokal als Array statt Dictionary verwaltet. Release-Vergleich
  (je drei Läufe): 10 Mio./1 Worker Median 8,52 → 5,99 s; 100 Mio./100 Worker
  19,65 → 16,10 s. Vollständige Ziegellisten und Tripelzahlen stimmen überein;
  der maximale Prozessspeicher lag bei 100 Mio. zwischen 1,42 und 1,69 GB.

- Hotpath-Experiment: Wiederverwendung des Kantenquadrats im SidePairCollector
  zeigte beim 100-Millionen-Releaseprofil keinen Vorteil (Median 19,38 s vorher,
  19,82 s danach); die Änderung wurde zurückgenommen. Ergebniszahlen stimmten.

## [0.2.2] - 2026-12-06

- Version aller Targets auf `0.2.2` und Buildnummer auf `5` gesetzt.

- Core-Coverage in Debug wieder über das Testschema steuerbar; Release bleibt
  für unverfälschte Laufzeitmessungen ohne Coverage-Instrumentierung.

- CLI-Debug-Schema um Coverage-Tests und ein eigenes Suchprofil ergänzt.

- Core- und Hotpath-Diagramme an die aktuelle Suchstruktur angepasst.

- GUI und CLI verwenden ein gemeinsames Profil und eine geprüfte Konfiguration
  pro Lauf; Profile unterstützen eine optionale mehrzeilige Notiz.

- Namen für Flächendiagonalen und exakte Quadratwurzeln im Core und in der
  Darstellung vereinheitlicht; Tripel behalten den Begriff Hypotenuse.

- Öffentliche Brick-Initialisierung prüft alle Flächen; `triplets` liefert
  die drei Flächentripel, die Suche übernimmt bereits geprüfte Kanten intern.

- `Brick` stellt das im Suchbereich exakte Decimal-Volumen bereit; die GUI nutzt es.

- Öffentliches geprüftes `Triplet` und berechnete Flächentripel an `Brick` ergänzt.

- Gemeinsame Paarverwaltung passend zu ihrer Aufgabe `SidePairCollector` genannt.

- Seitenpaarsuche nach Euklid und Brute Force aufgeteilt; alle vier Suchwege
  sind nach Algorithmus und Modus benannt und nutzen gemeinsame Paarverwaltung.

- Suchverfahren einheitlich in nicht instanziierbaren Enum-Namensräumen
  zusammengefasst; Suchverhalten und öffentliche Schnittstelle bleiben gleich.

- Ungenutzte öffentliche Eigenschaft `Brick.volume` und den nur in Tests
  verwendeten Sequence-Zugriff des Euklid-Generators entfernt; die GUI zeigt
  das Volumen weiterhin über ihre `Decimal`-Berechnung.

- Seitenpaarsuche gibt die benötigte Anzahl statt ihrer internen Tabelle zurück;
  die Zählung und ihre Abbruchprüfung bleiben erhalten.

- Filteroptionen und ihre internen Prüfungen in `BrickSearchFilters.swift`
  zusammengeführt; Filterverhalten und öffentliche Schnittstelle bleiben gleich.

- API-Datei für Batch und Fortschritt passend benannt und `CoreGlobal` in eine
  eigene Datei verschoben; Schnittstellen und Suchverhalten bleiben gleich.

- Bereichsdatei `RangeResults.swift` entsprechend ihrer Aufgabe in
  `RangeExecutor.swift` umbenannt; die Target-Zugehörigkeit bleibt erhalten.

- Ungenutzten öffentlichen Gesamtsucheinstieg `EulerCore.search` und sein
  Ergebnis `BrickSearchResult` entfernt; `batches` ist der gemeinsame Sucheinstieg.

- Bereichs- und Workersteuerung aus `EulerCore` in den internen
  `RangeExecutor` ausgelagert; die Batch-Schnittstelle bleibt unverändert.

- `EulerCore.search` sammelt die Ergebnisse von `batches`; die separate
  gruppenweise Bereichsausführung entfällt. Fertige Bereiche werden laufend
  ausgegeben und neue Arbeit wird bis zur Workergrenze nachgeschoben.

- Seitenpaarsuche in Skalierung, direkte Paarerzeugung und gemeinsame
  Ziegelprüfung gegliedert; Suchverhalten und Fortschritt bleiben erhalten.

- Interne Kantengrenze und Suchvertrag in `CoreGlobal` zusammengeführt;
  nachgewiesene Voraussetzungen von Generator und Kathetenpaar werden im
  Debug-Build mit `assert` geprüft. Die öffentliche Validierung bleibt erhalten.

- SidePairs prüft die dritte Fläche beim Eintragen jedes Seitenpaars; die separate
  `scanC`-Phase entfällt. GUI und CLI zeigen einen gemeinsamen Suchfortschritt.

- Aktuelle Mermaid-Diagramme für Core-Struktur und Bereichsausführung ergänzt;
  sie unterscheiden Gesamtsuche und laufende Bereichsergebnisse.

- Ausschließlich für Tests verwendete Mathematik- und Suchhelfer sowie den
  ungenutzten Euklid-Bereichsmodus entfernt; Grenz- und Suchtests prüfen die
  tatsächlich verwendeten Berechnungen. Eine exakte Raumdiagonalenprüfung kann
  bei Bedarf erneut ergänzt werden.

- `Side` beschreibt auch ungeprüfte Euklid-Zwischenwerte; `scanC` verwendet
  für zwei Suchkanten die gemeinsame Flächendiagonalenprüfung auf `Side`.

- `Side.square` wird bei Zugriff berechnet statt als zusätzlicher Wert gespeichert.

- Interner Typ `Side` wurde zunächst mit gespeichertem Quadrat erprobt; alle Suchwege
  verwenden ihn, einschließlich Seitentabellen und Euklid-Graph. 142 Tests und
  Ergebnisvergleiche aller vier Suchwege bestanden. Release-Vergleich: bei
  Euklid/SidePairs bis 1.000.000 Median 0,381 s → 0,474 s und maximaler
  Prozessspeicher 22,69 → 27,88 MiB; die Messung ist lokal archiviert.

- MathCore-Zwischenrechnungen und Diagonalenbereiche für die gültige 64-Bit-Suche
  untersucht und einen Grenztest für große Euklid-Parameter ergänzt. Mikromessung
  und vollständige Release-Suchläufe mit dem früheren Stand dokumentiert;
  vollständige Ziegellisten und Counts waren identisch.

- Kanten in CLI, GUI, Profil und Tests gezielt als `Edge` bezeichnet; Indizes und
  Zähler bleiben `Int`. Die 64-Bit-Voraussetzung des aktuellen Suchbereichs ist dokumentiert.

- Erledigte MathCore-Vorgaben aus den Projektnotizen entfernt; offene Überlauf-
  und Performanceprüfungen bleiben als nächste Aufgaben erhalten.

- Core-Schnittstellen und Suchbereiche benennen Kanten mit dem öffentlichen Alias
  `Edge`; Flächenquadrate verwenden intern `SquareSum`. Zähler bleiben `Int`.

- Interne Typaliases `Edge` und `SquareSum` in `MathTypes.swift` versuchsweise an
  Kathetenpaaren und Diagonalenhelfern eingeführt; sie ändern weder Wertebereiche
  noch Validierung.

- `LegPair` prüft positive Katheten bei der Erzeugung statt beim Zugriff auf die Quadratsumme.

- Flächenquadratsummen auf UInt64 umgestellt und die validierte Kantengrenze
  auf 3.037.000.499 erweitert; exakte interne Raumdiagonalenprüfung mit UInt128.
  Grenztests und bestehende Suchvergleiche angepasst; GUI-Diagonalen bleiben Näherungen.

- Filtervalidierung nennt die zulässigen Optionen `parity` und `residues` direkt.

- Euklid/Direkt speichert Kathetenpaare im Tripelgraphen nur von der größeren
  zur kleineren Kathete; die Suche benötigt keine Rückwärtseinträge.

- GUI behält die Vorbereitung und den letzten Phasenstand auch nach Abschluss
  oder Abbruch sichtbar; die Bezeichnungen gehören zum ausgeführten Suchlauf.

- GUI und CLI zeigen gemeinsame Arbeitsstände für Vorbereitung, Seitenpaarerzeugung
  beziehungsweise Skalierung, `scanC` und direkte Suche sowie abgeschlossene Bereiche.
  Die Phasenprozente gewichten Bereiche gleich und sind keine Zeitprognose.

- Abbruchprüfungen in inneren Suchschleifen vereinfacht; die äußeren Schleifen
  prüfen weiterhin kooperativ auf Abbruch.

- `scanC` prüft den Task-Abbruch einmal je größter Kante; die inneren
  Kombinationsschleifen bleiben dadurch einfacher.

- CLI liest Zahleneingaben mit `Int(_:format:)` und dem regionalen
  Foundation-Zahlenformat; der eigene Zahlenparser entfällt. Foundation kann
  dabei einen gültigen Zahlenanfang übernehmen (beispielsweise `1x` als 1).

- `InputNumber` entfernt; die CLI formatiert Zahlen direkt mit Foundation und
  prüft ihre regional gruppierten Eingaben in der Argumentverarbeitung.

- GUI-Zahlenfelder direkt an `Int`-Werte gebunden; SwiftUI übernimmt die regionale
  Formatierung und Umwandlung. Die fachliche Profilvalidierung bleibt erhalten.

- GUI-Fortschritt bleibt nach Abschluss oder Abbruch sichtbar; ein Suchlauf mit
  nur einem Bereich zeigt seinen ersten Prozentwert erst bei dessen Abschluss.

- GUI zeigt Vorbereitung beziehungsweise ersten laufenden Bereich ausdrücklich und
  wechselt nach dem ersten abgeschlossenen Bereich zu Prozent und empfangener Ziegelzahl.

## [0.2.1] - 2026-11-29

### Changed

- Version aller Targets auf `0.2.1` und Buildnummer auf `4` gesetzt.
- GUI bereitet gebündelte Live-Ergebnisse im Hintergrund für die Tabelle auf;
  Fortschrittsanzeige und Bedienung werden dadurch weniger durch Sortieren blockiert.

### Fixed

- Unnötiges `try` im Abbruchtest entfernt und Strip-Warnung beim Kopieren des
  signierten Core-Frameworks behoben.
- Code-Coverage-Instrumentierung im Core-Target deaktiviert, damit der Release-Core
  beim App-Build ohne die gemessenen zusätzlichen Profilzähler gebaut wird.
- Archivierte C-Referenzdatei aus dem CLI-Build ausgeschlossen; sie erzeugte
  nach der Archivverschiebung einen doppelten Programmeinstieg.

### Removed

- Alte Xcode-Sicherungsdateien und überholte CLI-/GUI-Schemes entfernt.
- Historische Chat-Protokolle, Recherchen und Plist aus `docs/` ins lokale,
  nicht versionierte Archiv `misc/Archiv/docs/` verschoben; Git-Historie bleibt erhalten.

## [0.2.0] - 2026-11-28

### Changed

- Version aller Targets auf `0.2.0` und Buildnummer auf `3` gesetzt.
- `scanC` verzichtet auf die nicht benötigte Sortierung der Partnerseiten;
  ein Test prüft die Unabhängigkeit von deren Reihenfolge. Je zehn abwechselnde
  optimierte CLI-Benchmarkläufe bis 10.000.000: Median 0,787 s ohne und 0,857 s
  mit Sortierung; vollständige Ziegellisten und Seitenpaarzahlen identisch.
- CLI-Profile auf Golden, Parallel, Benchmark und Compare reduziert; CLI-Schemes
  und Formatprüfung auf die vier Profile umgestellt.

### Added

- GUI zeigt die Build-Konfiguration Debug oder Release neben dem App-Titel an.
- Gemeinsames Scheme `EulerZiegelApp (Release)` für App-Läufe mit optimierter
  Release-Konfiguration ergänzt; Tests bleiben auf Debug konfiguriert.

- CLI zeigt während der Suche nur Fortschritt und Anzahl; gefundene Ziegel folgen
  in der Abschlussliste. Fortschrittszeilen verwenden keine ANSI-Löschsequenzen.
- CLI zeigt Profil und Sucheinstellungen vor Suchbeginn und erneut beim Abschluss.
- CLI verwendet die öffentliche Bereichsfolge: Ziegel erscheinen live auf stdout,
  Fortschritt und Laufzeit auf stderr. Ctrl-C gibt ein sortiertes, als unvollständig
  markiertes Teilergebnis aus und liefert Exitcode 130; Abschlussliste bleibt sortiert.
  CLI-Build und 132 Coretests bestanden; alle vier Suchwege mit 1/3 Workern,
  Umleitung, Terminalausgabe und Ctrl-C vor und nach einem Teilergebnis geprüft.
- Öffentliche Bereichsfolge `EulerCore.batches` liefert Ergebnisse und Counts
  parallel abgeschlossener Bereiche unmittelbar; `search` bleibt kompatibel.
- GUI zeigt Ziegel, Bereichsfortschritt und monotone Laufzeit während der Suche.
  Stop erhält Teilergebnisse und kennzeichnet sie als unvollständig.
- Core-Testlauf: alle 132 Fälle bestanden, einschließlich Ergebnis-/Countvergleich,
  sofortiger Ausgabe eines schnellen Workers und GUI-Abbruch mit Teilergebnis.

- GUI-Eingabefelder für Workerzahl und Bereichsgröße ergänzt; Profilvalidierung
  prüft positive ganze Zahlen. Laden, Speichern und Scan übernehmen die Eingaben.
- Gestraffte Tests validiert: Core mit Testtarget gebaut, alle 129 Fälle bestanden,
  einschließlich Worker-Barriere und Abbruch beider direkten Bereichsfunktionen.
  GUI-Profilübernahme und ungültige Eingaben ebenfalls geprüft.

- GUI-Ansichtsfilter für primitive Ziegel mit sichtbarer und gesamter Anzahl;
  öffentliche Eigenschaft `Brick.isPrimitive` nutzt den gemeinsamen ggT.
  Suche, Profile und vollständige Ergebnisse bleiben unverändert.
- Tabellenzeilenauswahl mit Ziegeldetails: Kanten, Primitivität, Form,
  im Suchbereich exaktes Decimal-Volumen und optionale angenäherte Diagonalen.
  Filterwechsel entfernt unsichtbare Auswahl, neue Suche leert Ergebnis/Details.
- Core-/App-Builds und alle 143 Tests bestanden, darunter Filter-/Auswahlwechsel,
  Ergebniserhalt und Detailarithmetik an der Kantenobergrenze. Keine großen Läufe.
  Manuelle Mac-Prüfung bleibt offen (Interaktionswerkzeug unterstützt macOS nicht;
  Preview durch `-O` blockiert). Prüflauf in ProjectNotes festgehalten.

- Eindeutige Algorithmusauswahl über `BrickSearchAlgorithm`: ursprüngliches
  Euklid-Verfahren, direkte Brute Force mit Odd-Stride und SidePair mit
  MN-/Brute-Force-Generator sowie Paritäts-/Residuenfilter. Referenzen erlauben
  einen Worker und prüfen Task-Abbruch kooperativ; SidePair bleibt parallel.
- CLI-Argumente `--generator`, `--filters`, `--workers`, `--range-size` samt
  Kombinationsprüfung und Ausgabe der Ausführungseinstellungen. GUI bietet
  dieselbe Algorithmus-/Generator-/Filterauswahl.
- Profilversion 2: Version-1-Profile werden beim Laden auf ihre bisherige
  Seitenpaar-Ausführung migriert; Grenzen und Parallelisierung bleiben erhalten.
  Bestehende Async-Strategie-API bleibt als Kompatibilitätsweg verfügbar.
- Validierung: alle 122 Tests und Core-/CLI-/App-Build erfolgreich. Neue
  Algorithmusauswahl in der GUI noch nicht interaktiv geprüft.
- Kleine CLI-Vergleiche: alle Verfahren liefern dieselben 10 Ziegel bis 1000;
  Euklid und SidePair zählen 1034 Tripel. Profillauf identisch; ungültige
  Kombinationen liefern Exitcode 2. Keine großen Benchmarks.


- Profilparallelisierung aus [VI]-Commit `0be48c4` vervollständigt: fehlende
  `workers`/`rangeSize` erhalten 1/100.000, explizit ungültige Werte werden
  validiert. GUI erhält die Werte beim Laden/Speichern und nutzt sie für
  Suchläufe. CLI und GUI teilen die Konfigurationsübersetzung.
- Alle 96 Tests und Core-/CLI-Build erfolgreich; neue Tests für Altprofile,
  ungültige Werte, Dateirundlauf und GUI-Weitergabe der Parallelisierung.


- GUI-Ergebnistabelle mit Kanten a/b/c, numerisch über Spaltenköpfe sortierbar.
  Zeilenidentität beruht auf den Kanten; Ergebnisanzahl folgt der Tabelle.
  Neue Läufe leeren die Tabelle und behalten die Sortierung bei.
- App-Build und alle 94 Tests erfolgreich: Ergebnisvergleich bis 1000,
  Sortierung aller Kanten in beide Richtungen, neue und leere Suchläufe.
  Spalteninteraktion noch nicht manuell geprüft.


- GUI auf asynchrone serielle Core-Suche umgestellt. Stop reicht Task-Abbruch
  an die Berechnung weiter; Laufkennungen schützen sofortige Neustarts vor
  verspäteten Ergebnissen und Fehlern. Obergrenze wird vor Suchstart geprüft.
- Sechs GUI-Testfälle für beide Verfahren, Abbruchweitergabe, Neustart,
  verspätete Ergebnisse/Fehler und ungültige Obergrenze. Alle 93 Tests sowie
  Core- und App-Build am 22.11.2026 erfolgreich; keine interaktive UI-Prüfung.


- Geprüfte Seitenpaarsuche aus Experiment-Commit `ac80aa4` als interne
  Framework-Implementierung unter CoreImpl übernommen, inklusive aller
  16 Package-Tests. EulerCore benötigt im Quelltext keinen MathCore-Import
  mehr. Externe Package- und Produktzuordnung entfernt: EulerZiegelCore
  ist eigenständig. Anschließender Xcode-Build und alle 87 Core-/Profiltests
  am 22.11.2026 erfolgreich.


- MathCore-Counts und `EulerCore.runScanWithCountsAsync`: Tripelzählung aus
  denselben Seitentabellen, ohne zweiten Suchlauf. CLI auf asynchrone serielle
  Suche umgestellt; Argumente, Profile und Ausgabe bleiben kompatibel.
  Obergrenzenfehler liefern Exitcode 2, Task-Abbruch 130. GUI unverändert.
- Validierung: 16 Package-Tests und 71 Core-/Profiltests bestanden; Xcode-Build
  und CLI-Kontrollläufe (Euklid: 192 Tripel/1 Ziegel bis 240, Brute Force:
  10 Ziegel bis 1000, Profil sowie ungültige Obergrenze) erfolgreich.


- Asynchrone MathCore-Anbindung über `EulerCore.runScanAsync` mit optionaler
  `BrickScanParallelConfiguration`, eigener Fehler-API und aus MathCore
  abgeleiteter `maximumEdge`. Bestehende synchrone Suche, Counts, CLI und GUI
  bleiben unverändert.
- Validierung am 22.11.2026: Xcode-Build einschließlich Tests erfolgreich;
  alle 70 Core-/Profil-Testfälle bestanden. Neue Vergleiche prüfen MN und
  beide Brute-Force-Paritätsoptionen seriell und mit 1/3 Workern gegen die
  unabhängige Referenz, außerdem ungültige Grenzen, Obergrenze und Abbruch.

- MathCore-Stand `645654d` erneut geprüft: neue maximale Kante
  2.147.483.647 und direkter Ein-Worker-Pfad berücksichtigt; alle 15
  Package-Tests am 22.11.2026 erfolgreich ausgeführt. Integrationshinweise
  zu Package-Zuordnung, Counts und großer Kantenarithmetik festgehalten.

- MathCore-Übergabeanforderungen und späteren Integrationsweg in
  `docs/ProjectNotes.md` festgehalten: gemeinsamer Suchvertrag, begrenzte
  Parallelität, Abbruch und Validierung. Package inzwischen im Experiment
  vorbereitet; Integration hier noch offen.
- Wiedereinstiegsstand zur Nutzungslimit-Pause dokumentiert: Experiment-Commit
  `b81cf59` im Quelltext geprüft, Speicherfreigabe und exakte MN-Grenze
  nachgebessert; nächste Integrationsschritte und noch ausstehende lokale
  Testbestätigung festgehalten. Keine Codeintegration vorgenommen.

- Persönliche Forschungs- und GUI-Ziele in `docs/ProjectNotes.md` festgehalten:
  primitive Ziegel, Formen und Zählfunktion mit Schranken erkunden; GUI auf
  verlässlichen Daten schrittweise entwickeln, im Rahmen der eigenen Hardware.
- Separates m/n-Experiment und Voraussetzung einer möglichen Core-Übernahme
  in den Projektaufgaben vermerkt.

### Changed

- GUI-Ergebnistabelle zeigt höchstens 1.000 Zeilen je Seite; Navigation erreicht
  das gesamte Ergebnis. Sortierung und Primitivfilter wirken weiterhin global.
  Seitenwechsel hebt die Auswahl auf. Release-App-Build und 138 Tests bestanden.
  Praktischer GUI-Kontrolllauf von [VI]: 1...10.000.000, Euklid/SidePairs,
  100 Worker, Bereichsgröße 100.000; 180.953 Ziegel in angezeigten 4 Sekunden.
- Time-Profiler-Aufzeichnung des GUI-Laufs bis 10.000.000 zeigt neben Spitzen
  von 980 % CPU rund 48 s CPU-Zeit auf dem Hauptthread, darunter SwiftUI-Tabellen-
  und AttributeGraph-Verarbeitung. Instruments meldete zusätzlich einen Fehler
  im Logging-Datenstrom; die CPU-Samples waren auswertbar.


- Laufzeit, Fortschritt und Ergebniszähler in eigenen SwiftUI-Ansichtsbereich
  ausgelagert, damit deren Änderungen nicht die gesamte Suchansicht aktualisieren.
  Release-App-Build und 137 Tests erfolgreich; Auswirkung auf reale GUI-Laufzeit
  noch nicht gemessen.

- GUI bündelt schnell eintreffende Bereichsergebnisse und sortiert die Tabelle
  höchstens etwa alle 300 ms sowie bei Abschluss/Stop; gepufferte Ergebnisse
  bleiben beim Stop erhalten. Release-App gebaut, alle 137 Tests bestanden.
- Isolierter Release-Modellvergleich ohne SwiftUI/Observation, Euklid/SidePairs,
  1...1.000.000, 100 Worker und Bereiche à 10.000: drei Läufe vor Bündelung
  1,58–1,63 s, danach 0,22–0,26 s; jeweils 17.873 Ziegel. Das Modell mit dem
  Profil 1...10.000.000/100 Worker/100.000 lieferte 180.953 Ziegel in 3,01 s.
  Die tatsächliche GUI-Laufzeit und Tabellenaktualisierung bleiben zu prüfen.


- App-Release übernimmt wie die CLI die Swift-Optimierung `-O`; die explizite
  Ausnahme `-Onone` entfällt nur für Release. Release-App-Build und alle 136
  Coretests erfolgreich. Ein GUI-Laufzeitvergleich steht noch aus.

- GUI und CLI unterstützen regionale Tausendergruppierung bei Zahleneingaben und
  Ausgaben; falsch gruppierte Eingaben werden abgelehnt. GUI-Felder formatieren
  gültige Eingaben nach der Bearbeitung, JSON-Profile bleiben numerisch.
  Release-App und CLI gebaut; alle 136 Tests und CLI-Rundlauf erfolgreich.


- Doppelt eingefügten, unvollständigen Testblock entfernt; App-Build und alle
  134 Coretests erneut erfolgreich.

- Interne Euklid-Erzeugung auf gemeinsames kanonisches `LegPair` umgestellt;
  Hypotenuse und separater `Pair`-Typ entfallen. Ergebnisse und Tripelcounts bleiben
  unverändert. Core, CLI und App gebaut; alle 134 Tests bestanden, einschließlich
  unabhängiger Paaraufzählung und beider Kathetenbereichsverträge.


- Tests gestrafft: 63 statt 75 Testdeklarationen. Wiederholte Ergebnis-/Count-
  und CLI-/Profilvergleiche gebündelt; Grenzfälle in gemeinsame Matrix übernommen.
  CLI-Tests nach ProfileTests, GUI-Wechseltest nach ScanLifecycleTests und
  Primitivitätstest nach CoreTests verschoben. Redundanten GUI-Pollingtest entfernt.
- Workerüberlappung über Startbarriere statt 30-ms-Wartezeit geprüft; direkter
  Abbruchtest löst Task-Abbruch in der laufenden Bereichsfunktion gezielt aus
  statt Arbeitsbeginn nach 10 ms anzunehmen. Öffentliche Vorab-Abbruchprüfung
  und aktive Bereichsabbruchtests bleiben separat erhalten.
- Nur Quelltext/Diff geprüft. Build und Tests auf ausdrücklichen Wunsch von [VI]
  verschoben; ausstehende Validierung in ProjectNotes festgehalten.

- Core nach `Sources/Core/API`, `Search` und `Math` gegliedert; Xcode-Verweise
  über die IDE nachgeführt. AGENTS beschreibt zusätzlich Zuständigkeiten von
  CLI, GUI und gemeinsamer Configuration; diese bleiben außerhalb des Core.
- Suchauswahl und Ergebnissammlung nach SearchDispatcher ausgelagert;
  RangeResults bleibt eine verfahrensunabhängige AsyncSequence. Gemeinsame
  SidePair-Implementierung und verzögerte einmalige Vorbereitung erhalten.
- EuclidBrickScanner/BruteForceBrickScanner in EuclidDirectSearch/
  BruteForceDirectSearch umbenannt, BrickScanResult in BrickSearchResult
  (öffentliche API-Umbenennung). Konfigurationsdatei heißt jetzt
  BrickSearchConfiguration.swift; Ergebnis erhält eigene API-Datei.
- Aufrufer und Tests nachgeführt, README/Glossar und beide Mermaid-Diagramme
  aktualisiert. Strukturvorschlag von [VI] als historische Notiz eingeordnet;
  kopiertes Diagramm-CSS entfernt, erledigte Strukturplanung aus ProjectNotes entfernt.
- Core-/CLI-/App-Builds und alle 147 Tests bestanden. Suchlogik, Filter,
  Bereichsverarbeitung und Profilformat unverändert; keine Benchmarks.

- Filterkonfiguration für alle vier Suchwege vereinheitlicht: Euklid/Direkt
  prüft skalierte Kathetenpaare vor dem Grapheneintrag auf optionale Parität
  und Modulo-16-Residuen. Ohne Filter entfallen diese mathematischen Prüfungen;
  bei korrekten Tripeln bleiben Ergebnisse und Counts mit Filtern unverändert.
- supportsFilters und Sonderregeln in CLI/GUI entfernt. Filterauswahl bleibt
  immer sichtbar und wird bei Algorithmus-/Moduswechseln erhalten. Unbekannte
  Filterbits bleiben ungültig; scanC bleibt ohne optionale Vorfilter.
- Core-/CLI-/App-Builds und alle 147 Tests bestanden: sämtliche Filterkombinationen
  aller Suchwege mit 1/3 Workern, Ergebnis-/Countvergleich, CLI-/Profilrundlauf
  und GUI-Filtererhalt geprüft. Keine Laufzeitmessung oder manuelle GUI-Prüfung.

- `direct` verarbeitet jetzt ebenfalls `workers` und `rangeSize` über den
  gemeinsamen RangeResults-Ablauf. Brute Force verteilt die äußere a-Schleife;
  Euklid bereitet den globalen Tripelgraphen einmal seriell vor und verteilt
  die Ziegelbildung nach größter Kante. Kleinere Partner bleiben global begrenzt.
- Direkte Euklid-Kombinationen werden nur als a > b > c erzeugt; Tripelcounts
  werden nach größter Kathete genau einem Bereich zugeordnet. Zentrale Sammlung
  und Sortierung aller vier Suchwege; direkte Brute Force behält Count nil.
- Veraltete Parallelitätsbeschränkung einschließlich supportsParallelism und
  unsupportedParallelism entfernt. GUI erhält Workerzahl beim Moduswechsel;
  CLI zeigt die tatsächlich verwendete Bereichsgröße auch bei direct an.
- Core-/CLI-/App-Builds und alle 145 Tests bestanden. Vergleiche mit 1/3 Workern,
  Bereichsgrößen 1/71/1000, globalen Untergrenzen, Counts, Duplikatfreiheit,
  CLI-/Profilrundlauf und kooperativem Abbruch geprüft. Keine Benchmarks.

- ProjectNotes auf Wunsch von [VI] auf Zielbild und spätere Arbeiten reduziert;
  Abschnitt „Nächste Schritte“ einschließlich manueller GUI-Prüfliste entfernt.

- Entscheidung über zusätzliche GUI-Eigenschaften und Sortierungen auf Wunsch
  von [VI] nach „Später, bei konkretem Bedarf“ verschoben.

- Abschließende Core-Bereinigung: Parallelkonfiguration als interne
  `RangeConfiguration` nach CoreImpl verlegt. Öffentliche Suchkonfiguration
  bietet `workers` und `rangeSize`; `BrickScanParallelConfiguration` und
  öffentliche `parallel`-Eigenschaft entfallen (API-Bruch in der Aufbauphase).
- Zwischenmodell `SearchResult` entfernt: Bereichssuche liefert `RangeResult`,
  Gesamtsuche direkt `BrickScanResult`. Ungenutzte Generatoroptionen `step` und
  `nStart` sowie alten `residueGate` entfernt; Tests prüfen den aktiven Modulo-16-Filter.
- Nichtwerfende Scanner-Overloads bewusst beibehalten: Swift verlangt bei einem
  standardmäßig leeren, aber werfend typisierten Callback weiterhin `try`.
  Gemeinsame MN-Erzeugung, unabhängige Referenzen und Bereichsverträge geprüft.
- Core-/CLI-/App-Builds und alle 143 Tests bestanden. Abgeschlossenen
  Richtungsabschnitt aus ProjectNotes entfernt; Architektur bleibt in README
  dokumentiert. Keine Performance-Messungen oder Änderungen an Suchprofilen.

- Erledigte Core- und GUI-Ausbauschritte aus ProjectNotes entfernt; offene
  manuelle Prüfung, Forschungsaufgaben und verbleibende Zahlengrenzen erhalten.

- CLI-Profile von [VI] nach Algorithmus, Modus und Filtern neu geordnet;
  Scheme- und Testpfade abgeglichen, JSON-Abschlusskommas entfernt. Euklid mit
  Filtern verwendet SidePairs; direkte Euklid-Profile bleiben ohne Filter.
  Suchgrenzen 5.000 (Debug) und 50.000 (Release) beibehalten.
- Profilprüfung akzeptiert fehlende optionale Felder und prüft weiterhin
  aktuelle Schlüssel sowie vollständigen Encoding-Rundlauf. Build erfolgreich;
  alle neun gespeicherten Profilfälle laut Testprotokoll bestanden
  (Xcode-Werkzeugzusammenfassung meldete irrtümlich null Tests).

- ProjectNotes vollständig auf aktuelle Richtung und offene Aufgaben reduziert:
  erledigte MathCore-Übergaben, Nutzungslimit-Pausen, alte API-/Grenzangaben und
  wiederholte Teststände entfernt. KISS-Richtung und Forschungsziele erhalten;
  GUI-Prüfung, Primitivfilter, Details und spätere Messungen klar gegliedert.
  Weiterhin relevante Grenzen bei Volumen und Ergebnisspeicher beibehalten.

- Vorgemerkte Core-/API-Bereinigung umgesetzt: SidePair nutzt den gemeinsamen
  EuclidTripletGenerator mit EuclidParameters statt eigener m/n-Schleife und
  Formelduplikaten. Enge SidePair-Parametergrenze bleibt erhalten; Ziegelbildung
  bleibt getrennt. Redundante Kathetenprüfungen im Euklid-Scanner entfernt.
- Öffentliche synchrone Fassaden, BrickSearchStrategy und isSameParity entfernt;
  Triplet.normalized entfällt. Parameter, Generator, Triplet und MathHelpers
  nach CoreImpl verschoben und internalisiert. Öffentliche Referenzläufe nutzen
  EulerCore.search mit direct; Tests rufen interne Scanner direkt auf.
  Bewusster API-Bruch innerhalb der Aufbauphase; CLI-/GUI-Aufrufe unverändert.
- Core-/CLI-/App-Builds und alle 137 Tests bestanden, einschließlich unabhängiger primitiver
  Paaraufzählung, beider Kathetenverträge, Ergebniscounts und Abbruch.

- Mathematische Helfer aus SidePairSearch nach MathHelpers zusammengeführt:
  eine robuste `integerSquareRoot` und eine exakte `isSquare` für alle Suchwege;
  doppelte `isPerfectSquare` entfernt. Ganzzahlige Korrektur in beide Richtungen
  vermeidet Überläufe auch nahe Int.max. `isSquare` aktiviert keine Filter implizit.
- Gemeinsame optionale Paritäts-/Residuenprüfungen aus SidePairSearch nach
  MathHelpers verschoben; bisheriger öffentlicher residueGate bleibt separat.
  Grenzwerttests und unabhängiger Quadratvergleich ergänzen die Ergebnisvergleiche.
  Core-Build und alle 136 Tests bestanden; keine Performance-Messungen.

- Profilversionierung und sämtliche Migrationen auf Wunsch von [VI] entfernt.
  RunProfile liest/schreibt ausschließlich das aktuelle Format; Encoding wird
  wieder automatisch abgeleitet. Defaults für optionale Felder bleiben erhalten.
- Alle sieben JSON-Profile einschließlich des von [VI] bearbeiteten Debug-Profils
  umgestellt: Suchwerte und Ausführungsart erhalten, alte Parität in filters
  übersetzt, version/strategy/parity entfernt. Dateipfade bleiben unverändert.
  Migrationstests durch Prüfung aller hinterlegten Profile ersetzt.
  Build einschließlich Testtarget und alle 135 Tests bestanden; keine großen Suchläufe.

- Paritäts-/Residuenfilter auch für Euklid/MN im SidePairs-Modus freigegeben:
  skalierte Paare werden vor dem Tabelleneintrag geprüft. CLI, GUI und Profile
  übernehmen die gemeinsame Core-Regel; Euklid direkt bleibt ohne Filter.
  Bei korrekt erzeugten MN-Paaren sind die Prüfungen redundant. Kosten wurden
  auf Wunsch von [VI] nicht bewertet; Profilversion 4 bleibt unverändert.
  Core-Build und alle 131 Tests bestanden, einschließlich Counts und MN-Grenzwert.

- Brute-Force-Filter vereinheitlicht: `BrickSearchFilters` mit `parity` und
  `residues` gilt für direkte Suche und SidePairs. Separate Paritäts-API,
  CLI-Option `--parity` und GUI-Paritätsauswahl entfernt. Neue Läufe ohne Filter;
  Paritätsfilter verwendet direkt weiterhin die bisherigen Paritätsschritte.
- Direkte Brute Force verwendet den gemeinsamen optionalen Modulo-16-Filter
  und die robuste exakte Quadratprüfung; kein stets aktiver Residuenfilter mehr.
- Profilversion 4 ohne `parity`; Version 1–3 bleiben lesbar, direkte Altprofile
  mit `odd-stride` (auch `odd-sides`) erhalten `filters: parity`. Bestehende
  SidePairs-Filter bleiben erhalten. Auch die synchrone API nimmt jetzt Filter.
- Core-/CLI-/App-Builds und alle 130 Tests erfolgreich: vier Filterkombinationen in beiden
  Modi, Grenzwerte, Abbruch und Profilmigration geprüft.

- KISS-Umstellung abgeschlossen: `BrickSearchConfiguration` bündelt Grenzen,
  Algorithmus, Modus, Parität, Filter und Parallelisierung mit gemeinsamer
  Validierung und Defaults. Primärer Async-Einstieg ist `EulerCore.search`;
  alte Async-Überladungen und Strategieadapter entfernt, Projektaufrufer migriert.
  Synchrone Referenzen bleiben verfügbar; dies ist eine Änderung der Async-API.
- CLI verwendet `--algo euclid|brute-force` und `--mode direct|side-pairs`;
  Standard Euklid/SidePairs. `--strategy` und `--generator` entfallen. GUI bietet
  separate Algorithmus-/Modusauswahl und nur die jeweils passenden Filter.
- Profilversion 3 mit `algorithm` und `mode`; Version 1 und 2 werden beim Laden
  unter Erhalt ihrer Suchbedeutung migriert. Speichern schreibt Version 3.
- Bereichsverarbeitung nach `RangeResults.swift` entkoppelt: einmalige verzögerte
  Vorbereitung, begrenzte Task-Gruppen, direkter Ein-Worker-Aufruf und Abbruch.
  Der Ablauf benötigt keine Kenntnis von MN-Parametern oder Seitentabellen.
- Redundante Experimenttypen einschließlich `EulerBrick` entfernt. SidePair
  verwendet `Brick`, gemeinsame Konfigurationstypen und ggT; zusätzliche
  Ergebnisumkopierung entfällt. Gemeinsame Sortierung über `Brick.Comparable`,
  Triplet-Eigenschaften beim Typ und reine Test-Kurzformen entfernt.
- Gebündelte Validierung: Core-/CLI-/App-Builds und alle 126 Tests bestanden.
  Ergebnisvergleich aller vier Suchwege, Filter, Profile v1/v2/v3, Abbruch und
  Bereichsparallelisierung geprüft. Keine großen Benchmarks; GUI noch nicht
  interaktiv geprüft. Verbleibende Mathematik-Prüfpunkte stehen in ProjectNotes.

- Offene Aufgaben in `docs/ProjectNotes.md` gestrafft: Wiederholungen des
  Zielbilds und bereits abgeschlossene Profilverwaltung entfernt; nächste
  GUI-Aufgabe, separates m/n-Experiment und spätere Performance-Prüfungen gegliedert.

## [0.1.1] - 2026-11-14

### Added

- Ausgabe mathematischer Formeln im Chat als LaTeX in `latex`-Codeblöcken
  in `AGENTS.md` vereinbart, um Darstellungsfehler in Xcode zu umgehen
  und die Ausdrücke unverfälscht kopierbar zu halten.

- Historische UserDefaults-Datei `docs/OldPlists/de.beifritz.EulerZiegel.plist`
  zur späteren Rekonstruktion der alten Implementierung aufbewahrt.
  Ausgelesenes Erstellungs- und Änderungsdatum: **20.09.2025, 21:35:19 Uhr
  (UTC+02:00)**; als Anhaltspunkt für die Git-Suche dokumentiert, da Git diese
  Dateizeitstempel nicht erhält. Enthält 111 primitive Euler-Ziegel und die
  gespeicherte Obergrenze 1.000.000, jedoch keine Laufzeitangabe.

- Festes Testprofil `Profiles/CoreTests/vergleich.json`; der Profiltest lädt
  es unabhängig von den veränderlichen CLI-Profilen.

- Unbestimmter Fortschrittsbalken mit „Suche läuft…“ während einer GUI-Suche;
  verschwindet bei Abschluss oder Stop. Der Core liefert noch keine Prozentwerte.
- Gemeinsame JSON-Laufprofile in `Sources/Configuration` mit Formatversion,
  Validierung, verständlichen Fehlermeldungen und Beispiel `docs/vergleich.json`.
- CLI lädt Profile über `--profile <Datei.json>`; `--all` bleibt kombinierbar,
  einzelne Suchargumente sind alternativ zum Profil verwendbar.
- GUI erlaubt Bearbeiten, Laden und Speichern von Profilen und verwendet
  deren Einstellungen beim Scan.
- Swift-Testing-Tests für Dateirundlauf, Profilvalidierung, CLI-Argumente,
  Fehlerfälle und GUI-Modell samt Suchlauf.

### Changed

- Release 0.1.1: alle vier Targets auf Marketing-Version `0.1.1` und
  Buildnummer `2` gesetzt.

- Primitive Euclid-Parameter werden zuerst auf unterschiedliche Parität geprüft;
  der ggT wird nur für verbleibende Kandidaten berechnet.

- Euclid-Ziegelsuche begrenzt Skalierungen auf
  `ceil(start / low)...floor(end / high)`, sodass beide Katheten im Bereich
  liegen. Der Tripelcount zählt diese verwendbaren Tripel. Die öffentliche
  Tripelerzeugung mit mindestens einer Kathete im Bereich bleibt unverändert.

- CLI übernimmt die Tripelanzahl aus dem Suchlauf; die zweite vollständige
  Tripelerzeugung nur für die Ausgabe entfällt. `runScanWithCounts` liefert
  Ziegel und optionale Tripelanzahl; die bestehende `runScan`-API bleibt erhalten.

- CLI und GUI teilen Konfigurationsquellen außerhalb des Core-Frameworks;
  Algorithmen und Core-API bleiben unverändert.

### Validation

- Release 0.1.1: CLI über Xcode erfolgreich gebaut; vollständige Core- und
  Profiltests über das Scheme `EulerZiegelCore` in Debug erfolgreich ausgeführt
  (einschließlich Build der GUI). Versionsfelder und Git-Diff geprüft.
- Tests benötigen die Debug-Konfiguration mit aktivierter Testbarkeit;
  der Release-Testversuch scheiterte am ohne `-enable-testing` gebauten Core.

- Skalierungsgrenzen: Xcode-Build und vollständige Core-/Profiltests erfolgreich;
  zusätzliche Tests prüfen inklusive Grenzen, leere Skalierungsintervalle,
  Hypotenusen außerhalb des Kantenbereichs und Ergebnisgleichheit mit Brute Force.

- Counts-Änderung: Release-Build und CLI-Kontrollläufe für Euclid und Brute Force
  erfolgreich; neue Counts-Tests und bestehende Core-Suchtests bestanden.
- Profiltests einschließlich `exampleProfile` nach Umstellung auf
  `Profiles/CoreTests/vergleich.json` erfolgreich gebaut und ausgeführt.

- CLI erfolgreich über Xcode gebaut; Beispielprofil liefert zehn Ziegel.
- GUI und Testtarget über `xcodebuild` gebaut und Tests erfolgreich ausgeführt.
  Der Xcode-Testaufruf lieferte zuvor keine ausgeführten Tests.
- CLI-Ende-zu-Ende-Prüfung für vollständige Ausgabe und Exitcode 2 bei Fehlern.
- GUI-Logik automatisiert getestet; Dateidialoge nicht interaktiv geprüft,
  da das verfügbare Device-Interaction-Werkzeug macOS nicht unterstützt.

## [0.1.0] - 2026-10-13

### Added

- Öffentliche API des Moduls `EulerZiegelCore` mit `Triplet`, `Brick`,
  `EuclidParameters`, `EuclidTripletGenerator`, mathematischen Hilfsfunktionen
  und `EulerCore` als Fassade.
- Zwei unabhängige Suchverfahren:
  - `EuclidBrickScanner` erzeugt und kombiniert primitive sowie skalierte Tripel.
  - `BruteForceBrickScanner` prüft kanonische Kombinationen `a > b > c`
    direkt und überlaufgeprüft.
- Gemeinsame Strategie-API über `BrickSearchStrategy` mit `.euclid` und
  `.bruteForce(parity:)`.
- Brute-Force-Paritätsstrategien `.none` als vollständige Referenz und
  `.oddStride` als ergebnisgleiche Optimierung.
- Swift-Testing-Suite für Hilfsfunktionen, Tripel, Brick-Normalisierung,
  Strategiedelegation und bekannte Euler-Ziegel.
- Minimale SwiftUI-App mit Scan/Stop sowie eine eigenständige CLI.
- CLI-Optionen für Bereich, Suchstrategie und Parität sowie Laufzeitmessung mit
  `ContinuousClock`.
- CLI zeigt standardmäßig drei Beispielziegel und mit `--all` die vollständige Ergebnisliste.
- Forschungsunterlagen zum Perfect-Cuboid-Problem einschließlich einer
  abschnittsweisen deutschen Erläuterung von Robert D. Matsons Suchbericht.

### Changed

- Projektordner von `EulerZiegelNeu` in `EulerZiegel` umbenannt und den
  Workspace auf das aktive Projekt, die Playgrounds und Forschungsunterlagen
  bereinigt; `EulerZiegelAlt` bleibt als eigenständiges historisches Projekt
  außerhalb des Workspaces erhalten.
- Einheitlicher Suchvertrag: `from...to` begrenzt bei beiden Verfahren alle
  drei Kanten.
- Core-API und öffentliche Typen mit DocC-Kommentaren dokumentiert.
- Brute-Force-Hotpath speichert Kantenquadrate pro Schleifenebene zwischen.
- Projekt auf vier klar getrennte Targets ausgerichtet:
  `EulerZiegelCore`, `EulerZiegelCoreTests`, `EulerZiegelCLI` und
  `EulerZiegelApp`.
- Drei gemeinsame Schemes eingerichtet und alle Targets auf Swift 6 mit
  vollständiger Concurrency-Prüfung vereinheitlicht.
- Build-Einstellungen direkt in Xcode sichtbar gemacht; die kurzen internen
  Pfade `Sources/Core` und `CoreTests` bleiben erhalten.
- CLI-Runtime-Suchpfad auf `@executable_path` gesetzt, sodass das Release-Binary
  das danebenliegende Core-Framework außerhalb Xcodes findet.
- Alle vier Targets verwenden einheitlich die Marketing-Version `0.1.0` und
  die Buildnummer `1`.

### Removed

- `swift-argument-parser` und die zugehörige Paketabhängigkeit.
- Alte Demo-, Export- und Combine-Logik sowie redundante Core-,
  Kompatibilitäts- und Platzhalterdateien.
- Externe `.xcconfig`-Ebene unter `Extras/Config`.
- Veraltete Targets, Schemes und Test-Host-Verknüpfungen.

### Validation

- Historisches Projekt `EulerZiegelAlt` vor der Trennung vom Workspace mit den
  Debug-Schemes für GUI, CLI und Benchmark erfolgreich gebaut.
- Core, CLI und App erfolgreich in Debug und Release gebaut; die App zusätzlich
  praktisch gestartet und bedient.
- 21 Tests bestanden.
- Euklid- und Brute-Force-Suche liefern für `1...1000` dieselben 10 Euler-Ziegel;
  `.none` und `.oddStride` sind ergebnisgleich.
- Median aus fünf Release-Läufen bei 5.000: ca. 121,8 ms für Euklid,
  38,3 ms für Odd-Stride und 48,0 ms für Brute Force ohne Paritätsoptimierung.
