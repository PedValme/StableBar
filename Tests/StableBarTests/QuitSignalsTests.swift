import Foundation
import Testing
@testable import StableBar

/// The function the process runs for SIGWINCH, or nil for the default action. The system ignores SIGWINCH by default, so
/// a missed handler fails the test instead of ending the run.
private func handler() -> (@convention(c) (Int32) -> Void)? {
    var action = sigaction()
    sigaction(SIGWINCH, nil, &action)
    return action.__sigaction_u.__sa_handler
}

@Test @MainActor func aSignalAsksForAQuitAndRestoresTheDefaultActionForTheNextOne() async throws {
    defer { signal(SIGWINCH, SIG_DFL) }
    var asked: [Int32] = []
    let signals = QuitSignals([SIGWINCH]) { asked.append($0) }
    kill(getpid(), SIGWINCH)
    try await awaitCondition { !asked.isEmpty }
    #expect(asked == [SIGWINCH])
    #expect(handler() == nil)

    // The kernel may run a signal handler on any thread.
    let others = QuitSignals([SIGWINCH]) { _ in }
    let installed = try #require(handler())
    Thread.detachNewThread { installed(SIGWINCH) }
    try await awaitCondition { handler() == nil }
    withExtendedLifetime((signals, others)) {}
}
