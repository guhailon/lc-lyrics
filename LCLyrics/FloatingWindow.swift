import SwiftUI
import UIKit

/// 应用内浮窗：独立 UIWindow，只在应用内有效。
/// 不是系统悬浮窗，不支持锁屏、后台、跨应用。
final class FloatingWindowManager: ObservableObject {

    @Published var isEnabled = false

    private var window: UIWindow?
    private weak var engine: PlaybackEngine?

    func setEnabled(_ enabled: Bool, engine: PlaybackEngine) {
        isEnabled = enabled
        if enabled {
            show(engine: engine)
        } else {
            hide()
        }
    }

    private func show(engine: PlaybackEngine) {
        self.engine = engine
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        else { return }

        if window == nil {
            let w = UIWindow(windowScene: scene)
            let width = min(scene.screen.bounds.width - 24, 500)
            // 0.3.0 药丸样式：胶囊高 60pt，圆角由 Capsule() 画满，比旧 76pt 矩形更矮、更不挡歌词列表。
            w.frame = CGRect(x: 12, y: 64, width: width, height: 60)
            w.windowLevel = UIWindow.Level(
                rawValue: UIWindow.Level.statusBar.rawValue + 1
            )
            w.backgroundColor = .clear
            let host = UIHostingController(
                rootView: FloatingLyricsView(engine: engine, manager: self)
            )
            host.view.backgroundColor = .clear
            w.rootViewController = host
            let pan = UIPanGestureRecognizer(
                target: self,
                action: #selector(dragged(_:))
            )
            w.addGestureRecognizer(pan)
            window = w
        }
        window?.isHidden = false
    }

    private func hide() {
        window?.isHidden = true
    }

    @objc private func dragged(_ gesture: UIPanGestureRecognizer) {
        guard let w = window else { return }
        let translation = gesture.translation(in: w)
        var frame = w.frame
        frame.origin.x += translation.x
        frame.origin.y += translation.y
        let screen = w.windowScene?.screen.bounds ?? UIScreen.main.bounds
        frame.origin.x = min(max(frame.origin.x, 0), screen.width - frame.width)
        frame.origin.y = min(max(frame.origin.y, 0), screen.height - frame.height)
        w.frame = frame
        gesture.setTranslation(.zero, in: w)
    }
}

/// 浮窗内容：巨魔药丸样式——深色胶囊，左端 ♪ 徽标，当前歌词行 + 歌名歌手。
/// 只借样式：内容层级与旧版相同（歌词行大字、歌名小字），不搬巨魔版的守护进程与注入。
struct FloatingLyricsView: View {
    @ObservedObject var engine: PlaybackEngine
    @ObservedObject var manager: FloatingWindowManager

    var body: some View {
        HStack(spacing: 10) {
            Text("♪")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Color.white.opacity(0.18))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(engine.hasTrack ? (engine.currentLyricText.isEmpty ? "♪" : engine.currentLyricText) : "未在播放")
                    .font(.headline)
                    .lineLimit(1)
                    .foregroundColor(.white)
                Text(engine.hasTrack ? "\(engine.title) — \(engine.artist)" : "LC歌词 · Apple Music 跟随")
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundColor(.white.opacity(0.75))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.78))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
    }
}
