// Transmission/TransmissionResult.swift

struct TransmissionResult {
    let strategy: EncodingStrategy
    let originalNibble: Int                   // simulator ground truth only
    let encodedPacket: TransmissionPacket
    let receivedPacket: TransmissionPacket
    let injectedErrorPositions: [Int]
    let decodedNibble: Int?                   // nil if decoding failed entirely
    let recoveryStatus: RecoveryStatus
    let explanation: String
    /// What the receiver claimed, using only the received packet (never the
    /// original nibble). The simulator's ground-truth comparison lives in
    /// `recoveryStatus`; `receiverReport` is what a real receiver could know.
    let receiverReport: ReceiverReport
}
