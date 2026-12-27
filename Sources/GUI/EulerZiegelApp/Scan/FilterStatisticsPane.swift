import SwiftUI
import EulerZiegelCore

/// Bereich „Filterstatistik“ von Scan und Prüfung: was mit den Kantenkombinationen im Bereich geschieht.
///
/// Oben das Suchraumbild (`SearchSpaceMapView`), aus Profil bzw. Prüflauf ohne Suchlauf berechnet,
/// darunter die Filterstatistik als Speicherbalken und Zählerliste (`FilterStatisticsChart`), im
/// Scan aus `ScanViewModel`, in der Prüfung aus deren `CheckViewModel`. Sichtbar nur mit
/// eingeschalteter Filterstatistik oder einer gelieferten Statistik (`isShown(scan:check:)`).
struct FilterStatisticsPane: View {
    let viewModel: ScanViewModel
    /// Angezeigte Prüfung; nil im Scanmodus.
    let request: CheckRequest?

    /// Suchraumbild zur aktuellen Konfiguration; nil, solange es entsteht oder der Suchweg keins kann.
    @State private var picture: SearchSpaceMapView.Picture?

    var body: some View {
        let source = Source(scan: viewModel, check: request?.viewModel)
        let configuration = source.configuration
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                searchSpaceMap(configuration)
                statistics(source)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
        }
        .task(id: configuration.map(MapKey.init)) {
            guard let configuration else { picture = nil; return }
            // Bis 250 nur wenige Millisekunden, im Debug-Build länger; daher außerhalb des MainActor.
            picture = await Task.detached(priority: .userInitiated) {
                SearchSpaceMap(configuration: configuration).map(SearchSpaceMapView.Picture.init)
            }.value
        }
    }

    /// Suchraumbild oder Hinweis, wenn der Suchweg das Schicksal nicht berechnen kann.
    @ViewBuilder
    private func searchSpaceMap(_ configuration: EulerCore.Configuration?) -> some View {
        if let picture {
            SearchSpaceMapView(picture: picture)
        } else if let configuration, !configuration.path.classifiesCombinations {
            let paths = EulerCore.Path.all.filter(\.classifiesCombinations)
                .map { "\($0.algorithm.title) \($0.mode.title)" }
                .formatted(.list(type: .or))
            Text("Suchraumbild nur für \(paths)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    /// Filterstatistik des letzten oder laufenden Laufs.
    @ViewBuilder
    private func statistics(_ source: Source) -> some View {
        if let statistics = source.statistics, let path = source.path {
            let combinations = source.combinations
            FilterStatisticsChart(rows: FilterStatisticsText.rows(statistics, for: path, combinations: combinations),
                                  combinations: combinations,
                                  segments: FilterStatisticsText.combinationSegments(statistics, combinations: combinations ?? 0))
        } else if let hint = FilterStatisticsText.unavailableHint(for: viewModel.profile) {
            Text("Filterstatistik \(hint)")
                .foregroundStyle(.secondary)
        } else {
            Text("Noch keine Filterstatistik")
                .foregroundStyle(.secondary)
        }
    }

    /// Was das Suchraumbild bestimmt: Untergrenze, gezeichnete Obergrenze, Suchweg und Optionen.
    private struct MapKey: Hashable {
        let minimum: EulerZiegelCore.Edge
        let upper: EulerZiegelCore.Edge
        let path: String
        let options: EulerCore.Options

        init(_ configuration: EulerCore.Configuration) {
            minimum = configuration.edges.lowerBound
            upper = configuration.edges.upperBound
            path = configuration.path.id
            options = configuration.options
        }
    }

    /// Ob der Bereich erscheint: Add-ons und Filterstatistik im Profil eingeschaltet, oder der letzte
    /// Lauf hat eine Statistik geliefert. Die Prüfung erbt das Profil des Scans.
    /// - Parameters:
    ///   - scan: Ansichtsmodell des Scans.
    ///   - check: Ansichtsmodell der angezeigten Prüfung; nil im Scanmodus.
    /// - Returns: true, wenn „Filterstatistik“ angezeigt wird.
    static func isShown(scan: ScanViewModel, check: CheckViewModel?) -> Bool {
        let addOns = scan.profile.addOns
        return (addOns.enabled && addOns.path.filterStatistics) || Source(scan: scan, check: check).statistics != nil
    }

    /// Statistik des angezeigten Modus.
    private struct Source {
        let statistics: EulerCore.FilterStatistics?
        let combinations: Double?
        let path: EulerCore.Path?
        /// Grundlage des Suchraumbilds: der Prüflauf, sonst das Profil; nil bei ungültigem Profil.
        let configuration: EulerCore.Configuration?

        @MainActor init(scan: ScanViewModel, check: CheckViewModel?) {
            if let check {
                statistics = check.filterStatistics
                combinations = check.searchedCombinations
                path = check.runSettings?.configuration.path
                configuration = check.runSettings?.configuration ?? (try? check.profile.configuration())
            } else {
                statistics = scan.filterStatistics
                combinations = scan.searchedCombinations
                path = scan.runSettings?.configuration.path
                configuration = try? scan.profile.configuration()
            }
        }
    }
}
