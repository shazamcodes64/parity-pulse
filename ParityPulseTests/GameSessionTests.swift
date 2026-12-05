// ParityPulseTests/GameSessionTests.swift

import XCTest
@testable import ParityPulse

final class GameSessionTests: XCTestCase {

    // Convenience: a fresh session always starts at index 0 (H-low challenge).
    private func makeSession() -> GameSession {
        GameSession(scenario: ScenarioCatalog.mainScenario)
    }

    // MARK: – testCorrectBitSelectedChallengeSucceeds

    /// H-low: transmitted [1,1,1,1,0,0,1], original [1,1,0,1,0,0,1]. Bit at index 2 is the error.
    func testCorrectBitSelectedChallengeSucceeds() {
        let session = makeSession()
        // Confirm we're on H-low
        XCTAssertEqual(session.currentChallengeIndex, 0)

        session.selectBit(at: 2)
        session.flipSelectedBit()

        XCTAssertTrue(session.isCurrentChallengeVerified, "challenge should be verified after correct flip")
        if case .correct = session.lastFlipFeedback! {
            // pass
        } else {
            XCTFail("lastFlipFeedback should be .correct, got \(String(describing: session.lastFlipFeedback))")
        }
        XCTAssertNil(session.selectedBitIndex, "selectedBitIndex should be nil after correct flip")
        XCTAssertTrue(session.isBoardLocked, "board should be locked after correct flip")
    }

    // MARK: – testWrongBitSelectedChallengeFails

    /// Flip index 0 (a parity bit, not the error position) → should fail.
    func testWrongBitSelectedChallengeFails() {
        let session = makeSession()

        session.selectBit(at: 0)
        session.flipSelectedBit()

        XCTAssertFalse(session.isCurrentChallengeVerified, "challenge should not be verified after wrong flip")
        if case .incorrect = session.lastFlipFeedback! {
            // pass
        } else {
            XCTFail("lastFlipFeedback should be .incorrect, got \(String(describing: session.lastFlipFeedback))")
        }
        XCTAssertTrue(session.isBoardLocked, "board should be locked after incorrect flip")
    }

    // MARK: – testWrongBitFollowedByResetRestoresTransmitted

    func testWrongBitFollowedByResetRestoresTransmitted() {
        let session = makeSession()

        session.selectBit(at: 0)
        session.flipSelectedBit()
        // board is now locked with an incorrect attempt

        session.resetCurrentAttempt()

        XCTAssertEqual(session.workingBits, session.currentChallenge.transmittedCodeword,
                       "workingBits should equal transmittedCodeword after reset")
        XCTAssertNil(session.selectedBitIndex, "selectedBitIndex should be nil after reset")
        XCTAssertNil(session.lastFlipFeedback, "lastFlipFeedback should be nil after reset")
        XCTAssertFalse(session.isBoardLocked, "board should be unlocked after reset")
    }

    // MARK: – testTwoWrongFlipsCannotProduceFalseSuccess

    /// Confirm multi-flip accumulation cannot happen and two wrong positions do not produce false success.
    func testTwoWrongFlipsCannotProduceFalseSuccess() {
        let session = makeSession()

        // First wrong flip at index 0
        session.selectBit(at: 0)
        session.flipSelectedBit()
        XCTAssertFalse(session.isCurrentChallengeVerified, "first wrong flip must not verify challenge")

        // Board is locked — attempt to select another bit; it must be ignored
        session.selectBit(at: 1)
        XCTAssertNil(session.selectedBitIndex,
                     "selectBit should be ignored while board is locked; selectedBitIndex must remain nil")

        // Reset and try second wrong flip at index 1
        session.resetCurrentAttempt()
        session.selectBit(at: 1)
        session.flipSelectedBit()
        XCTAssertFalse(session.isCurrentChallengeVerified,
                       "second wrong flip must not verify challenge either")
    }

    // MARK: – testCorrectlyRepairedChallengeDisablesFurtherFlips

    func testCorrectlyRepairedChallengeDisablesFurtherFlips() {
        let session = makeSession()

        session.selectBit(at: 2)
        session.flipSelectedBit()
        XCTAssertTrue(session.isCurrentChallengeVerified)

        // Try to select another bit — should be ignored because board is locked
        session.selectBit(at: 0)
        XCTAssertNil(session.selectedBitIndex,
                     "selectBit should be ignored after correct flip; selectedBitIndex must remain nil")

        // Try to flip again — should be a no-op
        let verifiedBefore = session.isCurrentChallengeVerified
        session.flipSelectedBit()
        XCTAssertEqual(session.isCurrentChallengeVerified, verifiedBefore,
                       "isCurrentChallengeVerified must remain true")
        XCTAssertTrue(session.isBoardLocked, "isBoardLocked must remain true")
    }

    // MARK: – testAllFourBlocksCompletedDecodedMessageIsHI

