import Foundation

/// Sperrdatei eines laufenden Laufs neben der Ablage, z. B. `Ablage.sqlite-runs/<UUID>.lock`.
///
/// Der ausführende Prozess hält eine `flock`-Sperre, bis er den Lauf abschließt. Endet der
/// Prozess unerwartet (Absturz, `kill -9`), gibt das System die Sperre frei. So erkennt jeder
/// Prozess, ob ein Lauf mit Status `running` noch rechnet; das Schema bleibt unverändert.
enum RunLock {
    /// Ordner der Sperrdateien einer Ablage.
    static func directory(for store: URL) -> URL {
        URL(fileURLWithPath: store.path + "-runs", isDirectory: true)
    }

    private static func path(run: UUID, store: URL) -> String {
        directory(for: store).appendingPathComponent(run.uuidString + ".lock").path
    }

    /// Sperrt die Datei eines Laufs für diesen Prozess.
    /// - Parameters:
    ///   - run: Laufkennung.
    ///   - store: Pfad der Ablage.
    /// - Returns: Dateideskriptor, den `release` wieder freigibt.
    /// - Throws: Dateisystemfehler.
    static func acquire(run: UUID, store: URL) throws -> Int32 {
        try FileManager.default.createDirectory(at: directory(for: store), withIntermediateDirectories: true)
        let descriptor = open(path(run: run, store: store), O_CREAT | O_RDWR | O_CLOEXEC, 0o644)
        guard descriptor >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            let code = errno
            close(descriptor)
            throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
        }
        return descriptor
    }

    /// Entfernt die Sperrdatei und gibt die Sperre frei.
    static func release(_ descriptor: Int32, run: UUID, store: URL) {
        unlink(path(run: run, store: store))
        close(descriptor)
    }

    /// Ob ein Prozess den Lauf noch hält. Eine verwaiste Sperrdatei wird dabei entfernt.
    /// - Parameters:
    ///   - run: Laufkennung.
    ///   - store: Pfad der Ablage.
    /// - Returns: false, wenn die Datei fehlt oder niemand sie sperrt; im Zweifel true.
    static func isHeld(run: UUID, store: URL) -> Bool {
        let file = path(run: run, store: store)
        let descriptor = open(file, O_RDONLY | O_CLOEXEC)
        guard descriptor >= 0 else { return false }
        defer { close(descriptor) }
        guard flock(descriptor, LOCK_SH | LOCK_NB) == 0 else { return true }
        // Der Lauf steht schon in der Ablage, seine Datei wird also nie wieder gesperrt.
        unlink(file)
        return false
    }
}
