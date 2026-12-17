import AVFoundation
import SwiftUI
import UIKit

@main
struct LotusPlayerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var library = PlaylistStore()
    @StateObject private var history = HistoryStore()
    @StateObject private var engine = PlayerEngine()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(history)
                .environmentObject(engine)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // 后台音频 / AirPlay / 蓝牙播放（Info.plist 需 UIBackgroundModes: audio）
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback, mode: .moviePlayback, options: [.allowAirPlay, .allowBluetooth]
            )
        } catch {
            assertionFailure("AVAudioSession 配置失败: \(error.localizedDescription)")
        }
        return true
    }

    /// 允许横屏，配合系统 AVPlayerViewController 的全屏播放。
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        .all
    }
}
