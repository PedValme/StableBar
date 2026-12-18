import Foundation

struct MenuBarReveal: StateMachine {
    enum Mode: Equatable {
        case idle
        case waiting(until: TimeInterval)
        case arrived(at: TimeInterval)
        case pushing(lastMove: TimeInterval, distance: Int64)
        case revealed
    }

    enum Event {
        case edge(at: TimeInterval, delay: Double)
        case push(at: TimeInterval, deltaY: Int64)
        case leftEdge
        case leftBar
    }

    enum Effect { case hold, reveal }

    private(set) var mode = Mode.idle

    var deadline: TimeInterval? {
        if case let .waiting(until) = mode { return until }
        return nil
    }

    mutating func handle(_ event: Event) -> [Effect] {
        switch event {
        case .leftBar:
            mode = .idle
            return []
        case .leftEdge:
            if mode != .revealed { mode = .idle }
            return []
        case let .edge(now, delay):
            guard mode != .revealed else { return [] }
            let until = deadline ?? now + delay / 1000
            if now < until {
                mode = .waiting(until: until)
                return [.hold]
            }
            mode = .revealed
            return []
        case let .push(now, deltaY):
            let distance: Int64
            switch mode {
            case .revealed: return []
            case .idle, .waiting:
                mode = .arrived(at: now)
                return [.hold]
            case let .arrived(at):
                guard now - at >= 0.22 else { return [.hold] }
                distance = 0
            case let .pushing(lastMove, previous):
                distance = now - lastMove < 0.12 ? previous : 0
            }
            guard deltaY != 0 else { return [.hold] }
            let pushed = max(0, distance - deltaY)
            if pushed < 28 {
                mode = .pushing(lastMove: now, distance: pushed)
                return [.hold]
            }
            mode = .revealed
            return [.reveal]
        }
    }
}
