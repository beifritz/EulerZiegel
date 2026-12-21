import Foundation

/// Hält den Mac während eines Laufs wach und nimmt die App von App Nap aus.
///
/// Verhindert nur den Ruhezustand bei Untätigkeit; ein zugeklappter Mac oder ein
/// manueller Ruhezustand unterbrechen den Lauf weiterhin. Der Bildschirm darf ausgehen.
@MainActor
final class RunActivity {
    private var token: (any NSObjectProtocol)?

    /// Beginnt oder beendet die Aktivität; wiederholte Aufrufe mit demselben Wert ändern nichts.
    /// - Parameter active: Ob gerade ein Lauf rechnet.
    func hold(_ active: Bool) {
        if active, token == nil {
            token = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled],
                                                          reason: "EulerZiegel-Lauf")
        } else if !active, let token {
            ProcessInfo.processInfo.endActivity(token)
            self.token = nil
        }
    }
}
