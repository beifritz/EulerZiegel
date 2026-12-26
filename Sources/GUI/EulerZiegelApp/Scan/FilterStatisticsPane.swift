import SwiftUI
import EulerZiegelCore

/// Bereich „Filterstatistik“ von Scan und Prüfung: was mit den Kantenkombinationen im Bereich geschieht.
///
/// Zeigt die Filterstatistik als Speicherbalken und Zählerliste (`FilterStatisticsChart`), im Scan
/// aus `ScanViewModel`, in der Prüfung aus deren `CheckViewModel`. Sichtbar nur mit eingeschalteter
/// Filterstatistik oder einer gelieferten Statistik (`isShown(scan:check:)`).
struct FilterStatisticsPane: View {
    let viewModel: ScanViewModel
    /// Angezeigte Prüfung; nil im Scanmodus.
    let request: CheckRequest?

    var body: some View {
        let source = Source(scan: viewModel, check: request?.viewModel)
        ScrollView {
            Group {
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
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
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

        @MainActor init(scan: ScanViewModel, check: CheckViewModel?) {
            if let check {
                statistics = check.filterStatistics
                combinations = check.searchedCombinations
                path = check.runSettings?.configuration.path
            } else {
                statistics = scan.filterStatistics
                combinations = scan.searchedCombinations
                path = scan.runSettings?.configuration.path
            }
        }
    }
}
