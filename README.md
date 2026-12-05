# Parity Pulse

An iOS educational puzzle app that teaches Hamming(7,4) error correction through interactive bit-repair challenges.

## Project structure

```
ParityPulse/
├── ParityPulse.xcodeproj/
│   └── project.pbxproj
├── ParityPulse/
│   ├── ParityPulseApp.swift          # App entry point
│   ├── ContentView.swift             # Root navigation shell
│   ├── Resources/
│   │   └── Info.plist
│   ├── Domain/                       # Pure logic, no UI dependencies
│   │   ├── Hamming74Codec.swift      # Encode, decode, parity checks, syndrome
│   │   ├── Syndrome.swift            # Three-bit syndrome value type
│   │   ├── ParityCheckResult.swift   # Result of one parity-check group
│   │   └── MessageDecoder.swift      # Decodes codeword pairs into ASCII text
│   ├── Scenario/                     # Puzzle content and structure
│   │   ├── CodewordChallenge.swift   # One codeword puzzle (original vs transmitted)
│   │   ├── PuzzleScenario.swift      # Full scenario with narrative and challenges
│   │   └── ScenarioCatalog.swift     # Hardcoded main scenario ("HI" over satellite)
│   ├── Session/
│   │   └── GameSession.swift         # ObservableObject view-model for the session
│   ├── Audio/
│   │   └── AudioCueService.swift     # Sound feedback for correct/incorrect flips
│   └── Presentation/
│       ├── ScreenA_SignalReceived.swift    # Narrative intro + "Repair message" button
│       ├── ScreenB_GuidedParityCheck.swift # Parity-check visualisation per codeword
│       ├── ScreenC_RepairDesk.swift        # Bit-flip interaction
│       ├── ScreenD_MessageRestored.swift   # Decoded message reveal
│       └── Components/
│           ├── BitBoardView.swift          # Row of tappable bit cells
│           ├── CodewordRowView.swift       # Displays one codeword with positions
│           └── ParityCheckGroupView.swift  # Visual parity-check group indicator
└── ParityPulseTests/
    ├── Hamming74CodecTests.swift     # Unit tests for codec, syndrome, decoder, scenario
    └── GameSessionTests.swift        # Unit tests for session validation, board lock, reset
```

## How to build

No iPhone 16 simulator is included in Xcode on this machine. Use any available iPhone simulator:

```bash
xcodebuild \
  -scheme ParityPulse \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.4' \
  -project ParityPulse.xcodeproj \
  build
```

To list all available destinations:

```bash
xcodebuild \
  -scheme ParityPulse \
  -project ParityPulse.xcodeproj \
  -showdestinations
```

## How to run tests

```bash
xcodebuild \
  -scheme ParityPulse \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.4' \
  -project ParityPulse.xcodeproj \
  test
```

The test suite covers two files and 17 tests total.

**`Hamming74CodecTests`** (9 tests) — codec, syndrome, and decoder:

| Test | What it checks |
|---|---|
| `testAllNibblesRoundTrip` | Encoding then decoding all 16 nibbles returns the original value |
| `testCleanCodewordSyndrome` | A valid codeword produces syndrome (0, 0, 0) |
| `testDecodeCorrectsSingleBitErrors` | Flipping each of the 7 bit positions is detected and corrected |
| `testEvenParityOnCleanCodewords` | All three parity checks pass (xorResult == 0) for clean codewords |
| `testMessageDecoderRoundTrip` | Encoding "HI" into codewords and decoding recovers "HI" |
| `testParityChecksStructure` | Parity groups cover the right positions (1,3,5,7 / 2,3,6,7 / 4,5,6,7) |
| `testScenarioCodewordsAreValid` | The main scenario's original (uncorrupted) codewords are mathematically correct |
| `testSingleBitErrors` | Each codeword with one flipped bit yields `errorPosition` equal to the flipped position |
| `testSyndromeEquality` | `Syndrome` value-equality works as expected |

**`GameSessionTests`** (8 tests) — session validation, board lock, and reset:

