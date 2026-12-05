// xcode: set sdk=iOS

// ContentView.swift — Root navigation controller

import SwiftUI

enum AppScreen {
    case signalReceived
    case guidedCheck
    case repairDesk
    case messageRestored
}

struct ContentView: View {

    @StateObject private var session = GameSession()
    @StateObject private var audio   = AudioCueService.shared
    @State private var screen: AppScreen = .signalReceived

    var body: some View {
        NavigationStack {
            Group {
                switch screen {
                case .signalReceived:
                    ScreenA_SignalReceived(
                        scenario: session.scenario,
                        onRepair: { screen = .guidedCheck }
                    )

                case .guidedCheck:
                    ScreenB_GuidedParityCheck(
                        onUnderstood: { screen = .repairDesk }
                    )

                case .repairDesk:
                    ScreenC_RepairDesk(
                        session: session,
                        onChallengeComplete: { screen = .messageRestored }
                    )
                    .environmentObject(audio)

                case .messageRestored:
                    ScreenD_MessageRestored(
                        session: session,
                        onReplay: { screen = .signalReceived }
                    )
                    .environmentObject(audio)
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if screen == .repairDesk {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: { screen = .signalReceived }) {
                            Image(systemName: "xmark")
                        }
                        .accessibilityLabel("Exit puzzle")
                    }
                }
            }
        }
        .environmentObject(audio)
    }

    private var navigationTitle: String {
        switch screen {
        case .signalReceived:  return "Parity Pulse"
        case .guidedCheck:     return "How it works"
        case .repairDesk:      return "Repair Desk"
        case .messageRestored: return "Message Restored"
        }
    }
}

#Preview {
    ContentView()
}
