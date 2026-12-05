// Transmission/RecoveryStatus.swift

/// Final verdict on a simulated transmission, computed by the simulator
/// (which holds the ground-truth nibble) — never by the decoder itself.
enum RecoveryStatus: Equatable {
    case success
    case failure(reason: String)
}

/// What the receiver — holding only the received packet — can honestly claim
/// about integrity. This is decoder-side evidence, blind to the original nibble.
enum ReceiverConfidence: Equatable {
    /// Redundancy confirms the received bits form a valid codeword / unanimous
    /// repetition triplets; no corruption is detectable.
    case verified
    /// An anomaly was detected and repaired; the packet is now self-consistent.
    /// (Whether the repair was *correct* is not knowable receiver-side.)
    case corrected(anomalies: [Int])
    /// No redundancy (raw); the bits are accepted as-is and cannot be verified.
    case assumed
}

/// Receiver-side verdict accompanying a decoded nibble.
struct ReceiverReport: Equatable {
    let confidence: ReceiverConfidence
    /// Human-readable evidence derived exclusively from the received bits.
    let evidence: String
}
