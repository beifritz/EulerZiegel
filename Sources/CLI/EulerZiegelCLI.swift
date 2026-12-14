//
//  EulerZiegelCLI.swift
//  EulerZiegel
//
//  Created by Fritz Chen on 22.09.25.
//

import Foundation

#if EULER_CLI
    @main
    struct EulerZiegelCLI {
        static func main() async {
            let code = await CLIController.run()
            exit(Int32(code))
        }
    }
#endif
