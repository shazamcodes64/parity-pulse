// Session/GameSession.swift

import Foundation
import Combine

/// Central view-model driving the entire puzzle session.
final class GameSession: ObservableObject {

    // MARK: – Published state

    @Published private(set) var currentChallengeIndex: Int = 0
    @Published private(set) var workingBits: [Int] = []        // mutable copy player works on
    @Published private(set) var selectedBitIndex: Int? = nil   // 0-based index into workingBits
    @Published private(set) var lastFlipFeedback: FlipFeedback? = nil
    @Published private(set) var challengeStates: [ChallengeState] = []
    @Published private(set) var isBoardLocked: Bool = false

    // MARK: – Types

    enum FlipFeedback: Equatable {
        case correct
        case incorrect(failingChecks: [Int])   // checkIndex values still failing

        static func == (lhs: FlipFeedback, rhs: FlipFeedback) -> Bool {
            switch (lhs, rhs) {
            case (.correct, .correct):
                return true
            case (.incorrect(let a), .incorrect(let b)):
                return a == b
            default:
                return false
            }
        }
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

    /// Select a bit (0-based index). Ignored while board is locked.
    func selectBit(at index: Int) {
        guard !isBoardLocked else { return }
        guard index >= 0 && index < workingBits.count else { return }
        selectedBitIndex = index
        lastFlipFeedback = nil
    }

    /// Flip the currently selected bit and evaluate the result.
    /// Always generates a one-bit candidate from transmittedCodeword (no accumulation).
    func flipSelectedBit() {
        guard !isCurrentChallengeVerified else { return }
        guard !isBoardLocked else { return }
        guard let idx = selectedBitIndex else { return }

        // Build candidate from the original transmitted word — prevents multi-flip accumulation.
        var candidate = currentChallenge.transmittedCodeword
        candidate[idx] ^= 1
        workingBits = candidate

        if candidate == currentChallenge.originalCodeword {
            // Exact match: correct repair
            lastFlipFeedback = .correct
            challengeStates[currentChallengeIndex].isVerified = true
            challengeStates[currentChallengeIndex].correctedCodeword = candidate
            selectedBitIndex = nil
            isBoardLocked = true
        } else {
            // Wrong bit: show failing checks, lock board until player resets
            let failingChecks = Hamming74Codec.parityChecks(codeword: candidate)
                .filter { !$0.passes }
                .map { $0.checkIndex }
            lastFlipFeedback = .incorrect(failingChecks: failingChecks)
            selectedBitIndex = nil
            isBoardLocked = true
        }
    }

    /// Restore working bits to the transmitted codeword and re-enable the board.
    func resetCurrentAttempt() {
        workingBits = currentChallenge.transmittedCodeword
        selectedBitIndex = nil
        lastFlipFeedback = nil
        isBoardLocked = false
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
        isBoardLocked = false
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
        isBoardLocked = false
        // Pre-verify clean codewords — no player action required
        if !currentChallenge.isCorrupted {
            challengeStates[currentChallengeIndex].isVerified = true
            challengeStates[currentChallengeIndex].correctedCodeword = workingBits
        }
    }
}
