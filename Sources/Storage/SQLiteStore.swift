import EulerZiegelCore
import Foundation
import SQLite3

/// Ergebnisablage als SQLite-Datenbank für beliebig viele Ergebnisreihen.
///
/// Außerhalb des Core: Der Core liefert Suchvertrag und Bereichsergebnisse, die Ablage hält
/// sie mit Abdeckung (`Coverage`) und Laufdaten fest. Eine Ablage kann mehrere Ergebnisreihen
/// enthalten (`EulerCore.Contract.series`).
///
/// Tabellen (Spaltennamen und Typen auch für MariaDB gewählt):
/// - `meta(key, value)`: Angaben zur Datenbank.
/// - `series`: Ergebnisreihen, eindeutig über Suchweg, Optionen und Untergrenze; der Name,
///   z. B. `euclid/side-pairs generator=mn ab 1`, wird daraus abgeleitet (`nameSQL`).
/// - `runs`: Such- und Prüfläufe mit Vertrag, Git-Stand, Start, Dauer, Status, Ausführungsparametern
///   (Worker, Paketgröße, Auswahl, Add-ons) sowie Build und Rechner; NULL bei älteren Läufen.
/// - `ranges`: abgeschlossene Bereiche größter Kanten je Reihe mit Rechenzeit (`seconds`, NULL bei älteren);
///   angrenzende Bereiche desselben Laufs werden beim Ablegen vereinigt (ab Schemaversion 5).
/// - `bricks`: primitive Ziegel, kanonisch `a > b > c`, jeder genau einmal.
/// - `findings`: welche Reihe welchen Ziegel gefunden hat; der Bereich folgt aus der größten Kante `a`.
/// - `checks`, `check_differences`: Prüfergebnisse mit Rechenzeit und abweichende Ziegel; je Prüflauf
///   eine Zeile je zusammenhängendem bestandenen Bereich und je abweichendem Prüfpaket (ab
///   Schemaversion 11). Die Grenzen der Prüfpakete wählt der Prüflauf, sie liegen in der Abdeckung.
/// - `external_checks`: Abgleiche mit veröffentlichten Listen je abgedecktem Bereich.
/// - `package_times`: Rechenzeit und Funde je geliefertem Paket eines Suchlaufs.
///
/// Jeder Bereich bzw. Prüfbereich wird in einer Transaktion geschrieben; im WAL-Modus
/// können andere Programme (z. B. ein Datenbankbetrachter) während eines Laufs lesen.
/// Die rekursive Sperre schützt auch mehrteilige Operationen auf derselben Verbindung.
/// FULLMUTEX allein serialisiert nur einzelne SQLite-Aufrufe.
///
/// Aufbau der Datei (je ein `MARK`-Abschnitt): Öffnen mit Schemaversion, Migrationen und der
/// Reihe `Series`; Sicherung; Schema und Prüfung des Bestands; Suchlauf ablegen; externer
/// Abgleich; Testreferenz; Prüfsummen; Prüflauf ablegen; Lesen (Reihen, Zählreihe,
/// Abdeckungskarte, Läufe); Options- und Auswahltext der Spalten; SQLite-Hilfen. Die Hilfen
/// bleiben privat, deshalb steht alles in einer Datei.
final class SQLiteStore: @unchecked Sendable {
    // MARK: Öffnen

    private let connectionLock = NSRecursiveLock()
    /// Sperren der in dieser Verbindung begonnenen, noch offenen Läufe (`RunLock`).
    private var runLocks: [UUID: Int32] = [:]

    /// Kennung im Dateikopf (`PRAGMA application_id`), ASCII „EZbr“.
    static let applicationID: Int32 = 0x455A_6272
    /// Aktuelle Schemaversion (`PRAGMA user_version`).
    static let schemaVersion: Int32 = 11

    /// Migrationen je Ausgangsversion; Eintrag `n` hebt Version `n` auf `n + 1`.
    /// Versionen 1 und 2 (eine Datei je Reihe) werden nicht migriert, sondern neu gerechnet.
    private static let migrations: [Int: [String]] = [
        3: runColumns.map { "ALTER TABLE runs ADD COLUMN \($0)" } + [
            "ALTER TABLE ranges ADD COLUMN seconds DOUBLE",
            "ALTER TABLE checks ADD COLUMN seconds DOUBLE",
        ],
        // Reihe eindeutig über ihre Spalten, Funde ohne Bereichsanfang, Prüfungen ohne festen
        // Verweis auf einen Bereich. SQLite kann Schlüssel nicht ändern: Tabellen neu anlegen.
        // Danach angrenzende Bereiche desselben Laufs vereinigen.
        4: [
            seriesTable.replacingOccurrences(of: "CREATE TABLE series", with: "CREATE TABLE series_new"),
            "INSERT INTO series_new (id, path, options, lower_edge) SELECT id, path, options, lower_edge FROM series",
            "DROP TABLE series",
            "ALTER TABLE series_new RENAME TO series",
            findingsTable.replacingOccurrences(of: "CREATE TABLE findings", with: "CREATE TABLE findings_new"),
            "INSERT INTO findings_new (series_id, a, b, c) SELECT series_id, a, b, c FROM findings",
            "DROP TABLE findings",
            "ALTER TABLE findings_new RENAME TO findings",
            checksTable.replacingOccurrences(of: "CREATE TABLE checks", with: "CREATE TABLE checks_new"),
            """
            INSERT INTO checks_new (id, run_id, series_id, start_edge, end_edge, result, stored, missing, extra, seconds)
            SELECT id, run_id, series_id, start_edge, end_edge, result, stored, missing, extra, seconds FROM checks
            """,
            "DROP TABLE checks",
            "ALTER TABLE checks_new RENAME TO checks",
            "CREATE INDEX findings_brick ON findings(a, b, c)",
            "CREATE INDEX checks_series ON checks(series_id, start_edge)",
            // Angrenzende Bereiche desselben Laufs vereinigen (verlustfrei, Rechenzeiten addiert).
            """
            CREATE TEMP TABLE ranges_joined AS
            WITH marked AS (
                SELECT *, CASE WHEN start_edge = LAG(end_edge) OVER w + 1 AND run_id = LAG(run_id) OVER w
                               THEN 0 ELSE 1 END AS starts
                FROM ranges WINDOW w AS (PARTITION BY series_id ORDER BY start_edge)
            ), grouped AS (
                SELECT *, SUM(starts) OVER (PARTITION BY series_id ORDER BY start_edge) AS piece FROM marked
            )
            SELECT series_id, MIN(start_edge) AS start_edge, MAX(end_edge) AS end_edge, run_id, SUM(seconds) AS seconds
            FROM grouped GROUP BY series_id, piece
            """,
            "DELETE FROM ranges",
            """
            INSERT INTO ranges (series_id, start_edge, end_edge, run_id, seconds)
            SELECT series_id, start_edge, end_edge, run_id, seconds FROM temp.ranges_joined
            """,
            "DROP TABLE temp.ranges_joined",
        ],
        // Task-Priorität eines Laufs; ältere Läufe bleiben ohne Angabe.
        5: ["ALTER TABLE runs ADD COLUMN priority VARCHAR(16)"],
        // Reihen ohne Achse `lowerBound`: Datenschritt `mergeSeriesWithoutLowerBound()`.
        6: [],
        // Prüfsumme je Bereich; Datenschritt `computeChecksums()` rechnet sie aus den Funden nach.
        7: [
            "ALTER TABLE ranges ADD COLUMN brick_count INTEGER NOT NULL DEFAULT 0",
            "ALTER TABLE ranges ADD COLUMN brick_hash INTEGER NOT NULL DEFAULT 0",
        ],
        // Abgleich mit veröffentlichten Listen.
        8: [externalChecksTable, "CREATE INDEX external_checks_series ON external_checks(series_id, start_edge)"],
        // Experiment Paketzeiten: Rechenzeit je geliefertem Paket.
        9: [packageTimesTable],
        // Übereinstimmende Prüfzeilen eines Laufs je zusammenhängendem Bereich zu einer Zeile vereinigen,
        // wie `record(_:run:elapsed:)` sie seither schreibt; Abweichungen bleiben einzeln.
        10: [
            checksRunIndex,
            """
            CREATE TEMP TABLE check_blocks AS
            WITH marked AS (
                SELECT c.id, c.run_id, c.start_edge, c.end_edge, c.stored, c.seconds,
                       CASE WHEN c.start_edge = LAG(c.end_edge) OVER (PARTITION BY c.run_id ORDER BY c.start_edge) + 1
                            THEN 0 ELSE 1 END AS opens
                FROM checks c
                WHERE c.result = 'matched' AND NOT EXISTS (SELECT 1 FROM check_differences d WHERE d.check_id = c.id)
            )
            SELECT id, run_id, start_edge, end_edge, stored, seconds,
                   SUM(opens) OVER (PARTITION BY run_id ORDER BY start_edge ROWS UNBOUNDED PRECEDING) AS block
            FROM marked
            """,
            """
            CREATE TEMP TABLE check_merged AS
            SELECT run_id, block, MIN(id) AS keep, MIN(start_edge) AS start_edge, MAX(end_edge) AS end_edge,
                   SUM(stored) AS stored, SUM(seconds) AS seconds
            FROM check_blocks GROUP BY run_id, block HAVING COUNT(*) > 1
            """,
            """
            DELETE FROM checks WHERE id IN (
                SELECT b.id FROM check_blocks b JOIN check_merged m ON m.run_id = b.run_id AND m.block = b.block
                WHERE b.id <> m.keep)
            """,
            """
            UPDATE checks SET start_edge = m.start_edge, end_edge = m.end_edge, stored = m.stored, seconds = m.seconds
            FROM check_merged m WHERE checks.id = m.keep
            """,
            "DROP TABLE check_blocks",
            "DROP TABLE check_merged",
        ],
    ]
    /// Index der Prüfzeilen je Lauf; `record(_:run:elapsed:)` sucht darin angrenzende Zeilen (ab Schemaversion 11).
    private static let checksRunIndex = "CREATE INDEX IF NOT EXISTS checks_run ON checks(run_id, start_edge)"

    /// Spalten der Ausführungsparameter und des Rechners in `runs` (ab Schemaversion 4).
    private static let runColumns = [
        "workers INTEGER", "range_size BIGINT", "selection TEXT", "add_ons TEXT",
        "build VARCHAR(8)", "host_model TEXT", "host_cores INTEGER", "os_version TEXT",
    ]
    /// Älteste Version, die noch migriert wird.
    private static let oldestSupportedVersion = 3

    /// Eine Ergebnisreihe mit Kennung, Abdeckung und Prüfstand in Kanten.
    ///
    /// Je Kante zählt die jüngste Prüfung jedes Prüfverfahrens (Suchweg und Optionen):
    /// abweichend vor unabhängig bestanden vor nur selbst bestanden.
    struct Series: Equatable {
        let id: Int
        let name: String
        let path: String
        let options: EulerCore.Options
        let lowerEdge: Edge
        /// Abgelegte Bereiche (Zeilen in `ranges`).
        let ranges: Int
        /// Abgedeckte Kanten.
        let edges: Int
        /// Lücken zwischen der Untergrenze der Reihe und ihrer größten Kante.
        let gaps: Int
        let upperEdge: Edge?
        let bricks: Int
        let selfCheckedEdges: Int
        let independentEdges: Int
        /// Von der unabhängigen Referenz bestandene Kanten (`EulerCore.Path.isReference`).
        let referenceEdges: Int
        /// Mit einer veröffentlichten Liste übereinstimmende Kanten (`external_checks`).
        let externalEdges: Int
        let mismatchedEdges: Int
        /// Prüfläufe mit mindestens einer Prüfzeile in dieser Reihe, einschließlich Wiederholungen.
        let checkRuns: Int
        /// Kleinste und größte Zahl der Prüfungen über einer geprüften Kante.
        let leastChecks: Int
        let mostChecks: Int
        /// Bereiche, deren gespeicherte Prüfsumme nicht zu ihren Funden passt (`checksumMismatches`).
        let damagedRanges: Int
        var checkedEdges: Int { selfCheckedEdges + independentEdges + referenceEdges + externalEdges }
        /// Kanten in den Lücken bis zur größten Kante.
        var openEdges: Int { upperEdge.map { $0 - lowerEdge + 1 - edges } ?? 0 }
        /// Anteil der abgedeckten Kanten an allen Kanten von der Untergrenze bis `EulerCore.maximumEdge`.
        var maximumEdgeShare: Double { Double(edges) / Double(EulerCore.maximumEdge - lowerEdge + 1) }
        var uncheckedEdges: Int { edges - checkedEdges - mismatchedEdges }
        var checksPerEdge: ClosedRange<Int> {
            (uncheckedEdges > 0 ? 0 : leastChecks)...mostChecks
        }
    }

