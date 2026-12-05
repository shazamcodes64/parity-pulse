// Transmission/NoisePattern.swift

enum NoisePattern: Equatable {
    case noError
    case singleBitFlip(position: Int)       // 1-indexed
    case multipleBitFlips(positions: [Int]) // 1-indexed, non-empty, no duplicates

    /// Returns a TransmissionError if the pattern is unusable against a packet
    /// of `packetLength` bits (out-of-range, empty, or duplicate positions), or nil if valid.
    func validate(packetLength: Int) -> TransmissionError? {
        switch self {
        case .noError:
            return nil
        case .singleBitFlip(let p):
            guard (1...packetLength).contains(p) else {
                return .invalidBitPosition(position: p, validRange: 1...packetLength)
            }
            return nil
        case .multipleBitFlips(let ps):
            guard !ps.isEmpty else {
                return .emptyInput
            }
            for p in ps {
                guard (1...packetLength).contains(p) else {
                    return .invalidBitPosition(position: p, validRange: 1...packetLength)
                }
            }
            // A duplicated position would toggle the same bit twice (a silent
            // no-op) while still being reported as an injected error.
            let duplicates = Dictionary(grouping: ps, by: { $0 })
                .filter { $0.value.count > 1 }
                .keys
                .sorted()
            guard duplicates.isEmpty else {
                return .duplicateNoisePositions(positions: duplicates)
            }
            return nil
        }
    }

    var positions: [Int] {
        switch self {
        case .noError: return []
        case .singleBitFlip(let p): return [p]
        case .multipleBitFlips(let ps): return ps
        }
    }
}
