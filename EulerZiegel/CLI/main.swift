//
//  main.swift
//  EulerZiegel-cli
//
//  Created by Fritz Chen on 13.07.25.
//

import Foundation

#if CLI_APP
exit(Int32(AppController.run()))
#else

#endif

#if !CLI_APP
#if DEBUG
    let end: Int = 1_000
#else
    let end: Int = 10_000
#endif
    let ez = EulerZiegel(end)
    print("**** calcTriplets")
    ez.calcTriplets()
    print("**** calcScalars")
    ez.calcScalars()
    print("**** calcBricks")
    ez.calcBricks()
	print(ez.bricks)
#endif
