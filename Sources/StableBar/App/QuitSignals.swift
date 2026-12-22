import AppKit

/// Turns `kill`, Control-C and a closing Terminal window into an ordinary quit, which stops the commands the bar runs.
/// They run in process groups of their own, so a signal that ends the bar doesn't reach them.
@MainActor
final class QuitSignals {
    private var sources: [DispatchSourceSignal] = []

    /// Calls `quit` on the main queue for the first of `signals`. A second one ends the process at once, so a bar whose
    /// main thread hangs can still be stopped without a force quit.
    init(_ signals: [Int32] = [SIGTERM, SIGINT, SIGHUP], quit: @escaping @MainActor (Int32) -> Void = QuitSignals.quit(for:)) {
        for signal in signals {
            let source = DispatchSource.makeSignalSource(signal: signal, queue: .main)
            source.setEventHandler { MainActor.assumeIsolated { quit(signal) } }
            source.resume()
            sources.append(source)
            // Runs as a signal handler on any thread, so it may only make async-signal-safe calls. Without `@Sendable` it
            // would be main-actor code, which checks its thread first.
            Darwin.signal(signal) { @Sendable signal in
                CrashRelaunch.quitting()
                Darwin.signal(signal, SIG_DFL)
            }
        }
    }

    static func quit(for signal: Int32) {
        QuitLog.quit(.signal) {
            NSApp.terminate(nil)
            // AppKit returns only when it declines, such as while a sheet is open.
            Darwin.signal(signal, SIG_DFL)
            raise(signal)
        }
    }
}
