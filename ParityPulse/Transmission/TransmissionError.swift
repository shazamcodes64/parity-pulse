// Transmission/TransmissionError.swift

import Foundation

/// Errors thrown by the Transmission layer.
/// Every case is reachable from a real call path; cases that no code path
/// can produce (e.g. a multi-bit-error detection Hamming(7,4) cannot make)
/// are deliberately absent.
enum TransmissionError: Error, Equatable, CustomStringConvertible {
    case invalidNibble(value: Int)
    case invalidBitValue(position: Int, value: Int)
    case invalidBitPosition(position: Int, validRange: ClosedRange<Int>)
    case emptyInput
    case invalidPacketLength(expected: Int, got: Int)
    case duplicateNoisePositions(positions: [Int])

    var description: String {
        switch self {
        case .invalidNibble(let v): return "Invalid nibble: \(v) (must be 0–15)"
        case .invalidBitValue(let p, let v): return "Invalid bit value \(v) at position \(p) (must be 0 or 1)"
        case .invalidBitPosition(let p, let r): return "Bit position \(p) out of valid range \(r)"
        case .emptyInput: return "Input is empty"
        case .invalidPacketLength(let e, let g): return "Invalid packet length: expected \(e), got \(g)"
        case .duplicateNoisePositions(let ps): return "Duplicate noise positions \(ps) (each flip must target a distinct bit)"
        }
    }
}