    func testAllFourBlocksCompletedDecodedMessageIsHI() {
        let session = makeSession()

        // Index 0: H-low, corrupted — flip index 2
        XCTAssertEqual(session.currentChallengeIndex, 0)
        session.selectBit(at: 2)
        session.flipSelectedBit()
        XCTAssertTrue(session.isCurrentChallengeVerified)
        session.advanceToNextChallenge()

        // Index 1: H-high, clean — auto-verified
        XCTAssertEqual(session.currentChallengeIndex, 1)
        XCTAssertTrue(session.isCurrentChallengeVerified,
                      "clean codeword should be auto-verified")
        session.advanceToNextChallenge()

        // Index 2: I-low, corrupted — flip index 4
        XCTAssertEqual(session.currentChallengeIndex, 2)
        session.selectBit(at: 4)
        session.flipSelectedBit()
        XCTAssertTrue(session.isCurrentChallengeVerified)
        session.advanceToNextChallenge()

        // Index 3: I-high, clean — auto-verified
        XCTAssertEqual(session.currentChallengeIndex, 3)
        XCTAssertTrue(session.isCurrentChallengeVerified,
                      "clean codeword should be auto-verified")

        XCTAssertTrue(session.allChallengesVerified, "all challenges should be verified")
        XCTAssertEqual(session.decodedMessage, "HI", "decoded message should be HI")
    }

    // MARK: – testCleanCodewordAutoVerified

    func testCleanCodewordAutoVerified() {
        let session = makeSession()
        // Advance to index 1 (H-high, clean)
        session.advanceToNextChallenge()
        XCTAssertEqual(session.currentChallengeIndex, 1)
        XCTAssertTrue(session.isCurrentChallengeVerified,
                      "clean codeword should be auto-verified")
        XCTAssertFalse(session.isBoardLocked,
                       "clean codeword should not lock the board")
    }

    // MARK: – testScenarioValidation

    func testScenarioValidation() {
        let challenges = ScenarioCatalog.mainScenario.challenges
        for challenge in challenges {
            if challenge.isCorrupted {
                let diffs = zip(challenge.originalCodeword, challenge.transmittedCodeword)
                    .filter { $0.0 != $0.1 }
                    .count
                XCTAssertEqual(diffs, 1,
                               "corrupted challenge \(challenge.id) must differ in exactly 1 position, got \(diffs)")
            } else {
                XCTAssertEqual(challenge.originalCodeword, challenge.transmittedCodeword,
                               "clean challenge \(challenge.id) must have identical original and transmitted codewords")
            }
        }
    }

    // MARK: – testAdvanceAtLastChallengeBoundary

    /// Advancing past the last challenge must not push the index out of bounds.
    func testAdvanceAtLastChallengeBoundary() {
        let session = makeSession()

        // Walk to the last challenge (index 3)
        while session.currentChallengeIndex < session.scenario.challenges.count - 1 {
            session.advanceToNextChallenge()
        }
        XCTAssertEqual(session.currentChallengeIndex, 3)

        // One more advance must be a no-op
        session.advanceToNextChallenge()
        XCTAssertEqual(session.currentChallengeIndex, 3,
                       "index must not go out of bounds at the last challenge")
        XCTAssertLessThan(session.currentChallengeIndex, session.scenario.challenges.count)
        _ = session.currentChallenge // must not crash
    }

    // MARK: – testRestartFromMidSession

    /// restart() from the middle of a session must fully reset state.
    func testRestartFromMidSession() {
        let session = makeSession()

        // Complete challenge 0 (H-low, corrupted) and advance to challenge 1
        session.selectBit(at: 2)
        session.flipSelectedBit()
        XCTAssertTrue(session.isCurrentChallengeVerified)
        session.advanceToNextChallenge()
        XCTAssertEqual(session.currentChallengeIndex, 1)

        session.restart()

        XCTAssertEqual(session.currentChallengeIndex, 0,
                      "restart must reset currentChallengeIndex to 0")
        XCTAssertFalse(session.allChallengesVerified,
                       "restart must clear all challenge verification")
        XCTAssertEqual(session.workingBits,
                       session.scenario.challenges[0].transmittedCodeword,
                       "workingBits must equal the first challenge's transmitted codeword after restart")
    }

    // MARK: – testSelectBitOutOfBoundsIsIgnored

    /// Out-of-bounds bit selection must be ignored without crashing.
    func testSelectBitOutOfBoundsIsIgnored() {
        let session = makeSession()

        session.selectBit(at: 7)
        XCTAssertNil(session.selectedBitIndex,
                     "selectBit(at: 7) must be ignored; selectedBitIndex should remain nil")

        session.selectBit(at: -1)
        XCTAssertNil(session.selectedBitIndex,
                     "selectBit(at: -1) must be ignored; selectedBitIndex should remain nil")
    }
}
