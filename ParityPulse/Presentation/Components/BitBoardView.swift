// Presentation/Components/BitBoardView.swift

import SwiftUI

/// Displays a 7-bit codeword as individually selectable, numbered buttons.
/// Satisfies FR-03 and FR-09 (VoiceOver: "Bit N, value V").
struct BitBoardView: View {

    let bits: [Int]
    let selectedIndex: Int?
    var isLocked: Bool = false
    var isInteractive: Bool = true
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { index in
                BitButton(
                    position: index + 1,
                    value: bits[index],
                    isSelected: selectedIndex == index,
                    isLocked: isLocked,
                    onTap: { onSelect(index) }
                )
                .frame(width: 42)
                .accessibilityHidden(!isInteractive)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct BitButton: View {

    let position: Int
    let value: Int
    let isSelected: Bool
    let isLocked: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                Text("\(position)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text("\(value)")
                    .font(.system(.title3, design: .monospaced).weight(.bold))
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.accentColor : Color(.systemGray5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Bit \(position), value \(value)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(isLocked
            ? "Board is locked. Tap Try Again to reset."
            : "Double-tap to select this bit")
    }
}

#Preview {
    BitBoardView(
        bits: [1, 1, 0, 1, 0, 0, 1],
        selectedIndex: 2,
        onSelect: { _ in }
    )
    .padding()
}
