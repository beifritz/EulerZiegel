//
//  main.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 13.07.25.
//

import Foundation
import Numerics

#if DEBUG
	let end: Int = 1_000
	let ez = Eulerziegel(end)
#else
	let end: Int = 10_000_000
	let ez = Eulerziegel(end)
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


/*
 Brick(a: 44, b: 117, c: 240, scalar: 1)
 Brick(a: 85, b: 132, c: 720, scalar: 1)
 Brick(a: 140, b: 480, c: 693, scalar: 1)
 Brick(a: 160, b: 231, c: 792, scalar: 1)
 *Brick(a: 187, b: 1020, c: 1584, scalar: 1)
 Brick(a: 240, b: 252, c: 275, scalar: 1)
 *Brick(a: 429, b: 880, c: 2340, scalar: 1)
 *Brick(a: 780, b: 2475, c: 2992, scalar: 1)
 Brick(a: 1008, b: 1100, c: 1155, scalar: 1)
 Blocks(Primitive: 113, Scalare: 2_695, MaxA: 1_012, MaxB: 22_264)
 Bricks(Primitive: 9, Scalare: 51)

 */

/*
 Brick(a: 44, b: 117, c: 240, scalar: 1)
 Brick(a: 85, b: 132, c: 720, scalar: 1)
 Brick(a: 140, b: 480, c: 693, scalar: 1)
 Brick(a: 160, b: 231, c: 792, scalar: 1)
 Brick(a: 240, b: 252, c: 275, scalar: 1)
 Blocks(Primitive: 119, Scalare: 855, MaxA: 1_000, MaxB: 1_000)
 Bricks(Primitive: 5, Scalare: 5)
 */

/*
 {(44,  17,  240),(85,  32,  720),(140, 480, 693),(160, 231, 792),(240, 252, 275)}
 {{44,  17,  240},{85,  32,  720},{140, 480, 693},{160, 231, 792},{240, 252, 275}}
 */
