//
//  ScanView.swift
//  EulerZiegel
//

import SwiftUI

struct ScanView: View {
    let viewModel: ScanViewModel

    var body: some View {
        VStack(spacing: 16) {
            Text("EulerZiegel")
                .font(.title)

            Text("Euler-Bricks: \(viewModel.brickCount)")
                .monospacedDigit()

            Button(viewModel.isScanning ? "Stop" : "Scan") {
                if viewModel.isScanning {
                    viewModel.stop()
                } else {
                    viewModel.scan()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(minWidth: 320, minHeight: 180)
    }
}

#Preview {
    ScanView(viewModel: ScanViewModel())
}
