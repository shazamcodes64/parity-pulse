// Transmission/TransmissionPacket.swift

struct TransmissionPacket: Equatable {
    let bits: [Int]
    let strategy: EncodingStrategy

    static func expectedLength(for strategy: EncodingStrategy) -> Int {
        strategy.transmittedBitsPerNibble
    }

    init(bits: [Int], strategy: EncodingStrategy) throws {
        let expected = Self.expectedLength(for: strategy)
        guard bits.count == expected else {
            throw TransmissionError.invalidPacketLength(expected: expected, got: bits.count)
        }
        for (i, bit) in bits.enumerated() {
            guard bit == 0 || bit == 1 else {
                throw TransmissionError.invalidBitValue(position: i + 1, value: bit)
            }
        }
        self.bits = bits
        self.strategy = strategy
    }
}
