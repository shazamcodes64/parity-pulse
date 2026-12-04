// Domain/ParityCheckResult.swift

/// Result of a single parity-check group applied to a 7-bit codeword.
/// Positions are 1-indexed.
struct ParityCheckResult: Equatable {
    /// The parity bit position: 1, 2, or 4.
    let checkIndex: Int

    /// The 1-indexed bit positions this check covers.
    let coveredPositions: [Int]

    /// XOR of the bits at coveredPositions in the codeword.
    let xorResult: Int

    /// True when xorResult == 0 (even parity satisfied).
    var passes: Bool { xorResult == 0 }
}
