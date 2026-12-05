// Audio/AudioCueService.swift

import AVFoundation

/// Plays subtle system-sound cues for game events.
/// Sound is off by default; the player can toggle it on the result screen.
final class AudioCueService: ObservableObject {

    @Published var soundEnabled: Bool = UserDefaults.standard.bool(forKey: "soundEnabled") {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled") }
    }

    static let shared = AudioCueService()
    private init() {}

    enum Cue {
        case flip
        case success
        case error
    }

    func play(_ cue: Cue) {
        guard soundEnabled else { return }
        let systemSoundId: SystemSoundID
        switch cue {
        case .flip:    systemSoundId = 1104   // keyboard click
        case .success: systemSoundId = 1057   // payment success
        case .error:   systemSoundId = 1073   // low error tone
        }
        AudioServicesPlaySystemSound(systemSoundId)
    }
}
