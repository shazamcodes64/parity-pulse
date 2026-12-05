// Transmission/TransmissionEncoder.swift

struct TransmissionEncoder {
    /// Encode a 4-bit nibble (0–15) using the given strategy.
    static func encode(nibble: Int, strategy: EncodingStrategy) throws -> TransmissionPacket {
        guard (0...15).contains(nibble) else {
            throw TransmissionError.invalidNibble(value: nibble)
        }
        switch strategy {
        case .raw:
            // LSB first: bit0 = nibble & 1, bit1 = (nibble>>1)&1, etc.
            let bits = (0..<4).map { (nibble >> $0) & 1 }
            return try TransmissionPacket(bits: bits, strategy: .raw)
        case .repetition3:
            // Each of 4 bits (LSB first) repeated 3 times consecutively
            // nibble=0b1011 → bits [1,1,1,0,0,0,1,1,1,1,1,1]
            var bits: [Int] = []
            for i in 0..<4 {
                let bit = (nibble >> i) & 1
                bits += [bit, bit, bit]
            }
            return try TransmissionPacket(bits: bits, strategy: .repetition3)
        case .hamming74:
            // Reuse existing Hamming74Codec — do NOT reimplement
            let codeword = Hamming74Codec.encode(nibble: nibble)
            return try TransmissionPacket(bits: codeword, strategy: .hamming74)
        }
    }
}
