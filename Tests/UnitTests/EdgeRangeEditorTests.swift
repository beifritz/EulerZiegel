import Testing
import EulerZiegelCore

@Suite("Kantenskala und Paketautomatik")
struct EdgeRangeEditorTests {
    @Test("Kantenskala bildet Kanten und Positionen umkehrbar ab")
    func scaleRoundTrip() {
        for raster in EdgeRaster.allCases {
            for edge in [1, 2, 100, 100_001, 5_000_000, EdgeScale.maximum] {
                let position = EdgeScale.position(of: edge, raster: raster)
                #expect(EdgeScale.edge(at: position, raster: raster) == edge)
            }
        }
        let middle = EdgeScale.edge(at: 0.5, raster: .free)
        #expect((0.29...0.31).contains(EdgeScale.position(of: middle, raster: .decades)))
    }

    @Test("Dekadenraster rastet auf runde Kanten ein, freies Raster nicht")
    func snapping() {
        #expect(EdgeScale.snap(470, raster: .decades) == 500)
        #expect(EdgeScale.snap(470, raster: .free) == 470)
    }

    @Test("Größte Kante ist der letzte Rastpunkt")
    func maximumIsLastStop() {
        for edge in [2_000_000_000, EdgeScale.maximum] {
            let position = EdgeScale.position(of: edge, raster: .decades)
            let raw = EdgeScale.edge(at: position, raster: .decades)
            #expect(EdgeScale.snap(raw, raster: .decades) == edge)
        }
    }

    @Test("Paketautomatik begrenzt die Paketgröße und zählt Pakete auch über Lücken")
    func automaticBatchSizeBounds() {
        var run = RunProfile.Run(ranges: [.init(start: 1, end: 10_000_000)])
        run.suggestParallelism(processors: 10)
        #expect(run.batchCount(size: run.rangeSize) == 100)
        #expect(run.workers == 10 && run.rangeSize == 100_000)
        run.suggestParallelism(processors: 32)
        #expect(run.rangeSize == 50_000)
        #expect(run.batchCount(size: run.rangeSize) == 200)
        run.ranges = [.init(start: 1, end: 5_000_000), .init(start: 6_000_001, end: 11_000_000)]
        run.suggestParallelism(processors: 10)
        #expect(run.batchCount(size: run.rangeSize) == 100)
        run.ranges = [.init(start: 1, end: 100_000_000)]
        run.suggestParallelism(processors: 10)
        #expect(run.rangeSize == 100_000)
        run.ranges = (0..<100).map { .init(start: 2 * $0 + 1, end: 2 * $0 + 1) }
        run.suggestParallelism(processors: 10)
        #expect(run.batchCount(size: run.rangeSize) == 100)
    }

    @Test("Angeschnittene Pakete zählen mit; eine Obergrenze wird abgerundet eingehalten")
    func rasterAndPartialPackages() {
        var run = RunProfile.Run(ranges: [.init(start: 99, end: 102)])
        #expect(run.batchCount(size: 100) == 2)
        #expect(run.batchCount(size: 200) == 1)
        #expect(PackageTuning.roundedSize(2_501) == 2_000)
        run.ranges = [.init(start: 1, end: 100_001)]
        run.suggestParallelism(processors: 10, limit: 3_000)
        #expect(run.rangeSize == 2_000)
    }

    @Test("Paketautomatik für kleine, große und lückenhafte Auswahlen")
    func suggestions() {
        var run = RunProfile.Run()
        run.suggestParallelism(processors: 10)
        #expect(run.workers == 1 && run.rangeSize == 1_000)
        run.ranges = [.init(start: 1, end: 5_000_000)]
        run.suggestParallelism(processors: 10)
        #expect(run.workers == 10 && run.rangeSize == 100_000)
        #expect(run.batchCount(size: run.rangeSize) == 50)
        run.ranges = [.init(start: 1, end: 100), .init(start: 900_001, end: 900_100)]
        run.suggestParallelism(processors: 10)
        #expect(run.workers == 2 && run.rangeSize == 200)
        #expect(run.batchCount(size: 0) == nil)
        run.ranges.reverse()
        #expect(run.batchCount(size: 1) == nil)
    }
}
