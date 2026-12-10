import SwiftUI

// ───────────────────────────────
// 재생 속도 조절
// ───────────────────────────────
struct SpeedControlView: View {
    @ObservedObject var pm: AudioPlayerManager
    let speeds: [Float] = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("재생 속도", systemImage: "gauge.medium")
                .font(.headline)
            
            // 소수점 불필요한 0 제거 ex) 1.00x → 1x, 1.50x → 1.5x
            Text("\(formatRate(pm.playbackRate))x")
                .font(.title2.bold())
                .foregroundColor(.blue)
            
            Slider(
                value: Binding(
                    get: { Double(pm.playbackRate) },
                    set: { pm.setRate(Float($0)) }
                ),
                in: 0.5...2.0,
                step: 0.25
            )
            
            HStack(spacing: 8) {
                ForEach(speeds, id: \.self) { speed in
                    Button(formatRate(speed) + "x") {
                        pm.setRate(speed)
                    }
                    .font(.caption.bold())
                    .padding(.vertical, 6)
                    .padding(.horizontal, 8)
                    .background(pm.playbackRate == speed
                                ? Color.blue
                                : Color.gray.opacity(0.2))
                    .foregroundColor(pm.playbackRate == speed
                                     ? .white : .primary)
                    .cornerRadius(8)
                }
            }
        }
        .padding(.horizontal)
    }
    
    // 0.50 → "0.5", 1.00 → "1", 1.50 → "1.5"
    func formatRate(_ rate: Float) -> String {
        let d = Double(rate)
        return d.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(d))
            : String(format: "%g", d)
    }
}

// ───────────────────────────────
// 구간 반복 (A-B 방식)
// ───────────────────────────────
struct LoopControlView: View {
    @ObservedObject var pm: AudioPlayerManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("구간 반복", systemImage: "repeat")
                .font(.headline)
            
            // A / B 버튼
            HStack(spacing: 16) {
                
                // A 지점 버튼
                Button(action: {
                    pm.loopStart = pm.currentTime
                }) {
                    VStack(spacing: 4) {
                        Text("A")
                            .font(.title2.bold())
                        Text(pm.loopStart > 0
                             ? pm.formatTime(pm.loopStart)
                             : "시작점")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(pm.loopStart > 0 ? Color.green : Color.gray.opacity(0.2))
                    .foregroundColor(pm.loopStart > 0 ? .white : .primary)
                    .cornerRadius(12)
                }
                
                Text("▶")
                    .foregroundColor(.secondary)
                
                // B 지점 버튼
                Button(action: {
                    pm.loopEnd = pm.currentTime
                }) {
                    VStack(spacing: 4) {
                        Text("B")
                            .font(.title2.bold())
                        Text(pm.loopEnd < pm.duration && pm.loopEnd > 0
                             ? pm.formatTime(pm.loopEnd)
                             : "끝점")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(pm.loopEnd < pm.duration && pm.loopEnd > 0
                                ? Color.red : Color.gray.opacity(0.2))
                    .foregroundColor(pm.loopEnd < pm.duration && pm.loopEnd > 0
                                     ? .white : .primary)
                    .cornerRadius(12)
                }
            }
            
            // 초기화 버튼
            Button(action: {
                pm.loopStart = 0
                pm.loopEnd = pm.duration
                pm.isLooping = false
            }) {
                Label("초기화", systemImage: "arrow.counterclockwise")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // 반복 ON/OFF
            Toggle(isOn: $pm.isLooping) {
                Label(pm.isLooping ? "구간 반복 켜짐 🔁" : "구간 반복 꺼짐",
                      systemImage: "repeat.1")
            }
            .tint(.blue)
            .disabled(pm.loopStart == 0 && pm.loopEnd == pm.duration)
        }
        .padding()
        .background(Color.gray.opacity(0.08))
        .cornerRadius(14)
        .padding(.horizontal)
    }
}
