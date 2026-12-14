import EulerZiegelCore
import Foundation
import SQLite3

/// Ergebnisablage als SQLite-Datenbank für genau eine Ergebnisreihe.
///
/// Tabellen (Schemaversion 2, Spaltennamen auch in MariaDB gültig):
/// - `meta(key, value)`: `series` = Ergebnisreihe, z. B. `euclid/side-pairs generator=mn ab 1`.
/// - `runs`: Lauf mit Kennung, Profilname, Suchvertrag, Git-Stand, Start, Dauer und Status.
/// - `ranges(start_edge, end_edge, run_id)`: abgeschlossene Bereiche größter Kanten.
/// - `bricks(a, b, c, range_start)`: primitive Ziegel, kanonisch `a > b > c`.
///
/// Ältere Schemaversionen werden beim Öffnen schrittweise migriert (`migrations`).
/// Jeder Bereich wird mit seinen Ziegeln in einer Transaktion geschrieben; im WAL-Modus
/// können andere Programme (z. B. ein Datenbankbetrachter) während eines Laufs lesen.
/// Für einen Schreiber gedacht. Die Verbindung wird serialisiert geöffnet
/// (`SQLITE_OPEN_FULLMUTEX`), daher ist die Klasse über Tasks hinweg nutzbar.
final class BrickStoreSQLite: BrickSearchStore, @unchecked Sendable {
    /// Kennung im Dateikopf (`PRAGMA application_id`), ASCII „EZbr“.
    static let applicationID: Int32 = 0x455A_6272
    /// Aktuelle Schemaversion (`PRAGMA user_version`).
    static let schemaVersion: Int32 = 2

    /// Migrationen je Ausgangsversion; Eintrag `n` hebt Version `n` auf `n + 1`.
    private static let migrations: [Int: [String]] = [
        // 1 → 2: Git-Stand je Lauf; ältere Läufe bleiben ohne Angabe (NULL).
        1: ["ALTER TABLE runs ADD COLUMN git_revision TEXT"]
    ]

    let url: URL
    private let db: OpaquePointer

