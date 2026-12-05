// Transmission/NoiseChannel.swift

struct NoiseChannel {
    static func apply(noise: NoisePattern, to packet: TransmissionPacket) throws -> TransmissionPacket {
        if let error = noise.validate(packetLength: packet.bits.count) {
            throw error
        }
        var bits = packet.bits
        for position in noise.positions {
            bits[position - 1] ^= 1  // 1-indexed to 0-indexed
        }
        return try TransmissionPacket(bits: bits, strategy: packet.strategy)
    }
}
