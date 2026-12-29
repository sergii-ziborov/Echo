import AVFoundation
import UIKit

@MainActor
final class WinterSound {
    static let shared = WinterSound()
    enum Cue: String, CaseIterable { case tick, midnight, gift, windup, powder, landing, glint, plane, local }
    private var voices: [Cue:[AVAudioPlayer]] = [:]
    private var melody: AVAudioPlayer?
    private var track = ""
    private var enabled = false
    private var clock = false
    private var haptics = false
    private var active = false
    private var volume: Float = 0
    private var music = false
    private var city = 1
    private var home = true

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        for cue in Cue.allCases {
            let name = cue == .local ? "midnight" : cue.rawValue
            guard let url=Bundle.main.url(forResource:name,withExtension:"wav") else {continue}
            voices[cue]=(0..<(cue == .gift ? 2 : 1)).compactMap { _ in
                guard let player=try? AVAudioPlayer(contentsOf:url) else {return nil}
                player.enableRate = true
                player.prepareToPlay()
                return player
            }
        }
        let center=NotificationCenter.default
        center.addObserver(self, selector:#selector(interruption(_:)), name:AVAudioSession.interruptionNotification, object:nil)
        center.addObserver(self, selector:#selector(route(_:)), name:AVAudioSession.routeChangeNotification, object:nil)
    }
    @objc private func interruption(_ note:Notification) {
        if (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)==AVAudioSession.InterruptionType.began.rawValue {
            melody?.pause()
        } else if active && music { melody?.play() }
    }
    @objc private func route(_ note:Notification) {
        if (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)==AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
            melody?.pause()
            silence()
        }
    }
    func configure(book:FlightBook,home:Bool,active:Bool) {
        self.home=home
        self.active=active
        enabled=book.sound
        clock=book.ticking && home
        music=book.music
        haptics=book.haptics
        volume=Float(book.volume)
        if !enabled || !active { silence() }
        if !clock { voices[.tick]?.first?.stop() }
        updateMusic()
    }
    func enter(_ city:City) {
        self.city=city.number
        updateMusic()
    }
    private func silence() { for player in voices.values.joined() { player.stop() } }
    private func updateMusic() {
        guard active && music else { melody?.pause(); return }
        let name = !home && [3,4,5,8,11,12,18,19,20,21,22,23,24,27,29,30].contains(city) ? "Harbour" : "Solstice"
        if track != name, let url=Bundle.main.url(forResource:name,withExtension:"m4a") {
            melody=try? AVAudioPlayer(contentsOf:url)
            melody?.numberOfLoops = -1
            track=name
        }
        melody?.volume=volume*0.32
        if melody?.isPlaying == false { melody?.play() }
    }
    func play(_ cue:Cue, pan:Float=0, rate:Float=1) {
        guard active else { return }
        if haptics {
            switch cue {
            case .gift: UIImpactFeedbackGenerator(style:.light).impactOccurred(intensity:0.58)
            case .landing: UIImpactFeedbackGenerator(style:.soft).impactOccurred()
            case .windup: UISelectionFeedbackGenerator().selectionChanged()
            default: break
            }
        }
        guard (cue == .tick ? clock : enabled), let pool=voices[cue],
              let player=pool.first(where:{!$0.isPlaying}) ?? pool.first else {return}
        player.currentTime=0
        player.pan=pan
        player.rate=cue == .local ? 0.72+Float(city%11)*0.044 : rate
        player.volume=volume*(cue == .tick ? 0.14 : cue == .plane ? 0.26 : 0.7)
        player.play()
    }
}