    let url: URL
    private let db: OpaquePointer

    /// Öffnet eine vorhandene Ablage oder legt eine neue an und prüft ihren Bestand.
    /// - Parameter url: Pfad der Datenbankdatei; der Ordner muss existieren.
    /// - Throws: `StoreError` bei fremder Datei, alter Schemaversion oder widersprüchlichem Bestand.
    init(url: URL) throws {
        self.url = url
        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &handle, flags, nil) == SQLITE_OK, let handle else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? String(localized: "unbekannt")
            sqlite3_close(handle)
            throw StoreError.inconsistent(String(localized: "Datenbank nicht zu öffnen: \(message)"))
        }
        db = handle
        // Ab hier sind alle Eigenschaften gesetzt: Scheitert die Prüfung, schließt `deinit` die Verbindung.
        try execute("PRAGMA foreign_keys = ON")
        sqlite3_busy_timeout(db, 5_000)
        try prepareSchema()
        // Erst nach der Kennungsprüfung, damit fremde Dateien unverändert bleiben. Auch eine Sicherung
        // ohne WAL läuft so wieder im WAL-Modus; nur dort erkennt `backup` eine offene Zieldatei.
        try execute("PRAGMA journal_mode = WAL")
        try check()
    }

    deinit {
        for (run, descriptor) in runLocks { RunLock.release(descriptor, run: run, store: url) }
        sqlite3_close(db)
    }

    // MARK: Sicherung

    /// Sichert die Datenbank im laufenden Betrieb in eine eigenständige Datei.
    ///
    /// Nutzt die Online-Sicherung von SQLite in einem Schritt: Die Kopie zeigt einen
    /// Stand zwischen zwei Transaktionen, auch wenn andere Verbindungen gerade schreiben.
    /// Sie wird zuerst neben dem Ziel angelegt, mit `integrity_check` geprüft, ohne WAL
    /// abgeschlossen und erst dann an den Zielort verschoben. Laufende Suchläufe erscheinen in der
    /// Kopie als unerwartet beendet und lassen sich dort fortsetzen.
    /// - Parameters:
    ///   - destination: Zieldatei; ihr Ordner muss existieren.
    ///   - replacing: Ob eine vorhandene Zieldatei ersetzt wird, z. B. nach Bestätigung im Sichern-Dialog.
    ///     Eine Datenbank, die eine andere Verbindung offen hat, wird nicht ersetzt.
    ///     Ist das Ziel die Datenbank selbst, ist sie schon gesichert, weil jede Transaktion
    ///     sofort festgeschrieben wird; dann wird nur die WAL in die Datei zurückgeschrieben.
    /// - Throws: `BackupError`, wenn das Ziel schon existiert, anderswo offen ist oder die
    ///   Sicherung bzw. ihre Prüfung scheitert; Dateifehler beim Verschieben.
    func backup(to destination: URL, replacing: Bool = false) throws {
        func canonical(_ url: URL) -> String { url.standardizedFileURL.resolvingSymlinksInPath().path }
        guard canonical(destination) != canonical(url) else {
            try execute("PRAGMA wal_checkpoint(PASSIVE)")
            return
        }
        let files = FileManager.default
        guard replacing || !files.fileExists(atPath: destination.path) else {
            throw BackupError(message: String(localized: "Sicherungsdatei \(destination.path) existiert bereits."))
        }
        let temporary = destination.deletingLastPathComponent()
            .appendingPathComponent(".\(destination.lastPathComponent)-\(UUID().uuidString).sqlite")
        defer {
            for suffix in ["", "-wal", "-shm"] { try? files.removeItem(atPath: temporary.path + suffix) }
        }
        var target: OpaquePointer?
        guard sqlite3_open_v2(temporary.path, &target, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK,
              let target else {
            let message = target.map { String(cString: sqlite3_errmsg($0)) } ?? String(localized: "unbekannt")
            sqlite3_close(target)
            throw BackupError(message: String(localized: "Sicherungsdatei nicht anzulegen: \(message)"))
        }
        func fail(_ what: String) -> any Error {
            BackupError(message: "\(what): \(String(cString: sqlite3_errmsg(target)))")
        }
        do {
            defer { sqlite3_close(target) }
            try connectionLock.withLock {
                guard let backup = sqlite3_backup_init(target, "main", db, "main") else { throw fail(String(localized: "Sicherung nicht zu beginnen")) }
                let code = sqlite3_backup_step(backup, -1)
                sqlite3_backup_finish(backup)
                guard code == SQLITE_DONE else { throw fail(String(localized: "Sicherung abgebrochen")) }
            }
            // Eigenständige Datei ohne WAL-Begleitdateien; die Ablage stellt beim Öffnen wieder auf WAL.
            guard sqlite3_exec(target, "PRAGMA journal_mode = DELETE", nil, nil, nil) == SQLITE_OK else {
                throw fail(String(localized: "Sicherung nicht abzuschließen"))
            }
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(target, "PRAGMA integrity_check", -1, &statement, nil) == SQLITE_OK else {
                throw fail(String(localized: "Sicherung nicht zu prüfen"))
            }
            defer { sqlite3_finalize(statement) }
            let result = sqlite3_step(statement) == SQLITE_ROW
                ? sqlite3_column_text(statement, 0).map { String(cString: $0) } : nil
            guard result == "ok" else {
                let answer = result ?? String(localized: "keine Antwort")
                throw fail(String(localized: "Sicherung fehlerhaft (\(answer))"))
            }
        }
        if replacing, files.fileExists(atPath: destination.path) {
            try Self.closeForReplacing(destination)
            // Begleitdateien der bisherigen Datenbank gehören nicht zur Sicherung. Sie werden vor
            // dem Ersetzen beiseitegelegt, damit SQLite eine alte WAL nie in die Sicherung einspielt,
            // und bei einem Fehlschlag zurückgelegt, damit die bisherige Datenbank vollständig bleibt.
            var aside: [(original: String, moved: String)] = []
            do {
                for suffix in ["-wal", "-shm"] where files.fileExists(atPath: destination.path + suffix) {
                    let moved = temporary.path + "-alt" + suffix
                    try files.moveItem(atPath: destination.path + suffix, toPath: moved)
                    aside.append((destination.path + suffix, moved))
                }
                _ = try files.replaceItemAt(destination, withItemAt: temporary)
            } catch {
                for item in aside { try? files.moveItem(atPath: item.moved, toPath: item.original) }
                throw error
            }
            // Liegen sie unter freiem Namen, stört ein verbliebener Rest die Sicherung nicht.
            for item in aside { try? files.removeItem(atPath: item.moved) }
        } else {
            // Scheitert, wenn das Ziel inzwischen entstanden ist; ohne `replacing` bleibt es unberührt.
            try files.moveItem(at: temporary, to: destination)
        }
    }

    /// Schließt eine zu ersetzende Datenbank ab oder lehnt das Ersetzen ab, solange sie offen ist.
    ///
    /// Stellt das Ziel auf `journal_mode = DELETE`. Im WAL-Modus, den die Ablage führt, gelingt das
    /// nur ohne andere Verbindung und schreibt dabei die WAL in die Datei zurück; deren bestätigte
    /// Transaktionen gingen sonst mit dem Ersetzen verloren, und der andere Prozess schriebe in
    /// eine verschwundene Datei. Ist das Ziel keine Datenbank, bleibt es beim Ersetzen.
    /// - Throws: `BackupError`, wenn eine andere Verbindung das Ziel offen hat.
    private static func closeForReplacing(_ destination: URL) throws {
        var handle: OpaquePointer?
        defer { sqlite3_close(handle) }
        guard sqlite3_open_v2(destination.path, &handle, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
              let handle else { return }
        // Ohne Wartezeit: Eine offene Verbindung meldet sofort „busy“.
        sqlite3_busy_timeout(handle, 0)
        switch sqlite3_exec(handle, "PRAGMA journal_mode = DELETE", nil, nil, nil) & 0xFF {
        case SQLITE_BUSY, SQLITE_LOCKED:
            throw BackupError(message: String(localized: "Zieldatei \(destination.path) ist in einem anderen Programm geöffnet. Bitte dort schließen oder ein anderes Ziel wählen."))
        default:
            return
        }
    }

    /// Fehler beim Sichern mit Grund, z. B. vorhandene Zieldatei oder gescheiterte Prüfung der Kopie.
    struct BackupError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    // MARK: Schema und Prüfung

    /// Legt das Schema in einer leeren Datei an oder prüft Kennung und Version einer vorhandenen.
    private func prepareSchema() throws {
        let applicationID = try scalar("PRAGMA application_id") ?? 0
        let version = try scalar("PRAGMA user_version") ?? 0
        let tables = try scalar("SELECT COUNT(*) FROM sqlite_master") ?? 0
        if tables == 0 {
            try transaction {
                try execute("PRAGMA application_id = \(Self.applicationID)")
                try execute("PRAGMA user_version = \(Self.schemaVersion)")
                for statement in Self.schema { try execute(statement) }
                try execute("INSERT INTO meta (key, value) VALUES ('created_by', ?)", [.text(EulerCore.version)])
            }
            return
        }
        guard applicationID == Int(Self.applicationID) else {
            throw StoreError.inconsistent(String(localized: "keine EulerZiegel-Datenbank (application_id \(applicationID))"))
        }
        guard version >= Self.oldestSupportedVersion else {
            throw StoreError.inconsistent(
                String(localized: "Schemaversion \(version) ist eine frühere Einzelablage je Reihe; bitte in eine neue Datenbank neu rechnen"))
        }
        guard version <= Int(Self.schemaVersion) else {
            throw StoreError.inconsistent(String(localized: "Schemaversion \(version), unterstützt bis \(Self.schemaVersion)"))
        }
        // Migrationen legen Tabellen neu an; Verweise prüft danach `check()`.
        try execute("PRAGMA foreign_keys = OFF")
        defer { try? execute("PRAGMA foreign_keys = ON") }
        for from in version..<Int(Self.schemaVersion) {
            guard let statements = Self.migrations[from] else {
                throw StoreError.inconsistent(String(localized: "keine Migration von Schemaversion \(from)"))
            }
            try transaction {
                for statement in statements { try execute(statement) }
                if from == 6 { try mergeSeriesWithoutLowerBound() }
                if from == 7 { try computeChecksums() }
                try execute("PRAGMA user_version = \(from + 1)")
            }
        }
    }

    /// Schemaversion 6 → 7: Brute-Force-Reihen aus der Zeit vor der Option `lowerBound`.
    ///
    /// Diese Läufe rechneten ohne dynamische Unterkante, also wie `lowerBound=off`. Die Reihe
    /// erhält diese Angabe; gibt es die Reihe mit `lowerBound=off` bereits, werden beide
    /// zusammengeführt: Funde vereinigt, Läufe und Prüfungen umgehängt, überlappende Bereiche
    /// am Anfang gekürzt und ganz überdeckte entfernt (Lauf und Rechenzeit bleiben am Bereich).
    /// Suchläufe erhalten die Optionen ihrer Reihe; Core-Version und Git-Stand bleiben erhalten.
    /// - Throws: `StoreError.inconsistent`, wenn sich die Funde beider Reihen in gemeinsam
    ///   abgedeckten Kanten unterscheiden; die Migration wird dann zurückgenommen.
    private func mergeSeriesWithoutLowerBound() throws {
        let legacy = try query("SELECT id, path, options, lower_edge FROM series WHERE path LIKE 'brute-force/%'") {
            (id: $0.int(0), path: $0.text(1), options: Self.options($0.text(2)), lowerEdge: $0.int(3))
        }.filter { $0.options.values["lowerBound"] == nil }
        for series in legacy {
            var options = series.options.values
            options["lowerBound"] = "off"
            let text = Self.optionsText(EulerCore.Options(options))
            // Suchläufe tragen die Optionen ihrer Reihe (`check()`).
            try execute("UPDATE runs SET options = ? WHERE series_id = ? AND kind = 'search'", [.text(text), .int(series.id)])
            guard let target = try scalar("SELECT id FROM series WHERE path = ? AND options = ? AND lower_edge = ?",
                                          [.text(series.path), .text(text), .int(series.lowerEdge)]) else {
                try execute("UPDATE series SET options = ? WHERE id = ?", [.text(text), .int(series.id)])
                continue
            }
            try compareSharedFindings(series.id, target, name: "\(series.path) \(text) ab \(series.lowerEdge)")
            try execute("INSERT OR IGNORE INTO findings (series_id, a, b, c) SELECT ?, a, b, c FROM findings WHERE series_id = ?",
                        [.int(target), .int(series.id)])
            try execute("DELETE FROM findings WHERE series_id = ?", [.int(series.id)])
            let ranges = try query("""
                SELECT start_edge, end_edge, run_id, seconds FROM ranges WHERE series_id IN (?, ?)
                ORDER BY start_edge, end_edge DESC
                """, [.int(series.id), .int(target)]) { row -> (start: Int, end: Int, run: String, seconds: Value) in
                (row.int(0), row.int(1), row.text(2), row.isNull(3) ? .null : .real(row.double(3)))
            }
            try execute("DELETE FROM ranges WHERE series_id IN (?, ?)", [.int(series.id), .int(target)])
            var covered: Int?
            for range in ranges where covered.map({ range.end > $0 }) ?? true {
                let start = covered.map { max(range.start, $0 + 1) } ?? range.start
                try execute("INSERT INTO ranges (series_id, start_edge, end_edge, run_id, seconds) VALUES (?, ?, ?, ?, ?)",
                            [.int(target), .int(start), .int(range.end), .text(range.run), range.seconds])
                covered = range.end
            }
            try execute("UPDATE runs SET series_id = ? WHERE series_id = ?", [.int(target), .int(series.id)])
            try execute("UPDATE checks SET series_id = ? WHERE series_id = ?", [.int(target), .int(series.id)])
            try execute("DELETE FROM series WHERE id = ?", [.int(series.id)])
        }
    }

    /// Vergleicht die Funde zweier Reihen in den Kanten, die beide abdecken.
    private func compareSharedFindings(_ first: Int, _ second: Int, name: String) throws {
        func ranges(_ id: Int) throws -> [ClosedRange<Int>] {
            try query("SELECT start_edge, end_edge FROM ranges WHERE series_id = ?", [.int(id)]) { $0.int(0)...$0.int(1) }
        }
        let others = try ranges(second)
        for range in try ranges(first) {
            for other in others where range.overlaps(other) {
                let shared = max(range.lowerBound, other.lowerBound)...min(range.upperBound, other.upperBound)
                for (from, to) in [(first, second), (second, first)] {
                    let differing = try scalar("""
                        SELECT COUNT(*) FROM findings f WHERE f.series_id = ? AND f.a BETWEEN ? AND ? AND NOT EXISTS (
                            SELECT 1 FROM findings g WHERE g.series_id = ? AND g.a = f.a AND g.b = f.b AND g.c = f.c)
                        """, [.int(from), .int(shared.lowerBound), .int(shared.upperBound), .int(to)]) ?? 0
                    guard differing == 0 else {
                        throw StoreError.inconsistent(
                            String(localized: "Reihe \(name) ohne und mit lowerBound=off weicht in \(shared.lowerBound)...\(shared.upperBound) ab"))
                    }
                }
            }
        }
    }

    /// Tabellen der aktuellen Schemaversion.
    private static let schema = [
        """
        CREATE TABLE meta (
            key VARCHAR(64) PRIMARY KEY,
            value TEXT NOT NULL
        )
        """,
        seriesTable,
        """
        CREATE TABLE runs (
            id CHAR(36) PRIMARY KEY,
            kind VARCHAR(8) NOT NULL CHECK (kind IN ('search', 'check')),
            series_id INTEGER NOT NULL REFERENCES series(id),
            path VARCHAR(64) NOT NULL,
            options TEXT NOT NULL,
            lower_edge BIGINT NOT NULL,
            upper_edge BIGINT NOT NULL,
            profile_name TEXT NOT NULL,
            core_version TEXT NOT NULL,
            git_revision TEXT,
            started_at VARCHAR(32) NOT NULL,
            seconds DOUBLE,
            status VARCHAR(16) NOT NULL CHECK (status IN ('running', 'finished', 'cancelled', 'failed')),
            \(runColumns.joined(separator: ",\n    ")),
            priority VARCHAR(16)
        )
        """,
        """
        CREATE TABLE ranges (
            series_id INTEGER NOT NULL REFERENCES series(id),
            start_edge BIGINT NOT NULL,
            end_edge BIGINT NOT NULL CHECK (end_edge >= start_edge),
            run_id CHAR(36) NOT NULL REFERENCES runs(id),
            seconds DOUBLE,
            brick_count INTEGER NOT NULL DEFAULT 0,
            brick_hash INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (series_id, start_edge)
        )
        """,
        """
        CREATE TABLE bricks (
            a BIGINT NOT NULL,
            b BIGINT NOT NULL,
            c BIGINT NOT NULL,
            PRIMARY KEY (a, b, c),
            CHECK (a > b AND b > c AND c > 0)
        )
        """,
        findingsTable,
        checksTable,
        """
        CREATE TABLE check_differences (
            check_id INTEGER NOT NULL REFERENCES checks(id),
            a BIGINT NOT NULL,
            b BIGINT NOT NULL,
            c BIGINT NOT NULL,
            kind VARCHAR(8) NOT NULL CHECK (kind IN ('missing', 'extra')),
            PRIMARY KEY (check_id, a, b, c)
        )
        """,
        "CREATE INDEX findings_brick ON findings(a, b, c)",
        "CREATE INDEX ranges_run ON ranges(run_id)",
        "CREATE INDEX checks_series ON checks(series_id, start_edge)",
        checksRunIndex,
        externalChecksTable,
        "CREATE INDEX external_checks_series ON external_checks(series_id, start_edge)",
        packageTimesTable,
    ]

    /// Ergebnisreihen; eindeutig über Suchweg, Optionen und Untergrenze (ab Schemaversion 5).
    private static let seriesTable = """
        CREATE TABLE series (
            id INTEGER PRIMARY KEY,
            path VARCHAR(64) NOT NULL,
            options TEXT NOT NULL,
            lower_edge BIGINT NOT NULL,
            UNIQUE (path, options, lower_edge)
        )
        """

    /// Funde je Reihe; zu welchem Bereich ein Fund gehört, folgt aus `a` (ab Schemaversion 5).
    private static let findingsTable = """
        CREATE TABLE findings (
            series_id INTEGER NOT NULL REFERENCES series(id),
            a BIGINT NOT NULL,
            b BIGINT NOT NULL,
            c BIGINT NOT NULL,
            PRIMARY KEY (series_id, a, b, c),
            FOREIGN KEY (a, b, c) REFERENCES bricks(a, b, c)
        )
        """

    /// Rechenzeit, Kanten und Funde je geliefertem Paket eines Suchlaufs (ab Schemaversion 10,
    /// Experiment Paketzeiten). `ranges` vereinigt die Pakete; hier bleiben sie einzeln.
    private static let packageTimesTable = """
        CREATE TABLE package_times (
            run_id CHAR(36) NOT NULL REFERENCES runs(id),
            start_edge BIGINT NOT NULL,
            end_edge BIGINT NOT NULL CHECK (end_edge >= start_edge),
            seconds DOUBLE NOT NULL,
            bricks INTEGER NOT NULL,
            PRIMARY KEY (run_id, start_edge)
        )
        """

    /// Abgleiche mit veröffentlichten Listen je abgedecktem Bereich (ab Schemaversion 9).
    private static let externalChecksTable = """
        CREATE TABLE external_checks (
            id INTEGER PRIMARY KEY,
            series_id INTEGER NOT NULL REFERENCES series(id),
            start_edge BIGINT NOT NULL,
            end_edge BIGINT NOT NULL CHECK (end_edge >= start_edge),
            source TEXT NOT NULL,
            as_of TEXT NOT NULL,
            checked_at VARCHAR(32) NOT NULL,
            result VARCHAR(8) NOT NULL CHECK (result IN ('matched', 'mismatch')),
            listed INTEGER NOT NULL,
            stored INTEGER NOT NULL,
            missing INTEGER NOT NULL,
            extra INTEGER NOT NULL
        )
        """

    /// Prüfergebnisse mit eigenen Grenzen; sie müssen in der Abdeckung liegen (ab Schemaversion 5).
    private static let checksTable = """
        CREATE TABLE checks (
            id INTEGER PRIMARY KEY,
            run_id CHAR(36) NOT NULL REFERENCES runs(id),
            series_id INTEGER NOT NULL REFERENCES series(id),
            start_edge BIGINT NOT NULL,
            end_edge BIGINT NOT NULL CHECK (end_edge >= start_edge),
            result VARCHAR(8) NOT NULL CHECK (result IN ('matched', 'mismatch')),
            stored INTEGER NOT NULL,
            missing INTEGER NOT NULL,
            extra INTEGER NOT NULL,
            seconds DOUBLE
        )
        """

    /// Reihenname aus den Spalten von `series` (wie `EulerCore.Contract.series`).
    /// - Parameter table: Name oder Alias der Tabelle `series` in der Abfrage.
    private static func nameSQL(_ table: String = "series") -> String {
        "(\(table).path || ' ' || \(table).options || ' ab ' || \(table).lower_edge)"
    }

    /// Anzahl der abgedeckten Kanten einer Reihe zwischen zwei Grenzen (SQL-Ausdruck).
    /// Bei Platzhaltern lautet die Reihenfolge: Ende, Start, Reihe, Ende, Start.
    private static func coveredSQL(_ series: String, _ start: String, _ end: String) -> String {
        """
        COALESCE((SELECT SUM(MIN(r.end_edge, \(end)) - MAX(r.start_edge, \(start)) + 1) FROM ranges r
                  WHERE r.series_id = \(series) AND r.start_edge <= \(end) AND r.end_edge >= \(start)), 0)
        """
    }

    /// Bedingung, dass das Stück `alias.start_edge…alias.end_edge` einer Reihe nicht ganz abgedeckt ist (SQL-Ausdruck).
    /// Im Regelfall liegt es in einem einzigen Bereich; dann genügt eine Indexsuche nach dem letzten
    /// Bereich, der nicht nach dem Stück beginnt. Nur sonst wird über `coveredSQL` summiert.
    private static func uncoveredSQL(_ alias: String) -> String {
        """
        COALESCE((SELECT r.end_edge FROM ranges r WHERE r.series_id = \(alias).series_id AND r.start_edge <= \(alias).start_edge
                  ORDER BY r.start_edge DESC LIMIT 1), -1) < \(alias).end_edge
        AND \(coveredSQL("\(alias).series_id", "\(alias).start_edge", "\(alias).end_edge")) <> \(alias).end_edge - \(alias).start_edge + 1
        """
    }

    /// Prüft Bestandsregeln, die das Schema allein nicht erzwingt, z. B. nach Bearbeitung in einem Datenbankbetrachter.
    private func check() throws {
        let mismatchedRuns = try scalar("""
            SELECT COUNT(*) FROM runs JOIN series ON runs.series_id = series.id
            WHERE runs.kind = 'search' AND (runs.path <> series.path OR runs.options <> series.options OR runs.lower_edge <> series.lower_edge)
            """) ?? 0
        guard mismatchedRuns == 0 else { throw StoreError.inconsistent(String(localized: "Suchlauf gehört nicht zu seiner Reihe")) }
        let overlaps = try scalar("""
            SELECT COUNT(*) FROM ranges r1 JOIN ranges r2
            ON r1.series_id = r2.series_id AND r1.start_edge < r2.start_edge AND r1.end_edge >= r2.start_edge
            """) ?? 0
        guard overlaps == 0 else { throw StoreError.inconsistent(String(localized: "überlappende Bereiche")) }
        let outside = try scalar("""
            SELECT COUNT(*) FROM findings f WHERE NOT EXISTS (
                SELECT 1 FROM ranges r WHERE r.series_id = f.series_id AND f.a BETWEEN r.start_edge AND r.end_edge)
            """) ?? 0
        guard outside == 0 else { throw StoreError.inconsistent(String(localized: "Ziegel außerhalb ihres Bereichs")) }
        let foreignChecks = try scalar("""
            SELECT COUNT(*) FROM checks c LEFT JOIN runs u ON c.run_id = u.id
            WHERE u.kind IS NOT 'check' OR u.series_id IS NOT c.series_id
               OR (\(Self.uncoveredSQL("c")))
            """) ?? 0
        let outsideExternal = try scalar("""
            SELECT COUNT(*) FROM external_checks e
            WHERE \(Self.uncoveredSQL("e"))
            """) ?? 0
        guard outsideExternal == 0 else { throw StoreError.inconsistent(String(localized: "Externer Abgleich liegt außerhalb der Abdeckung")) }
        guard foreignChecks == 0 else { throw StoreError.inconsistent(String(localized: "Prüfung liegt außerhalb der Abdeckung oder passt nicht zum Prüflauf")) }
        let dangling = try scalar("SELECT COUNT(*) FROM pragma_foreign_key_check") ?? 0
        guard dangling == 0 else { throw StoreError.inconsistent(String(localized: "Verweise auf unbekannte Reihen, Läufe, Bereiche oder Ziegel")) }
        let bricks = try query("SELECT a, b, c FROM bricks", []) { ($0.int(0), $0.int(1), $0.int(2)) }
        for brick in bricks {
            guard let valid = Brick(a: brick.0, b: brick.1, c: brick.2), valid.isPrimitive else {
                throw StoreError.inconsistent(String(localized: "Ziegel (\(brick.0), \(brick.1), \(brick.2)) ist kein primitiver Euler-Ziegel"))
            }
        }
    }

    // MARK: Suchlauf ablegen

    /// Abgeschlossene Bereiche für einen Lauf mit diesem Vertrag.
    /// - Parameter contract: Vertrag des geplanten Laufs.
    /// - Returns: Abdeckung des Bestands; leer bei neuer Ablage.
    /// - Throws: Lesefehler der Ablage.
    func coverage(for contract: EulerCore.Contract) throws -> Coverage {
        guard let series = try seriesID(contract.series) else { return Coverage() }
        return try Coverage(ranges(seriesID: series).map(\.edges))
    }

    /// Hält einen begonnenen Lauf fest.
    /// - Parameter run: Lauf mit Status `running`.
    /// - Throws: Bei nicht fortsetzbarem Vertrag oder Schreibfehlern.
    func begin(_ run: RunRecord) throws {
        _ = try begin(planned: { run })
    }

    /// Hält einen Suchlauf fest, ohne die Bereiche laufender Suchläufe seiner Reihe.
    ///
    /// Lesen, Planen und Eintragen geschehen in einer Schreibtransaktion. Setzen zwei Prozesse
    /// dieselbe Reihe zugleich fort, z. B. CLI und GUI, plant der zweite erst nach dem Eintrag
    /// des ersten und rechnet dessen Bereiche nicht noch einmal.
    /// - Parameters:
    ///   - series: Reihe des Laufs.
    ///   - plan: Erhält die Bereiche laufender Suchläufe (`runningRanges`) und liefert den Lauf
    ///     für den Rest; nil, wenn nichts übrig ist.
    /// - Returns: Der begonnene Lauf; nil, wenn `plan` keinen lieferte.
    /// - Throws: Fehler aus `plan`, bei nicht fortsetzbarem Vertrag oder Schreibfehlern.
    func beginSearch(series: String, plan: ([ClosedRange<Edge>]) throws -> RunRecord?) throws -> RunRecord? {
        try begin(planned: { try plan(runningRanges(series: series)) })
    }

    private func begin(planned: () throws -> RunRecord?) throws -> RunRecord? {
        var begun: (run: RunRecord, descriptor: Int32)?
        do {
            try transaction {
                guard let run = try planned() else { return }
                // Erst sperren, dann eintragen: Ein sichtbarer Lauf `running` hat so immer eine gehaltene Sperre.
                let descriptor = try RunLock.acquire(run: run.id, store: url)
                begun = (run, descriptor)
                try insertRow(run)
            }
        } catch {
            if let begun { RunLock.release(begun.descriptor, run: begun.run.id, store: url) }
            throw error
        }
        guard let begun else { return nil }
        connectionLock.withLock { runLocks[begun.run.id] = begun.descriptor }
        return begun.run
    }

    /// Bereiche der laufenden Suchläufe einer Reihe, auch aus anderen Prozessen.
    ///
    /// Ein Lauf zählt, solange ein Prozess seine Sperre hält; ein unerwartet beendeter Lauf
    /// reserviert nichts. Bereits abgelegte Teile sind enthalten, liegen aber ohnehin in der Abdeckung.
    /// - Parameter name: Reihenname.
    /// - Returns: Auswahl der Läufe, bei Läufen ohne Ausführungsparameter ihr Kantenbereich.
    func runningRanges(series name: String) throws -> [ClosedRange<Edge>] {
        try query("""
            SELECT r.id, r.selection, r.lower_edge, r.upper_edge FROM runs r JOIN series s ON r.series_id = s.id
            WHERE r.kind = 'search' AND r.status = 'running' AND \(Self.nameSQL("s")) = ?
            """, [.text(name)]) { row -> [ClosedRange<Edge>] in
            guard let id = UUID(uuidString: row.text(0)) else { throw StoreError.inconsistent(String(localized: "Laufkennung \(row.text(0))")) }
            guard RunLock.isHeld(run: id, store: url) else { return [] }
            return row.isNull(1) ? [row.int(2)...row.int(3)] : try Self.selection(row.text(1))
        }.flatMap { $0 }
    }

    /// Trägt einen Lauf ein; der Aufrufer hält die Schreibtransaktion.
    private func insertRow(_ run: RunRecord) throws {
        let series: Int
        if let checked = run.checkedSeries {
            guard let id = try seriesID(checked) else { throw StoreError.inconsistent(String(localized: "unbekannte Reihe \(checked)")) }
            series = id
        } else if let id = try seriesID(run.contract.series) {
            series = id
        } else {
            try execute("INSERT INTO series (path, options, lower_edge) VALUES (?, ?, ?)",
                        [.text(run.contract.path), .text(Self.optionsText(run.contract.options)),
                         .int(run.contract.lowerEdge)])
            series = Int(sqlite3_last_insert_rowid(db))
        }
        try execute("""
            INSERT INTO runs (id, kind, series_id, path, options, lower_edge, upper_edge, profile_name, core_version,
                              git_revision, started_at, seconds, status, workers, range_size, selection, add_ons,
                              build, host_model, host_cores, os_version, priority)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, [.text(run.id.uuidString), .text(run.checkedSeries == nil ? "search" : "check"), .int(series),
                  .text(run.contract.path), .text(Self.optionsText(run.contract.options)),
                  .int(run.contract.lowerEdge), .int(run.contract.upperEdge), .text(run.profileName),
                  .text(run.contract.coreVersion), run.gitRevision.map(Value.text) ?? .null,
                  .text(run.startedAt.formatted(.iso8601)), .text(run.status.rawValue),
                  run.execution.map { .int($0.workers) } ?? .null, run.execution.map { .int($0.rangeSize) } ?? .null,
                  run.execution.map { .text(Self.selectionText($0.selection)) } ?? .null,
                  run.execution.map { .text($0.addOns) } ?? .null,
                  run.host.map { .text($0.build) } ?? .null, run.host.map { .text($0.model) } ?? .null,
                  run.host.map { .int($0.cores) } ?? .null, run.host.map { .text($0.osVersion) } ?? .null,
                  run.execution?.priority.map { .text($0.rawValue) } ?? .null])
    }

    /// Rechenzeit eines gelieferten Pakets für `package_times`.
    struct PackageTime: Equatable, Sendable {
        let edges: ClosedRange<Edge>
        let seconds: Double
        let bricks: Int
    }

    /// Legt einen vereinigten Batch ab und dazu die Zeiten seiner Pakete.
    /// - Parameters:
    ///   - batch: Vereinigter Batch.
    ///   - packages: Pakete, aus denen er besteht; zusammen genau `batch.edges`.
    ///   - run: Laufkennung.
    func record(_ batch: EulerCore.Batch, packages: [PackageTime], run: UUID) throws {
        try record(edges: batch.edges, bricks: batch.bricks, seconds: batch.elapsed.inSeconds, run: run, packages: packages)
    }

    /// Legt einen Bereich mit seinen Funden in einer Transaktion ab, z. B. das auf eine Lücke
    /// zugeschnittene Stück einer gehaltenen Aussage.
    /// - Parameters:
    ///   - edges: Bereich größter Kanten; darf keinen abgelegten Bereich überschneiden.
    ///   - bricks: Alle primitiven Ziegel mit `a` in `edges`.
    ///   - seconds: Rechenzeit des Bereichs.
    ///   - run: Laufkennung eines begonnenen Suchlaufs.
    ///   - packages: Gelieferte Pakete des Bereichs für `package_times`; leer ohne Paketzeiten.
    /// - Throws: `StoreError.overlappingRange`, `unknownRun` oder `inconsistent` bei ungültigen Funden.
    func record(edges: ClosedRange<Edge>, bricks: [Brick], seconds: Double, run: UUID,
                packages: [PackageTime] = []) throws {
        try transaction {
            guard let series = try scalar("SELECT series_id FROM runs WHERE id = ? AND kind = 'search'", [.text(run.uuidString)]) else {
                throw StoreError.unknownRun(run)
            }
            let overlapping = try scalar("""
                SELECT COUNT(*) FROM ranges WHERE series_id = ? AND start_edge <= ? AND end_edge >= ?
                """, [.int(series), .int(edges.upperBound), .int(edges.lowerBound)]) ?? 0
            guard overlapping == 0 else { throw StoreError.overlappingRange(edges) }
            try insertJoined(edges, seconds: seconds, checksum: BrickChecksum(bricks), series: series, run: run)
            for package in packages {
                try execute("INSERT INTO package_times (run_id, start_edge, end_edge, seconds, bricks) VALUES (?, ?, ?, ?, ?)",
                            [.text(run.uuidString), .int(package.edges.lowerBound), .int(package.edges.upperBound),
                             .real(package.seconds), .int(package.bricks)])
            }
            for brick in bricks {
                guard let valid = Brick(a: brick.a, b: brick.b, c: brick.c), valid.isPrimitive,
                      edges.contains(brick.a) else {
                    throw StoreError.inconsistent(String(localized: "Ungültiger Fund (\(brick.a), \(brick.b), \(brick.c)) im Bereich \(edges.lowerBound)–\(edges.upperBound)"))
                }
                try execute("INSERT OR IGNORE INTO bricks (a, b, c) VALUES (?, ?, ?)", [.int(brick.a), .int(brick.b), .int(brick.c)])
                try execute("INSERT INTO findings (series_id, a, b, c) VALUES (?, ?, ?, ?)",
                            [.int(series), .int(brick.a), .int(brick.b), .int(brick.c)])
            }
        }
    }

    /// Legt einen Bereich ab und vereinigt ihn mit direkt angrenzenden Bereichen desselben Laufs.
    ///
    /// Die Grenzen hängen so nicht von der Paketgröße ab; Rechenzeiten und Prüfsummen werden addiert.
    /// Muss innerhalb einer Transaktion laufen.
    /// - Parameters:
    ///   - edges: Neuer, überlappungsfreier Bereich.
    ///   - seconds: Rechenzeit des neuen Bereichs.
    ///   - checksum: Prüfsumme der Funde des neuen Bereichs.
    ///   - series: Kennung der Reihe.
    ///   - run: Laufkennung.
    private func insertJoined(_ edges: ClosedRange<Edge>, seconds: Double, checksum: BrickChecksum, series: Int, run: UUID) throws {
        let id = Value.text(run.uuidString)
        var end = edges.upperBound
        var total = seconds
        var sum = checksum
        if let next = try query("""
            SELECT end_edge, COALESCE(seconds, 0), brick_count, brick_hash FROM ranges
            WHERE series_id = ? AND run_id = ? AND start_edge = ?
            """, [.int(series), id, .int(edges.upperBound + 1)], { ($0.int(0), $0.double(1), Self.checksum($0, 2)) }).first {
            try execute("DELETE FROM ranges WHERE series_id = ? AND start_edge = ?", [.int(series), .int(edges.upperBound + 1)])
            end = next.0
            total += next.1
            sum = sum + next.2
        }
        if let previous = try query("""
            SELECT start_edge, brick_count, brick_hash FROM ranges WHERE series_id = ? AND run_id = ? AND end_edge = ?
            """, [.int(series), id, .int(edges.lowerBound - 1)], { ($0.int(0), Self.checksum($0, 1)) }).first {
            sum = sum + previous.1
            try execute("""
                UPDATE ranges SET end_edge = ?, seconds = COALESCE(seconds, 0) + ?, brick_count = ?, brick_hash = ?
                WHERE series_id = ? AND start_edge = ?
                """, [.int(end), .real(total)] + Self.values(sum) + [.int(series), .int(previous.0)])
        } else {
            try execute("""
                INSERT INTO ranges (series_id, start_edge, end_edge, run_id, seconds, brick_count, brick_hash)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """, [.int(series), .int(edges.lowerBound), .int(end), id, .real(total)] + Self.values(sum))
        }
    }

    /// Schließt einen Lauf mit Dauer und Status ab.
    /// - Parameters:
    ///   - run: Laufkennung.
    ///   - seconds: Dauer in Sekunden.
    ///   - status: Abschlussstatus.
    /// - Throws: Bei unbekanntem Lauf oder Schreibfehlern.
    func finish(run: UUID, seconds: Double, status: RunStatus) throws {
        connectionLock.lock()
        defer {
            if let descriptor = runLocks.removeValue(forKey: run) { RunLock.release(descriptor, run: run, store: url) }
            connectionLock.unlock()
        }
        try execute("UPDATE runs SET seconds = ?, status = ? WHERE id = ?",
                    [.real(seconds), .text(status.rawValue), .text(run.uuidString)])
        guard sqlite3_changes(db) == 1 else { throw StoreError.unknownRun(run) }
    }

    // MARK: Externer Abgleich

    /// Ergebnis eines Abgleichs mit einer veröffentlichten Liste über einem abgedeckten Stück.
    struct ExternalCheck: Equatable, Sendable {
        let edges: ClosedRange<Edge>
        /// Ziegel der Liste mit `a` im Stück und `c` ab der Untergrenze der Reihe.
        let listed: Int
        /// Gespeicherte Funde im Stück.
        let stored: Int
        /// In der Liste, aber nicht gespeichert.
        let missing: [Brick]
        /// Gespeichert, aber nicht in der Liste.
        let extra: [Brick]
        var isMatch: Bool { missing.isEmpty && extra.isEmpty }
    }

    /// Gleicht die Funde einer Reihe mit einer veröffentlichten Liste ab und legt das Ergebnis je
    /// abgedecktem Stück in `external_checks` ab (Siegelstufe „extern“).
    ///
    /// Die Liste gilt als vollständig in `edges`; verglichen wird nur, was die Reihe abdeckt.
    /// Ziegel mit `c` unter der Untergrenze der Reihe zählen nicht.
    /// - Parameters:
    ///   - series: Reihe aus `series()`.
    ///   - list: Primitive Ziegel der Liste.
    ///   - edges: Kanten, für die die Liste vollständig ist.
    ///   - source: Quelle, z. B. Name und Folge; je Quelle zählt der jüngste Abgleich.
    ///   - asOf: Stand der Liste, z. B. ein Datum.
    /// - Returns: Ergebnisse je abgeglichenem Stück und die nicht abgedeckten Teile von `edges`.
    /// - Throws: Lese- oder Schreibfehler.
    func compareExternal(series: Series, list: [Brick], edges: ClosedRange<Edge>, source: String, asOf: String) throws
        -> (checks: [ExternalCheck], uncovered: [ClosedRange<Edge>]) {
        let segments = try ranges(seriesID: series.id).map(\.edges).compactMap { range -> ClosedRange<Edge>? in
            range.overlaps(edges) ? max(range.lowerBound, edges.lowerBound)...min(range.upperBound, edges.upperBound) : nil
        }
        var uncovered: [ClosedRange<Edge>] = []
        var next = edges.lowerBound
        for segment in segments {
            if segment.lowerBound > next { uncovered.append(next...(segment.lowerBound - 1)) }
            next = segment.upperBound + 1
        }
        if next <= edges.upperBound { uncovered.append(next...edges.upperBound) }

        let checkedAt = Date.now.formatted(.iso8601)
        var checks: [ExternalCheck] = []
        try transaction {
            for segment in segments {
                let listed = Set(list.filter { segment.contains($0.a) && $0.c >= series.lowerEdge })
                let stored = Set(try brickRows("SELECT a, b, c FROM findings WHERE series_id = ? AND a BETWEEN ? AND ?",
                                               [.int(series.id), .int(segment.lowerBound), .int(segment.upperBound)]))
                let check = ExternalCheck(edges: segment, listed: listed.count, stored: stored.count,
                                          missing: listed.subtracting(stored).sorted(), extra: stored.subtracting(listed).sorted())
                try execute("""
                    INSERT INTO external_checks (series_id, start_edge, end_edge, source, as_of, checked_at, result,
                                                 listed, stored, missing, extra)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """, [.int(series.id), .int(segment.lowerBound), .int(segment.upperBound), .text(source), .text(asOf),
                          .text(checkedAt), .text(check.isMatch ? "matched" : "mismatch"), .int(check.listed),
                          .int(check.stored), .int(check.missing.count), .int(check.extra.count)])
                checks.append(check)
            }
        }
        return (checks, uncovered)
    }

    // MARK: Testreferenz

    /// Gesicherter Ausschnitt einer Reihe für die Testreferenz.
    struct TestReference: Equatable, Sendable {
        /// Name der Reihe (Suchvertrag).
        let series: String
        let edges: ClosedRange<Edge>
        /// Schwächste Siegelstufe im Ausschnitt; mindestens `.independent`.
        let state: CoverageState
        let bricks: [Brick]
        let checksum: BrickChecksum
    }

    /// Liest einen Ausschnitt einer Reihe als Testreferenz, wenn jede Kante darin mindestens
    /// unabhängig bestätigt ist (Siegelstufe 3) und keine Abweichung trägt.
    /// - Parameters:
    ///   - series: Reihe aus `series()`.
    ///   - edges: Bereich größter Kanten.
    /// - Returns: Ziegel, Prüfsumme und schwächste Stufe des Ausschnitts.
    /// - Throws: `TestReferenceError` mit dem ersten zu schwach gesicherten Stück.
    func testReference(series: Series, edges: ClosedRange<Edge>) throws -> TestReference {
        let accepted: Set<CoverageState> = [.independent, .reference, .external]
        var weakest = CoverageState.external
        var next = edges.lowerBound
        for segment in try coverageMap(series: series) where segment.edges.overlaps(edges) {
            let piece = max(segment.edges.lowerBound, edges.lowerBound)...min(segment.edges.upperBound, edges.upperBound)
            guard piece.lowerBound == next, accepted.contains(segment.state) else {
                let weak = piece.lowerBound == next ? piece : next...(piece.lowerBound - 1)
                throw TestReferenceError(message: String(localized:
                    "Kanten \(weak.lowerBound)–\(weak.upperBound) sind nicht unabhängig bestätigt (\(String(describing: piece.lowerBound == next ? segment.state : .gap)))"))
            }
            if segment.state.rawValue < weakest.rawValue { weakest = segment.state }
            next = piece.upperBound + 1
        }
        guard next > edges.upperBound else {
            throw TestReferenceError(message: String(localized: "Kanten \(next)–\(edges.upperBound) sind nicht abgedeckt"))
        }
        let bricks = try brickRows("SELECT a, b, c FROM findings WHERE series_id = ? AND a BETWEEN ? AND ? ORDER BY a, b, c",
                                   [.int(series.id), .int(edges.lowerBound), .int(edges.upperBound)])
        return TestReference(series: series.name, edges: edges, state: weakest, bricks: bricks, checksum: BrickChecksum(bricks))
    }

    /// Ausschnitt nicht als Testreferenz geeignet, mit dem ersten zu schwach gesicherten Stück.
    struct TestReferenceError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    // MARK: Prüfsummen

    /// Prüfsumme aus den Spalten `brick_count` und `brick_hash` ab `column`.
    private static func checksum(_ row: Row, _ column: Int32) -> BrickChecksum {
        BrickChecksum(count: row.int(column), hash: UInt64(bitPattern: Int64(row.int(column + 1))))
    }

    /// Spaltenwerte einer Prüfsumme; der Hash als vorzeichenbehaftetes Bitmuster.
    private static func values(_ checksum: BrickChecksum) -> [Value] {
        [.int(checksum.count), .int(Int(Int64(bitPattern: checksum.hash)))]
    }

    /// Prüfsummen der Funde je Bereich einer Reihe, aus `findings` berechnet.
    /// - Parameter seriesID: Kennung der Reihe.
    /// - Returns: Bereich, gespeicherte und aus den Funden berechnete Prüfsumme, aufsteigend.
    private func rangeChecksums(seriesID: Int) throws
        -> [(edges: ClosedRange<Edge>, stored: BrickChecksum, computed: BrickChecksum)] {
        var result = try query("""
            SELECT start_edge, end_edge, brick_count, brick_hash FROM ranges WHERE series_id = ? ORDER BY start_edge
            """, [.int(seriesID)]) { (edges: $0.int(0)...$0.int(1), stored: Self.checksum($0, 2), computed: BrickChecksum()) }
        var index = 0
        // Funde aufsteigend nach a; jeder liegt in genau einem Bereich (`check()`).
        _ = try query("SELECT a, b, c FROM findings WHERE series_id = ? ORDER BY a", [.int(seriesID)]) { row -> Void in
            let a = row.int(0)
            while index < result.count, result[index].edges.upperBound < a { index += 1 }
            guard index < result.count, result[index].edges.contains(a) else { return }
            result[index].computed.add(a: a, b: row.int(1), c: row.int(2))
        }
        return result
    }

    /// Bereiche einer Reihe, deren gespeicherte Prüfsumme nicht zu ihren Funden passt,
    /// etwa nach Verlust oder Bearbeitung von Funden außerhalb der Anwendung.
    /// - Parameter seriesID: Kennung der Reihe.
    /// - Returns: Betroffene Bereiche, aufsteigend; leer bei intaktem Bestand.
    /// - Throws: Lesefehler.
    func checksumMismatches(seriesID: Int) throws -> [ClosedRange<Edge>] {
        try rangeChecksums(seriesID: seriesID).filter { $0.stored != $0.computed }.map(\.edges)
    }

    /// Schemaversion 7 → 8: Prüfsummen aller Bereiche aus den vorhandenen Funden.
    private func computeChecksums() throws {
        let series = try query("SELECT id FROM series", []) { $0.int(0) }
        for id in series {
            for range in try rangeChecksums(seriesID: id) {
                try execute("UPDATE ranges SET brick_count = ?, brick_hash = ? WHERE series_id = ? AND start_edge = ?",
                            Self.values(range.computed) + [.int(id), .int(range.edges.lowerBound)])
            }
        }
    }

    // MARK: Prüflauf ablegen

    /// Abgelegte Bereiche einer Reihe ohne aktuellen Erfolg dieses Prüfverfahrens.
    /// - Parameters:
    ///   - series: Geprüfte Ergebnisreihe.
    ///   - checker: Vertrag des Prüfverfahrens; Suchweg und Optionen bestimmen „dieselbe Prüfung“.
    /// - Returns: Bereiche aufsteigend.
    /// - Throws: Bei unbekannter Reihe.
    func uncheckedRanges(series: String, checker: EulerCore.Contract) throws -> [ClosedRange<Edge>] {
        guard let id = try seriesID(series) else { throw StoreError.inconsistent(String(localized: "unbekannte Reihe \(series)")) }
        let checks = try checkRows(seriesID: id)
        let group = checks.groups.firstIndex(of: CheckGroup(path: checker.path, options: Self.optionsText(checker.options)))
        var result: [ClosedRange<Edge>] = []
        try Self.sweep(coverage: ranges(seriesID: id).map(\.edges), checks: checks.rows) { segment, active in
            guard active.last(where: { $0.group == group })?.matched != true else { return }
            if let last = result.last, last.upperBound + 1 == segment.lowerBound {
                result[result.count - 1] = last.lowerBound...segment.upperBound
            } else {
                result.append(segment)
            }
        }
        return result
    }

    /// Primitive Ziegel einer Reihe in einem abgelegten Bereich.
    /// - Parameters:
    ///   - series: Ergebnisreihe.
    ///   - range: Abgelegter Bereich.
    /// - Returns: Ziegel aufsteigend.
    func storedBricks(series: String, in range: ClosedRange<Edge>) throws -> [Brick] {
        guard let id = try seriesID(series) else { throw StoreError.inconsistent(String(localized: "unbekannte Reihe \(series)")) }
        return try brickRows("SELECT a, b, c FROM findings WHERE series_id = ? AND a BETWEEN ? AND ? ORDER BY a, b, c",
                             [.int(id), .int(range.lowerBound), .int(range.upperBound)])
    }

    /// Legt das Ergebnis eines geprüften Bereichs ab.
    /// - Parameters:
    ///   - check: Prüfergebnis.
    ///   - run: Kennung des laufenden Prüflaufs.
    ///   - elapsed: Rechenzeit des Prüfverfahrens für diesen Bereich (`EulerCore.Batch.elapsed`).
    func record(_ check: CheckResult, run: UUID, elapsed: Duration) throws {
        try transaction {
            guard let series = try scalar("SELECT series_id FROM runs WHERE id = ? AND kind = 'check'", [.text(run.uuidString)]) else {
                throw StoreError.unknownRun(run)
            }
            guard try scalar("SELECT \(Self.coveredSQL("?", "?", "?"))",
                             [.int(check.edges.upperBound), .int(check.edges.lowerBound), .int(series),
                              .int(check.edges.upperBound), .int(check.edges.lowerBound)]) == check.edges.count else {
                throw StoreError.inconsistent(String(localized: "Geprüfter Bereich \(check.edges.lowerBound)–\(check.edges.upperBound) liegt nicht in der Abdeckung"))
            }
            if check.isMatch, try joinMatchedNeighbours(of: check, run: run, seconds: elapsed.inSeconds) { return }
            try execute("""
                INSERT INTO checks (run_id, series_id, start_edge, end_edge, result, stored, missing, extra, seconds)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, [.text(run.uuidString), .int(series), .int(check.edges.lowerBound), .int(check.edges.upperBound),
                      .text(check.isMatch ? "matched" : "mismatch"), .int(check.stored), .int(check.missing.count), .int(check.extra.count),
                      .real(elapsed.inSeconds)])
            let checkID = Int(sqlite3_last_insert_rowid(db))
            for (kind, bricks) in [("missing", check.missing), ("extra", check.extra)] {
                for brick in bricks {
                    try execute("INSERT INTO check_differences (check_id, a, b, c, kind) VALUES (?, ?, ?, ?, ?)",
                                [.int(checkID), .int(brick.a), .int(brick.b), .int(brick.c), .text(kind)])
                }
            }
        }
    }

    /// Vereinigt ein übereinstimmendes Prüfergebnis mit den direkt angrenzenden übereinstimmenden
    /// Prüfzeilen desselben Laufs.
    ///
    /// So steht je zusammenhängendem bestandenen Bereich eines Laufs eine Zeile in `checks`, unabhängig
    /// von Paketgröße und Lieferreihenfolge; Bestand und Rechenzeit werden summiert. Abweichende
    /// Ergebnisse bleiben eigene Zeilen mit ihren Unterschieden. Läuft in der Transaktion von `record`.
    /// - Returns: false, wenn keine angrenzende Zeile existiert und das Ergebnis neu einzutragen ist.
    private func joinMatchedNeighbours(of check: CheckResult, run: UUID, seconds: Double) throws -> Bool {
        let neighbours = try query("""
            SELECT id, start_edge, end_edge, stored, seconds FROM checks
            WHERE run_id = ? AND result = 'matched' AND (end_edge = ? OR start_edge = ?)
            """, [.text(run.uuidString), .int(check.edges.lowerBound - 1), .int(check.edges.upperBound + 1)]) { row in
            (id: row.int(0), edges: row.int(1)...row.int(2), stored: row.int(3), seconds: row.isNull(4) ? 0 : row.double(4))
        }
        guard let kept = neighbours.first else { return false }
        let edges = neighbours.reduce(check.edges) { min($0.lowerBound, $1.edges.lowerBound)...max($0.upperBound, $1.edges.upperBound) }
        try execute("UPDATE checks SET start_edge = ?, end_edge = ?, stored = ?, seconds = ? WHERE id = ?",
                    [.int(edges.lowerBound), .int(edges.upperBound),
                     .int(neighbours.reduce(check.stored) { $0 + $1.stored }),
                     .real(neighbours.reduce(seconds) { $0 + $1.seconds }), .int(kept.id)])
        for other in neighbours.dropFirst() {
            try execute("DELETE FROM checks WHERE id = ?", [.int(other.id)])
        }
        return true
    }

    // MARK: Lesen

    /// Kennung einer Reihe; nil, wenn sie nicht existiert.
    func seriesID(_ name: String) throws -> Int? {
        try scalar("SELECT id FROM series WHERE \(Self.nameSQL()) = ?", [.text(name)])
    }

    /// Alle Reihen mit Abdeckung und Prüfstand, nach Kennung.
    func series() throws -> [Series] {
        let rows = try query("""
            SELECT s.id, \(Self.nameSQL("s")), s.path, s.options, s.lower_edge,
                   (SELECT MAX(end_edge) FROM ranges r WHERE r.series_id = s.id),
                   (SELECT COUNT(*) FROM findings f WHERE f.series_id = s.id),
                   (SELECT COUNT(DISTINCT c.run_id) FROM checks c WHERE c.series_id = s.id)
            FROM series s ORDER BY s.id
            """) { row in
            (id: row.int(0), name: row.text(1), path: row.text(2), options: row.text(3), lowerEdge: row.int(4),
             upperEdge: row.isNull(5) ? nil : row.int(5), bricks: row.int(6), checkRuns: row.int(7))
        }
        return try rows.map { row in
            let coverage = try ranges(seriesID: row.id).map(\.edges)
            let gaps = Self.gaps(in: coverage, from: row.lowerEdge).count
            let own = CheckGroup(path: row.path, options: row.options)
            // Kanten je Prüfstand.
            var edges = [CoverageState: Int]()
            var least = Int.max
            var most = 0
            let checks = try checkRows(seriesID: row.id)
            let kinds = Self.kinds(of: checks.groups, own: own)
            Self.sweep(coverage: coverage, checks: checks.rows) { segment, active in
                guard !active.isEmpty else { return }
                // Prüfungen je Kante ohne externe Abgleiche.
                let count = active.count(where: { kinds[$0.group] != .external })
                least = min(least, count)
                most = max(most, count)
                edges[Self.state(of: active, kinds: kinds), default: 0] += segment.count
            }
            return Series(id: row.id, name: row.name, path: row.path, options: Self.options(row.options),
                          lowerEdge: row.lowerEdge, ranges: coverage.count, edges: coverage.reduce(0) { $0 + $1.count }, gaps: gaps,
                          upperEdge: row.upperEdge, bricks: row.bricks, selfCheckedEdges: edges[.selfChecked] ?? 0,
                          independentEdges: edges[.independent] ?? 0, referenceEdges: edges[.reference] ?? 0,
                          externalEdges: edges[.external] ?? 0, mismatchedEdges: edges[.mismatched] ?? 0, checkRuns: row.checkRuns,
                          leastChecks: most == 0 ? 0 : least, mostChecks: most,
                          damagedRanges: try checksumMismatches(seriesID: row.id).count)
        }
    }

    /// Offene Bereiche einer Reihe zwischen ihrer Untergrenze und ihrer größten gesicherten Kante.
    /// - Parameter series: Reihe aus `series()`.
    /// - Returns: Lücken aufsteigend; leer ohne Bereiche oder bei lückenloser Abdeckung.
    /// - Throws: Lesefehler.
    func gaps(series: Series) throws -> [ClosedRange<Edge>] {
        try Self.gaps(in: ranges(seriesID: series.id).map(\.edges), from: series.lowerEdge)
    }

    /// Zählreihe einer Reihe: Zählwerte N(X) primitiver Ziegel mit größter Kante `a ≤ X`.
    struct CountSeries: Equatable, Sendable {
        /// Zählwert an einer Stützstelle.
        struct Point: Equatable, Sendable {
            /// Stützstelle X der größten Kante.
            let edge: Edge
            /// Funde der Reihe mit `a ≤ edge`.
            let count: Int
        }

        /// Größte Kante, bis zu der die Reihe lückenlos ab ihrer Untergrenze abgedeckt ist;
        /// nil, wenn schon die Untergrenze offen ist.
        let complete: Edge?
        /// Zählwerte aufsteigend: 1·, 2·, 5·10^k ab 10 bis zur Grenze, dazu die Grenze selbst.
        let points: [Point]

        /// Stützstellen der Zählreihe.
        /// - Parameter limit: Vollständige Grenze der Reihe.
        /// - Returns: 10, 20, 50, 100, … bis `limit`, zuletzt `limit` selbst.
        static func supportEdges(upTo limit: Edge) -> [Edge] {
            var edges: [Edge] = []
            var power: Edge = 10
            while power <= limit {
                for factor in [1, 2, 5] where factor * power <= limit { edges.append(factor * power) }
                guard power <= limit / 10 else { break }
                power *= 10
            }
            if edges.last != limit { edges.append(limit) }
            return edges
        }

        /// Lokaler Wachstumsexponent je Stützstelle: Steigung der Zählkurve im doppelt
        /// logarithmischen Maßstab zur vorigen Stützstelle mit Zählwert > 0,
        /// α = ln(N₂ / N₁) / ln(X₂ / X₁). Wüchse N(X) wie c · X^α, wäre α überall gleich.
        /// Eine Beobachtung an den Daten, keine Aussage über das Wachstum jenseits der Grenze.
        /// - Returns: Je Punkt ein Exponent; nil am ersten Punkt mit Zählwert > 0 und davor.
        var localExponents: [Double?] {
            var previous: Point?
            return points.map { point in
                defer { if point.count > 0 { previous = point } }
                guard let previous, point.count > 0, point.edge > previous.edge else { return nil }
                return log(Double(point.count) / Double(previous.count)) / log(Double(point.edge) / Double(previous.edge))
            }
        }

        /// Potenzgesetz N(X) ≈ c · X^α als Referenzkurve.
        struct PowerFit: Equatable, Sendable {
            let factor: Double
            let exponent: Double

            /// Wert der Referenzkurve an der Stelle X.
            func callAsFunction(_ edge: Double) -> Double { factor * pow(edge, exponent) }
        }

        /// Passt c · X^α an die Stützstellen mit Zählwert > 0 an, nach kleinsten Quadraten von
        /// ln N gegen ln X. Eine Beschreibung der vorliegenden Daten, keine Wachstumsaussage.
        /// - Parameter exponent: Fester Exponent, etwa ½ für c · √X; nil passt auch α an.
        /// - Returns: Faktor und Exponent; nil mit weniger als zwei Punkten (ein Punkt bei festem
        ///   Exponenten) oder ohne verschiedene Kanten.
        func powerFit(exponent: Double? = nil) -> PowerFit? {
            let samples = points.filter { $0.count > 0 }.map { (x: log(Double($0.edge)), y: log(Double($0.count))) }
            guard samples.count >= (exponent == nil ? 2 : 1) else { return nil }
            let meanX = samples.reduce(0) { $0 + $1.x } / Double(samples.count)
            let meanY = samples.reduce(0) { $0 + $1.y } / Double(samples.count)
            let alpha: Double
            if let exponent {
                alpha = exponent
            } else {
                let spread = samples.reduce(0) { $0 + ($1.x - meanX) * ($1.x - meanX) }
                guard spread > 0 else { return nil }
                alpha = samples.reduce(0) { $0 + ($1.x - meanX) * ($1.y - meanY) } / spread
            }
            return PowerFit(factor: exp(meanY - alpha * meanX), exponent: alpha)
        }
    }

    /// Zählt die Funde einer Reihe an den Stützstellen bis zu ihrer vollständigen Grenze.
    ///
    /// Gezählt wird nur, soweit die Reihe lückenlos ab ihrer Untergrenze abgedeckt ist; dahinter
    /// wären die Werte unvollständig. Eine Reihe mit Untergrenze L > 1 enthält nur Ziegel mit `c ≥ L`.
    /// - Parameter series: Reihe aus `series()`.
    /// - Returns: Grenze und Zählwerte; ohne vollständigen Anfang keine Zählwerte.
    /// - Throws: Lesefehler.
    func countSeries(series: Series) throws -> CountSeries {
        guard let complete = try completeEdge(seriesID: series.id, lowerEdge: series.lowerEdge) else { return CountSeries(complete: nil, points: []) }
        let edges = try query("SELECT a FROM findings WHERE series_id = ? AND a <= ? ORDER BY a",
                              [.int(series.id), .int(complete)]) { $0.int(0) }
        return Self.counts(edges, upTo: complete)
    }

    /// Zählreihe über alle verschiedenen primitiven Ziegel der Ablage (Tabelle `bricks`).
    ///
    /// Vollständig bis zur größten vollständigen Grenze einer Reihe mit Untergrenze 1; diese
    /// Reihe enthält allein schon alle Ziegel bis dorthin. Ziegel anderer Reihen zählen mit,
    /// sodass ein Wert über dem der einzelnen Reihe auf eine Abweichung hinweist.
    /// - Returns: Grenze und Zählwerte; ohne vollständige Reihe ab 1 keine Zählwerte.
    /// - Throws: Lesefehler.
    func countAll() throws -> CountSeries {
        // Nur Abdeckung der Reihen ab 1; den Prüfstand aus `series()` braucht die Zählreihe nicht.
        let complete = try query("SELECT id FROM series WHERE lower_edge = 1") { $0.int(0) }
            .compactMap { try completeEdge(seriesID: $0, lowerEdge: 1) }.max()
        guard let complete else { return CountSeries(complete: nil, points: []) }
        let edges = try query("SELECT a FROM bricks WHERE a <= ? ORDER BY a", [.int(complete)]) { $0.int(0) }
        return Self.counts(edges, upTo: complete)
    }

    /// Größte Kante, bis zu der eine Reihe lückenlos ab ihrer Untergrenze abgedeckt ist.
    private func completeEdge(seriesID: Int, lowerEdge: Edge) throws -> Edge? {
        var next = lowerEdge
        for range in try ranges(seriesID: seriesID).map(\.edges) {
            guard range.lowerBound <= next else { break }
            next = max(next, range.upperBound + 1)
        }
        return next > lowerEdge ? next - 1 : nil
    }

    /// Zählwerte an den Stützstellen bis `complete` aus aufsteigend sortierten größten Kanten.
    private static func counts(_ edges: [Edge], upTo complete: Edge) -> CountSeries {
        let points = CountSeries.supportEdges(upTo: complete).map { limit in
            // Erste Position mit a > limit, per Binärsuche in den sortierten Kanten.
            var low = 0
            var high = edges.count
            while low < high {
                let middle = (low + high) / 2
                if edges[middle] <= limit { low = middle + 1 } else { high = middle }
            }
            return CountSeries.Point(edge: limit, count: low)
        }
        return CountSeries(complete: complete, points: points)
    }

    /// Lücken vor und zwischen aufsteigend sortierten, überlappungsfreien Bereichen;
    /// angrenzende Bereiche verschiedener Läufe sind keine Lücke.
    private static func gaps(in coverage: [ClosedRange<Edge>], from lower: Edge) -> [ClosedRange<Edge>] {
        var gaps: [ClosedRange<Edge>] = []
        var next = lower
        for range in coverage {
            if range.lowerBound > next { gaps.append(next...(range.lowerBound - 1)) }
            next = range.upperBound + 1
        }
        return gaps
    }

    /// Prüfstand eines Stücks der Vollständigkeitskarte, aufsteigend nach Gewicht.
    enum CoverageState: Int, CaseIterable, Sendable {
        /// Nicht abgedeckt zwischen Untergrenze und größter gesicherter Kante.
        case gap
        /// Abgedeckt, ohne Prüfung.
        case unchecked
        /// Nur vom eigenen Prüfverfahren bestanden.
        case selfChecked
        /// Von einem anderen Prüfverfahren bestanden.
        case independent
        /// Von der unabhängigen Referenz bestanden, die nicht das Verfahren der Reihe ist.
        case reference
        /// Mit einer veröffentlichten Liste abgeglichen.
        case external
        /// Mindestens ein Prüfverfahren meldet zuletzt eine Abweichung.
        case mismatched
    }

    /// Zusammenhängender Bereich größter Kanten mit gleichem Prüfstand.
    struct CoverageSegment: Equatable, Sendable {
        let edges: ClosedRange<Edge>
        let state: CoverageState
    }

    /// Vollständigkeitskarte einer Reihe: Lücken, ungeprüfte und geprüfte Bereiche von der
    /// Untergrenze bis zur größten gesicherten Kante, mit denselben Regeln wie der Prüfstand in
    /// `series()` (jüngste Prüfung je Prüfverfahren bzw. Quelle; abweichend vor extern vor Referenz vor unabhängig
    /// vor nur selbst).
    /// - Parameter series: Reihe aus `series()`.
    /// - Returns: Lückenlose, aufsteigende Stücke; benachbarte Stücke gleichen Stands zusammengefasst.
    /// - Throws: Lesefehler.
    func coverageMap(series: Series) throws -> [CoverageSegment] {
        let coverage = try ranges(seriesID: series.id).map(\.edges)
        let own = CheckGroup(path: series.path, options: try text("SELECT options FROM series WHERE id = ?", [.int(series.id)]) ?? "")
        var segments = Self.gaps(in: coverage, from: series.lowerEdge).map { CoverageSegment(edges: $0, state: .gap) }
        let checks = try checkRows(seriesID: series.id)
        let kinds = Self.kinds(of: checks.groups, own: own)
        Self.sweep(coverage: coverage, checks: checks.rows) { segment, active in
            segments.append(CoverageSegment(edges: segment, state: active.isEmpty ? .unchecked : Self.state(of: active, kinds: kinds)))
        }
        segments.sort { $0.edges.lowerBound < $1.edges.lowerBound }
        var merged: [CoverageSegment] = []
        for segment in segments {
            if let last = merged.last, last.state == segment.state, last.edges.upperBound + 1 == segment.edges.lowerBound {
                merged[merged.count - 1] = CoverageSegment(edges: last.edges.lowerBound...segment.edges.upperBound, state: last.state)
            } else {
                merged.append(segment)
            }
        }
        return merged
    }

    /// Prüfstand je Prüfverfahren bei bestandener Prüfung; einmal je Reihe bestimmt, nicht je Stück.
    /// - Parameters:
    ///   - groups: Prüfverfahren aus `checkRows(seriesID:)`.
    ///   - own: Prüfverfahren der Reihe selbst.
    private static func kinds(of groups: [CheckGroup], own: CheckGroup) -> [CoverageState] {
        groups.map { $0.isExternal ? .external : $0 == own ? .selfChecked : $0.isReference ? .reference : .independent }
    }

    /// Prüfstand eines Stücks mit mindestens einer Prüfung: je Prüfverfahren zählt die jüngste.
    /// - Parameters:
    ///   - active: Prüfungen über dem Stück, älteste zuerst.
    ///   - kinds: Prüfstand je Prüfverfahren aus `kinds(of:own:)`.
    private static func state(of active: some BidirectionalCollection<CheckRow>, kinds: [CoverageState]) -> CoverageState {
        var seen: [Int] = []
        var state = CoverageState.unchecked
        for check in active.reversed() where !seen.contains(check.group) {
            seen.append(check.group)
            let current = check.matched ? kinds[check.group] : .mismatched
            if current.rawValue > state.rawValue { state = current }
        }
        return state
    }

    /// Prüfverfahren eines Prüfergebnisses: Suchweg und Optionstext des Prüflaufs.
    private struct CheckGroup: Hashable {
        let path: String
        let options: String
        /// Abgleich mit einer veröffentlichten Liste; `path` trägt dann die Quelle.
        var isExternal = false

        /// Suchwege, die unter bestimmten Optionen als Referenz gelten; einmal ermittelt.
        private static let referencePaths = EulerCore.Path.all.filter { $0.referenceOptions != nil }

        /// Ob das Prüfverfahren die unabhängige Referenz ist; die Regel liegt im Suchweg-Typ.
        var isReference: Bool {
            Self.referencePaths.first { $0.id == path }?.isReference(options: SQLiteStore.options(options)) ?? false
        }
    }

    /// Prüfergebnis für die Auswertung in Kanten.
    private struct CheckRow {
        let edges: ClosedRange<Edge>
        /// Index des Prüfverfahrens in `checkRows(seriesID:).groups`.
        let group: Int
        let matched: Bool
    }

    /// Prüfergebnisse einer Reihe in Ablagereihenfolge (älteste zuerst), danach die externen
    /// Abgleiche je Quelle; je Prüfverfahren zählt in `state(of:kinds:)` die jüngste.
    /// - Returns: Prüfergebnisse und die Prüfverfahren, auf die `CheckRow.group` zeigt.
    private func checkRows(seriesID: Int) throws -> (rows: [CheckRow], groups: [CheckGroup]) {
        var groups: [CheckGroup] = []
        func index(of group: CheckGroup) -> Int {
            if let index = groups.firstIndex(of: group) { return index }
            groups.append(group)
            return groups.count - 1
        }
        // Prüfverfahren einmal je Prüflauf bestimmen; die Prüfzeilen tragen nur die Zeilennummer des Laufs.
        var groupOfRun: [Int: Int] = [:]
        for (run, group) in try query("SELECT rowid, path, options FROM runs WHERE series_id = ? AND kind = 'check'",
                                      [.int(seriesID)], { ($0.int(0), CheckGroup(path: $0.text(1), options: $0.text(2))) }) {
            groupOfRun[run] = index(of: group)
        }
        let rows = try query("""
            SELECT c.start_edge, c.end_edge, u.rowid, c.result = 'matched' FROM checks c JOIN runs u ON u.id = c.run_id
            WHERE c.series_id = ? ORDER BY c.id
            """, [.int(seriesID)]) { row in
            guard let group = groupOfRun[row.int(2)] else {
                throw StoreError.inconsistent(String(localized: "Prüfung liegt außerhalb der Abdeckung oder passt nicht zum Prüflauf"))
            }
            return CheckRow(edges: row.int(0)...row.int(1), group: group, matched: row.int(3) != 0)
        }
        let external = try query("""
            SELECT start_edge, end_edge, source, result = 'matched' FROM external_checks WHERE series_id = ? ORDER BY id
            """, [.int(seriesID)]) { row in
            (edges: row.int(0)...row.int(1), group: CheckGroup(path: row.text(2), options: "", isExternal: true), matched: row.int(3) != 0)
        }
        return (rows + external.map { CheckRow(edges: $0.edges, group: index(of: $0.group), matched: $0.matched) }, groups)
    }

    /// Zerlegt die Abdeckung an allen Grenzen von Bereichen und Prüfungen und meldet jedes Stück
    /// mit den Prüfungen, die es ganz überdecken.
    /// - Parameters:
    ///   - coverage: Abgelegte Bereiche, aufsteigend und überlappungsfrei.
    ///   - checks: Prüfungen in Ablagereihenfolge; dieselbe Reihenfolge gilt in `body`.
    ///   - body: Erhält jedes abgedeckte Stück und die dort aktiven Prüfungen (älteste zuerst).
    private static func sweep(coverage: [ClosedRange<Edge>], checks: [CheckRow],
                              _ body: (ClosedRange<Edge>, LazyMapSequence<[Int], CheckRow>) -> Void) {
        let byStart = checks.indices.sorted { checks[$0].edges.lowerBound < checks[$1].edges.lowerBound }
        var next = 0
        var active: [Int] = []
        for range in coverage {
            var start = range.lowerBound
            while start <= range.upperBound {
                active.removeAll { checks[$0].edges.upperBound < start }
                while next < byStart.count, checks[byStart[next]].edges.lowerBound <= start {
                    // Aktive Prüfungen bleiben in Ablagereihenfolge sortiert.
                    let index = byStart[next]
                    if checks[index].edges.upperBound >= start { active.insert(index, at: active.firstIndex { $0 > index } ?? active.endIndex) }
                    next += 1
                }
                // Das Stück endet vor der nächsten Grenze: Bereichsende, Ende einer aktiven oder Start einer neuen Prüfung.
                var end = range.upperBound
                for index in active { end = min(end, checks[index].edges.upperBound) }
                if next < byStart.count { end = min(end, checks[byStart[next]].edges.lowerBound - 1) }
                body(start...end, active.lazy.map { checks[$0] })
                start = end + 1
            }
        }
    }

    /// Sucht eine Reihe über ihre Kennung (Zahl) oder ihren Namen.
    /// - Parameter reference: z. B. `1` oder `euclid/side-pairs generator=mn ab 1`.
    /// - Returns: Reihe oder nil.
    func series(_ reference: String) throws -> Series? {
        let all = try series()
        if let id = Int(reference) { return all.first { $0.id == id } }
        return all.first { $0.name == reference }
    }

    /// Profilname des jüngsten Suchlaufs einer Reihe; „Fortsetzen…“ einer Reihe übernimmt ihn
    /// in CLI und GUI.
    /// - Parameter series: Reihe aus `series()`.
    /// - Returns: Profilname; nil, wenn die Reihe keinen Suchlauf hat.
    /// - Throws: Lesefehler.
    func latestSearchProfileName(series: Series) throws -> String? {
        try text("""
            SELECT profile_name FROM runs WHERE series_id = ? AND kind = 'search'
            ORDER BY started_at DESC, rowid DESC LIMIT 1
            """, [.int(series.id)])
    }

    /// Abgelegte Bereiche einer Reihe aufsteigend mit Laufkennung.
    func ranges(series name: String) throws -> [(edges: ClosedRange<Edge>, run: UUID)] {
        guard let id = try seriesID(name) else { return [] }
        return try ranges(seriesID: id)
    }

    private func ranges(seriesID: Int) throws -> [(edges: ClosedRange<Edge>, run: UUID)] {
        try query("SELECT start_edge, end_edge, run_id FROM ranges WHERE series_id = ? ORDER BY start_edge", [.int(seriesID)]) { row in
            guard let run = UUID(uuidString: row.text(2)) else { throw StoreError.inconsistent(String(localized: "Laufkennung \(row.text(2))")) }
            return (row.int(0)...row.int(1), run)
        }
    }

    /// Läufe in Startreihenfolge; Prüfläufe tragen die geprüfte Reihe.
    func runs() throws -> [RunRecord] {
        try runs(id: nil)
    }

    private func runs(id: UUID?) throws -> [RunRecord] {
        let filter = id == nil ? "" : "WHERE r.id = ?"
        return try query("""
            SELECT r.id, r.profile_name, r.path, r.options, r.lower_edge, r.upper_edge, r.core_version, r.started_at,
                   r.seconds, r.status, r.git_revision, r.kind, \(Self.nameSQL("s")),
                   r.workers, r.range_size, r.selection, r.add_ons, r.build, r.host_model, r.host_cores, r.os_version,
                   r.priority
            FROM runs r JOIN series s ON r.series_id = s.id \(filter) ORDER BY r.started_at, r.rowid
            """, id.map { [.text($0.uuidString)] } ?? []) { row in
            guard let id = UUID(uuidString: row.text(0)), let started = try? Date(row.text(7), strategy: .iso8601),
                  let status = RunStatus(rawValue: row.text(9)) else {
                throw StoreError.inconsistent(String(localized: "Lauf \(row.text(0))"))
            }
            let contract = EulerCore.Contract(path: row.text(2), options: Self.options(row.text(3)),
                                               edges: row.int(4)...row.int(5), coreVersion: row.text(6))
            var run = RunRecord(id: id, profileName: row.text(1), contract: contract, startedAt: started,
                                     gitRevision: row.isNull(10) ? nil : row.text(10),
                                     checkedSeries: row.text(11) == "check" ? row.text(12) : nil,
                                     execution: row.isNull(13) ? nil : RunRecord.Execution(
                                        workers: row.int(13), rangeSize: row.int(14),
                                        selection: try Self.selection(row.text(15)), addOns: row.text(16),
                                        priority: row.isNull(21) ? nil : EulerCore.Priority(rawValue: row.text(21))),
                                     host: row.isNull(17) ? nil : RunRecord.Host(
                                        build: row.text(17), model: row.text(18), cores: row.int(19), osVersion: row.text(20)))
            run.seconds = row.isNull(8) ? nil : row.double(8)
            run.status = status == .running && !RunLock.isHeld(run: id, store: url) ? .interrupted : status
            return run
        }
    }

    /// Rechenzeiten der Bereiche bzw. Prüfbereiche eines Laufs.
    /// - Parameter run: Laufkennung.
    /// - Returns: Anzahl, Summe und längste Rechenzeit in Sekunden; nil ohne erfasste Zeiten
    ///   (z. B. Läufe vor Schemaversion 4).
    /// - Throws: SQLite-Lesefehler.
    func rangeTimes(run: UUID) throws -> (count: Int, total: Double, longest: Double)? {
        let rows = try query("""
            SELECT COUNT(seconds), COALESCE(SUM(seconds), 0), COALESCE(MAX(seconds), 0) FROM (
                SELECT seconds FROM ranges WHERE run_id = ? UNION ALL SELECT seconds FROM checks WHERE run_id = ?)
            """, [.text(run.uuidString), .text(run.uuidString)]) { ($0.int(0), $0.double(1), $0.double(2)) }
        guard let row = rows.first, row.0 > 0 else { return nil }
        return (row.0, row.1, row.2)
    }

    /// Zählt jeden primitiven Ziegel unabhängig von der Anzahl seiner Fundreihen einmal.
    /// - Returns: Anzahl verschiedener Ziegel in der Ablage.
    /// - Throws: SQLite-Lesefehler.
    func brickCount() throws -> Int {
        try scalar("SELECT COUNT(*) FROM bricks") ?? 0
    }

    /// Größe der Datenbankdatei und darin freier Platz, etwa nach einer Migration, die Zeilen vereinigt.
    struct FileSpace: Equatable {
        /// Belegte Seiten der Datei in Bytes.
        let bytes: Int
        /// Davon freie Seiten in Bytes; erst `VACUUM` gibt sie an das Dateisystem zurück.
        let freeBytes: Int
        /// Anteil des freien Platzes an der Datei.
        var freeShare: Double { bytes > 0 ? Double(freeBytes) / Double(bytes) : 0 }
        /// Ob sich Verkleinern lohnt; erst ab einem Viertel freien Platzes, sonst wäre ein Hinweis Rauschen.
        var isWorthCompacting: Bool { freeShare >= 0.25 }

        /// Befehl, der eine kompakte Kopie neben die Datei schreibt; `VACUUM` bleibt außerhalb der App.
        static func compactCommand(for url: URL) -> String {
            "sqlite3 \"\(url.path)\" \"VACUUM INTO '\(url.deletingPathExtension().path)-kompakt.sqlite'\""
        }
    }

    /// Belegung der Datei aus `page_count`, `freelist_count` und `page_size`.
    func fileSpace() throws -> FileSpace {
        let pageSize = try scalar("PRAGMA page_size") ?? 0
        return FileSpace(bytes: (try scalar("PRAGMA page_count") ?? 0) * pageSize,
                         freeBytes: (try scalar("PRAGMA freelist_count") ?? 0) * pageSize)
    }

    /// Primitive Ziegel einer Reihe, aufsteigend.
    func bricks(series name: String) throws -> [Brick] {
        guard let id = try seriesID(name) else { return [] }
        return try brickRows("SELECT a, b, c FROM findings WHERE series_id = ? ORDER BY a, b, c", [.int(id)])
    }

    private func brickRows(_ sql: String, _ values: [Value] = []) throws -> [Brick] {
        try query(sql, values) { row in
            guard let brick = Brick(a: row.int(0), b: row.int(1), c: row.int(2)) else {
                throw StoreError.inconsistent(String(localized: "Ziegel (\(row.int(0)), \(row.int(1)), \(row.int(2)))"))
            }
            return brick
        }
    }

    // MARK: Optionstext

    /// Optionen als `key=value,…`, sortiert; `-` ohne Optionen (wie `EulerCore.Contract.series`).
    static func optionsText(_ options: EulerCore.Options) -> String {
        let text = options.values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        return text.isEmpty ? "-" : text
    }

    static func options(_ text: String) -> EulerCore.Options {
        guard text != "-" else { return [:] }
        return EulerCore.Options(Dictionary(text.split(separator: ",").compactMap { item -> (String, String)? in
            let parts = item.split(separator: "=", maxSplits: 1).map(String.init)
            return parts.count == 2 ? (parts[0], parts[1]) : nil
        }, uniquingKeysWith: { $1 }))
    }

    // MARK: Auswahltext

    /// Bereichsauswahl als `a...b,c...d`.
    static func selectionText(_ selection: [ClosedRange<Edge>]) -> String {
        selection.map { "\($0.lowerBound)...\($0.upperBound)" }.joined(separator: ",")
    }

    /// Liest eine Bereichsauswahl aus `selectionText`.
    /// - Throws: `StoreError.inconsistent` bei unlesbarem Text.
    static func selection(_ text: String) throws -> [ClosedRange<Edge>] {
        try text.split(separator: ",").map { item in
            let parts = item.split(separator: ".", omittingEmptySubsequences: true)
            guard parts.count == 2, let lower = Edge(parts[0]), let upper = Edge(parts[1]), lower <= upper else {
                throw StoreError.inconsistent(String(localized: "Bereichsauswahl \(text)"))
            }
            return lower...upper
        }
    }

    // MARK: SQLite-Hilfen

    /// Gebundener Parameterwert.
    enum Value {
        case int(Int)
        case real(Double)
        case text(String)
        case null
    }

    /// Lesezugriff auf eine Ergebniszeile.
    struct Row {
        let statement: OpaquePointer
        func int(_ column: Int32) -> Int { Int(sqlite3_column_int64(statement, column)) }
        func double(_ column: Int32) -> Double { sqlite3_column_double(statement, column) }
        func text(_ column: Int32) -> String { sqlite3_column_text(statement, column).map { String(cString: $0) } ?? "" }
        func isNull(_ column: Int32) -> Bool { sqlite3_column_type(statement, column) == SQLITE_NULL }
    }

    /// Lässt SQLite gebundene Texte kopieren.
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    /// Belegte Datei (Sperre eines anderen Prozesses) als eigener Fehler, sonst `inconsistent`.
    private func error() -> any Error {
        let code = sqlite3_errcode(db) & 0xFF
        if code == SQLITE_BUSY || code == SQLITE_LOCKED { return Busy() }
        return StoreError.inconsistent("SQLite: \(String(cString: sqlite3_errmsg(db)))")
    }

    /// Ein anderer Prozess hält die Schreibsperre länger als die Wartezeit von 5 s.
    struct Busy: LocalizedError {
        var errorDescription: String? {
            String(localized: "Datenbank belegt: Ein anderer Lauf schreibt gerade, z. B. ein angehaltener Job (jobs, fg). Danach erneut starten.")
        }
    }

    private func prepare(_ sql: String, _ values: [Value]) throws -> OpaquePointer {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else { throw error() }
        for (index, value) in values.enumerated() {
            let position = Int32(index + 1)
            let code = switch value {
            case .int(let number): sqlite3_bind_int64(statement, position, sqlite3_int64(number))
            case .real(let number): sqlite3_bind_double(statement, position, number)
            case .text(let string): sqlite3_bind_text(statement, position, string, -1, Self.transient)
            case .null: sqlite3_bind_null(statement, position)
            }
            guard code == SQLITE_OK else {
                sqlite3_finalize(statement)
                throw error()
            }
        }
        return statement
    }

    private func execute(_ sql: String, _ values: [Value] = []) throws {
        connectionLock.lock()
        defer { connectionLock.unlock() }
        let statement = try prepare(sql, values)
        defer { sqlite3_finalize(statement) }
        var code = sqlite3_step(statement)
        while code == SQLITE_ROW { code = sqlite3_step(statement) }
        guard code == SQLITE_DONE else { throw error() }
    }

    private func query<T>(_ sql: String, _ values: [Value] = [], _ read: (Row) throws -> T) throws -> [T] {
        connectionLock.lock()
        defer { connectionLock.unlock() }
        let statement = try prepare(sql, values)
        defer { sqlite3_finalize(statement) }
        var result: [T] = []
        while true {
            let code = sqlite3_step(statement)
            if code == SQLITE_DONE { return result }
            guard code == SQLITE_ROW else { throw error() }
            result.append(try read(Row(statement: statement)))
        }
    }

    private func scalar(_ sql: String, _ values: [Value] = []) throws -> Int? {
        try query(sql, values) { $0.int(0) }.first
    }

    private func text(_ sql: String, _ values: [Value] = []) throws -> String? {
        try query(sql, values) { $0.text(0) }.first
    }

    /// Führt den Block als Schreibtransaktion aus; bei einem Fehler wird alles zurückgenommen.
    func transaction(_ body: () throws -> Void) throws {
        connectionLock.lock()
        defer { connectionLock.unlock() }
        try execute("BEGIN IMMEDIATE")
        do {
            try body()
            try execute("COMMIT")
        } catch {
            try? execute("ROLLBACK")
            throw error
        }
    }
}

extension SQLiteStore {
    /// Bewahrt beide Ursachen, wenn auch der Abschluss eines fehlgeschlagenen Laufs scheitert.
    struct CompletionError: LocalizedError {
        let cause: any Error
        let completion: any Error

        var errorDescription: String? {
            let reason = cause is CancellationError ? String(localized: "Lauf abgebrochen") : cause.localizedDescription
            return String(localized: "\(reason) – Laufstatus konnte nicht gespeichert werden. \(completion.localizedDescription)")
        }
    }

    /// Schreibt genau einen Endstatus. Nach erfolgreichem Schreiben gilt dieser auch bei spätem Stop.
    func complete(_ run: RunRecord, seconds: Double, failure: (any Error)?) throws -> RunRecord {
        let status: RunStatus = failure.map { $0 is CancellationError ? .cancelled : .failed } ?? .finished
        do {
            try finish(run: run.id, seconds: seconds, status: status)
        } catch {
            guard let failure else { throw error }
            throw CompletionError(cause: failure, completion: error)
        }
        if let failure { throw failure }
        guard let stored = try runs(id: run.id).first else { throw StoreError.unknownRun(run.id) }
        return stored
    }
}
