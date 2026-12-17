#if DEBUG
import Foundation
import EulerZiegelCore

extension StoreViewModel {
    /// Füllt eine temporäre Ablage mit Beispieldaten und öffnet sie; nur für Previews.
    ///
    /// Zwei Reihen bis 20.000 (Euklid und Gauß direkt) und eine Prüfung der Euklid-Reihe
    /// mit Gauß direkt. Die Datei wird bei jedem Aufruf neu angelegt.
    func loadPreviewData() async {
        let url = FileManager.default.temporaryDirectory.appending(path: "EulerZiegelPreview.sqlite")
        do {
            try await fillPreviewStore(at: url)
            try await open(url: url)
        } catch {
            errorMessage = "Preview-Daten: \(error)"
        }
    }
}

/// Legt die Beispielablage außerhalb des Main Actor an (wie in den Tests).
@concurrent
private nonisolated func fillPreviewStore(at url: URL) async throws {
    for suffix in ["", "-wal", "-shm"] {
        try? FileManager.default.removeItem(at: URL(filePath: url.path + suffix))
    }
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
}
#endif
