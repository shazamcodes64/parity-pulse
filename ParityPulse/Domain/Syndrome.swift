// Domain/Syndrome.swift

/// Three syndrome bits computed by parity checks on a 7-bit codeword.
/// s1 covers positions {1,3,5,7}, s2 covers {2,3,6,7}, s4 covers {4,5,6,7}.
/// errorPosition = s1 + 2*s2 + 4*s4; 0 means no error.
struct Syndrome: Equatable {
    let s1: Int   // 0 or 1
    let s2: Int   // 0 or 1
    let s4: Int   // 0 or 1

    /// 1-indexed position of the flipped bit, or 0 if the codeword is clean.
    var errorPosition: Int {
        s1 + 2 * s2 + 4 * s4
    }

    static let clean = Syndrome(s1: 0, s2: 0, s4: 0)
}
