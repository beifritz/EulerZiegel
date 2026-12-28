# Datenbank sichten [VI]

Befundliste für M22, Stand 28.12.2026 (App 0.45.0, Schemaversion 10). Befunde und
Empfehlungen sind Vorschläge [CA]; [VI] entscheidet je Zeile in der letzten Spalte.

**Ziel**

Klar entschieden, was in `Sources/Storage` bleibt, wegfällt oder anders geordnet wird. Storage
enthält danach nur Ablage, Laufdaten und die gemeinsamen Such- und Prüfabläufe für CLI und GUI.
Schema, Prüfabläufe und Ergebnisse ändern sich nicht. Ausrichtung [VI]: Veröffentlichung auf
GitHub ([Entwurf](GitHub.md)). Ein fremder Leser soll Aufbau und Namen verstehen. Neue
Storage-Funktionen folgen erst nach M25.

**Umfang**

- Grundlage: Code (`Sources/Storage`, rund 2.800 Zeilen in 13 Dateien, davon `SQLiteStore.swift`
  mit 1.539) und Aufrufer per Suche über `Sources/` und `Tests/`.
- Vorhandene Datenbanken: `Daten/dev.sqlite` und `Daten/paketzeiten.sqlite` mit Version 10,
  die zentrale Datenbank und `Daten/iMac14-2/dev.sqlite` mit Version 4.
- Befund: **behalten**, **raus** (entfernen oder ins Testtarget), **verschieben** oder
  **umbenennen**. Entfallende Typen, neue Dateien und Umbenennungen sind Strukturänderungen
  und brauchen die Entscheidung [VI].
