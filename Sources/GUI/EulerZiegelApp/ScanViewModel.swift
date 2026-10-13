//
//  ScanViewModel.swift
//  EulerZiegel
//

import EulerZiegelCore
import Observation

@MainActor
@Observable
final class ScanViewModel {
    private(set) var brickCount = 0
    private(set) var isScanning = false

    private var scanTask: Task<Void, Never>?

    func scan() {
        guard !isScanning else { return }
        isScanning = true
        brickCount = 0

        scanTask = Task {
            let bricks = await Task.detached(priority: .userInitiated) {
                EulerCore.runScan(from: 1, to: 1_000)
            }.value

            guard !Task.isCancelled else { return }
            brickCount = bricks.count
            isScanning = false
            scanTask = nil
        }
    }

    func stop() {
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
    }
}