    /// Öffnet eine vorhandene Ablage oder legt eine neue an und prüft ihren Bestand.
    /// - Parameter url: Pfad der Datenbankdatei.
    /// - Throws: `BrickSearchStoreError` bei fremder Datei, anderer Schemaversion oder widersprüchlichem Bestand.
    init(url: URL) throws {
        self.url = url
        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &handle, flags, nil) == SQLITE_OK, let handle else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "unbekannt"
            sqlite3_close(handle)
            throw BrickSearchStoreError.inconsistent("Datenbank nicht zu öffnen: \(message)")
        }
        db = handle
        do {
            try execute("PRAGMA foreign_keys = ON")
            try prepareSchema()
            try check()
        } catch {
            sqlite3_close(db)
            throw error
        }
    }

    deinit {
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
                try execute("""
                    CREATE TABLE meta (
                        key VARCHAR(64) PRIMARY KEY,
                        value TEXT NOT NULL
                    )
                    """)
                try execute("""
                    CREATE TABLE runs (
                        id CHAR(36) PRIMARY KEY,
                        profile_name TEXT NOT NULL,
                        path TEXT NOT NULL,
                        options TEXT NOT NULL,
                        lower_edge BIGINT NOT NULL,
                        upper_edge BIGINT NOT NULL,
                        core_version TEXT NOT NULL,
                        git_revision TEXT,
                        started_at TEXT NOT NULL,
                        seconds DOUBLE,
                        status VARCHAR(16) NOT NULL CHECK (status IN ('running', 'finished', 'cancelled', 'failed'))
                    )
                    """)
                try execute("""
                    CREATE TABLE ranges (
                        start_edge BIGINT PRIMARY KEY,
                        end_edge BIGINT NOT NULL CHECK (end_edge >= start_edge),
                        run_id CHAR(36) NOT NULL REFERENCES runs(id)
                    )
                    """)
                try execute("""
                    CREATE TABLE bricks (
                        a BIGINT NOT NULL,
                        b BIGINT NOT NULL,
                        c BIGINT NOT NULL,
                        range_start BIGINT NOT NULL REFERENCES ranges(start_edge),
                        PRIMARY KEY (a, b, c),
                        CHECK (a > b AND b > c AND c > 0)
                    )
                    """)
                try execute("CREATE INDEX bricks_range ON bricks(range_start)")
                try execute("CREATE INDEX ranges_run ON ranges(run_id)")
            }
            return
        }
        guard applicationID == Int(Self.applicationID) else {
            throw BrickSearchStoreError.inconsistent("keine EulerZiegel-Ablage (application_id \(applicationID))")
        }
        guard (1...Int(Self.schemaVersion)).contains(version) else {
            throw BrickSearchStoreError.inconsistent("Schemaversion \(version), unterstützt bis \(Self.schemaVersion)")
        }
        for from in version..<Int(Self.schemaVersion) {
            guard let statements = Self.migrations[from] else {
                throw BrickSearchStoreError.inconsistent("keine Migration von Schemaversion \(from)")
            }
            try transaction {
                for statement in statements { try execute(statement) }
                try execute("PRAGMA user_version = \(from + 1)")
            }
        }
    }

    /// Prüft Bestandsregeln, die das Schema allein nicht erzwingt, z. B. nach Bearbeitung in einem Datenbankbetrachter.
    private func check() throws {
        if let series = try series() {
            let foreign = try text("SELECT COUNT(*) FROM runs WHERE path || ' ' || options || ' ab ' || lower_edge <> ?", [.text(series)])
            guard foreign == "0" else { throw BrickSearchStoreError.inconsistent("Läufe einer anderen Ergebnisreihe") }
        }
        let overlaps = try scalar("""
            SELECT COUNT(*) FROM ranges r1 JOIN ranges r2
            ON r1.start_edge < r2.start_edge AND r1.end_edge >= r2.start_edge
            """) ?? 0
        guard overlaps == 0 else { throw BrickSearchStoreError.inconsistent("überlappende Bereiche") }
        let outside = try scalar("""
            SELECT COUNT(*) FROM bricks JOIN ranges ON bricks.range_start = ranges.start_edge
            WHERE bricks.a < ranges.start_edge OR bricks.a > ranges.end_edge
            """) ?? 0
        guard outside == 0 else { throw BrickSearchStoreError.inconsistent("Ziegel außerhalb ihres Bereichs") }
        let dangling = try scalar("SELECT COUNT(*) FROM pragma_foreign_key_check") ?? 0
        guard dangling == 0 else { throw BrickSearchStoreError.inconsistent("Verweise auf unbekannte Läufe oder Bereiche") }
        for brick in try rawBricks() {
            guard let valid = Brick(a: brick.0, b: brick.1, c: brick.2), valid.isPrimitive else {
                throw BrickSearchStoreError.inconsistent("Ziegel (\(brick.0), \(brick.1), \(brick.2)) ist kein primitiver Euler-Ziegel")
            }
        }
    }

    // MARK: BrickSearchStore

    func coverage(for contract: BrickSearchContract) throws -> BrickSearchCoverage {
        if let series = try series(), series != contract.series {
            throw BrickSearchStoreError.incompatibleContract(stored: series, requested: contract.series)
        }
        return try BrickSearchCoverage(ranges().map(\.edges))
    }

    func begin(_ run: BrickSearchRun) throws {
        try transaction {
            if let series = try series() {
                guard series == run.contract.series else {
                    throw BrickSearchStoreError.incompatibleContract(stored: series, requested: run.contract.series)
                }
            } else {
                try execute("INSERT INTO meta (key, value) VALUES ('series', ?)", [.text(run.contract.series)])
            }
            try execute("""
                INSERT INTO runs (id, profile_name, path, options, lower_edge, upper_edge, core_version, git_revision,
                                  started_at, seconds, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?)
                """, [.text(run.id.uuidString), .text(run.profileName), .text(run.contract.path),
                      .text(Self.optionsText(run.contract.options)), .int(run.contract.lowerEdge), .int(run.contract.upperEdge),
                      .text(run.contract.coreVersion), run.gitRevision.map(Value.text) ?? .null,
                      .text(run.startedAt.formatted(.iso8601)), .text(run.status.rawValue)])
        }
    }

    func record(_ batch: BrickSearchBatch, run: UUID) throws {
        try transaction {
            guard try text("SELECT status FROM runs WHERE id = ?", [.text(run.uuidString)]) != nil else {
                throw BrickSearchStoreError.unknownRun(run)
            }
            let overlapping = try scalar("SELECT COUNT(*) FROM ranges WHERE start_edge <= ? AND end_edge >= ?",
                                         [.int(batch.edges.upperBound), .int(batch.edges.lowerBound)]) ?? 0
            guard overlapping == 0 else { throw BrickSearchStoreError.overlappingRange(batch.edges) }
            try execute("INSERT INTO ranges (start_edge, end_edge, run_id) VALUES (?, ?, ?)",
                        [.int(batch.edges.lowerBound), .int(batch.edges.upperBound), .text(run.uuidString)])
            for brick in batch.bricks where brick.isPrimitive {
                try execute("INSERT INTO bricks (a, b, c, range_start) VALUES (?, ?, ?, ?)",
                            [.int(brick.a), .int(brick.b), .int(brick.c), .int(batch.edges.lowerBound)])
            }
        }
    }

    func finish(run: UUID, seconds: Double, status: BrickSearchRunStatus) throws {
        try execute("UPDATE runs SET seconds = ?, status = ? WHERE id = ?",
                    [.real(seconds), .text(status.rawValue), .text(run.uuidString)])
        guard sqlite3_changes(db) == 1 else { throw BrickSearchStoreError.unknownRun(run) }
    }

    // MARK: Lesen

    /// Ergebnisreihe des Bestands; nil bei neuer Ablage.
    func series() throws -> String? {
        try text("SELECT value FROM meta WHERE key = 'series'")
    }

    /// Abgelegte Bereiche aufsteigend mit Laufkennung.
    func ranges() throws -> [(edges: ClosedRange<Edge>, run: UUID)] {
        try query("SELECT start_edge, end_edge, run_id FROM ranges ORDER BY start_edge") { row in
            guard let run = UUID(uuidString: row.text(2)) else { throw BrickSearchStoreError.inconsistent("Laufkennung \(row.text(2))") }
            return (row.int(0)...row.int(1), run)
        }
    }

    /// Läufe in Startreihenfolge.
    func runs() throws -> [BrickSearchRun] {
        try query("""
            SELECT id, profile_name, path, options, lower_edge, upper_edge, core_version, started_at, seconds, status, git_revision
            FROM runs ORDER BY started_at, rowid
            """) { row in
            guard let id = UUID(uuidString: row.text(0)), let started = try? Date(row.text(7), strategy: .iso8601),
                  let status = BrickSearchRunStatus(rawValue: row.text(9)) else {
                throw BrickSearchStoreError.inconsistent("Lauf \(row.text(0))")
            }
            let contract = BrickSearchContract(path: row.text(2), options: Self.options(row.text(3)),
                                               edges: row.int(4)...row.int(5), coreVersion: row.text(6))
            var run = BrickSearchRun(id: id, profileName: row.text(1), contract: contract, startedAt: started,
                                     gitRevision: row.isNull(10) ? nil : row.text(10))
            run.seconds = row.isNull(8) ? nil : row.double(8)
            run.status = status
            return run
        }
    }

    /// Alle abgelegten primitiven Ziegel, aufsteigend.
    func bricks() throws -> [Brick] {
        try rawBricks().compactMap { Brick(a: $0.0, b: $0.1, c: $0.2) }
    }

    private func rawBricks() throws -> [(Edge, Edge, Edge)] {
        try query("SELECT a, b, c FROM bricks ORDER BY a, b, c") { ($0.int(0), $0.int(1), $0.int(2)) }
    }

    // MARK: Optionstext

    /// Optionen als `key=value,…`, sortiert; `-` ohne Optionen (wie `BrickSearchContract.series`).
    static func optionsText(_ options: BrickSearchOptions) -> String {
        let text = options.values.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        return text.isEmpty ? "-" : text
    }

    static func options(_ text: String) -> BrickSearchOptions {
        guard text != "-" else { return [:] }
        return BrickSearchOptions(Dictionary(text.split(separator: ",").compactMap { item -> (String, String)? in
            let parts = item.split(separator: "=", maxSplits: 1).map(String.init)
            return parts.count == 2 ? (parts[0], parts[1]) : nil
        }, uniquingKeysWith: { $1 }))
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

    private func error() -> BrickSearchStoreError {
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
        let statement = try prepare(sql, values)
        defer { sqlite3_finalize(statement) }
        var code = sqlite3_step(statement)
        while code == SQLITE_ROW { code = sqlite3_step(statement) }
        guard code == SQLITE_DONE else { throw error() }
    }

    private func query<T>(_ sql: String, _ values: [Value] = [], _ read: (Row) throws -> T) throws -> [T] {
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
    private func transaction(_ body: () throws -> Void) throws {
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
