// Session/GameSession.swift

import Foundation
import Combine

/// Central view-model driving the entire puzzle session.
final class GameSession: ObservableObject {

    // MARK: – Published state

    @Published private(set) var currentChallengeIndex: Int = 0
    @Published private(set) var workingBits: [Int] = []        // mutable copy player works on
    @Published var selectedBitIndex: Int? = nil                // 0-based index into workingBits
    @Published private(set) var lastFlipFeedback: FlipFeedback? = nil
    @Published private(set) var challengeStates: [ChallengeState] = []

    // MARK: – Types

    enum FlipFeedback {
        case correct
        case incorrect(failingChecks: [Int])   // checkIndex values still failing
    }

    struct ChallengeState {
        let challengeId: Int
        var isVerified: Bool        // true once the codeword is in its correct form
        var correctedCodeword: [Int]
    }

    // MARK: – Read-only references

    let scenario: PuzzleScenario

    // MARK: – Init

    init(scenario: PuzzleScenario = ScenarioCatalog.mainScenario) {
        self.scenario = scenario
        self.challengeStates = scenario.challenges.map { challenge in
            ChallengeState(
                challengeId: challenge.id,
                isVerified: false,
                correctedCodeword: challenge.transmittedCodeword
            )
        }
        loadCurrentChallenge()
    }

    // MARK: – Computed properties

    var currentChallenge: CodewordChallenge {
        scenario.challenges[currentChallengeIndex]
    }

    var currentParityChecks: [ParityCheckResult] {
        Hamming74Codec.parityChecks(codeword: workingBits)
    }

    var allChallengesVerified: Bool {
        challengeStates.allSatisfy { $0.isVerified }
    }

    var isCurrentChallengeVerified: Bool {
        challengeStates[currentChallengeIndex].isVerified
    }

    var decodedMessage: String {
        let correctedCodewords = challengeStates.map { $0.correctedCodeword }
        let (message, _) = MessageDecoder.decode(codewords: correctedCodewords)
        return message
    }

    // MARK: – Actions

    /// Select a bit (0-based index). Clears previous feedback.
    func selectBit(at index: Int) {
        guard index >= 0 && index < workingBits.count else { return }
        selectedBitIndex = index
        lastFlipFeedback = nil
    }

    /// Flip the currently selected bit and evaluate the result.
    func flipSelectedBit() {
        guard let idx = selectedBitIndex else { return }
        workingBits[idx] ^= 1

        let syndrome = Hamming74Codec.computeSyndrome(codeword: workingBits)

        if syndrome.errorPosition == 0 {
            // Correct — codeword is now valid
            lastFlipFeedback = .correct
            challengeStates[currentChallengeIndex].isVerified = true
            challengeStates[currentChallengeIndex].correctedCodeword = workingBits
        } else {
            // Incorrect — show which checks still fail
            let failingChecks = currentParityChecks
                .filter { !$0.passes }
                .map { $0.checkIndex }
            lastFlipFeedback = .incorrect(failingChecks: failingChecks)
        }
    }

    /// Advance to the next challenge.
    func advanceToNextChallenge() {
        guard currentChallengeIndex + 1 < scenario.challenges.count else { return }
        currentChallengeIndex += 1
        loadCurrentChallenge()
    }

    /// Mark the current codeword as verified without flipping (for clean codewords).
    func markCleanCodewordVerified() {
        challengeStates[currentChallengeIndex].isVerified = true
        challengeStates[currentChallengeIndex].correctedCodeword = workingBits
    }

    /// Reset the entire session (for replay).
    func restart() {
        currentChallengeIndex = 0
        lastFlipFeedback = nil
        selectedBitIndex = nil
        challengeStates = scenario.challenges.map { challenge in
            ChallengeState(
                challengeId: challenge.id,
                isVerified: false,
                correctedCodeword: challenge.transmittedCodeword
            )
        }
        loadCurrentChallenge()
    }

    // MARK: – Private

    private func loadCurrentChallenge() {
        workingBits = currentChallenge.transmittedCodeword
        selectedBitIndex = nil
        lastFlipFeedback = nil
        // Pre-verify clean codewords — no player action required
        if !currentChallenge.isCorrupted {
            challengeStates[currentChallengeIndex].isVerified = true
            challengeStates[currentChallengeIndex].correctedCodeword = workingBits
        }
    }
}
