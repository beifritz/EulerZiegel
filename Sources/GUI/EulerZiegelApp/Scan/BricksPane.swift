import SwiftUI
import EulerZiegelCore

/// Bereich „Ziegelliste“: Funde mit Details im Scan, Abweichungen in der Prüfung.
struct BricksPane: View {
    @Bindable var viewModel: ScanViewModel
    let storage: StoreViewModel
    let request: CheckRequest?
    let locked: Bool

    var body: some View {
        if let request {
            CheckPane(pane: .bricks, request: request, storage: storage, locked: locked)
                .id(request.series.id)
        } else {
            HStack(alignment: .top, spacing: 12) {
                BrickResultsTable(
                    rows: viewModel.rows,
                    selectedBrick: $viewModel.selectedBrick,
                    sortOrder: $viewModel.sortOrder,
                    isScanning: viewModel.isScanning,
                    minimumTableHeight: 60
                )
                if let brick = viewModel.selectedBrick {
                    BrickDetails(row: BrickRow(brick: brick))
                        .frame(maxWidth: 350)
                }
            }
            .padding(.top, 6)
        }
    }
}
