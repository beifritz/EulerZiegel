#if DEBUG
import SQLite3
import SwiftUI
import EulerZiegelCore

extension StoreViewModel {
    /// Füllt eine temporäre Ablage mit Beispieldaten und öffnet sie; nur für Previews.
    ///
    /// Zwei Reihen bis 20.000 (Euklid und Gauß direkt) und eine Prüfung der Euklid-Reihe
    /// mit Gauß direkt. Jeder Aufruf legt eine eigene Datei an, damit sich gleichzeitig
    /// laufende Previews nicht gegenseitig die Ablage löschen.
    /// - Parameter freeSpace: Ob die Datei danach überwiegend freie Seiten hat, wie nach einer Migration.
    func loadPreviewData(freeSpace: Bool = false) async {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "EulerZiegelPreview-\(UUID().uuidString).sqlite")
        do {
            try await fillPreviewStore(at: url, freeSpace: freeSpace)
            try await open(url: url)
        } catch {
            errorMessage = "Preview-Daten: \(error)"
        }
    }
}

extension View {
    /// Lädt die Beispielablage in `model` und zeigt Lade- oder Fehlerzustand am unteren Rand.
    func previewStore(_ model: StoreViewModel, freeSpace: Bool = false) -> some View {
        task { await model.loadPreviewData(freeSpace: freeSpace) }
            .overlay(alignment: .bottom) {
                if let message = model.errorMessage {
                    Text(message).foregroundStyle(.red).padding()
                } else if model.store == nil {
                    ProgressView("Beispieldaten werden angelegt …").padding()
                }
            }
    }
}

/// Legt die Beispielablage außerhalb des Main Actor an (wie in den Tests).
@concurrent
private nonisolated func fillPreviewStore(at url: URL, freeSpace: Bool) async throws {
    let euclid = try EulerCore.Configuration(from: 1, to: 20_000, algorithm: .euclid, rangeSize: 5_000)
    let gauss = try EulerCore.Configuration(from: 1, to: 20_000, algorithm: .gaussian, mode: .direct,
                                            rangeSize: 5_000)
    for configuration in [euclid, gauss] {
        _ = try await StoredSearch(url: url, configuration: configuration)
            .run(profileName: "Preview", addOns: .init()) { _ in }
    }
    _ = try await StoredCheck(store: SQLiteStore(url: url), reference: euclid.contract.series,
                              checker: gauss, within: nil)
        .run(profileName: "Preview-Prüfung", addOns: .init()) { _ in }
    guard freeSpace else { return }
    // Eine gelöschte Tabelle hinterlässt freie Seiten, wie eine Migration, die Zeilen vereinigt.
    var db: OpaquePointer?
    defer { sqlite3_close(db) }
    guard sqlite3_open(url.path, &db) == SQLITE_OK, sqlite3_exec(db, """
        CREATE TABLE ballast AS WITH RECURSIVE k(n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM k WHERE n < 20000)
        SELECT n, hex(randomblob(200)) AS x FROM k;
        DROP TABLE ballast;
        """, nil, nil, nil) == SQLITE_OK else {
        throw StoreError.inconsistent(String(cString: sqlite3_errmsg(db)))
    }
}
#endif
