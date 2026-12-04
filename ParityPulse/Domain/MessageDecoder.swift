// Domain/MessageDecoder.swift

/// Assembles a string from an array of 7-bit codewords.
/// Each ASCII character is encoded as two codewords: low nibble first, high nibble second.
enum MessageDecoder {

    struct CorrectionResult {
        let originalCodeword: [Int]
        let correctedCodeword: [Int]
        let syndrome: Syndrome
        let flippedPosition: Int?
        let nibble: Int
    }

    /// Correct all codewords and assemble the decoded string.
    /// - Parameter codewords: array of 7-element codewords, in pairs (low nibble, high nibble)
    /// - Returns: decoded string and per-codeword correction details
    static func decode(codewords: [[Int]]) -> (message: String, corrections: [CorrectionResult]) {
        var corrections: [CorrectionResult] = []

        for codeword in codewords {
            let (nibble, syndrome, flippedPosition) = Hamming74Codec.decode(codeword: codeword)
            let corrected: [Int]
            if let pos = flippedPosition {
                var c = codeword
                c[pos - 1] ^= 1
                corrected = c
            } else {
                corrected = codeword
            }
            corrections.append(CorrectionResult(
                originalCodeword: codeword,
                correctedCodeword: corrected,
                syndrome: syndrome,
                flippedPosition: flippedPosition,
                nibble: nibble
            ))
        }

        // Pair nibbles into characters: even index = low nibble, odd index = high nibble
        var message = ""
        var i = 0
        while i + 1 < corrections.count {
            let low  = corrections[i].nibble
            let high = corrections[i + 1].nibble
            let ascii = low | (high << 4)
            if let scalar = Unicode.Scalar(ascii) {
                message.append(Character(scalar))
            }
            i += 2
        }

        return (message, corrections)
    }
}
