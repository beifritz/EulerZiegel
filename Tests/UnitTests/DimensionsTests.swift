import Foundation
import Testing
@testable import EulerZiegelCore

@Suite("Dimensionen")
struct DimensionsTests {
    @Test("Sammlung zählt Ziegel, summiert Volumen und merkt den größten Fund")
    func summary() throws {
        let small = try #require(Brick(a: 240, b: 117, c: 44))
        let large = try #require(Brick(a: 275, b: 252, c: 240))
        var summary = DimensionSummary()
        #expect(summary.count == 0 && summary.largest == nil)
        summary.add([large, small])
        summary.add([])
        #expect(summary.count == 2)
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
        // Unterhalb des kleinsten Objekts gilt der Mauerziegel als Maß, etwa für (240, 117, 44).
        #expect(VolumeReference.comparison(1_235_520).contains(VolumeReference.brick.title))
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
        #expect(model.dimensions.largest == bricks[1])
        model.scan()
        await model.scanTask?.value
        #expect(model.dimensions.count == 2)
    }

    @Test("Größenleiter: Index auf den Objekten, dazwischen logarithmisch, an den Enden festgehalten")
    func ladderPosition() {
        let unitsPerCubicMeter = 1 / pow(DimensionFormat.metersPerUnit, 3)
        for (index, reference) in VolumeReference.allCases.enumerated() {
            #expect(abs(VolumeReference.ladderPosition(reference.cubicMeters * unitsPerCubicMeter) - Double(index)) < 1e-9)
        }
        // Geometrische Mitte zwischen Mauerziegel und Badewannenfüllung.
        let middle = sqrt(VolumeReference.brick.cubicMeters * VolumeReference.bathtub.cubicMeters)
        #expect(abs(VolumeReference.ladderPosition(middle * unitsPerCubicMeter) - 0.5) < 1e-9)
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
