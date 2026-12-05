// ParityPulseTests/TransmissionEngineTests.swift

import XCTest
@testable import ParityPulse

final class TransmissionEngineTests: XCTestCase {

    // MARK: – Helpers

    private func expectTransmissionError(
        _ expected: TransmissionError,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ expression: () throws -> Any
    ) {
        XCTAssertThrowsError(try expression(), file: file, line: line) { error in
            guard let transmissionError = error as? TransmissionError else {
                return XCTFail("expected TransmissionError, got \(error)", file: file, line: line)
            }
            XCTAssertEqual(transmissionError, expected, file: file, line: line)
        }
    }

    // MARK: – Strategy metadata

    func testTransmittedBitsPerNibble() {
        XCTAssertEqual(EncodingStrategy.raw.transmittedBitsPerNibble, 4)
        XCTAssertEqual(EncodingStrategy.repetition3.transmittedBitsPerNibble, 12)
        XCTAssertEqual(EncodingStrategy.hamming74.transmittedBitsPerNibble, 7)
    }

    // MARK: – TransmissionPacket validation

    func testPacketValidConstruction() {
        XCTAssertNoThrow(try TransmissionPacket(bits: [1, 0, 1, 1], strategy: .raw))
        XCTAssertNoThrow(try TransmissionPacket(bits: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], strategy: .repetition3))
        XCTAssertNoThrow(try TransmissionPacket(bits: [1, 1, 0, 1, 0, 0, 1], strategy: .hamming74))
    }

    func testPacketInvalidBitValue() {
        expectTransmissionError(.invalidBitValue(position: 1, value: 2)) {
            try TransmissionPacket(bits: [2, 0, 1, 1], strategy: .raw)
        }
    }

    func testPacketWrongLength() {
        expectTransmissionError(.invalidPacketLength(expected: 4, got: 3)) {
            try TransmissionPacket(bits: [1, 0, 1], strategy: .raw)
        }
    }

    // MARK: – Raw encoding

    func testRawEncode1011() throws {
        let packet = try TransmissionEncoder.encode(nibble: 0b1011, strategy: .raw)
        XCTAssertEqual(packet.bits, [1, 1, 0, 1])
        XCTAssertEqual(packet.strategy, .raw)
    }

    func testRawEncodeZero() throws {
        let packet = try TransmissionEncoder.encode(nibble: 0, strategy: .raw)
        XCTAssertEqual(packet.bits, [0, 0, 0, 0])
    }

    func testRawEncodeFifteen() throws {
        let packet = try TransmissionEncoder.encode(nibble: 15, strategy: .raw)
        XCTAssertEqual(packet.bits, [1, 1, 1, 1])
    }

    func testRawEncodeAllNibbles() throws {
        for nibble in 0...15 {
            let packet = try TransmissionEncoder.encode(nibble: nibble, strategy: .raw)
            XCTAssertEqual(packet.bits.count, 4, "raw packet for nibble \(nibble) must have 4 bits")
        }
    }

    // MARK: – Repetition-3 encoding

    func testRep3Encode1011() throws {
        let packet = try TransmissionEncoder.encode(nibble: 0b1011, strategy: .repetition3)
        // LSB-first bits of 0b1011 are 1,1,0,1 → triplets 111,111,000,111.
        // (The brief's example vector [1,1,1,0,0,0,1,1,1,1,1,1] assumed MSB-first,
        //  contradicting its own "LSB first" spec; asserting the LSB-first result.)
        XCTAssertEqual(packet.bits, [1, 1, 1, 1, 1, 1, 0, 0, 0, 1, 1, 1])
        XCTAssertEqual(packet.strategy, .repetition3)
    }

    func testRep3EncodeZero() throws {
        let packet = try TransmissionEncoder.encode(nibble: 0, strategy: .repetition3)
        XCTAssertEqual(packet.bits, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    }

    func testRep3EncodeFifteen() throws {
        let packet = try TransmissionEncoder.encode(nibble: 15, strategy: .repetition3)
        XCTAssertEqual(packet.bits, [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
    }

    func testRep3EncodeAllNibbles() throws {
        for nibble in 0...15 {
            let packet = try TransmissionEncoder.encode(nibble: nibble, strategy: .repetition3)
            XCTAssertEqual(packet.bits.count, 12, "rep3 packet for nibble \(nibble) must have 12 bits")
        }
    }

    // MARK: – Hamming encoding (matches existing Hamming74Codec output)

    func testHammingEncodeNibble8() throws {
        let packet = try TransmissionEncoder.encode(nibble: 8, strategy: .hamming74)
        XCTAssertEqual(packet.bits, [1, 1, 0, 1, 0, 0, 1])
        XCTAssertEqual(packet.bits, Hamming74Codec.encode(nibble: 8))
    }

    func testHammingEncodeNibble9() throws {
        let packet = try TransmissionEncoder.encode(nibble: 9, strategy: .hamming74)
        XCTAssertEqual(packet.bits, [0, 0, 1, 1, 0, 0, 1])
        XCTAssertEqual(packet.bits, Hamming74Codec.encode(nibble: 9))
    }

    func testHammingEncodeAllNibbles() throws {
        for nibble in 0...15 {
            let packet = try TransmissionEncoder.encode(nibble: nibble, strategy: .hamming74)
            XCTAssertEqual(packet.bits.count, 7, "hamming packet for nibble \(nibble) must have 7 bits")
            XCTAssertEqual(packet.bits, Hamming74Codec.encode(nibble: nibble))
        }
    }

    // MARK: – Noise channel

    func testNoErrorReturnsIdentical() throws {
        let packet = try TransmissionEncoder.encode(nibble: 0b1011, strategy: .hamming74)
        let received = try NoiseChannel.apply(noise: .noError, to: packet)
        XCTAssertEqual(received.bits, packet.bits)
        XCTAssertEqual(received.strategy, packet.strategy)
    }

    func testSingleBitFlipPosition3() throws {
        let packet = try TransmissionEncoder.encode(nibble: 5, strategy: .hamming74)
        let received = try NoiseChannel.apply(noise: .singleBitFlip(position: 3), to: packet)
        for (i, bit) in received.bits.enumerated() {
            if i == 2 {
                XCTAssertEqual(bit, packet.bits[2] ^ 1, "index 2 (position 3) must be flipped")
            } else {
                XCTAssertEqual(bit, packet.bits[i], "index \(i) must be unchanged")
            }
        }
    }

    func testMultipleBitFlips() throws {
        let packet = try TransmissionEncoder.encode(nibble: 8, strategy: .hamming74)
        let received = try NoiseChannel.apply(noise: .multipleBitFlips(positions: [1, 7]), to: packet)
        for (i, bit) in received.bits.enumerated() {
            if i == 0 || i == 6 {
                XCTAssertEqual(bit, packet.bits[i] ^ 1, "index \(i) must be flipped")
            } else {
                XCTAssertEqual(bit, packet.bits[i], "index \(i) must be unchanged")
            }
        }
    }

    func testOutOfRangePositionThrows() throws {
        expectTransmissionError(.invalidBitPosition(position: 8, validRange: 1...7)) {
            try TransmissionSimulator.simulate(nibble: 8, strategy: .hamming74, noise: .singleBitFlip(position: 8))
        }
    }

    func testDuplicateFlipPositionsRejected() throws {
        // A duplicated position would toggle the same bit twice (net no-op)
        // while injectedErrorPositions still reports it — must be rejected.
        let packet = try TransmissionPacket(bits: [1, 1, 0, 1, 0, 0, 1], strategy: .hamming74)
        expectTransmissionError(.duplicateNoisePositions(positions: [1])) {
            try NoiseChannel.apply(noise: .multipleBitFlips(positions: [1, 1]), to: packet)
        }
    }

    func testEmptyFlipPositionsRejected() throws {
        expectTransmissionError(.emptyInput) {
            let packet = try TransmissionPacket(bits: [1, 1, 0, 1, 0, 0, 1], strategy: .hamming74)
            return try NoiseChannel.apply(noise: .multipleBitFlips(positions: []), to: packet)
        }
    }

    func testInvalidNibbleRejected() throws {
        expectTransmissionError(.invalidNibble(value: 16)) {
            try TransmissionEncoder.encode(nibble: 16, strategy: .raw)
        }
        expectTransmissionError(.invalidNibble(value: -1)) {
            try TransmissionEncoder.encode(nibble: -1, strategy: .hamming74)
        }
    }

    func testOriginalPacketUnchanged() throws {
        let result = try TransmissionSimulator.simulate(
            nibble: 0b1011,
            strategy: .hamming74,
            noise: .singleBitFlip(position: 3)
        )
        XCTAssertEqual(result.encodedPacket.bits, Hamming74Codec.encode(nibble: 0b1011),
                      "encoded packet must equal the clean codeword; noise must not mutate it")
        var diffCount = 0
        for (a, b) in zip(result.encodedPacket.bits, result.receivedPacket.bits) where a != b {
            diffCount += 1
        }
        XCTAssertEqual(diffCount, 1, "received packet must differ from encoded in exactly 1 position")
    }

    // MARK: – Raw simulation

    func testRawNoError() throws {
        let result = try TransmissionSimulator.simulate(nibble: 0b1011, strategy: .raw, noise: .noError)
        XCTAssertEqual(result.decodedNibble, 0b1011)
        if case .success = result.recoveryStatus {} else {
            XCTFail("expected .success, got \(result.recoveryStatus)")
        }
    }

    func testRawSingleFlip() throws {
        let result = try TransmissionSimulator.simulate(nibble: 0b1011, strategy: .raw, noise: .singleBitFlip(position: 1))
        XCTAssertNotEqual(result.decodedNibble, 0b1011)
        if case .failure = result.recoveryStatus {} else {
            XCTFail("expected .failure, got \(result.recoveryStatus)")
        }
    }

    func testRawMultiFlip() throws {
        let result = try TransmissionSimulator.simulate(nibble: 0b1011, strategy: .raw, noise: .multipleBitFlips(positions: [1, 3]))
        XCTAssertNotEqual(result.decodedNibble, 0b1011)
        if case .failure = result.recoveryStatus {} else {
            XCTFail("expected .failure, got \(result.recoveryStatus)")
        }
    }

    // MARK: – Repetition-3 simulation

    func testRep3NoError() throws {
        for nibble in 0...15 {
            let result = try TransmissionSimulator.simulate(nibble: nibble, strategy: .repetition3, noise: .noError)
            XCTAssertEqual(result.decodedNibble, nibble, "nibble \(nibble) must round-trip cleanly")
            if case .success = result.recoveryStatus {} else {
                XCTFail("expected .success for nibble \(nibble), got \(result.recoveryStatus)")
            }
        }
    }

    func testRep3SingleFlipFirstTriplet() throws {
        let result = try TransmissionSimulator.simulate(
            nibble: 0b1011,
            strategy: .repetition3,
            noise: .singleBitFlip(position: 1)
        )
        XCTAssertEqual(result.decodedNibble, 0b1011)
        if case .success = result.recoveryStatus {} else {
            XCTFail("expected .success, got \(result.recoveryStatus)")
        }
    }

    func testRep3SingleFlipEachTriplet() throws {
        // First bit of each triplet: positions 1, 4, 7, 10
        for position in [1, 4, 7, 10] {
            let result = try TransmissionSimulator.simulate(
                nibble: 0b1011,
                strategy: .repetition3,
                noise: .singleBitFlip(position: position)
            )
            XCTAssertEqual(result.decodedNibble, 0b1011, "flip at position \(position) must be corrected")
            if case .success = result.recoveryStatus {} else {
                XCTFail("expected .success for flip at \(position), got \(result.recoveryStatus)")
            }
        }
    }

    func testRep3TwoFlipsSameTriplet() throws {
        let result = try TransmissionSimulator.simulate(
            nibble: 0b1011,
            strategy: .repetition3,
            noise: .multipleBitFlips(positions: [1, 2])
        )
        // Bit 0 of 0b1011 is 1; two flips make the majority 0 → wrong nibble
        XCTAssertNotEqual(result.decodedNibble, 0b1011)
        if case .failure = result.recoveryStatus {} else {
            XCTFail("expected .failure, got \(result.recoveryStatus)")
        }
    }

    func testRep3TwoFlipsDifferentTriplets() throws {
        let result = try TransmissionSimulator.simulate(
            nibble: 0b1011,
            strategy: .repetition3,
            noise: .multipleBitFlips(positions: [1, 4])
        )
        XCTAssertEqual(result.decodedNibble, 0b1011)
        if case .success = result.recoveryStatus {} else {
            XCTFail("expected .success, got \(result.recoveryStatus)")
        }
    }

    // MARK: – Hamming simulation

    func testHammingNoErrorAllNibbles() throws {
        for nibble in 0...15 {
            let result = try TransmissionSimulator.simulate(nibble: nibble, strategy: .hamming74, noise: .noError)
            XCTAssertEqual(result.decodedNibble, nibble, "nibble \(nibble) must round-trip cleanly")
            if case .success = result.recoveryStatus {} else {
                XCTFail("expected .success for nibble \(nibble), got \(result.recoveryStatus)")
            }
        }
    }

    func testHammingAllSevenSingleBitErrors() throws {
        for nibble in 0...15 {
            for position in 1...7 {
                let result = try TransmissionSimulator.simulate(
                    nibble: nibble,
                    strategy: .hamming74,
                    noise: .singleBitFlip(position: position)
                )
                XCTAssertEqual(result.decodedNibble, nibble,
                               "nibble \(nibble), flip at \(position) must be corrected")
                if case .success = result.recoveryStatus {} else {
                    XCTFail("expected .success for nibble \(nibble) flip \(position), got \(result.recoveryStatus)")
                }
            }
        }
    }

    func testHammingTwoBitErrorNotFalseSuccess() throws {
        // A two-bit error always produces a nonzero syndrome whose correction
        // lands on a *different* valid codeword, so the receiver necessarily
        // claims verified/corrected (it cannot see the error) — and the
        // simulator's ground-truth comparison must catch it. The assertions
        // below are based on the receiver's own report, not on the tautology
        // "success means decoded == original".
        var wrongDecodes = 0
        for nibble in 0...15 {
            for first in 1...6 {
                for second in (first + 1)...7 {
                    let result = try TransmissionSimulator.simulate(
                        nibble: nibble,
                        strategy: .hamming74,
                        noise: .multipleBitFlips(positions: [first, second])
                    )
                    switch result.receiverReport.confidence {
                    case .verified, .corrected:
                        break // expected: the receiver is blind to two-bit errors
                    case .assumed:
                        XCTFail("hamming receiver must never report .assumed")
                    }
                    if result.decodedNibble == nibble {
                        if case .success = result.recoveryStatus {} else {
                            XCTFail("correct decode for (\(first),\(second)) on \(nibble) should be .success")
                        }
                    } else {
                        wrongDecodes += 1
                        if case .success = result.recoveryStatus {
                            XCTFail("two-bit error (\(first),\(second)) on nibble \(nibble) reported .success with decoded nibble \(result.decodedNibble!)")
                        }
                    }
                }
            }
        }
        XCTAssertGreaterThan(wrongDecodes, 0,
            "vacuity guard: at least one two-bit error must decode to a wrong nibble")
    }

    func testFalseSuccessRegression() throws {
        // Nibble 8, flip position 1 — must recover nibble 8, not some other nibble
        let result = try TransmissionSimulator.simulate(
            nibble: 8,
            strategy: .hamming74,
            noise: .singleBitFlip(position: 1)
        )
        XCTAssertEqual(result.decodedNibble, 8, "must recover nibble 8")
        if case .success = result.recoveryStatus {} else {
            XCTFail("expected .success, got \(result.recoveryStatus)")
        }
        // Sanity: encoded packet must be the real codeword for 8
        XCTAssertEqual(result.encodedPacket.bits, [1, 1, 0, 1, 0, 0, 1])
    }

    func testDoubleBitFlipNoFalseSuccess() throws {
        // Double flips on nibble 8: the receiver (blind, per the report) must
        // never end up in a state the simulator labels .success unless the
        // decoded nibble really is 8. Assertions are anchored on the receiver
        // report and the decoded value, which the decoder produces without
        // any knowledge of the original nibble.
        var wrongDecodes = 0
        for first in 1...6 {
            for second in (first + 1)...7 {
                let result = try TransmissionSimulator.simulate(
                    nibble: 8,
                    strategy: .hamming74,
                    noise: .multipleBitFlips(positions: [first, second])
                )
                switch result.receiverReport.confidence {
                case .verified, .corrected:
                    break // expected: two-bit errors alias valid codewords
                case .assumed:
                    XCTFail("hamming receiver must never report .assumed")
                }
                guard let decoded = result.decodedNibble else {
                    XCTFail("decoded nibble must not be nil")
                    continue
                }
                if decoded == 8 {
                    if case .success = result.recoveryStatus {} else {
                        XCTFail("flip (\(first),\(second)) decoded to 8 but status is \(result.recoveryStatus)")
                    }
                } else {
                    wrongDecodes += 1
                    if case .success = result.recoveryStatus {
                        XCTFail("flip (\(first),\(second)) reported .success with decoded nibble \(decoded)")
                    }
                }
            }
        }
        XCTAssertGreaterThan(wrongDecodes, 0,
            "vacuity guard: at least one double flip on nibble 8 must decode to a wrong nibble")
    }

    // MARK: – Receiver-side evidence

    func testReceiverReportReflectsStrategy() throws {
        // Raw: the receiver cannot verify anything.
        let raw = try TransmissionSimulator.simulate(nibble: 0b1011, strategy: .raw, noise: .noError)
        XCTAssertEqual(raw.receiverReport.confidence, .assumed)

        // Hamming, clean: valid codeword, verified.
        let hammingClean = try TransmissionSimulator.simulate(nibble: 8, strategy: .hamming74, noise: .noError)
        XCTAssertEqual(hammingClean.receiverReport.confidence, .verified)

        // Hamming, single flip at position 3: corrected with anomaly [3].
        let hammingFlip = try TransmissionSimulator.simulate(
            nibble: 8, strategy: .hamming74, noise: .singleBitFlip(position: 3))
        XCTAssertEqual(hammingFlip.receiverReport.confidence, .corrected(anomalies: [3]))

        // Repetition-3, single flip in triplet 1: corrected with anomaly [1].
        let rep3Flip = try TransmissionSimulator.simulate(
            nibble: 0b1011, strategy: .repetition3, noise: .singleBitFlip(position: 1))
        XCTAssertEqual(rep3Flip.receiverReport.confidence, .corrected(anomalies: [1]))

        // Repetition-3, clean: all triplets unanimous, verified.
        let rep3Clean = try TransmissionSimulator.simulate(nibble: 0b1011, strategy: .repetition3, noise: .noError)
        XCTAssertEqual(rep3Clean.receiverReport.confidence, .verified)
    }

    func testRepetitionTwoFlipsSameTripletReceiverClaimsCorrection() throws {
        // Two flips in one triplet: the receiver sees disagreement, applies
        // majority vote, and gets the WRONG bit — it claims .corrected. The
        // simulator's ground-truth check is what flags the failure.
        let result = try TransmissionSimulator.simulate(
            nibble: 0b1011,
            strategy: .repetition3,
            noise: .multipleBitFlips(positions: [1, 2])
        )
        XCTAssertEqual(result.receiverReport.confidence, .corrected(anomalies: [1]))
        XCTAssertNotEqual(result.decodedNibble, 0b1011)
        if case .failure = result.recoveryStatus {} else {
            XCTFail("expected .failure, got \(result.recoveryStatus)")
        }
    }
}
