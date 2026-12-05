// Presentation/ScreenB_GuidedParityCheck.swift

import SwiftUI

/// Screen B — Guided Parity Check (FR-02)
/// Walks the player through a single-bit error example with progressive
/// parity-check revelation before they tackle the real puzzle.
struct ScreenB_GuidedParityCheck: View {

    let onUnderstood: () -> Void

    @State private var revealStep: Int = 0

    // Example codeword for the tutorial:
    // Data nibble 0x5 = 0101 → d1=1,d2=0,d3=1,d4=0
    // p1 = 1^0^0 = 1; p2 = 1^1^0 = 0; p4 = 0^1^0 = 1
    // Clean: [1,0,1,1,0,1,0] — corrupt bit 6 (index 5):
    private let exampleClean:     [Int] = [1,0,1,1,0,1,0]
    private let exampleCorrupted: [Int] = [1,0,1,1,0,0,0]

    private var exampleChecks: [ParityCheckResult] {
        Hamming74Codec.parityChecks(codeword: exampleCorrupted)
    }

    private var exampleSyndrome: Syndrome {
        Hamming74Codec.computeSyndrome(codeword: exampleCorrupted)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {

                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("How parity checks work")
                        .font(.largeTitle.bold())
                    Text("A quick example before you repair the signal.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top)

                // Example codeword
                VStack(alignment: .leading, spacing: 8) {
                    Text("Here's a 7-bit codeword with one flipped bit:")
                        .font(.subheadline)
                    BitBoardView(bits: exampleCorrupted, selectedIndex: nil, isInteractive: false, onSelect: { _ in })
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel("Example codeword: \(exampleCorrupted.map(String.init).joined(separator: " "))")
                }

                Divider()

                // Progressive check reveals
                if revealStep >= 1 {
                    checkExplanation(
                        check: exampleChecks[0],
                        step: 1,
                        explanation: "P1 covers bit positions 1, 3, 5, 7. Their XOR should be 0."
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if revealStep >= 2 {
                    checkExplanation(
                        check: exampleChecks[1],
                        step: 2,
                        explanation: "P2 covers positions 2, 3, 6, 7. XOR ≠ 0 means an error here."
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if revealStep >= 3 {
                    checkExplanation(
                        check: exampleChecks[2],
                        step: 3,
                        explanation: "P4 covers positions 4, 5, 6, 7. XOR ≠ 0 means an error here too."
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if revealStep >= 3 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Finding the error position")
                            .font(.headline)
                        let pos = exampleSyndrome.errorPosition
                        Text("Syndrome = s1 + 2×s2 + 4×s4 = \(exampleSyndrome.s1) + \(2 * exampleSyndrome.s2) + \(4 * exampleSyndrome.s4) = **\(pos)**")
                            .font(.body)
                        Text("Bit at position \(pos) is the culprit. Flip it to correct the codeword.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .transition(.opacity)
                }

                // Action buttons
                if revealStep < 3 {
                    Button(action: { withAnimation { revealStep += 1 } }) {
                        Text(revealStep == 0 ? "Show first check" : "Show next check")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Show parity check \(revealStep + 1) of 3")
                } else {
                    Button(action: onUnderstood) {
                        Text("I understand — let me fix the signal")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("I understand, proceed to repair")
                    .accessibilityHint("Proceed to the repair desk")
                    .transition(.opacity)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
    }

    @ViewBuilder
    private func checkExplanation(check: ParityCheckResult, step: Int, explanation: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Check \(step) of 3")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(explanation)
                .font(.subheadline)
            ParityCheckGroupView(result: check, highlightBitIndex: nil)
        }
    }
}

#Preview {
    ScreenB_GuidedParityCheck(onUnderstood: {})
}
