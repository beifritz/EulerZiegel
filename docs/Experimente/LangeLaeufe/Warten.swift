import Foundation

/// Isoliert die Abhängigkeit des höher priorisierten Aufrufers vom detached Task.
/// Die Fortsetzung meldet in beiden Fällen die Priorität nach derselben Wartezeit.
@main
enum Warten {
    static func main() async {
        for priority in [TaskPriority.utility, .background] {
            for direct in [true, false] {
                for _ in 0..<5 {
                    let result = await Task.detached(priority: .userInitiated) {
                        let caller = Task.currentPriority.rawValue
                        let observed = await withCheckedContinuation { continuation in
                            let worker = Task.detached(priority: priority) {
                                try? await Task.sleep(for: .milliseconds(50))
                                continuation.resume(returning: Task.currentPriority.rawValue)
                            }
                            if direct {
                                Task(priority: .userInitiated) { await worker.value }
                            }
                        }
                        return (caller, observed)
                    }.value
                    print(result.0, priority.rawValue, direct, result.1)
                }
            }
        }
    }
}
