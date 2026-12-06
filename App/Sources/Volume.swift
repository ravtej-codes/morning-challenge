import AVFoundation
import MediaPlayer
import UIKit

/// Raises the phone's regular (media) volume to a floor when the app opens, so the
/// deadline bells are audible. Never lowers it. iOS has no public setter for the system
/// volume, so this drives the slider inside an off-screen MPVolumeView.
@MainActor
enum Volume {
    static let floor: Float = 0.35

    private static var volumeView: MPVolumeView?

    static func ensureMinimum() {
        let session = AVAudioSession.sharedInstance()
        // outputVolume is only reliable once the session is active. Use the ambient category
        // so this doesn't stop the user's music; skip it while the bells own the session.
        if !Chime.isPlaying {
            try? session.setCategory(.ambient, mode: .default)
            try? session.setActive(true)
        }
        guard session.outputVolume < floor - 0.01 else { return }

        let view = attachedVolumeView()
        // the slider needs a moment after being added to a window before it accepts values
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            guard let slider = view?.subviews.compactMap({ $0 as? UISlider }).first else { return }
            guard AVAudioSession.sharedInstance().outputVolume < floor - 0.01 else { return }
            slider.setValue(floor, animated: false)
            slider.sendActions(for: .valueChanged)
            slider.sendActions(for: .touchUpInside)
        }
    }

    private static func attachedVolumeView() -> MPVolumeView? {
        if let v = volumeView, v.window != nil { return v }
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
        guard let window else { return nil }
        let v = MPVolumeView(frame: CGRect(x: -1000, y: -1000, width: 100, height: 40))
        v.alpha = 0.01
        v.isUserInteractionEnabled = false
        window.addSubview(v)
        volumeView = v
        return v
    }
}
