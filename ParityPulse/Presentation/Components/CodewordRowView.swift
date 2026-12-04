// Presentation/Components/CodewordRowView.swift

import SwiftUI

/// Displays a labeled 7-bit codeword row (before/after comparison on result screen).
struct CodewordRowView: View {

    let label: String
    let bits: [Int]
    let highlightedPositions: Set<Int>   // 1-indexed positions to highlight

    init(label: String, bits: [Int], highlightedPositions: Set<Int> = []) {
        self.label = label
        self.bits = bits
        self.highlightedPositions = highlightedPositions
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 80, alignment: .trailing)

            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { index in
                    let position = index + 1
                    let isHighlighted = highlightedPositions.contains(position)
                    Text("\(bits[index])")
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .frame(width: 24, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(isHighlighted ? Color.orange.opacity(0.3) : Color(.systemGray6))
                        )
                        .accessibilityLabel("Position \(position): \(bits[index])")
                }
            }
        }
    }
}

#Preview {
    VStack(spacing: 8) {
        CodewordRowView(label: "Received:", bits: [1,1,1,1,0,0,1], highlightedPositions: [3])
        CodewordRowView(label: "Corrected:", bits: [1,1,0,1,0,0,1])
    }
    .padding()
}
