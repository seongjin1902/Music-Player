import SwiftUI
import UniformTypeIdentifiers

@main
struct PlayerRootApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
    }
}

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            // ─── 콘텐츠 영역 ───
            Group {
                if selectedTab == 0 {
                    LocalPlayerView()
                } else {
                    YoutubeControlView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            // ─── 탭 바 직접 구현 ───
            HStack {
                Spacer()
                Button(action: { selectedTab = 0 }) {
                    VStack(spacing: 4) {
                        Image(systemName: "music.note")
                            .font(.system(size: 22))
                        Text("내 음악")
                            .font(.caption2)
                    }
                    .foregroundColor(selectedTab == 0 ? .blue : .gray)
                }
                Spacer()
                Button(action: { selectedTab = 1 }) {
                    VStack(spacing: 4) {
                        Image(systemName: "play.rectangle")
                            .font(.system(size: 22))
                        Text("유튜브")
                            .font(.caption2)
                    }
                    .foregroundColor(selectedTab == 1 ? .blue : .gray)
                }
                Spacer()
            }
            .padding(.vertical, 8)
            .background(Color(.systemBackground))
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

struct LocalPlayerView: View {
    @StateObject var pm = AudioPlayerManager()
    @State private var showFilePicker = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    Button(action: { showFilePicker = true }) {
                        Label("음악 파일 불러오기", systemImage: "folder.fill")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)

                    Text(pm.fileName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .padding(.horizontal)

                    VStack(spacing: 4) {
                        Slider(
                            value: Binding(
                                get: { pm.currentTime },
                                set: { pm.seek(to: $0) }
                            ),
                            in: 0...max(pm.duration, 1)
                        )
                        HStack {
                            Text(pm.formatTime(pm.currentTime))
                            Spacer()
                            Text(pm.formatTime(pm.duration))
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)

                    Button(action: { pm.togglePlay() }) {
                        Image(systemName: pm.isPlaying
                              ? "pause.circle.fill"
                              : "play.circle.fill")
                            .font(.system(size: 72))
                            .foregroundColor(.blue)
                    }

                    Divider()
                    SpeedControlView(pm: pm)
                    Divider()
                    LoopControlView(pm: pm)

                    Spacer(minLength: 40)
                }
                .padding(.top)
            }
            .navigationTitle("🎵 내 음악")
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                if url.startAccessingSecurityScopedResource() {
                    pm.loadAudio(url: url)
                    url.stopAccessingSecurityScopedResource()
                }
            }
        }
    }
}
