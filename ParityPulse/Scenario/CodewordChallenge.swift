// Scenario/CodewordChallenge.swift

/// A single codeword challenge in the puzzle.
struct CodewordChallenge: Identifiable {
    let id: Int   // 0-based index in the scenario

    /// The clean, error-free codeword (ground truth).
    let originalCodeword: [Int]

    /// The codeword as transmitted (may have one bit flipped).
    let transmittedCodeword: [Int]

    /// Whether the transmitted codeword has an error.
    let isCorrupted: Bool

    /// Which nibble this represents (for display purposes).
    let nibbleDescription: String
}
