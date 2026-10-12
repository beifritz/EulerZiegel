// Zweck: Orchestriert Start/Stop, verbindet GUI mit Core-API (falls vorhanden).
import Foundation
import SwiftUI
import Combine

@MainActor final class ViewModel: ObservableObject {
    @Published var startA: UInt64 = 1
    @Published var chunkA: UInt64 = 10_000
    @Published var hypLimit: UInt64 = 1_000_000

    @Published var isRunning = false
    @Published var opsPerSec: Double = 0
    @Published var recentBricks: [String] = []
    @Published var progressText: String = "—"
    @Published var modeText: String = "Core: auto-detect"

    private var workerTask: Task<Void, Never>?
    private var lastTick = Date()
    private var opsCount: UInt64 = 0

    func onAppear() {
        let d = UserDefaults.standard
        if let a = d.object(forKey: "EZ.startA") as? NSNumber { startA = a.uint64Value }
        if let c = d.object(forKey: "EZ.chunkA") as? NSNumber { chunkA = c.uint64Value }
        if let h = d.object(forKey: "EZ.hypLimit") as? NSNumber { hypLimit = h.uint64Value }
    }
    private func persist() {
        let d = UserDefaults.standard
        d.set(NSNumber(value: startA), forKey: "EZ.startA")
        d.set(NSNumber(value: chunkA), forKey: "EZ.chunkA")
        d.set(NSNumber(value: hypLimit), forKey: "EZ.hypLimit")
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true; persist(); recentBricks.removeAll()
        progressText = "a in [\(startA), \(startA &+ chunkA))"
        measureStart()
        modeText = "Core"
        runCore()
    }
    func stop() { isRunning = false; workerTask?.cancel(); workerTask = nil }

    private func measureStart() { lastTick = Date(); opsCount = 0; opsPerSec = 0 }
    private func tick(_ deltaOps: UInt64) {
        opsCount &+= deltaOps
        let now = Date(); let dt = now.timeIntervalSince(lastTick)
        if dt >= 0.5 { opsPerSec = Double(opsCount)/dt; opsCount = 0; lastTick = now }
    }

    private func runDemo() {
        // Inputs kopieren, bevor wir den Main-Actor verlassen
        let startA = self.startA
        let chunkA = self.chunkA

        workerTask = Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }

            var localOps: UInt64 = 0
            var buffer: [(UInt64, UInt64, UInt64)] = []
            buffer.reserveCapacity(64)

            // Hilfsfunktion: gebündelte UI-Updates
            func flushToUI() async {
                // Werte lokal "entkoppeln", um Race-Warnungen zu vermeiden
                let ops = localOps
                localOps = 0
                let items = buffer
                buffer.removeAll(keepingCapacity: true)
                await MainActor.run {
                    if ops > 0 {
                        self.tick(ops)
                    }
                    if !items.isEmpty {
                        for (a, b, c) in items {
                            self.appendCSV(a: a, b: b, c: c)
                        }
                    }
                }
            }

            outer: for a in startA..<(startA &+ chunkA) {
                if Task.isCancelled { break }
                for i in 0..<5_000 {
                    localOps &+= 1

                    if Bool.random() && Bool.random() {
                        buffer.append((a, UInt64.random(in: 1...1000), UInt64.random(in: 1...1000)))
                    }

                    // Regelmäßig UI-Flush + Cancellation prüfen
                    if i % 256 == 0 {
                        if Task.isCancelled { break outer }
                        await flushToUI()
                    }
                }
            }

            // Rest flushen und sauber beenden
            let ops = localOps
            localOps = 0
            let items = buffer
            buffer.removeAll(keepingCapacity: true)
            await MainActor.run {
                if ops > 0 { self.tick(ops) }
                for (a, b, c) in items { self.appendCSV(a: a, b: b, c: c) }
                self.finish()
            }
        }
    }

    private func runCore() {
        // Bis 1000 laufen lassen (oder hypLimit, falls kleiner)
        let end = Int(min(self.hypLimit, 1_000))

        workerTask = Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }

            // Core initialisieren und rechnen
            let ez = EulerZiegel(end)
            ez.calcTriplets()
            ez.calcScalars()
            ez.calcBricks()

            // Ergebnisse (Bricks) in die GUI bringen – gebündelt
            var localOps: UInt64 = 0
            var buffer: [(UInt64, UInt64, UInt64)] = []
            buffer.reserveCapacity(128)

            func flushToUI() async {
                let ops = localOps
                localOps = 0
                let items = buffer
                buffer.removeAll(keepingCapacity: true)
                await MainActor.run {
                    if ops > 0 { self.tick(ops) }
                    if !items.isEmpty {
                        for (a, b, c) in items {
                            self.appendCSV(a: a, b: b, c: c)
                        }
                    }
                }
            }

            // Iteriere über echte Bricks aus dem Core
            var count = 0
            for brick in ez.bricks { // Bricks.Elements
                let a = UInt64(brick.edge.a.length)
                let b = UInt64(brick.edge.b.length)
                let c = UInt64(brick.edge.c.length)
                buffer.append((a, b, c))
                localOps &+= 1
                count &+= 1

                if count % 64 == 0 {
                    if Task.isCancelled { break }
                    await flushToUI()
                }
            }

            // Rest flushen und sauber beenden
            await flushToUI()
            await MainActor.run { self.finish() }
        }
    }

    private func appendCSV(a: UInt64, b: UInt64, c: UInt64) {
        recentBricks.append("\(a),\(b),\(c)")
        if recentBricks.count > 200 { recentBricks.removeFirst(recentBricks.count - 200) }
    }
    private func finish() { isRunning = false }
    private func failover(_ reason: String) {
        modeText = "Core (Fehler) → Demo (\(reason))"
        stop(); runDemo()
    }

    func exportCSV() {
        let lines = recentBricks.joined(separator: "\n")
        print(lines)
    }
}

