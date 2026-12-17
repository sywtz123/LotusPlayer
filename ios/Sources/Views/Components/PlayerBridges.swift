import AVFoundation
import AVKit
import MediaPlayer
import SwiftUI
import UIKit

/// 用 AVPlayerLayer 呈现画面，便于叠加自定义控制层。
struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerContainerView {
        let view = PlayerContainerView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = .resizeAspect
        view.backgroundColor = .black
        return view
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {
        if uiView.playerLayer.player !== player { uiView.playerLayer.player = player }
    }
}

final class PlayerContainerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

/// 系统音量滑块（MPVolumeView 是 iOS 上唯一可控制系统音量的公开控件）。
struct SystemVolumeView: UIViewRepresentable {
    var showsRouteButton = false
    var tint: UIColor = .white

    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.showsVolumeSlider = !showsRouteButton
        view.showsRouteButton = showsRouteButton
        view.tintColor = tint
        view.setContentHuggingPriority(.defaultHigh, for: .vertical)
        return view
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {
        uiView.showsRouteButton = showsRouteButton
        uiView.showsVolumeSlider = !showsRouteButton
        uiView.tintColor = tint
    }
}

/// 「全屏」：把同一个 AVPlayer 交给系统 AVPlayerViewController，播放不中断，
/// 同时获得系统原生全屏、画中画与隔空播放能力。
struct NativeFullscreenPlayer: UIViewControllerRepresentable {
    let player: AVPlayer
    let title: String?

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.videoGravity = .resizeAspect
        if let title { controller.title = title }
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if uiViewController.player !== player { uiViewController.player = player }
    }
}
