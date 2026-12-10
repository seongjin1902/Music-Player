import SwiftUI
import WebKit

struct YoutubeControlView: View {
    @StateObject var controller = YoutubePlayerController()
    @State private var videoURL: String = ""
    @State private var loadedURL: String = ""
    @State private var isLoaded: Bool = false
    @State private var speed: Double = 1.0
    @State private var loopStart: Double = 0
    @State private var loopEnd: Double = 0
    @State private var isLooping: Bool = false
    @State private var loopTimer: Timer?
    let speeds: [Double] = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                HStack {
                    TextField("유튜브 URL 붙여넣기", text: $videoURL)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button("로드") {
                        let url = convertToMobileURL(videoURL)
                        loadedURL = url
                        isLoaded = true
                        UserDefaults.standard.set(videoURL, forKey: "yt_videoURL")
                        UserDefaults.standard.set(url, forKey: "yt_loadedURL")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(videoURL.isEmpty)
                }
                .padding(.horizontal)

                if isLoaded && !loadedURL.isEmpty {
                    YoutubePlayerView(urlString: loadedURL, controller: controller)
                        .frame(height: 230)
                        .cornerRadius(12)
                        .padding(.horizontal)

                    ScrollView {
                        VStack(spacing: 16) {

                            // ─── 재생 속도 ───
                            VStack(alignment: .leading, spacing: 8) {
                                Label("재생 속도: \(formatRate(speed))x", systemImage: "gauge.medium")
                                    .font(.headline)
                                    .padding(.horizontal)
                                HStack(spacing: 8) {
                                    ForEach(speeds, id: \.self) { s in
                                        Button(formatRate(s) + "x") {
                                            speed = s
                                            controller.setSpeed(s)
                                            UserDefaults.standard.set(s, forKey: "yt_speed")
                                        }
                                        .font(.caption.bold())
                                        .padding(.vertical, 6)
                                        .padding(.horizontal, 8)
                                        .background(speed == s ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(speed == s ? .white : .primary)
                                        .cornerRadius(8)
                                    }
                                }
                                .padding(.horizontal)
                            }

                            Divider()

                            // ─── 구간 반복 ───
                            VStack(alignment: .leading, spacing: 12) {
                                Label("구간 반복", systemImage: "repeat")
                                    .font(.headline)
                                    .padding(.horizontal)

                                HStack(spacing: 16) {
                                    // ✅ A 버튼 - 다시 누르면 초기화
                                    Button(action: {
                                        if loopStart > 0 {
                                            // 이미 설정된 경우 초기화
                                            loopStart = 0
                                            UserDefaults.standard.set(0.0, forKey: "yt_loopStart")
                                        } else {
                                            controller.getCurrentTime { time in
                                                DispatchQueue.main.async {
                                                    loopStart = time
                                                    UserDefaults.standard.set(time, forKey: "yt_loopStart")
                                                }
                                            }
                                        }
                                    }) {
                                        VStack(spacing: 4) {
                                            Text("A").font(.title2.bold())
                                            Text(loopStart > 0 ? formatTime(loopStart) : "시작점")
                                                .font(.caption)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(loopStart > 0 ? Color.green : Color.gray.opacity(0.2))
                                        .foregroundColor(loopStart > 0 ? .white : .primary)
                                        .cornerRadius(12)
                                    }

                                    Text("▶").foregroundColor(.secondary)

                                    // ✅ B 버튼 - 다시 누르면 초기화
                                    Button(action: {
                                        if loopEnd > 0 {
                                            // 이미 설정된 경우 초기화
                                            loopEnd = 0
                                            UserDefaults.standard.set(0.0, forKey: "yt_loopEnd")
                                        } else {
                                            controller.getCurrentTime { time in
                                                DispatchQueue.main.async {
                                                    loopEnd = time
                                                    UserDefaults.standard.set(time, forKey: "yt_loopEnd")
                                                }
                                            }
                                        }
                                    }) {
                                        VStack(spacing: 4) {
                                            Text("B").font(.title2.bold())
                                            Text(loopEnd > 0 ? formatTime(loopEnd) : "끝점")
                                                .font(.caption)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(loopEnd > 0 ? Color.red : Color.gray.opacity(0.2))
                                        .foregroundColor(loopEnd > 0 ? .white : .primary)
                                        .cornerRadius(12)
                                    }
                                }
                                .padding(.horizontal)

                                HStack {
                                    Button(action: {
                                        loopStart = 0
                                        loopEnd = 0
                                        isLooping = false
                                        stopLoopTimer()
                                        UserDefaults.standard.set(0.0, forKey: "yt_loopStart")
                                        UserDefaults.standard.set(0.0, forKey: "yt_loopEnd")
                                        UserDefaults.standard.set(false, forKey: "yt_isLooping")
                                    }) {
                                        Label("초기화", systemImage: "arrow.counterclockwise")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Toggle(isOn: $isLooping) {
                                        Label(isLooping ? "구간 반복 켜짐 🔁" : "구간 반복 꺼짐",
                                              systemImage: "repeat.1")
                                            .font(.subheadline)
                                    }
                                    .tint(.blue)
                                    .onChange(of: isLooping) { _, newValue in
                                        newValue ? startLoopTimer() : stopLoopTimer()
                                        UserDefaults.standard.set(newValue, forKey: "yt_isLooping")
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                        .padding(.vertical)
                    }

                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "play.rectangle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.4))
                        Text("유튜브 URL을 붙여넣고\n로드 버튼을 눌러주세요")
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxHeight: .infinity)
                }

                Spacer()
            }
            .navigationTitle("🎬 유튜브 플레이어")
            .padding(.top)
            .onAppear {
                let defaults = UserDefaults.standard
                videoURL  = defaults.string(forKey: "yt_videoURL") ?? ""
                loadedURL = defaults.string(forKey: "yt_loadedURL") ?? ""
                speed     = defaults.double(forKey: "yt_speed") == 0
                            ? 1.0 : defaults.double(forKey: "yt_speed")
                loopStart = defaults.double(forKey: "yt_loopStart")
                loopEnd   = defaults.double(forKey: "yt_loopEnd")
                isLooping = defaults.bool(forKey: "yt_isLooping")
                if !loadedURL.isEmpty {
                    isLoaded = true
                    if isLooping { startLoopTimer() }
                }
            }
        }
    }

    func convertToMobileURL(_ url: String) -> String {
        var result = url.trimmingCharacters(in: .whitespaces)
        if result.contains("youtu.be/") {
            if let id = result.components(separatedBy: "youtu.be/").last?
                .components(separatedBy: "?").first {
                result = "https://m.youtube.com/watch?v=\(id)"
            }
        } else if result.contains("youtube.com") {
            result = result.replacingOccurrences(of: "www.youtube.com", with: "m.youtube.com")
        }
        return result
    }

    // ✅ 드래그바로 앞으로 가도 구간 반복 강제 적용
    func startLoopTimer() {
        loopTimer?.invalidate()
        loopTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in
            guard isLooping, loopStart > 0, loopEnd > loopStart else { return }
            controller.getCurrentTime { time in
                DispatchQueue.main.async {
                    // 구간 밖으로 나가면 무조건 A로 복귀
                    if time >= loopEnd || time < loopStart {
                        controller.seek(to: loopStart)
                    }
                }
            }
        }
    }

    func stopLoopTimer() {
        loopTimer?.invalidate()
        loopTimer = nil
    }

    func formatTime(_ t: Double) -> String {
        String(format: "%02d:%02d", Int(t) / 60, Int(t) % 60)
    }

    func formatRate(_ r: Double) -> String {
        r.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(r)) : String(format: "%g", r)
    }
}
