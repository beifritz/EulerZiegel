import EulerZiegelCore
import Foundation
import SQLite3

/// Ergebnisablage als SQLite-Datenbank für beliebig viele Ergebnisreihen.
///
/// Tabellen (Schemaversion 5, Spaltennamen und Typen auch für MariaDB gewählt):
/// - `meta(key, value)`: Angaben zur Datenbank.
/// - `series`: Ergebnisreihen, eindeutig über Suchweg, Optionen und Untergrenze; der Name,
///   z. B. `euclid/side-pairs generator=mn ab 1`, wird daraus abgeleitet (`nameSQL`).
/// - `runs`: Such- und Prüfläufe mit Vertrag, Git-Stand, Start, Dauer, Status, Ausführungsparametern
///   (Worker, Bereichsgröße, Auswahl, Add-ons) sowie Build und Rechner; NULL bei älteren Läufen.
/// - `ranges`: abgeschlossene Bereiche größter Kanten je Reihe mit Rechenzeit (`seconds`, NULL bei älteren).
/// - `bricks`: primitive Ziegel, kanonisch `a > b > c`, jeder genau einmal.
/// - `findings`: welche Reihe welchen Ziegel gefunden hat; der Bereich folgt aus der größten Kante `a`.
/// - `checks`, `check_differences`: Prüfergebnisse je Bereich mit Rechenzeit und abweichende Ziegel.
///
/// Jeder Bereich bzw. Prüfbereich wird in einer Transaktion geschrieben; im WAL-Modus
/// können andere Programme (z. B. ein Datenbankbetrachter) während eines Laufs lesen.
/// Die rekursive Sperre schützt auch mehrteilige Operationen auf derselben Verbindung.
/// FULLMUTEX allein serialisiert nur einzelne SQLite-Aufrufe.
final class SQLiteStore: CheckStore, @unchecked Sendable {
    private let connectionLock = NSRecursiveLock()
    /// Sperren der in dieser Verbindung begonnenen, noch offenen Läufe (`RunLock`).
    private var runLocks: [UUID: Int32] = [:]

    /// Kennung im Dateikopf (`PRAGMA application_id`), ASCII „EZbr“.
    static let applicationID: Int32 = 0x455A_6272
    /// Aktuelle Schemaversion (`PRAGMA user_version`).
    static let schemaVersion: Int32 = 5

