// Einstiegspunkt der SwiftUI-Oberfläche.
import SwiftUI

#if EULER_GUI
@main
struct EulerZiegelApp: App {
    @State private var viewModel = ScanViewModel()

    var body: some Scene {
        WindowGroup {
            ScanView(viewModel: viewModel)
        }
    }
}
#endif
