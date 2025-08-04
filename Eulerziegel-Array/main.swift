//
//  main.swift
//  Eulerziegel-Array
//
//  Created by Fritz Chen on 13.07.25.
//

import Foundation

let end = 25
let ez = Eulerziegel(m: end)

print("****")
ez.calcBlocks()
for b in ez.blocks {
    //print(b)
}

//ez.blocks

print("****")
ez.calcBricks()
for b in ez.bricks {
    //print(b)
}

//print(ez.bricks)

print(ez)

//for l in erg {
//    print(l)
//}
