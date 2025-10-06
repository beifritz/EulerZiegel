
import Foundation

public enum Runner {
    /// Orchestriert: baut Tripel-Cache und scannt a-Range.
	@MainActor public static func findBricks(aRange: ClosedRange<Int>, tripletLegLimit: Int) -> [Brick] {
        TripCache.shared.ensure(legLimit: tripletLegLimit)
        let T = TripCache.shared.triplets
        var all: [Brick] = []
        for a in aRange {
            let hit = BrickScan.scanA(a, triplets: T)
            if !hit.isEmpty { all.append(contentsOf: hit) }
        }
        return all
    }
}
