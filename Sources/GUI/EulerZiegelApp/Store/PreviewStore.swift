#if DEBUG
import SwiftUI
import EulerZiegelCore

extension StoreViewModel {
    /// Füllt eine temporäre Ablage mit Beispieldaten und öffnet sie; nur für Previews.
    ///
    /// Zwei Reihen bis 20.000 (Euklid und Gauß direkt) und eine Prüfung der Euklid-Reihe
    /// mit Gauß direkt. Jeder Aufruf legt eine eigene Datei an, damit sich gleichzeitig
    /// laufende Previews nicht gegenseitig die Ablage löschen.
    func loadPreviewData() async {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "EulerZiegelPreview-\(UUID().uuidString).sqlite")
        do {
            try await fillPreviewStore(at: url)
            try await open(url: url)
        } catch {
            errorMessage = "Preview-Daten: \(error)"
        }
    }
}

extension View {
    /// Lädt die Beispielablage in `model` und zeigt Lade- oder Fehlerzustand am unteren Rand.
    func previewStore(_ model: StoreViewModel) -> some View {
        task { await model.loadPreviewData() }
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
private nonisolated func fillPreviewStore(at url: URL) async throws {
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