    /// Migrationen je Ausgangsversion; Eintrag `n` hebt Version `n` auf `n + 1`.
    /// Versionen 1 und 2 (eine Datei je Reihe) werden nicht migriert, sondern neu gerechnet.
    private static let migrations: [Int: [String]] = [
        3: runColumns.map { "ALTER TABLE runs ADD COLUMN \($0)" } + [
            "ALTER TABLE ranges ADD COLUMN seconds DOUBLE",
            "ALTER TABLE checks ADD COLUMN seconds DOUBLE",
        ],
        // Reihe eindeutig über ihre Spalten, Funde ohne Bereichsanfang, Prüfungen ohne festen
        // Verweis auf einen Bereich. SQLite kann Schlüssel nicht ändern: Tabellen neu anlegen.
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
        ],
    ]
    /// Spalten der Ausführungsparameter und des Rechners in `runs` (ab Schemaversion 4).
    private static let runColumns = [
        "workers INTEGER", "range_size BIGINT", "selection TEXT", "add_ons TEXT",
        "build VARCHAR(8)", "host_model TEXT", "host_cores INTEGER", "os_version TEXT",
    ]
    /// Älteste Version, die noch migriert wird.
    private static let oldestSupportedVersion = 3

    /// Eine Ergebnisreihe mit Kennung und Abdeckung.
    struct Series: Equatable {
        let id: Int
        let name: String
        let path: String
        let options: EulerCore.Options
        let lowerEdge: Edge
        let ranges: Int
        let upperEdge: Edge?
        let bricks: Int
        let selfCheckedRanges: Int
        let independentRanges: Int
        let mismatchedRanges: Int
        /// Häufigkeit einschließlich Wiederholungen und abweichender Ergebnisse.
        let checkCount: Int
        let leastChecks: Int
        let mostChecks: Int
        var checkedRanges: Int { selfCheckedRanges + independentRanges }
        var uncheckedRanges: Int { ranges - checkedRanges - mismatchedRanges }
        var checksPerRange: ClosedRange<Int> {
            (uncheckedRanges > 0 ? 0 : leastChecks)...mostChecks
        }
    }

    let url: URL
    private let db: OpaquePointer

    /// Öffnet eine vorhandene Ablage oder legt eine neue an und prüft ihren Bestand.
    /// - Parameter url: Pfad der Datenbankdatei; der Ordner muss existieren.
    /// - Throws: `EulerCore.StoreError` bei fremder Datei, alter Schemaversion oder widersprüchlichem Bestand.
    init(url: URL) throws {
        self.url = url
        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &handle, flags, nil) == SQLITE_OK, let handle else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "unbekannt"
            sqlite3_close(handle)
            throw EulerCore.StoreError.inconsistent("Datenbank nicht zu öffnen: \(message)")
        }
        db = handle
        // Ab hier sind alle Eigenschaften gesetzt: Scheitert die Prüfung, schließt `deinit` die Verbindung.
        try execute("PRAGMA foreign_keys = ON")
        sqlite3_busy_timeout(db, 5_000)
        try prepareSchema()
        try check()
    }

    deinit {
        for (run, descriptor) in runLocks { RunLock.release(descriptor, run: run, store: url) }
        sqlite3_close(db)
    }

    // MARK: Schema und Prüfung

    /// Legt das Schema in einer leeren Datei an oder prüft Kennung und Version einer vorhandenen.
    private func prepareSchema() throws {
        let applicationID = try scalar("PRAGMA application_id") ?? 0
        let version = try scalar("PRAGMA user_version") ?? 0
        let tables = try scalar("SELECT COUNT(*) FROM sqlite_master") ?? 0
        if tables == 0 {
            try execute("PRAGMA journal_mode = WAL")
            try transaction {
                try execute("PRAGMA application_id = \(Self.applicationID)")
                try execute("PRAGMA user_version = \(Self.schemaVersion)")
                for statement in Self.schema { try execute(statement) }
                try execute("INSERT INTO meta (key, value) VALUES ('created_by', ?)", [.text(EulerCore.version)])
            }
            return
        }
        guard applicationID == Int(Self.applicationID) else {
            throw EulerCore.StoreError.inconsistent("keine EulerZiegel-Ablage (application_id \(applicationID))")
        }
        guard version >= Self.oldestSupportedVersion else {
            throw EulerCore.StoreError.inconsistent(
                "Schemaversion \(version) ist eine frühere Einzelablage je Reihe; bitte in eine neue Datenbank neu rechnen")
        }
        guard version <= Int(Self.schemaVersion) else {
            throw EulerCore.StoreError.inconsistent("Schemaversion \(version), unterstützt bis \(Self.schemaVersion)")
        }
        // Migrationen legen Tabellen neu an; Verweise prüft danach `check()`.
        try execute("PRAGMA foreign_keys = OFF")
        defer { try? execute("PRAGMA foreign_keys = ON") }
        for from in version..<Int(Self.schemaVersion) {
            guard let statements = Self.migrations[from] else {
                throw EulerCore.StoreError.inconsistent("keine Migration von Schemaversion \(from)")
            }
            try transaction {
                for statement in statements { try execute(statement) }
                try execute("PRAGMA user_version = \(from + 1)")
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
            \(runColumns.joined(separator: ",\n    "))
        )
        """,
        """
        CREATE TABLE ranges (
            series_id INTEGER NOT NULL REFERENCES series(id),
            start_edge BIGINT NOT NULL,
            end_edge BIGINT NOT NULL CHECK (end_edge >= start_edge),
            run_id CHAR(36) NOT NULL REFERENCES runs(id),
            seconds DOUBLE,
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
        "CREATE INDEX checks_series ON checks(series_id, start_edge)"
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

    /// Prüft Bestandsregeln, die das Schema allein nicht erzwingt, z. B. nach Bearbeitung in einem Datenbankbetrachter.
    private func check() throws {
        let mismatchedRuns = try scalar("""
            SELECT COUNT(*) FROM runs JOIN series ON runs.series_id = series.id
            WHERE runs.kind = 'search' AND (runs.path <> series.path OR runs.options <> series.options OR runs.lower_edge <> series.lower_edge)
            """) ?? 0
        guard mismatchedRuns == 0 else { throw EulerCore.StoreError.inconsistent("Suchlauf gehört nicht zu seiner Reihe") }
        let overlaps = try scalar("""
            SELECT COUNT(*) FROM ranges r1 JOIN ranges r2
            ON r1.series_id = r2.series_id AND r1.start_edge < r2.start_edge AND r1.end_edge >= r2.start_edge
            """) ?? 0
        guard overlaps == 0 else { throw EulerCore.StoreError.inconsistent("überlappende Bereiche") }
        let outside = try scalar("""
            SELECT COUNT(*) FROM findings f WHERE NOT EXISTS (
                SELECT 1 FROM ranges r WHERE r.series_id = f.series_id AND f.a BETWEEN r.start_edge AND r.end_edge)
            """) ?? 0
        guard outside == 0 else { throw EulerCore.StoreError.inconsistent("Ziegel außerhalb ihres Bereichs") }
        let foreignChecks = try scalar("""
            SELECT COUNT(*) FROM checks LEFT JOIN ranges
            ON checks.series_id = ranges.series_id AND checks.start_edge = ranges.start_edge
            LEFT JOIN runs ON checks.run_id = runs.id
            WHERE ranges.end_edge IS NOT checks.end_edge OR runs.kind IS NOT 'check' OR runs.series_id IS NOT checks.series_id
            """) ?? 0
        guard foreignChecks == 0 else { throw EulerCore.StoreError.inconsistent("Prüfung passt nicht zu Bereich oder Prüflauf") }
        let dangling = try scalar("SELECT COUNT(*) FROM pragma_foreign_key_check") ?? 0
        guard dangling == 0 else { throw EulerCore.StoreError.inconsistent("Verweise auf unbekannte Reihen, Läufe, Bereiche oder Ziegel") }
        let bricks = try query("SELECT a, b, c FROM bricks", []) { ($0.int(0), $0.int(1), $0.int(2)) }
        for brick in bricks {
            guard let valid = Brick(a: brick.0, b: brick.1, c: brick.2), valid.isPrimitive else {
                throw EulerCore.StoreError.inconsistent("Ziegel (\(brick.0), \(brick.1), \(brick.2)) ist kein primitiver Euler-Ziegel")
            }
        }
    }

    // MARK: SearchStore

    func coverage(for contract: EulerCore.Contract) throws -> EulerCore.Coverage {
        guard let series = try seriesID(contract.series) else { return EulerCore.Coverage() }
        return try EulerCore.Coverage(ranges(seriesID: series).map(\.edges))
    }

    func begin(_ run: SearchRun) throws {
        // Erst sperren, dann eintragen: Ein sichtbarer Lauf `running` hat so immer eine gehaltene Sperre.
        let descriptor = try RunLock.acquire(run: run.id, store: url)
        do {
            try insert(run)
        } catch {
            RunLock.release(descriptor, run: run.id, store: url)
            throw error
        }
        connectionLock.withLock { runLocks[run.id] = descriptor }
    }

    private func insert(_ run: SearchRun) throws {
        try transaction {
            let series: Int
            if let checked = run.checkedSeries {
                guard let id = try seriesID(checked) else { throw EulerCore.StoreError.inconsistent("unbekannte Reihe \(checked)") }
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
                                  build, host_model, host_cores, os_version)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, [.text(run.id.uuidString), .text(run.checkedSeries == nil ? "search" : "check"), .int(series),
                      .text(run.contract.path), .text(Self.optionsText(run.contract.options)),
                      .int(run.contract.lowerEdge), .int(run.contract.upperEdge), .text(run.profileName),
                      .text(run.contract.coreVersion), run.gitRevision.map(Value.text) ?? .null,
                      .text(run.startedAt.formatted(.iso8601)), .text(run.status.rawValue),
                      run.execution.map { .int($0.workers) } ?? .null, run.execution.map { .int($0.rangeSize) } ?? .null,
                      run.execution.map { .text(Self.selectionText($0.selection)) } ?? .null,
                      run.execution.map { .text($0.addOns) } ?? .null,
                      run.host.map { .text($0.build) } ?? .null, run.host.map { .text($0.model) } ?? .null,
                      run.host.map { .int($0.cores) } ?? .null, run.host.map { .text($0.osVersion) } ?? .null])
        }
    }

    func record(_ batch: EulerCore.Batch, run: UUID) throws {
        try transaction {
            guard let series = try scalar("SELECT series_id FROM runs WHERE id = ? AND kind = 'search'", [.text(run.uuidString)]) else {
                throw EulerCore.StoreError.unknownRun(run)
            }
            let overlapping = try scalar("""
                SELECT COUNT(*) FROM ranges WHERE series_id = ? AND start_edge <= ? AND end_edge >= ?
                """, [.int(series), .int(batch.edges.upperBound), .int(batch.edges.lowerBound)]) ?? 0
            guard overlapping == 0 else { throw EulerCore.StoreError.overlappingRange(batch.edges) }
            try execute("INSERT INTO ranges (series_id, start_edge, end_edge, run_id, seconds) VALUES (?, ?, ?, ?, ?)",
                        [.int(series), .int(batch.edges.lowerBound), .int(batch.edges.upperBound), .text(run.uuidString),
                         .real(batch.elapsed.inSeconds)])
            for brick in batch.bricks {
                guard let valid = Brick(a: brick.a, b: brick.b, c: brick.c), valid.isPrimitive,
                      batch.edges.contains(brick.a) else {
                    throw EulerCore.StoreError.inconsistent("Ungültiger Fund \(brick) im Bereich \(batch.edges)")
                }
                try execute("INSERT OR IGNORE INTO bricks (a, b, c) VALUES (?, ?, ?)", [.int(brick.a), .int(brick.b), .int(brick.c)])
                try execute("INSERT INTO findings (series_id, a, b, c) VALUES (?, ?, ?, ?)",
                            [.int(series), .int(brick.a), .int(brick.b), .int(brick.c)])
            }
        }
    }

    func finish(run: UUID, seconds: Double, status: SearchRunStatus) throws {
        connectionLock.lock()
        defer {
            if let descriptor = runLocks.removeValue(forKey: run) { RunLock.release(descriptor, run: run, store: url) }
            connectionLock.unlock()
        }
        try execute("UPDATE runs SET seconds = ?, status = ? WHERE id = ?",
                    [.real(seconds), .text(status.rawValue), .text(run.uuidString)])
        guard sqlite3_changes(db) == 1 else { throw EulerCore.StoreError.unknownRun(run) }
    }

    // MARK: CheckStore

    func uncheckedRanges(series: String, checker: EulerCore.Contract) throws -> [ClosedRange<Edge>] {
        guard let id = try seriesID(series) else { throw EulerCore.StoreError.inconsistent("unbekannte Reihe \(series)") }
        return try query("""
            SELECT start_edge, end_edge FROM ranges r
            WHERE r.series_id = ? AND COALESCE((
                SELECT c.result FROM checks c JOIN runs u ON c.run_id = u.id
                WHERE c.series_id = r.series_id AND c.start_edge = r.start_edge
                  AND u.path = ? AND u.options = ?
                ORDER BY c.id DESC LIMIT 1), '') <> 'matched'
            ORDER BY start_edge
            """, [.int(id), .text(checker.path), .text(Self.optionsText(checker.options))]) { $0.int(0)...$0.int(1) }
    }

    func storedBricks(series: String, in range: ClosedRange<Edge>) throws -> [Brick] {
        guard let id = try seriesID(series) else { throw EulerCore.StoreError.inconsistent("unbekannte Reihe \(series)") }
        return try brickRows("SELECT a, b, c FROM findings WHERE series_id = ? AND a BETWEEN ? AND ? ORDER BY a, b, c",
                             [.int(id), .int(range.lowerBound), .int(range.upperBound)])
    }

    func record(_ check: EulerCore.Check, run: UUID, elapsed: Duration) throws {
        try transaction {
            guard let series = try scalar("SELECT series_id FROM runs WHERE id = ? AND kind = 'check'", [.text(run.uuidString)]) else {
                throw EulerCore.StoreError.unknownRun(run)
            }
            guard try scalar("SELECT end_edge FROM ranges WHERE series_id = ? AND start_edge = ?",
                             [.int(series), .int(check.edges.lowerBound)]) == check.edges.upperBound else {
                throw EulerCore.StoreError.inconsistent("Geprüfter Bereich \(check.edges) ist kein abgelegter Bereich")
            }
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

    // MARK: Lesen

    /// Kennung einer Reihe; nil, wenn sie nicht existiert.
    func seriesID(_ name: String) throws -> Int? {
        try scalar("SELECT id FROM series WHERE \(Self.nameSQL()) = ?", [.text(name)])
    }

    /// Alle Reihen mit Abdeckung und Prüfstand, nach Kennung.
    func series() throws -> [Series] {
        try query("""
            WITH history AS (
                SELECT c.series_id, c.start_edge, c.result, u.path, u.options,
                       ROW_NUMBER() OVER (
                           PARTITION BY c.series_id, c.start_edge, u.path, u.options ORDER BY c.id DESC
                       ) AS position
                FROM checks c JOIN runs u ON u.id = c.run_id
            ), status AS (
                SELECT h.series_id, h.start_edge,
                       COUNT(*) AS attempts,
                       MAX(CASE WHEN h.position <> 1 THEN 0
                                WHEN h.result = 'mismatch' THEN 3
                                WHEN h.path <> s.path OR h.options <> s.options THEN 2
                                ELSE 1 END) AS priority
                FROM history h JOIN series s ON s.id = h.series_id
                GROUP BY h.series_id, h.start_edge
            )
            SELECT s.id, \(Self.nameSQL("s")), s.path, s.options, s.lower_edge,
                   (SELECT COUNT(*) FROM ranges r WHERE r.series_id = s.id),
                   (SELECT MAX(end_edge) FROM ranges r WHERE r.series_id = s.id),
                   (SELECT COUNT(*) FROM findings f WHERE f.series_id = s.id),
                   COUNT(CASE WHEN t.priority = 1 THEN 1 END),
                   COUNT(CASE WHEN t.priority = 2 THEN 1 END),
                   COUNT(CASE WHEN t.priority = 3 THEN 1 END),
                   COALESCE(SUM(t.attempts), 0), COALESCE(MIN(t.attempts), 0), COALESCE(MAX(t.attempts), 0)
            FROM series s LEFT JOIN status t ON t.series_id = s.id
            GROUP BY s.id ORDER BY s.id
            """) { row in
            Series(id: row.int(0), name: row.text(1), path: row.text(2), options: Self.options(row.text(3)),
                   lowerEdge: row.int(4), ranges: row.int(5), upperEdge: row.isNull(6) ? nil : row.int(6),
                   bricks: row.int(7), selfCheckedRanges: row.int(8), independentRanges: row.int(9),
                   mismatchedRanges: row.int(10), checkCount: row.int(11),
                   leastChecks: row.int(12), mostChecks: row.int(13))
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

    /// Abgelegte Bereiche einer Reihe aufsteigend mit Laufkennung.
    func ranges(series name: String) throws -> [(edges: ClosedRange<Edge>, run: UUID)] {
        guard let id = try seriesID(name) else { return [] }
        return try ranges(seriesID: id)
    }

    private func ranges(seriesID: Int) throws -> [(edges: ClosedRange<Edge>, run: UUID)] {
        try query("SELECT start_edge, end_edge, run_id FROM ranges WHERE series_id = ? ORDER BY start_edge", [.int(seriesID)]) { row in
            guard let run = UUID(uuidString: row.text(2)) else { throw EulerCore.StoreError.inconsistent("Laufkennung \(row.text(2))") }
            return (row.int(0)...row.int(1), run)
        }
    }

    /// Läufe in Startreihenfolge; Prüfläufe tragen die geprüfte Reihe.
    func runs() throws -> [SearchRun] {
        try runs(id: nil)
    }

    private func runs(id: UUID?) throws -> [SearchRun] {
        let filter = id == nil ? "" : "WHERE r.id = ?"
        return try query("""
            SELECT r.id, r.profile_name, r.path, r.options, r.lower_edge, r.upper_edge, r.core_version, r.started_at,
                   r.seconds, r.status, r.git_revision, r.kind, \(Self.nameSQL("s")),
                   r.workers, r.range_size, r.selection, r.add_ons, r.build, r.host_model, r.host_cores, r.os_version
            FROM runs r JOIN series s ON r.series_id = s.id \(filter) ORDER BY r.started_at, r.rowid
            """, id.map { [.text($0.uuidString)] } ?? []) { row in
            guard let id = UUID(uuidString: row.text(0)), let started = try? Date(row.text(7), strategy: .iso8601),
                  let status = SearchRunStatus(rawValue: row.text(9)) else {
                throw EulerCore.StoreError.inconsistent("Lauf \(row.text(0))")
            }
            let contract = EulerCore.Contract(path: row.text(2), options: Self.options(row.text(3)),
                                               edges: row.int(4)...row.int(5), coreVersion: row.text(6))
            var run = SearchRun(id: id, profileName: row.text(1), contract: contract, startedAt: started,
                                     gitRevision: row.isNull(10) ? nil : row.text(10),
                                     checkedSeries: row.text(11) == "check" ? row.text(12) : nil,
                                     execution: row.isNull(13) ? nil : SearchRun.Execution(
                                        workers: row.int(13), rangeSize: row.int(14),
                                        selection: try Self.selection(row.text(15)), addOns: row.text(16)),
                                     host: row.isNull(17) ? nil : SearchRun.Host(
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
    /// - Throws: S"""Lite-Lesefehler.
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

    /// Primitive Ziegel einer Reihe, aufsteigend.
    func bricks(series name: String) throws -> [Brick] {
        guard let id = try seriesID(name) else { return [] }
        return try brickRows("SELECT a, b, c FROM findings WHERE series_id = ? ORDER BY a, b, c", [.int(id)])
    }

    private func brickRows(_ sql: String, _ values: [Value] = []) throws -> [Brick] {
        try query(sql, values) { row in
            guard let brick = Brick(a: row.int(0), b: row.int(1), c: row.int(2)) else {
                throw EulerCore.StoreError.inconsistent("Ziegel (\(row.int(0)), \(row.int(1)), \(row.int(2)))")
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
    /// - Throws: `EulerCore.StoreError.inconsistent` bei unlesbarem Text.
    static func selection(_ text: String) throws -> [ClosedRange<Edge>] {
        try text.split(separator: ",").map { item in
            let parts = item.split(separator: ".", omittingEmptySubsequences: true)
            guard parts.count == 2, let lower = Edge(parts[0]), let upper = Edge(parts[1]), lower <= upper else {
                throw EulerCore.StoreError.inconsistent("Bereichsauswahl \(text)")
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

    private func error() -> EulerCore.StoreError {
        .inconsistent("SQLite: \(String(cString: sqlite3_errmsg(db)))")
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
    func complete(_ run: SearchRun, seconds: Double, failure: (any Error)?) throws -> SearchRun {
        let status: SearchRunStatus = failure.map { $0 is CancellationError ? .cancelled : .failed } ?? .finished
        do {
            try finish(run: run.id, seconds: seconds, status: status)
        } catch {
            guard let failure else { throw error }
            throw CompletionError(cause: failure, completion: error)
        }
        if let failure { throw failure }
        guard let stored = try runs(id: run.id).first else { throw EulerCore.StoreError.unknownRun(run.id) }
        return stored
    }
}
