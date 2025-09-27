// Zweck: Ein-Panel-GUI mit Start/Stop, Params und Log.
import SwiftUI

struct ContentView: View {
    @StateObject var vm: ViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GroupBox("Parameter") {
                HStack {
					LabeledValue(title: "startA", value: $vm.startA)
					LabeledValue(title: "chunkA", value: $vm.chunkA)
					LabeledValue(title: "hypLimit", value: $vm.hypLimit)
                }.disabled(vm.isRunning)
                HStack {
                    Button(vm.isRunning ? "Stop" : "Start") { vm.isRunning ? vm.stop() : vm.start() }
                        .keyboardShortcut(.return).buttonStyle(.borderedProminent)
                    Text("ops/s: \(vm.opsPerSec, specifier: "%.0f")").monospacedDigit().foregroundStyle(.secondary)
                    Spacer()
                    Button("Export CSV") { vm.exportCSV() }
                }
            }
            GroupBox("Fortschritt") {
                HStack {
                    Text("A-Range: \(vm.progressText)"); Spacer()
                    Text(vm.modeText).foregroundStyle(.secondary)
                }.font(.callout)
            }
            GroupBox("Funde (neueste oben)") {
                List(vm.recentBricks.reversed(), id: \.self) { line in
                    Text(line).font(.system(.body, design: .monospaced))
                }.frame(minHeight: 240)
            }
        }.padding(16).onAppear { vm.onAppear() }
    }
}

private struct LabeledValue: View {
    let title: String
    @Binding var value: UInt64
    var body: some View {
        HStack {
            Text(title).frame(width: 70, alignment: .trailing)
            TextField(title, value: $value, formatter: NumberFormatter.integerFormatter)
                .textFieldStyle(.roundedBorder).frame(maxWidth: 140)
        }
    }
}

private extension NumberFormatter {
    @MainActor
    static let integerFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.allowsFloats = false
        f.minimum = 0
        return f
    }()
}

#Preview { ContentView(vm: .init()) }
