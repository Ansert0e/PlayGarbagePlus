import Foundation

public struct Section: Identifiable, Equatable, Codable {
    public let id: UUID
    public var name: String
    public var startBeat: Double   // rango de audio original (no destructivo)
    public var endBeat: Double
    public init(id: UUID = UUID(), name: String, startBeat: Double, endBeat: Double) {
        self.id = id; self.name = name; self.startBeat = startBeat; self.endBeat = endBeat
    }
    public var lengthBeats: Double { endBeat - startBeat }
}

public enum ArrangementError: Error, Equatable { case invalidRange, notAdjacent, unknownSection }

/// Secuencia de ejecución = referencias a secciones; el audio fuente nunca se modifica.
public struct Arrangement: Codable, Equatable {
    public private(set) var sections: [Section]
    public private(set) var playOrder: [UUID]
    public init(sections: [Section]) throws {
        for s in sections where s.endBeat <= s.startBeat { throw ArrangementError.invalidRange }
        self.sections = sections; self.playOrder = sections.map(\.id)
    }
    public func section(_ id: UUID) -> Section? { sections.first { $0.id == id } }
    public mutating func restoreOriginalOrder() { playOrder = sections.map(\.id) }
    public mutating func move(from: Int, to: Int) {
        guard playOrder.indices.contains(from), playOrder.indices.contains(to) else { return }
        playOrder.insert(playOrder.remove(at: from), at: to)
    }
    public mutating func insertRepeat(of id: UUID, at index: Int) throws {
        guard section(id) != nil else { throw ArrangementError.unknownSection }
        playOrder.insert(id, at: min(max(index, 0), playOrder.count))
    }
    public mutating func combine(_ a: UUID, _ b: UUID, name: String) throws {
        guard let sa = section(a), let sb = section(b) else { throw ArrangementError.unknownSection }
        guard sa.endBeat == sb.startBeat else { throw ArrangementError.notAdjacent }
        let merged = Section(name: name, startBeat: sa.startBeat, endBeat: sb.endBeat)
        sections.removeAll { $0.id == a || $0.id == b }; sections.append(merged)
        sections.sort { $0.startBeat < $1.startBeat }
        if let i = playOrder.firstIndex(of: a) { playOrder[i] = merged.id }
        playOrder.removeAll { $0 == a || $0 == b }
    }
    public mutating func trim(_ id: UUID, newStart: Double, newEnd: Double) throws {
        guard let i = sections.firstIndex(where: { $0.id == id }) else { throw ArrangementError.unknownSection }
        guard newEnd > newStart else { throw ArrangementError.invalidRange }
        sections[i].startBeat = newStart; sections[i].endBeat = newEnd
    }
}

public enum JumpMode { case immediate, nextBeat, nextBar, endOfSection }

/// Posición de ejecución sobre la secuencia; el salto se resuelve en un punto musical.
public struct LiveJumpPlanner {
    public init() {}
    /// Devuelve el beat (del audio fuente) donde debe ejecutarse el salto relativo a `beatInSection`.
    public func jumpPoint(mode: JumpMode, beatInSection: Double, beatsPerBar: Int, sectionLength: Double) -> Double {
        switch mode {
        case .immediate: return beatInSection
        case .nextBeat: return min(beatInSection.rounded(.up), sectionLength)
        case .nextBar:
            let b = Double(beatsPerBar)
            return min((beatInSection / b).rounded(.up) * b, sectionLength)
        case .endOfSection: return sectionLength
        }
    }
}
