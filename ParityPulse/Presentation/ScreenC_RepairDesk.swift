// Presentation/ScreenC_RepairDesk.swift

import SwiftUI

/// Screen C — Repair Desk
/// FR-03: 7-bit codeword board
/// FR-04: Parity check display
/// FR-05: Single-bit repair
/// FR-06: Correctness feedback
struct ScreenC_RepairDesk: View {

    @ObservedObject var session: GameSession
    let onChallengeComplete: () -> Void

    @EnvironmentObject private var audio: AudioCueService

    private var challenge: CodewordChallenge { session.currentChallenge }
    private var checks: [ParityCheckResult] { session.currentParityChecks }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {

                // Challenge header
                VStack(spacing: 4) {
                    Text("Block \(session.currentChallengeIndex + 1) of \(session.scenario.challenges.count)")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(challenge.nibbleDescription)
                        .font(.headline)
                }
                .padding(.top)

                // Bit board (FR-03)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Received codeword — select a bit to flip")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    BitBoardView(
                        bits: session.workingBits,
                        selectedIndex: session.selectedBitIndex,
                        isLocked: session.isBoardLocked,
                        onSelect: { idx in
                            guard !session.isBoardLocked else { return }
                            audio.play(.flip)
                            session.selectBit(at: idx)
                        }
                    )
                    .frame(maxWidth: .infinity)
                }

                // Parity checks (FR-04)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Parity checks")
                        .font(.subheadline.bold())
                    ForEach(checks, id: \.checkIndex) { check in
                        ParityCheckGroupView(
                            result: check,
                            highlightBitIndex: session.selectedBitIndex
                        )
                    }
                }

                // Flip button (FR-05)
                Button(action: {
                    session.flipSelectedBit()
                    switch session.lastFlipFeedback {
                    case .correct:  audio.play(.success)
                    case .incorrect: audio.play(.error)
                    case nil: break
                    }
                }) {
                    HStack {
                        Image(systemName: "arrow.left.arrow.right")
                        Text("Flip selected bit")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                }
                .buttonStyle(.borderedProminent)
                .disabled(session.selectedBitIndex == nil || session.isBoardLocked)
                .accessibilityLabel("Flip selected bit")
                .accessibilityHint(session.selectedBitIndex != nil
                    ? "Flip bit at position \((session.selectedBitIndex ?? 0) + 1)"
                    : "")

                // Feedback (FR-06)
                feedbackView

                Spacer(minLength: 32)
            }
            .padding(.horizontal)
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    audio.soundEnabled.toggle()
                } label: {
                    Image(systemName: audio.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                }
                .accessibilityLabel(audio.soundEnabled ? "Sound on" : "Sound off")
                .accessibilityHint("Toggle sound effects")
            }
        }
    }

    @ViewBuilder
    private var feedbackView: some View {
        switch session.lastFlipFeedback {
        case .correct:
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                        .font(.title2)
                    Text("All parity checks pass!")
                        .font(.headline)
                        .foregroundStyle(.green)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Correct! All parity checks pass.")

                if session.allChallengesVerified {
                    Button(action: onChallengeComplete) {
                        Text("Reveal decoded message")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .accessibilityLabel("Reveal decoded message")
                } else if session.isCurrentChallengeVerified {
                    Button(action: {
                        session.advanceToNextChallenge()
                    }) {
                        Text("Next block →")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Next block")
                }
            }
            .padding()
            .background(Color.green.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))

        case .incorrect(let failingChecks):
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "xmark.octagon.fill")
                        .foregroundStyle(.red)
                        .font(.title2)
                    Text("Still not right")
                        .font(.headline)
                        .foregroundStyle(.red)
                }
                let checkNames = failingChecks.map { "P\($0)" }.joined(separator: ", ")
                Text("Checks \(checkNames) still fail. The syndrome points to a different bit. Try again.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button(action: {
                    session.resetCurrentAttempt()
                }) {
                    Text("Try again")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .accessibilityLabel("Try again")
            }
            .padding()
            .background(Color.red.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Incorrect. Parity checks \(failingChecks.map { "P\($0)" }.joined(separator: ", ")) still fail. Try a different bit.")

        case nil:
            // If the codeword was already clean (no corruption), show a pass automatically
            if challenge.isCorrupted == false {
                cleanCodewordView
            } else {
                EmptyView()
            }
        }
    }

    private var cleanCodewordView: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundStyle(.green)
                    .font(.title2)
                Text("No errors detected")
                    .font(.headline)
                    .foregroundStyle(.green)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("No errors detected in this block.")

            Text("All parity checks pass on the received codeword. No repair needed.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if session.allChallengesVerified {
                Button(action: onChallengeComplete) {
                    Text("Reveal decoded message")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            } else {
                Button(action: {
                    session.advanceToNextChallenge()
                }) {
                    Text("Next block →")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    ScreenC_RepairDesk(session: GameSession(), onChallengeComplete: {})
        .environmentObject(AudioCueService.shared)
}
