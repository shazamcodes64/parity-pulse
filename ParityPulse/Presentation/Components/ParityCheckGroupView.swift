// Presentation/Components/ParityCheckGroupView.swift

import SwiftUI

/// Displays a single parity-check group result.
/// Satisfies FR-04 (never color-only) and FR-09 (explicit status labels).
struct ParityCheckGroupView: View {

    let result: ParityCheckResult
    let highlightBitIndex: Int?   // 0-based selected bit index, for highlighting covered positions

    var body: some View {
        HStack(spacing: 12) {
            // Status icon + text (never color-only)
            HStack(spacing: 6) {
                Image(systemName: result.passes ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(result.passes ? Color.green : Color.red)
                Text(result.passes ? "PASS" : "FAIL")
                    .font(.caption.bold())
                    .foregroundStyle(result.passes ? Color.green : Color.red)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("P\(result.checkIndex) check: \(result.passes ? "pass" : "fail")")

            // Check label
            Text("P\(result.checkIndex)")
                .font(.subheadline.bold())
                .frame(width: 28)

            // Covered positions
            HStack(spacing: 4) {
                Text("covers:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(result.coveredPositions, id: \.self) { pos in
                    let isHighlighted = highlightBitIndex != nil && (highlightBitIndex! + 1) == pos
                    Text("\(pos)")
                        .font(.system(.caption, design: .monospaced).bold())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(isHighlighted ? Color.accentColor.opacity(0.3) : Color(.systemGray5))
                        )
                }
            }

            Spacer()

            // XOR result
            Text("XOR=\(result.xorResult)")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(result.passes
                      ? Color.green.opacity(0.08)
                      : Color.red.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(result.passes ? Color.green.opacity(0.3) : Color.red.opacity(0.3), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }

    private var accessibilityDescription: String {
        let posStr = result.coveredPositions.map { "position \($0)" }.joined(separator: ", ")
        return "Parity check P\(result.checkIndex) covers \(posStr). XOR equals \(result.xorResult). Status: \(result.passes ? "pass" : "fail")."
    }
}

#Preview {
    VStack(spacing: 8) {
        ParityCheckGroupView(
            result: ParityCheckResult(checkIndex: 1, coveredPositions: [1,3,5,7], xorResult: 0),
            highlightBitIndex: nil
        )
        ParityCheckGroupView(
            result: ParityCheckResult(checkIndex: 2, coveredPositions: [2,3,6,7], xorResult: 1),
            highlightBitIndex: 2
        )
        ParityCheckGroupView(
            result: ParityCheckResult(checkIndex: 4, coveredPositions: [4,5,6,7], xorResult: 1),
            highlightBitIndex: nil
        )
    }
    .padding()
}
