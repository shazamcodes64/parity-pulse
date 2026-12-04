// Scenario/ScenarioCatalog.swift
//
// Fixed scenario: a 2-character ASCII message "HI" encoded as 4 Hamming(7,4) codewords.
//
// 'H' = 72 = 0x48  → low nibble 0x8 (1000), high nibble 0x4 (0100)
// 'I' = 73 = 0x49  → low nibble 0x9 (1001), high nibble 0x4 (0100)
//
// Codeword order: H-low, H-high, I-low, I-high
// Errors introduced at: codeword 0 (bit 3 flipped), codeword 2 (bit 5 flipped)
// Codewords 1 and 3 are clean.

enum ScenarioCatalog {

    static var mainScenario: PuzzleScenario {
        // --- 'H' low nibble: 0x8 = 1000 ---
        // d1=0,d2=0,d3=0,d4=1 → p1=0^0^1=1, p2=0^0^1=1, p4=0^0^1=1
        // Clean:       [1,1,0,1,0,0,1]
        // Corrupted:    bit at position 3 (index 2) flipped: [1,1,1,1,0,0,1]
        let hLowClean:      [Int] = [1,1,0,1,0,0,1]
        let hLowCorrupted:  [Int] = [1,1,1,1,0,0,1]  // pos 3 flipped

        // --- 'H' high nibble: 0x4 = 0100 ---
        // d1=0,d2=0,d3=1,d4=0 → p1=0^0^0=0, p2=0^1^0=1, p4=0^1^0=1
        // Clean: [0,1,0,1,0,1,0]
        let hHighClean:     [Int] = [0,1,0,1,0,1,0]

        // --- 'I' low nibble: 0x9 = 1001 ---
        // d1=1,d2=0,d3=0,d4=1 → p1=1^0^1=0, p2=1^0^1=0, p4=0^0^1=1
        // Clean:       [0,0,1,1,0,0,1]
        // Corrupted:    bit at position 5 (index 4) flipped: [0,0,1,1,1,0,1]
        let iLowClean:      [Int] = [0,0,1,1,0,0,1]
        let iLowCorrupted:  [Int] = [0,0,1,1,1,0,1]  // pos 5 flipped

        // --- 'I' high nibble: 0x4 = 0100 ---
        // Same as H high nibble
        let iHighClean:     [Int] = [0,1,0,1,0,1,0]

        let challenges: [CodewordChallenge] = [
            CodewordChallenge(
                id: 0,
                originalCodeword: hLowClean,
                transmittedCodeword: hLowCorrupted,
                isCorrupted: true,
                nibbleDescription: "\"H\" — low nibble"
            ),
            CodewordChallenge(
                id: 1,
                originalCodeword: hHighClean,
                transmittedCodeword: hHighClean,
                isCorrupted: false,
                nibbleDescription: "\"H\" — high nibble"
            ),
            CodewordChallenge(
                id: 2,
                originalCodeword: iLowClean,
                transmittedCodeword: iLowCorrupted,
                isCorrupted: true,
                nibbleDescription: "\"I\" — low nibble"
            ),
            CodewordChallenge(
                id: 3,
                originalCodeword: iHighClean,
                transmittedCodeword: iHighClean,
                isCorrupted: false,
                nibbleDescription: "\"I\" — high nibble"
            )
        ]

        return PuzzleScenario(
            title: "Signal Received",
            senderName: "ARIA-7",
            receiverName: "Mission Control",
            contextString: "ARIA-7, a research satellite, has just transmitted its status report. Cosmic ray interference flipped bits in the signal. Use Hamming error correction to restore the message.",
            challenges: challenges,
            secretMessage: "HI"
        )
    }
}
