// Presentation/ScreenA_SignalReceived.swift

import SwiftUI

/// Screen A — Signal Received
/// Shows the narrative context and a "Repair message" button.
struct ScreenA_SignalReceived: View {

    let scenario: PuzzleScenario
    let onRepair: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Transmission icon
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
                .padding(.bottom, 24)
                .accessibilityHidden(true)

            Text(scenario.title)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            // Sender / receiver
            HStack(spacing: 4) {
                Label(scenario.senderName, systemImage: "satellite")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Label(scenario.receiverName, systemImage: "building.2")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 8)
            .padding(.horizontal)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("From \(scenario.senderName) to \(scenario.receiverName)")

            // Context
            Text(scenario.contextString)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.top, 24)
                .padding(.horizontal, 32)

            // Codeword count hint
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text("\(scenario.challenges.filter(\.isCorrupted).count) of \(scenario.challenges.count) blocks have errors")
                    .font(.subheadline)
            }
            .padding(.top, 20)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(scenario.challenges.filter(\.isCorrupted).count) of \(scenario.challenges.count) blocks have errors")

            Spacer()
            Spacer()

            Button(action: onRepair) {
                Text("Repair message")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 32)
            .padding(.bottom, 32)
            .accessibilityLabel("Repair message")
            .accessibilityHint("Begin repairing the corrupted transmission")
        }
    }
}

#Preview {
    ScreenA_SignalReceived(scenario: ScenarioCatalog.mainScenario, onRepair: {})
}
