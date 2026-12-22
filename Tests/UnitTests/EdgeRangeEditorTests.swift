import Testing
import EulerZiegelCore

struct EdgeRangeEditorTests {
    @Test func scaleRoundTrip() {
        for raster in EdgeRaster.allCases {
            for edge in [1, 2, 100, 100_001, 5_000_000, EdgeScale.maximum] {
                let position = EdgeScale.position(of: edge, raster: raster, rangeSize: 100_000)
                #expect(EdgeScale.edge(at: position, raster: raster, rangeSize: 100_000) == edge)
            }
        }
        let middle = EdgeScale.edge(at: 0.5, raster: .free, rangeSize: 1)
        #expect((0.29...0.31).contains(EdgeScale.position(of: middle, raster: .decades, rangeSize: 1)))
    }

    @Test func snapping() {
        let edge = EdgeScale.edge(at: 0.07, raster: .rangeSize, rangeSize: 100_000)
        #expect(EdgeScale.snap(edge, raster: .rangeSize, rangeSize: 100_000, isStart: true) == 100_001)
        #expect(EdgeScale.snap(edge, raster: .rangeSize, rangeSize: 100_000, isStart: false) == 100_000)
        #expect(EdgeScale.snap(470, raster: .decades, rangeSize: 1, isStart: false) == 500)
        #expect(EdgeScale.snap(470, raster: .free, rangeSize: 1, isStart: true) == 470)
    }

    @Test func maximumIsLastStop() {
        for edge in [2_000_000_000, EdgeScale.maximum] {
            let position = EdgeScale.position(of: edge, raster: .decades, rangeSize: 1)
            let raw = EdgeScale.edge(at: position, raster: .decades, rangeSize: 1)
            #expect(EdgeScale.snap(raw, raster: .decades, rangeSize: 1, isStart: false) == edge)
        }
    }

    @Test func automaticBatchSizeBounds() {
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

    @Test func rasterAndPartialPackages() {
        var run = RunProfile.Run(ranges: [.init(start: 99, end: 102)])
        #expect(run.batchCount(size: 100) == 2)
        #expect(run.batchCount(size: 200) == 1)
        #expect(PackageTuning.roundedSize(2_501) == 2_000)
        #expect(EdgeScale.snap(EdgeScale.maximum, raster: .rangeSize, rangeSize: 100_000,
                               isStart: false) == EdgeScale.maximum)
        run.ranges = [.init(start: 1, end: 100_001)]
        run.suggestParallelism(processors: 10, limit: 3_000)
        #expect(run.rangeSize == 2_000)
    }

    @Test func suggestions() {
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
