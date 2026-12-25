import Foundation
import Testing
@testable import EulerZiegelCore

@Suite("Dimensionen")
struct DimensionsTests {
    @Test("Sammlung zählt Ziegel, summiert Volumen und merkt letzten und größten Fund")
    func summary() throws {
        let small = try #require(Brick(a: 240, b: 117, c: 44))
        let large = try #require(Brick(a: 275, b: 252, c: 240))
        var summary = DimensionSummary()
        #expect(summary.count == 0 && summary.latest == nil && summary.largest == nil)
        summary.add([large, small])
        summary.add([])
        #expect(summary.count == 2)
        #expect(summary.latest == small)
        #expect(summary.largest == large)
        #expect(summary.totalVolume == 240.0 * 117 * 44 + 275.0 * 252 * 240)
        #expect(abs(pow(summary.cubeEdge, 3) - summary.totalVolume) < 1e-6 * summary.totalVolume)
    }

    @Test("Volumen über Int hinaus bleibt endlich")
    func largeVolume() throws {
        let brick = try #require(Brick(a: 99_988_560, b: 58_793_931, c: 2_868_580))
        let volume = DimensionSummary.volume(of: brick)
        #expect(volume.isFinite && volume > Double(Int.max))
    }

    @Test("Längen wählen die passende Einheit bei 1 mm je Kanteneinheit")
    func lengths() {
        #expect(DimensionFormat.length(240).contains("24"))
        #expect(DimensionFormat.length(240).contains("cm"))
        #expect(DimensionFormat.length(5).contains("mm"))
        #expect(DimensionFormat.length(99_988_560).contains("km"))
    }

    @Test("Vergleich misst am größten Objekt, das höchstens so groß ist")
    func comparison() {
        // 1 m³ bei 1 mm je Kante: zwischen Badewannenfüllung und Schwimmbecken.
        let cubicMeter = 1e9
        #expect(VolumeReference.comparison(cubicMeter).contains(VolumeReference.bathtub.title))
        // Unterhalb des kleinsten Objekts gilt der Zuckerwürfel als Maß.
        #expect(VolumeReference.comparison(1).contains(VolumeReference.sugarCube.title))
        #expect(VolumeReference.allCases.map(\.cubicMeters) == VolumeReference.allCases.map(\.cubicMeters).sorted())
    }

    @Test("Scan führt die Sammlung seiner Funde und beginnt bei neuem Scan von vorn")
    @MainActor
    func scanCollects() async throws {
        let bricks = try [(240, 117, 44), (275, 252, 240)].map { try #require(Brick(a: $0.0, b: $0.1, c: $0.2)) }
        let model = ScanViewModel(search: { _ in bricks })
        model.scan()
        await model.scanTask?.value
        #expect(model.dimensions.count == 2)
        #expect(model.dimensions.latest == bricks[1])
        model.scan()
        await model.scanTask?.value
        #expect(model.dimensions.count == 2)
    }

    @Test("Letzter Fund: erster sofort, Wechsel frühestens nach zwei Sekunden, immer zum neuesten")
    func dampedLatest() throws {
        let bricks = try [(240, 117, 44), (275, 252, 240), (693, 480, 140)].map { try #require(Brick(a: $0.0, b: $0.1, c: $0.2)) }
        let start = ContinuousClock.now
        var latest = DampedLatest()
        latest.offer(bricks[0], at: start)
        #expect(latest.shown == bricks[0])
        latest.offer(bricks[1], at: start + .milliseconds(500))
        latest.offer(bricks[2], at: start + .seconds(1))
        latest.advance(at: start + .milliseconds(1_900))
        #expect(latest.shown == bricks[0])
        latest.advance(at: start + .seconds(2))
        #expect(latest.shown == bricks[2])
        latest.offer(bricks[0], at: start + .seconds(3))
        #expect(latest.shown == bricks[2])
        latest.flush()
        #expect(latest.shown == bricks[0])
    }

    @Test("Größenleiter: Index auf den Objekten, dazwischen logarithmisch, an den Enden festgehalten")
    func ladderPosition() {
        let unitsPerCubicMeter = 1 / pow(DimensionFormat.metersPerUnit, 3)
        for (index, reference) in VolumeReference.allCases.enumerated() {
            #expect(abs(VolumeReference.ladderPosition(reference.cubicMeters * unitsPerCubicMeter) - Double(index)) < 1e-9)
        }
        // Geometrische Mitte zwischen Literkarton (1 l) und Badewannenfüllung (150 l).
        #expect(abs(VolumeReference.ladderPosition(sqrt(1e-3 * 0.15) * unitsPerCubicMeter) - 1.5) < 1e-9)
        #expect(VolumeReference.ladderPosition(0) == 0)
        #expect(VolumeReference.ladderPosition(1e40) == Double(VolumeReference.allCases.count - 1))
        let volumes = stride(from: -10.0, through: 32, by: 0.25).map { pow(10, $0) }
        let positions = volumes.map(VolumeReference.ladderPosition)
        #expect(zip(positions, positions.dropFirst()).allSatisfy { $0 <= $1 })
    }

    @Test("Zeiger läuft mit jedem Paket nur vorwärts")
    func pointerForward() throws {
        var summary = DimensionSummary()
        var previous = summary.pointer
        let edges = [(240, 117, 44), (275, 252, 240), (693, 480, 140), (99_988_560, 58_793_931, 2_868_580)]
        for (a, b, c) in edges {
            summary.add([try #require(Brick(a: a, b: b, c: c))])
            #expect(summary.pointer >= previous)
            previous = summary.pointer
        }
        #expect(summary.pointer == VolumeReference.ladderPosition(summary.totalVolume))
    }
}
