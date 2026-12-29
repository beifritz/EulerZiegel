import Foundation
@testable import EulerZiegelCore

// Gemeinsame Hilfen der Unit-Tests aller Bereiche.

/// Projektordner mit `Profiles/`, ermittelt aus dem Pfad dieser Datei (`Tests/Shared/`).
let projectRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// Gesammelte Ziegel und Tripelzahl eines Suchlaufs für Ergebnisvergleiche.
struct TestSearchResult {
    let bricks: [Brick]
    let tripletCount: Int?
}

/// Sammelt alle Batches eines Suchlaufs; die Tripelzahl ist nil, wenn der Suchweg sie nicht zählt.
func searchAll(_ configuration: EulerCore.Configuration) async throws -> TestSearchResult {
    try Task.checkCancellation()
    var bricks: [Brick] = []
    var count = 0
    for try await batch in EulerCore.batches(configuration, addOns: .init(enabled: true, tripletCount: true)) {
        bricks.append(contentsOf: batch.bricks)
        count += batch.tripletCount ?? 0
    }
    try Task.checkCancellation()
    let total = configuration.path.addOns.contains(.tripletCount) ? count : nil
    return TestSearchResult(bricks: bricks.sorted(), tripletCount: total)
}

/// Temporäre Datei mit eindeutigem Namen für einen Test.
func temporaryFileURL(prefix: String = "", extension ext: String = "json") -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("\(prefix)\(UUID().uuidString).\(ext)")
}

/// Temporäre Datenbankdatei für einen Test.
func temporaryStoreURL() -> URL {
    temporaryFileURL(prefix: "euler-store-", extension: "sqlite")
}

/// Entfernt die Datenbank samt WAL-Dateien.
func removeStore(_ url: URL) {
    for suffix in ["", "-wal", "-shm", "-runs"] {
        try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
    }
}
