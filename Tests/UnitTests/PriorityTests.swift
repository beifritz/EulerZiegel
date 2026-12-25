import Foundation
import Synchronization
import Testing
@testable import EulerZiegelCore

/// Task-Priorität als Ausführungsparameter (M5).
struct PriorityTests {
    @Test("Standard ist Vordergrund; die Stufen entsprechen den Swift-Prioritäten")
    func defaults() throws {
        #expect(try EulerCore.Configuration(from: 1, to: 10).priority == .foreground)
        #expect(EulerCore.Priority.allCases.map(\.taskPriority) == [.userInitiated, .utility, .background])
    }

    @Test("Die Priorität ändert weder Suchvertrag noch Reihe und bleibt bei Fortsetzungen erhalten")
    func notPartOfContract() throws {
        let foreground = try EulerCore.Configuration(from: 1, to: 1_000)
        let idle = try EulerCore.Configuration(from: 1, to: 1_000, priority: .idle)
        #expect(idle.contract == foreground.contract)
        #expect(idle.contract.series == foreground.contract.series)
        let remaining = try #require(try idle.remaining(after: EulerCore.Coverage([1...500])))
        #expect(remaining.priority == .idle)
    }

    @Test("Die Rechentasks laufen mit der gewählten Priorität", arguments: EulerCore.Priority.allCases)
    func workersUsePriority(_ priority: EulerCore.Priority) async throws {
        let configuration = try EulerCore.Configuration(from: 1, to: 4, algorithm: .bruteForce, workers: 2,
                                                        rangeSize: 1, priority: priority)
        let seen = Mutex<[TaskPriority]>([])
        let stream = RangeExecutor.start(configuration, makeWorker: {
            { range in
                seen.withLock { $0.append(Task.currentPriority) }
                return RangeResult(largestEdgeRange: range, bricks: [])
            }
        }).stream
        for try await _ in stream {}
        #expect(seen.withLock { $0 } == Array(repeating: priority.taskPriority, count: 4))
    }

    @Test("Hintergrund liefert dieselben Ziegel wie Vordergrund")
    func sameBricks() async throws {
        func bricks(_ priority: EulerCore.Priority) async throws -> [Brick] {
            var result: [Brick] = []
            let configuration = try EulerCore.Configuration(from: 1, to: 2_000, workers: 2, rangeSize: 500, priority: priority)
            try await EulerCore.forEachBatch(configuration, addOns: .init()) { result += $0.bricks }
            return result.sorted { ($0.a, $0.b, $0.c) < ($1.a, $1.b, $1.c) }
        }
        #expect(try await bricks(.idle) == bricks(.foreground))
    }

    @Test("Abstimmung bei Hintergrund nutzt nur die Effizienzkerne")
    func idleTuning() throws {
        let all = ProcessInfo.processInfo.activeProcessorCount
        let idle = PackageTuning.processors(for: .idle)
        #expect(PackageTuning.processors(for: .foreground) == all && PackageTuning.processors(for: .alongside) == all)
        #expect((1...all).contains(idle))
        let tuned = try CLIOptions.parse(["--ranges", "1-5000000", "--tune", "--priority", "idle"])
        #expect(tuned.configuration.workers == idle)
    }
}

