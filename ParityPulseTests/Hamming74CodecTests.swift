// ParityPulseTests/Hamming74CodecTests.swift

import XCTest
@testable import ParityPulse

final class Hamming74CodecTests: XCTestCase {

    // MARK: – All 16 nibbles encode/decode correctly

    func testAllNibblesRoundTrip() {
        for nibble in 0...15 {
            let codeword = Hamming74Codec.encode(nibble: nibble)
            XCTAssertEqual(codeword.count, 7, "codeword for nibble \(nibble) must have 7 bits")

            let (decoded, syndrome, flippedPosition) = Hamming74Codec.decode(codeword: codeword)
            XCTAssertEqual(decoded, nibble, "round-trip failed for nibble \(nibble)")
            XCTAssertEqual(syndrome, .clean, "clean codeword must have zero syndrome for nibble \(nibble)")
            XCTAssertNil(flippedPosition, "clean codeword must have no flipped position for nibble \(nibble)")
        }
    }

    // MARK: – Clean codeword has syndrome 000

    func testCleanCodewordSyndrome() {
        for nibble in 0...15 {
            let codeword = Hamming74Codec.encode(nibble: nibble)
            let syndrome = Hamming74Codec.computeSyndrome(codeword: codeword)
            XCTAssertEqual(syndrome.errorPosition, 0, "clean codeword (nibble \(nibble)) must have errorPosition 0")
        }
    }

    // MARK: – Each of the 7 single-bit errors produces the correct syndrome

    func testSingleBitErrors() {
        // Use nibble 5 (0101) as a representative codeword
        let nibble = 5
        let cleanCodeword = Hamming74Codec.encode(nibble: nibble)

        for position in 1...7 {
            var corrupted = cleanCodeword
            corrupted[position - 1] ^= 1

            let syndrome = Hamming74Codec.computeSyndrome(codeword: corrupted)
            XCTAssertEqual(
                syndrome.errorPosition, position,
                "flipping bit at position \(position) must yield syndrome errorPosition \(position)"
            )
        }
    }

    // MARK: – Decode corrects single-bit errors for all nibbles and positions

    func testDecodeCorrectsSingleBitErrors() {
        for nibble in 0...15 {
            let cleanCodeword = Hamming74Codec.encode(nibble: nibble)
            for position in 1...7 {
                var corrupted = cleanCodeword
                corrupted[position - 1] ^= 1

                let (decoded, _, flippedPosition) = Hamming74Codec.decode(codeword: corrupted)
                XCTAssertEqual(
                    decoded, nibble,
                    "decode after flipping position \(position) on nibble \(nibble) must recover original nibble"
                )
                XCTAssertEqual(flippedPosition, position, "flippedPosition must equal \(position)")
            }
        }
    }

    // MARK: – Parity checks structure

    func testParityChecksStructure() {
        let codeword = [1, 0, 1, 1, 0, 1, 0]
        let checks = Hamming74Codec.parityChecks(codeword: codeword)
        XCTAssertEqual(checks.count, 3)
        XCTAssertEqual(checks[0].checkIndex, 1)
        XCTAssertEqual(checks[0].coveredPositions, [1, 3, 5, 7])
        XCTAssertEqual(checks[1].checkIndex, 2)
        XCTAssertEqual(checks[1].coveredPositions, [2, 3, 6, 7])
        XCTAssertEqual(checks[2].checkIndex, 4)
        XCTAssertEqual(checks[2].coveredPositions, [4, 5, 6, 7])
    }

    // MARK: – Even parity: all clean codewords have XOR 0 on all three groups

    func testEvenParityOnCleanCodewords() {
        for nibble in 0...15 {
            let codeword = Hamming74Codec.encode(nibble: nibble)
            let checks = Hamming74Codec.parityChecks(codeword: codeword)
            for check in checks {
                XCTAssertEqual(check.xorResult, 0, "P\(check.checkIndex) must pass for nibble \(nibble)")
                XCTAssertTrue(check.passes, "P\(check.checkIndex) must pass for nibble \(nibble)")
            }
        }
    }

    // MARK: – Scenario codeword validation

    func testScenarioCodewordsAreValid() {
        let scenario = ScenarioCatalog.mainScenario
        // 'H' = 72 = 0x48  → low nibble 0x8, high nibble 0x4
        let hLow  = scenario.challenges[0].originalCodeword
        let hHigh = scenario.challenges[1].originalCodeword
        let (hLowNibble, _, _)  = Hamming74Codec.decode(codeword: hLow)
        let (hHighNibble, _, _) = Hamming74Codec.decode(codeword: hHigh)
        XCTAssertEqual(hLowNibble,  0x8, "H low nibble should be 8")
        XCTAssertEqual(hHighNibble, 0x4, "H high nibble should be 4")

        // 'I' = 73 = 0x49  → low nibble 0x9, high nibble 0x4
        let iLow  = scenario.challenges[2].originalCodeword
        let iHigh = scenario.challenges[3].originalCodeword
        let (iLowNibble, _, _)  = Hamming74Codec.decode(codeword: iLow)
        let (iHighNibble, _, _) = Hamming74Codec.decode(codeword: iHigh)
        XCTAssertEqual(iLowNibble,  0x9, "I low nibble should be 9")
        XCTAssertEqual(iHighNibble, 0x4, "I high nibble should be 4")
    }

    // MARK: – MessageDecoder full round-trip

    func testMessageDecoderRoundTrip() {
        // "HI": H=72=0x48, I=73=0x49
        let pairs: [(lo: Int, hi: Int)] = [(0x8, 0x4), (0x9, 0x4)]
        var codewords: [[Int]] = []
        for pair in pairs {
            codewords.append(Hamming74Codec.encode(nibble: pair.lo))
            codewords.append(Hamming74Codec.encode(nibble: pair.hi))
        }
        let (message, corrections) = MessageDecoder.decode(codewords: codewords)
        XCTAssertEqual(message, "HI")
        XCTAssertEqual(corrections.count, 4)
    }

    // MARK: – Syndrome value type equality

    func testSyndromeEquality() {
        let s1 = Syndrome(s1: 1, s2: 0, s4: 1)
        let s2 = Syndrome(s1: 1, s2: 0, s4: 1)
        XCTAssertEqual(s1, s2)
        XCTAssertEqual(s1.errorPosition, 1 + 0 + 4)  // = 5
    }

    // MARK: – MessageDecoder drops a trailing unpaired codeword gracefully

    func testMessageDecoderOddCodewordCount() {
        let codeword = Hamming74Codec.encode(nibble: 0x8)
        let (message, corrections) = MessageDecoder.decode(codewords: [codeword])
        XCTAssertEqual(message, "",
                       "a single unpaired codeword must be dropped, producing an empty message")
        XCTAssertEqual(corrections.count, 1)
    }

    // MARK: – MessageDecoder handles empty input

    func testMessageDecoderEmpty() {
        let (message, corrections) = MessageDecoder.decode(codewords: [])
        XCTAssertEqual(message, "", "empty codeword array must decode to an empty message")
        XCTAssertEqual(corrections.count, 0)
    }
}