- Maßstab: [Prinzipien](../Prinzipien.md), Architektur in [AGENTS.md](../../AGENTS.md#projekt--eulerziegel),
  Schema in [Ergebnisablage](../Ergebnisablage.md) und `docs/diagramme/storage/Schema.mmd`
  (beide stimmen mit Version 10 überein).
- Schritt 4 von M22 (Datenbankort der GUI) ist schon entschieden und steht hier nicht.
- Private Angaben (Pfade, Namen, Netzlaufwerk) kommen in `Sources/Storage`, den Storage-Tests,
  `docs/Ergebnisablage.md` und `docs/diagramme/storage/` nicht vor.
- Für Leser auf GitHub zählen vor allem S1 (keine leere Abstraktion), S13 (Name passt zur
  Laufart) und S17 (überschaubare Dateien). [CA]

## Typen und Dateien

| # | Ort | Typ oder Teil | Aufrufer | Befund und Empfehlung [CA] | Prinzip | Entscheidung [VI] |
| --- | --- | --- | --- | --- | --- | --- |
| S1 | SearchStore.swift | Protokolle `SearchStore`, `CheckStore` | nur `SQLiteStore` | **Raus**: eine einzige Umsetzung, kein Testdouble, keine zweite Ablage. Die Dokumentation der Methoden wandert an `SQLiteStore`. AGENTS.md „Die Ablageprotokolle bleiben außerhalb des Core“ wird dann zu „Die Ablage bleibt außerhalb des Core“. Später andocken: eine zweite Ablage (MariaDB, zurückgestellt). | Abstraktion nur mit konkretem Anlass | Wie empfohlen. |
| S2 | SQLiteStore.swift | `record(_ batch:run:)` ohne Paketzeiten | nur Tests (1) | **Raus** mit S1: Protokollanforderung, produktiv gilt `record(_:packages:run:)`. Der Test ruft diese mit `packages: []`. | Testhilfen im Testtarget | Wie empfohlen. |
| S3 | SQLiteStore.swift | `checksum(seriesID:edges:)` | nur Tests (2) | **Raus**: Die Tests prüfen damit, dass gespeicherte und nachgerechnete Prüfsumme übereinstimmen; genau das sagt `Series.damagedRanges == 0` (über `checksumMismatches`), das sie schon prüfen. | Testhilfen im Testtarget | Wie empfohlen. |
| S4 | BrickList.swift | `BrickList.header(_:)` | nur Tests (2) | **Raus** ins Testtarget (`TestReferenceTests.swift`): liest den Kopf einer Testreferenz, produktiv schreibt `format` ihn nur. | Testhilfen im Testtarget | Wie empfohlen. |
| S5 | BrickList.swift | `parse`, `format` | CLI (`--external`, Testreferenz), Tests | Behalten. | – | Wie empfohlen. |
| S6 | Coverage.swift, CheckResult.swift | `Coverage`, `StoreError`, `Contract.series`, `Configuration.remaining(after:)`, `CheckResult` | Storage, CLI, GUI, Tests | Behalten (aus M21). Texte von `StoreError` lokalisieren (S16). | – | Wie empfohlen. |
| S7 | HeldSearch.swift, StoredCheck.swift | Bereichsrechnung: `HeldSearch.pieces` sucht Lücken selbst, `HeldSearch.joined` und `StoredCheck.joined` vereinigen Bereiche | Storage, Tests | **Zusammenlegen**: `pieces` nutzt `coverage.missing(in: batch.edges)` (derselbe Algorithmus). Eine Funktion `Coverage.joined(_:)` statt zwei `joined` an drei Aufrufstellen; die Eingaben sind disjunkt, das Ergebnis bleibt gleich. `StoredCheck.intersection` (zwei Stellen) bleibt. | Dreierregel, Aufräumen | Wie empfohlen. |
| S8 | StoredSearch.swift, StoredCheck.swift | `run(…)` beider Abläufe mit gleichem Gerüst (Lauf beginnen, Uhr, `WriteBuffer`, `complete`) | CLI, GUI | Behalten: zwei Stellen, und die Abläufe unterscheiden sich im Kern (Batches sichern bzw. je Paket vergleichen). | Dreierregel | Wie empfohlen. |
| S9 | StoredSearch.swift | `SearchReservations` | `StoredSearch` | Behalten; die Andockstelle der Reservierungstabelle steht unter „Geparkt“. | – | Wie empfohlen. |
| S10 | WriteBuffer.swift | `WriteBuffer`, `SavePolicy` | `StoredSearch`, `StoredCheck`, Tests | Behalten. | – | Wie empfohlen. |
| S11 | RunLock.swift | `RunLock` | `SQLiteStore`, Tests | Behalten. | – | Wie empfohlen. |
| S12 | StoreLocation.swift | `StoreLocation` | CLI, GUI | Behalten; Andockstelle für Schritt 4 (Datenbankort der GUI). | – | Wie empfohlen. |
| S13 | SearchRun.swift | `SearchRun`, `SearchRunStatus` | Storage, CLI, GUI, Tests (67 Stellen in 16 Dateien) | **Umbenennen** in `Run` und `RunStatus`: Der Typ beschreibt auch Prüfläufe (`checkedSeries`); das Glossar nennt ihn „Lauf“ mit der Laufart Suchlauf oder Prüflauf. Reine Umbenennung, Schema unverändert. | Struktur folgt Fachlichkeit | Umbenannt in `RunRecord` und `RunStatus` statt `Run`, weil `RunProfile.Run` und `CoreActivityView.Run` schon `Run` heißen [VI]. |
| S14 | SearchRun.swift | `Execution.summary`, `Host.summary`, `Execution.text` | CLI, GUI | Behalten: Darstellung der Laufdaten; Configuration darf Storage nicht kennen (Zielstruktur). | – | Wie empfohlen. |
| S15 | SearchRun.swift | `Duration.inSeconds` | Storage, CLI, GUI (14) | Behalten. | – | Wie empfohlen. |
| S16 | Coverage.swift, SQLiteStore.swift | Texte | CLI, GUI | **Lokalisieren**: Die vier Meldungen von `StoreError` sind noch nicht lokalisierbar; die übrigen Storage-Texte sind es schon. `SQLite: …` bleibt technisch. | Texte lokalisierbar | Wie empfohlen. |
| S17 | SQLiteStore.swift | eine Datei mit 1.539 Zeilen: Schema und Migrationen (rund 300), Schreiben, Lesen (rund 430), SQLite-Hilfen | Storage, CLI, GUI | **Aufteilen** nach den vorhandenen `MARK`-Abschnitten in `SQLiteStore.swift` (Öffnen, Schreiben, SQLite-Hilfen), `SQLiteStore+Schema.swift` (Schema, Migrationen, Bestandsprüfung) und `SQLiteStore+Lesen.swift` (Reihen, Zählreihe, Abdeckungskarte, Läufe). Inhalt unverändert. | Struktur folgt Fachlichkeit | Gestrichen: Beim Aufteilen müssten rund zwölf private SQLite-Hilfen intern sichtbar werden. Die Datei bleibt ganz, dazu eine Inhaltsübersicht im Typkommentar und `MARK`-Abschnitte. |
| S18 | SQLiteStore.swift | Migrationen ab Version 3 | beim Öffnen älterer Datenbanken | Behalten: Die zentrale Datenbank und `Daten/iMac14-2/dev.sqlite` haben noch Version 4. | Korrektheit vor Struktur | Wie empfohlen. |
| S19 | SQLiteStore.swift | Tabelle `package_times`, `rangeTimes` | CLI (`-v`), GUI (Laufdetails), Experiment Paketzeiten | Behalten: übernommenes Experiment mit produktiver Anzeige. | – | Wie empfohlen. |
| S20 | Coverage.swift | `Contract.series` setzt den Optionstext selbst zusammen | Storage | **Zusammenlegen**: `series` nutzt `SQLiteStore.optionsText` (gleiches Format `key=value,…`, `-` ohne Optionen). Der Optionstext der GUI (`RunsListView`, mit „, “ und „–“) ist Darstellung und bleibt. | Eine Quelle je Format | Wie empfohlen. |

## Tests

| # | Thema | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| T1 | Betroffene Tests | S2–S4 ändern `StoreTests.swift` und `TestReferenceTests.swift`; S7 `HeldSearchTests.swift`; S13 alle Tests mit `SearchRun`. Mitziehen. | Wie empfohlen. |
| T2 | Storage-Tests insgesamt | `StoreTests` (822 Zeilen, 32 Tests), `CheckTests` (496, 19), `HeldSearchTests`, `WriteBufferTests`, `TestReferenceTests`, `CLICoverageTests`. Doppelungen und Hilfen für Testdateien (`temporaryStoreURL` neben eigenen `temporaryURL`) sichtet M25 für die ganze Suite. | Wie empfohlen. |
