import Foundation
import Synchronization
import Darwin

/// Erfasst je Task-Einstieg die beobachteten Prioritäten und Thread-QoS.
public enum Probe {
    public static let priority: TaskPriority = switch CommandLine.arguments[1] {
    case "background": .background
    case "utility": .utility
    default: .userInitiated
    }
    private static let values = Mutex(Set<String>())
    public static func record(_ point: String) {
        let sample = "\(point)=\(Task.currentPriority.rawValue)/\(qos_class_self().rawValue)"
        _ = values.withLock { $0.insert(sample) }
    }
    public static var samples: String { values.withLock { $0.sorted().joined(separator: " ") } }
}
