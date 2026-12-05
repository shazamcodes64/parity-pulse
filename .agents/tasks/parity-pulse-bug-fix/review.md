# Code Review — Parity Pulse Bug Fix

**Commit:** `8d7a503` — fix: GameSession exact match validation, board lock, resetCurrentAttempt, GameSessionTests  
**Files changed:** GameSession.swift, ScreenC_RepairDesk.swift, GameSessionTests.swift, project.pbxproj, ContentView.swift

---

## Evidence sources

| Source | Available |
|---|---|
| `git diff HEAD~1..HEAD` | ✓ Read in full |
| Commit message body / test run output | ✗ **Absent** — commit message is a single subject line with no recorded build or test results |
| README | References original 9 tests only; not updated for the 8 new tests |
| `.xcresult` bundles / log files | None found in repository |

The task instructions state: *"Read the coder's recorded build/test results in the commit message."* and *"Missing required verification blocks approval."* No test output was recorded anywhere in the commit or repository.

---

## Checklist findings

### 1. Exact-match validation (`flipSelectedBit`)

`GameSession.swift` lines 95–117. The candidate is built from `currentChallenge.transmittedCodeword` with one bit flipped, then compared with `currentChallenge.originalCodeword` using `==`. This replaces the old `syndrome.errorPosition == 0` check. **Correct.**

### 2. Two-wrong-flip accumulation blocked

Candidate is always constructed from `transmittedCodeword`, never from `workingBits`. After any flip (correct or incorrect) `isBoardLocked` is set to `true` and `selectedBitIndex` is set to `nil`. `selectBit(at:)` guards on `!isBoardLocked` before accepting a new selection. A second flip attempt without an intervening `resetCurrentAttempt()` cannot accumulate. **Correct.**

### 3. `isBoardLocked` set on both outcomes

Correct flip path (line 102): `isBoardLocked = true`. Incorrect flip path (line 111): `isBoardLocked = true`. **Both arms lock the board.** ✓

### 4. `resetCurrentAttempt()` restores state

Lines 118–122: restores `workingBits` to `transmittedCodeword`, clears `selectedBitIndex`, clears `lastFlipFeedback`, sets `isBoardLocked = false`. Does **not** clear `isVerified`, which is correct — the method is only reachable through the UI when `lastFlipFeedback == .incorrect` (see §7). The `flipSelectedBit` guard `!isCurrentChallengeVerified` prevents any mis-use of an unlocked board on an already-verified challenge. ✓

### 5. `selectedBitIndex` cleared on correct flip

Line 101: `selectedBitIndex = nil` in the correct branch. ✓  
Also cleared in the incorrect branch (line 109) and in `resetCurrentAttempt()`. ✓

### 6. `selectBit(at:)` guarded against locked/verified state

`GameSession.swift` line 85: `guard !isBoardLocked else { return }`. An additional UI-level guard appears in `ScreenC_RepairDesk.swift` line 44, which is redundant but harmless. `selectBit` does not guard on `isCurrentChallengeVerified`, but `isBoardLocked` is `true` after any flip on a verified challenge, so selection is blocked in practice. ✓

### 7. Reset button appears on incorrect attempts

`ScreenC_RepairDesk.swift` lines 150–163: the "Try again" button is in the `.incorrect` branch of the `feedbackView` switch. It does not appear on `.correct` or `nil`. Task requires "show a Reset button on incorrect attempts." ✓

### 8. Flip button disabled while locked

`ScreenC_RepairDesk.swift` line 79: `.disabled(session.selectedBitIndex == nil || session.isBoardLocked)`. ✓

### 9. All 8 required tests present

| Required test | Present in GameSessionTests.swift |
|---|---|
| Correct bit selected — challenge succeeds | `testCorrectBitSelectedChallengeSucceeds` ✓ |
| Wrong bit selected — challenge remains incomplete | `testWrongBitSelectedChallengeFails` ✓ |
| Wrong bit + reset — transmitted word restored | `testWrongBitFollowedByResetRestoresTransmitted` ✓ |
| Two wrong flips — cannot produce false success | `testTwoWrongFlipsCannotProduceFalseSuccess` ✓ |
| Post-repair lock — further edits disabled | `testCorrectlyRepairedChallengeDisablesFurtherFlips` ✓ |
| All four blocks → decoded message is "HI" | `testAllFourBlocksCompletedDecodedMessageIsHI` ✓ |
| Clean codeword auto-verified | `testCleanCodewordAutoVerified` ✓ |
| Scenario validation | `testScenarioValidation` ✓ |

Test assertions were verified against `ScenarioCatalog.swift` codewords manually:
- H-low: transmitted `[1,1,1,1,0,0,1]`, original `[1,1,0,1,0,0,1]`, error at index 2. ✓
- I-low: transmitted `[0,0,1,1,1,0,1]`, original `[0,0,1,1,0,0,1]`, error at index 4. ✓
- `testTwoWrongFlipsCannotProduceFalseSuccess` correctly verifies that flip at index 1 from `transmittedCodeword` produces `[1,0,1,1,0,0,1]`, which does not equal `originalCodeword`. ✓
- `testCleanCodewordAutoVerified` advances from challenge 0 without first verifying it; `advanceToNextChallenge()` has no isVerified guard (pre-existing behavior, out of scope). The clean-codeword assertion itself is correct. ✓

### 10. Missing build/test evidence — BLOCKER

The commit message contains no recorded test run output. The README was not updated and still documents only the original 9 Hamming74CodecTests. No `.xcresult`, log, or other test-output artifact was committed. The review instructions require recorded build/test evidence; its absence blocks approval.

---

## Summary

All logic changes are correct. The two-wrong-flip scenario is genuinely blocked. `isBoardLocked` fires on both outcomes. `resetCurrentAttempt()` restores the right state. The Reset button appears at the right time. All 8 required tests are present with accurate assertions. The sole blocker is the absence of any recorded build/test results — no test output appears in the commit message, README, or any committed file.

**Verdict: CHANGES_REQUESTED**
