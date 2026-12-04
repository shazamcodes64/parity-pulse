// Scenario/PuzzleScenario.swift

/// A complete puzzle scenario with narrative context and codeword challenges.
struct PuzzleScenario {
    let title: String
    let senderName: String
    let receiverName: String
    let contextString: String
    let challenges: [CodewordChallenge]

    /// The decoded message (revealed at the end).
    let secretMessage: String
}
