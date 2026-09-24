import AudioToolbox

enum ClockSound {
    static func click() {
        AudioServicesPlaySystemSound(1104)
    }
}
