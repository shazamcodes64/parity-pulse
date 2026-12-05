// Presentation/ScreenD_MessageRestored.swift

import SwiftUI

/// Screen D — Message Restored (FR-07, FR-08)
struct ScreenD_MessageRestored: View {

    let session: GameSession
    let onReplay: () -> Void

    @EnvironmentObject private var audio: AudioCueService

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {

                // Success icon
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(.green)
                    .padding(.top, 32)
                    .accessibilityHidden(true)

                // Decoded message (FR-07)
                VStack(spacing: 8) {
                    Text("Message Restored")
                        .font(.largeTitle.bold())
                    Text("The decoded message is:")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(session.decodedMessage)
                        .font(.system(size: 64, weight: .bold, design: .monospaced))
                        .foregroundStyle(.primary)
                        .accessibilityLabel("Decoded message: \(session.decodedMessage)")
                }

                // Explanation
                Text("The parity checks identified the position that changed.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)

                // Before/after for each challenge
                VStack(alignment: .leading, spacing: 16) {
                    Text("What was corrected")
                        .font(.headline)
                        .padding(.horizontal)

                    ForEach(session.scenario.challenges) { challenge in
                        let state = session.challengeStates[challenge.id]
                        let transmitted = challenge.transmittedCodeword
                        let corrected = state.correctedCodeword

                        // Find positions that differ
                        let diffPositions: Set<Int> = Set(
                            (0..<7).compactMap { i in
                                transmitted[i] != corrected[i] ? i + 1 : nil
                            }
                        )

                        VStack(alignment: .leading, spacing: 6) {
                            Text(challenge.nibbleDescription)
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                                .padding(.leading, 8)
                                .textCase(.uppercase)
                            CodewordRowView(
                                label: "Received:",
                                bits: transmitted,
                                highlightedPositions: diffPositions
                            )
                            CodewordRowView(
                                label: "Corrected:",
                                bits: corrected,
                                highlightedPositions: diffPositions
                            )
                            if challenge.isCorrupted == false {
                                Text("✓ No errors — no correction needed")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.leading, 8)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 8)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                    }
                }

                // Sound toggle (accessibility)
                Toggle(isOn: $audio.soundEnabled) {
                    Label("Sound effects", systemImage: audio.soundEnabled ? "speaker.wave.2" : "speaker.slash")
                }
                .padding(.horizontal, 32)
                .accessibilityLabel("Sound effects \(audio.soundEnabled ? "on" : "off")")

                // Replay button (FR-08)
                Button(action: {
                    onReplay()
                    session.restart()
                }) {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Play again")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
                .accessibilityLabel("Play again")
                .accessibilityHint("Restart the puzzle from the beginning")
            }
        }
        .onAppear {
            audio.play(.success)
        }
    }
}

#Preview {
    ScreenD_MessageRestored(session: GameSession(), onReplay: {})
        .environmentObject(AudioCueService.shared)
}
