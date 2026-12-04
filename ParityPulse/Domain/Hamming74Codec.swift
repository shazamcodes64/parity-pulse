// Domain/Hamming74Codec.swift
//
// Hamming(7,4) even-parity codec.
//
// Bit layout (1-indexed positions):
//   Pos 1 = P1  (parity)
//   Pos 2 = P2  (parity)
//   Pos 3 = D1  (data bit 0, LSB of nibble)
//   Pos 4 = P4  (parity)
//   Pos 5 = D2  (data bit 1)
//   Pos 6 = D3  (data bit 2)
//   Pos 7 = D4  (data bit 3, MSB of nibble)
//
// Parity groups (even parity, XOR == 0):
//   P1 covers positions 1,3,5,7
//   P2 covers positions 2,3,6,7
//   P4 covers positions 4,5,6,7

enum Hamming74Codec {

    // MARK: – Encode

    /// Encode a 4-bit nibble (0…15) into a 7-element array of 0/1 values (index 0 = position 1).
    static func encode(nibble: Int) -> [Int] {
        precondition((0...15).contains(nibble), "nibble must be 0–15")

        // Data bits from nibble (LSB first → MSB last)
        let d1 = (nibble >> 0) & 1  // position 3
        let d2 = (nibble >> 1) & 1  // position 5
        let d3 = (nibble >> 2) & 1  // position 6
        let d4 = (nibble >> 3) & 1  // position 7

        // Parity bits (even parity)
        let p1 = d1 ^ d2 ^ d4       // positions 1,3,5,7
        let p2 = d1 ^ d3 ^ d4       // positions 2,3,6,7
        let p4 = d2 ^ d3 ^ d4       // positions 4,5,6,7

        // 7-element array; index i → position i+1
        return [p1, p2, d1, p4, d2, d3, d4]
    }

    // MARK: – Decode

    /// Decode a 7-element codeword (index 0 = position 1).
    /// Returns the corrected nibble, the syndrome, and the flipped position (1-indexed, nil if clean).
    static func decode(codeword: [Int]) -> (nibble: Int, syndrome: Syndrome, flippedPosition: Int?) {
        precondition(codeword.count == 7, "codeword must have exactly 7 bits")

        let syndrome = computeSyndrome(codeword: codeword)
        var corrected = codeword

        var flippedPosition: Int? = nil
        if syndrome.errorPosition != 0 {
            let idx = syndrome.errorPosition - 1
            corrected[idx] = corrected[idx] ^ 1
            flippedPosition = syndrome.errorPosition
        }

        // Data bits at positions 3,5,6,7 → indices 2,4,5,6
        let d1 = corrected[2]  // bit 0 of nibble
        let d2 = corrected[4]  // bit 1
        let d3 = corrected[5]  // bit 2
        let d4 = corrected[6]  // bit 3

        let nibble = d1 | (d2 << 1) | (d3 << 2) | (d4 << 3)
        return (nibble, syndrome, flippedPosition)
    }

    // MARK: – Parity checks

    /// Compute the three parity-check results for a 7-element codeword.
    static func parityChecks(codeword: [Int]) -> [ParityCheckResult] {
        precondition(codeword.count == 7)
        let groups: [(checkIndex: Int, positions: [Int])] = [
            (1, [1, 3, 5, 7]),
            (2, [2, 3, 6, 7]),
            (4, [4, 5, 6, 7])
        ]
        return groups.map { group in
            let xor = group.positions.reduce(0) { $0 ^ codeword[$1 - 1] }
            return ParityCheckResult(
                checkIndex: group.checkIndex,
                coveredPositions: group.positions,
                xorResult: xor
            )
        }
    }

    // MARK: – Syndrome

    /// Compute the syndrome for a 7-element codeword.
    static func computeSyndrome(codeword: [Int]) -> Syndrome {
        let checks = parityChecks(codeword: codeword)
        // checks[0] = P1 group, checks[1] = P2 group, checks[2] = P4 group
        return Syndrome(
            s1: checks[0].xorResult,
            s2: checks[1].xorResult,
            s4: checks[2].xorResult
        )
    }
}
