import Foundation

public enum Source: Hashable, Codable { case stem(String), click, guide, pad, ltc }
public enum Destination: Hashable, Codable { case main, monitor(Int), physical(channel: Int) }

public struct RoutingIssue: Equatable { public let message: String; public let needsConfirmation: Bool }

/// Valida ruteo contra los canales físicos REALES detectados (no promete salidas inexistentes).
public struct RoutingValidator {
    public let physicalOutputChannels: Int
    public init(physicalOutputChannels: Int) { self.physicalOutputChannels = physicalOutputChannels }
    public func validate(_ routes: [Source: [Destination]], mainChannels: Set<Int>) -> [RoutingIssue] {
        var issues: [RoutingIssue] = []
        for (src, dests) in routes {
            for d in dests {
                if case .physical(let ch) = d, ch >= physicalOutputChannels {
                    issues.append(.init(message: "Salida \(ch + 1) no existe en el hardware detectado", needsConfirmation: false))
                }
                let toMain: Bool = { if case .main = d { return true }
                    if case .physical(let ch) = d { return mainChannels.contains(ch) }; return false }()
                if toMain, [Source.click, .guide, .ltc].contains(src) {
                    issues.append(.init(message: "\(src) asignado a Main/FOH: requiere confirmación", needsConfirmation: true))
                }
            }
        }
        return issues
    }
    /// Si una salida desaparece, click/guide se silencian; nunca se redirigen a Main.
    public func routeAfterDisconnect(_ routes: [Source: [Destination]], remainingChannels: Int) -> [Source: [Destination]] {
        var out = routes
        for (src, dests) in routes where [Source.click, .guide].contains(src) {
            out[src] = dests.filter { if case .physical(let ch) = $0 { return ch < remainingChannels }; return true }
        }
        return out
    }
}

public struct TapTempo {
    private var taps: [TimeInterval] = []
    public init() {}
    public mutating func tap(at t: TimeInterval) -> Double? {
        if let last = taps.last, t - last > 2.0 { taps.removeAll() }
        taps.append(t); taps = Array(taps.suffix(8))
        guard taps.count >= 2 else { return nil }
        let intervals = zip(taps.dropFirst(), taps).map { $0 - $1 }
        return 60.0 / (intervals.reduce(0, +) / Double(intervals.count))
    }
}
