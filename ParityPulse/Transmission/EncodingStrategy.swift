// Transmission/EncodingStrategy.swift

enum EncodingStrategy: String, CaseIterable, CustomStringConvertible {
    case raw
    case repetition3
    case hamming74

    var description: String {
        switch self {
        case .raw:         return "Raw (no redundancy)"
        case .repetition3: return "3× Repetition"
        case .hamming74:   return "Hamming(7,4)"
        }
    }

    var transmittedBitsPerNibble: Int {
        switch self {
        case .raw:         return 4
        case .repetition3: return 12
        case .hamming74:   return 7
        }
    }
}
