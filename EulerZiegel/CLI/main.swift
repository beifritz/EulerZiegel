//
//  main.swift
//  EulerZiegel-cli
//
//  Created by Fritz Chen on 13.07.25.
//

import Foundation

#if DEBUG
	let end: Int = 1_000
	let ez = EulerZiegel(end)
#else
	let end: Int = 10_000_000
	let ez = EulerZiegel(end)
#endif

print("**** calcTriplets")
ez.calcTriplets()

#if DEBUG
for b in ez.triplets {
		print(b)
	}
	print("BlocksCount:", ez.triplets.count)
#endif

print("**** calcScalars")
ez.calcScalars()

#if DEBUG
	for b in ez.blocks {
		print(b)
	}
	print("BlocksCount:", ez.blocks.count)
#endif

print("**** calcBricks")
ez.calcBricks()

#if DEBUG
for b in ez.bricks.sorted() {
		print(b)
	}
#endif

print(ez)

ez.resetBlocks()
#if DEBUG
for _ in ez.blocks {
//	print(b)
}
print("BlocksCount:", ez.blocks.count)
#endif

