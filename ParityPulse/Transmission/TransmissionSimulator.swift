// Transmission/TransmissionSimulator.swift

struct TransmissionSimulator {
    static func simulate(
        nibble: Int,
        strategy: EncodingStrategy,
        noise: NoisePattern
    ) throws -> TransmissionResult {
        // 1. Encode
        let encoded = try TransmissionEncoder.encode(nibble: nibble, strategy: strategy)
        // 2. Apply noise
        let received = try NoiseChannel.apply(noise: noise, to: encoded)
        // 3. Decode — the decoder sees ONLY the received packet; the original
        //    nibble is never passed into any decoding path.
        let outcome = decode(packet: received, strategy: strategy)

        // 4. Ground-truth evaluation. Only the simulator (which knows the
        //    original nibble) may compare; the receiver report is evidence a
        //    real receiver could have produced on its own.
        let status: RecoveryStatus
        let explanation: String
        if outcome.nibble == nibble {
            status = .success
            explanation = "\(outcome.report.evidence) Simulator: original nibble \(nibble) recovered."
        } else {
            status = .failure(reason: "Decoded nibble \(outcome.nibble) differs from original \(nibble). Receiver-side evidence: \(outcome.report.evidence) The corruption exceeded what \(strategy) can detect or correct.")
            explanation = "\(outcome.report.evidence) Simulator: decoded nibble \(outcome.nibble) does not match the original \(nibble) — corruption beyond \(strategy)'s correction ability."
        }

        return TransmissionResult(
            strategy: strategy,
            originalNibble: nibble,
            encodedPacket: encoded,
            receivedPacket: received,
            injectedErrorPositions: noise.positions,
            decodedNibble: outcome.nibble,
            recoveryStatus: status,
            explanation: explanation,
            receiverReport: outcome.report
        )
    }

    // MARK: - Private decoders
    // Each decoder takes only the received packet and returns the decoded
    // nibble plus a receiver-side report. None of them receive or infer the
    // original nibble.

    private static func decode(
        packet: TransmissionPacket,
        strategy: EncodingStrategy
    ) -> (nibble: Int, report: ReceiverReport) {
        switch strategy {
        case .raw:
            return decodeRaw(packet: packet)
        case .repetition3:
            return decodeRepetition3(packet: packet)
        case .hamming74:
            return decodeHamming74(packet: packet)
        }
    }

    private static func decodeRaw(packet: TransmissionPacket) -> (nibble: Int, report: ReceiverReport) {
        // Reassemble LSB-first
        let nibble = packet.bits.enumerated().reduce(0) { acc, pair in acc | (pair.element << pair.offset) }
        let report = ReceiverReport(
            confidence: .assumed,
            evidence: "Raw: no redundancy; received bits accepted as-is (integrity cannot be verified)."
        )
        return (nibble, report)
    }

    private static func decodeRepetition3(packet: TransmissionPacket) -> (nibble: Int, report: ReceiverReport) {
        // Majority vote per triplet, LSB first
        var resultBits: [Int] = []
        var anomalies: [Int] = [] // 1-indexed triplet numbers
        for i in 0..<4 {
            let triplet = Array(packet.bits[(i * 3)..<(i * 3 + 3)])
            if !triplet.allSatisfy({ $0 == triplet[0] }) {
                anomalies.append(i + 1)
            }
            let ones = triplet.reduce(0, +)
            resultBits.append(ones >= 2 ? 1 : 0)
        }
        let nibble = resultBits.enumerated().reduce(0) { acc, pair in acc | (pair.element << pair.offset) }
        let report: ReceiverReport
        if anomalies.isEmpty {
            report = ReceiverReport(
                confidence: .verified,
                evidence: "Repetition-3: all four triplets are unanimous; no corruption detected."
            )
        } else {
            report = ReceiverReport(
                confidence: .corrected(anomalies: anomalies),
                evidence: "Repetition-3: disagreement in triplet(s) \(anomalies); resolved by majority vote."
            )
        }
        return (nibble, report)
    }

    private static func decodeHamming74(packet: TransmissionPacket) -> (nibble: Int, report: ReceiverReport) {
        // Reuse existing Hamming74Codec — syndrome-based detection and
        // single-bit correction live in the codec, not here.
        let syndrome = Hamming74Codec.computeSyndrome(codeword: packet.bits)
        if syndrome.errorPosition == 0 {
            // Syndrome zero: the received bits form a valid codeword.
            // (An even-count multi-bit error can alias a valid codeword and is
            // undetectable by the receiver — only the simulator can catch it.)
            let nibble = Hamming74Codec.decode(codeword: packet.bits).nibble
            let report = ReceiverReport(
                confidence: .verified,
                evidence: "Hamming(7,4): syndrome is zero; received bits form a valid codeword."
            )
            return (nibble, report)
        } else {
            // Single-bit correction: flip the position the syndrome names.
            let position = syndrome.errorPosition
            var corrected = packet.bits
            corrected[position - 1] ^= 1
            let nibble = Hamming74Codec.decode(codeword: corrected).nibble
            let report = ReceiverReport(
                confidence: .corrected(anomalies: [position]),
                evidence: "Hamming(7,4): single-bit anomaly at position \(position) corrected; codeword now satisfies all parity checks."
            )
            return (nibble, report)
        }
    }
}
