// Zweck: Minimalstes SwiftUI-Control-Panel (kein Core-Code im GUI).
import SwiftUI

@main
struct EZControlPanelApp: App {
    var body: some Scene {
        WindowGroup { ContentView(vm: .init()) }
    }
}