| Test | What it checks |
|---|---|
| `testCorrectBitSelectedChallengeSucceeds` | Flipping the correct bit verifies the challenge and locks the board |
| `testWrongBitSelectedChallengeFails` | Flipping a wrong bit leaves challenge unverified and locks the board |
| `testWrongBitFollowedByResetRestoresTransmitted` | `resetCurrentAttempt()` restores working bits and unlocks the board |
| `testTwoWrongFlipsCannotProduceFalseSuccess` | Multi-flip accumulation is impossible; two wrong positions cannot produce a false pass |
| `testCorrectlyRepairedChallengeDisablesFurtherFlips` | Board stays locked after a correct repair; further selects and flips are no-ops |
| `testAllFourBlocksCompletedDecodedMessageIsHI` | Repairing both corrupted codewords in the scenario decodes to exactly "HI" |
| `testCleanCodewordAutoVerified` | A clean codeword is auto-verified on load without locking the board |
| `testScenarioValidation` | Every corrupted challenge differs from its original by exactly one bit; clean challenges are identical |

All 17 tests pass.

## Architecture overview

The app is organised into four layers. Each layer depends only on layers below it.

```
Presentation   ← SwiftUI views, components, screens
Session        ← GameSession (ObservableObject), state machine for the puzzle
Scenario       ← Content: CodewordChallenge, PuzzleScenario, ScenarioCatalog
Domain         ← Pure logic: Hamming74Codec, Syndrome, ParityCheckResult, MessageDecoder
```

### Domain

Stateless enums and structs with no imports beyond the Swift standard library. `Hamming74Codec` encodes nibbles into 7-bit codewords and decodes them back, computing the syndrome along the way. `MessageDecoder` pairs up codewords (low nibble, high nibble) and assembles the ASCII string.

### Scenario

Plain value types that describe puzzle content. `CodewordChallenge` holds both the original (clean) and transmitted (possibly corrupted) codeword. `ScenarioCatalog` provides the single hardcoded puzzle: the message "HI" sent from satellite ARIA-7.

### Session

`GameSession` is the single `ObservableObject`. It owns a `PuzzleScenario`, tracks the player's working copy of the current codeword, processes bit flips, and assembles the decoded message once all challenges are verified. It drives the UI entirely through `@Published` properties.

### Presentation

Four full-screen SwiftUI views, one per stage of the puzzle, plus three shared components. Navigation flows linearly: A → B → C (repeated per codeword) → D.

## Hamming(7,4) algorithm as implemented

### Bit layout

Positions are 1-indexed. The 7-element array index `i` holds position `i + 1`.

| Position | 1  | 2  | 3  | 4  | 5  | 6  | 7  |
|---|---|---|---|---|---|---|---|
| Role     | P1 | P2 | D1 | P4 | D2 | D3 | D4 |

`D1`–`D4` are the four data bits of the nibble (D1 = LSB, D4 = MSB). `P1`, `P2`, `P4` are even-parity bits.

### Parity groups

Each parity bit covers itself plus three data positions:

| Parity bit | Covers positions |
|---|---|
| P1 (pos 1) | 1, 3, 5, 7 |
| P2 (pos 2) | 2, 3, 6, 7 |
| P4 (pos 4) | 4, 5, 6, 7 |

Even parity means the XOR of all covered bits equals 0.

### Encoding

Given nibble bits d1–d4:

```
p1 = d1 ^ d2 ^ d4
p2 = d1 ^ d3 ^ d4
p4 = d2 ^ d3 ^ d4
codeword = [p1, p2, d1, p4, d2, d3, d4]
```

### Decoding and error correction

Three syndrome bits are computed:

```
s1 = codeword[0] ^ codeword[2] ^ codeword[4] ^ codeword[6]  (positions 1,3,5,7)
s2 = codeword[1] ^ codeword[2] ^ codeword[5] ^ codeword[6]  (positions 2,3,6,7)
s4 = codeword[3] ^ codeword[4] ^ codeword[5] ^ codeword[6]  (positions 4,5,6,7)
errorPosition = s1 + 2*s2 + 4*s4
```

`errorPosition == 0` means the codeword is clean. Any other value (1–7) is the 1-indexed position of the single flipped bit. Flipping that bit corrects the codeword. The nibble is then read back from positions 3, 5, 6, 7 (data bits D1–D4).

Hamming(7,4) detects and corrects any single-bit error. It cannot correct double-bit errors.

### Example — encoding 'H' (low nibble 0x8 = 1000)

```
d1=0, d2=0, d3=0, d4=1
p1 = 0^0^1 = 1
p2 = 0^0^1 = 1
p4 = 0^0^1 = 1
clean codeword = [1, 1, 0, 1, 0, 0, 1]
```

Flipping position 3 (index 2) gives `[1, 1, 1, 1, 0, 0, 1]`.  
Syndrome: s1 = 1^1^0^1 = 1, s2 = 1^1^0^1 = 1, s4 = 1^0^0^1 = 0 → errorPosition = 1 + 2 + 0 = 3. Correct.
