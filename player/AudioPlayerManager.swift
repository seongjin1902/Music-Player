import AVFoundation
import Combine

class AudioPlayerManager: ObservableObject {
    var player: AVAudioPlayer?

    @Published var isPlaying = false
    @Published var duration: Double = 0
    @Published var fileName: String = "파일을 선택해주세요"
    @Published var currentTime: Double = 0
    @Published var playbackRate: Float = 1.0
    @Published var loopStart: Double = 0
    @Published var loopEnd: Double = 0
    @Published var isLooping: Bool = false

    private var timer: Timer?
    private var savedBookmark: Data?

    init() {
        let defaults = UserDefaults.standard
        let rate = defaults.float(forKey: "playbackRate")
        _playbackRate = Published(initialValue: rate == 0 ? 1.0 : rate)
        _loopStart    = Published(initialValue: defaults.double(forKey: "loopStart"))
        _loopEnd      = Published(initialValue: defaults.double(forKey: "loopEnd"))
        _isLooping    = Published(initialValue: defaults.bool(forKey: "isLooping"))
        _currentTime  = Published(initialValue: defaults.double(forKey: "currentTime"))
        _fileName     = Published(initialValue: defaults.string(forKey: "fileName") ?? "파일을 선택해주세요")
        savedBookmark = defaults.data(forKey: "fileBookmark")
        restoreFileFromBookmark()
    }

    private func save() {
        let defaults = UserDefaults.standard
        defaults.set(playbackRate, forKey: "playbackRate")
        defaults.set(loopStart,    forKey: "loopStart")
        defaults.set(loopEnd,      forKey: "loopEnd")
        defaults.set(isLooping,    forKey: "isLooping")
        defaults.set(currentTime,  forKey: "currentTime")
        defaults.set(fileName,     forKey: "fileName")
    }

    func loadAudio(url: URL) {
        do {
            #if os(iOS)
            let bookmark = try url.bookmarkData(
                options: .minimalBookmark,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(bookmark, forKey: "fileBookmark")
            savedBookmark = bookmark
            #endif
            try setupPlayer(url: url)
            currentTime = 0
            loopStart   = 0
            loopEnd     = duration
            fileName    = url.lastPathComponent
            save()
        } catch {
            print("로드 실패: \(error)")
        }
    }

    private func restoreFileFromBookmark() {
        #if os(iOS)
        guard let bookmark = savedBookmark else { return }
        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmark,
                options: .withoutUI,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            _ = url.startAccessingSecurityScopedResource()
            try setupPlayer(url: url)
            let savedTime = UserDefaults.standard.double(forKey: "currentTime")
            player?.currentTime = savedTime
            currentTime = savedTime
            let savedEnd = UserDefaults.standard.double(forKey: "loopEnd")
            loopEnd = savedEnd > 0 ? savedEnd : duration
        } catch {
            print("파일 복원 실패: \(error)")
        }
        #endif
    }

    private func setupPlayer(url: URL) throws {
        #if os(iOS)
        try AVAudioSession.sharedInstance().setCategory(.playback)
        try AVAudioSession.sharedInstance().setActive(true)
        #endif
        player = try AVAudioPlayer(contentsOf: url)
        player?.prepareToPlay()
        player?.enableRate = true
        player?.rate = playbackRate
        duration = player?.duration ?? 0
    }

    func togglePlay() {
        guard let player = player else { return }
        if isPlaying {
            player.pause()
            timer?.invalidate()
        } else {
            player.rate = playbackRate
            player.play()
            startTimer()
        }
        isPlaying.toggle()
    }

    func setRate(_ rate: Float) {
        playbackRate = rate
        player?.rate = rate
        save()
    }

    func seek(to time: Double) {
        player?.currentTime = time
        currentTime = time
        save()
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            guard let player = self.player else { return }
            self.currentTime = player.currentTime
            if self.isLooping && player.currentTime >= self.loopEnd {
                player.currentTime = self.loopStart
            }
            if !player.isPlaying && self.isPlaying {
                self.isPlaying = false
            }
            if Int(self.currentTime * 20) % 100 == 0 {
                self.save()
            }
        }
    }

    func formatTime(_ time: Double) -> String {
        let mins = Int(time) / 60
        let secs = Int(time) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
