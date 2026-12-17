import SwiftUI

/// 自定义播放控制层：播放/暂停、进度、音量、全屏、倍速、清晰度、视频源切换。
struct PlayerControlsView: View {
    @ObservedObject var engine: PlayerEngine
    let source: VideoSource
    let selectedVariantID: UUID?
    let onClose: () -> Void
    let onFullscreen: () -> Void
    let onSelectVariant: (QualityVariant?) -> Void
    let onSelectSource: () -> Void

    @State private var scrubTime: Double = 0
    @State private var isScrubbing = false

    private let speeds: [Double] = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Spacer(minLength: 0)
            centerStatus
            Spacer(minLength: 0)
            bottomPanel
        }
        .foregroundStyle(.white)
        .background(
            LinearGradient(colors: [.black.opacity(0.65), .clear, .clear, .black.opacity(0.85)],
                           startPoint: .top, endPoint: .bottom)
            .allowsHitTesting(false)
        )
    }

    // MARK: 顶部
    private var topBar: some View {
        HStack(alignment: .center, spacing: 12) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.14), in: Circle())
            }
            .accessibilityLabel(NSLocalizedString("player.close", comment: ""))

            VStack(alignment: .leading, spacing: 2) {
                Text(source.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                if source.isLive {
                    Label(NSLocalizedString("player.live", comment: ""), systemImage: "dot.radiowaves.left.and.right")
                        .font(.caption2)
                        .foregroundStyle(.red)
                } else if let variant = source.variants.first(where: { $0.id == selectedVariantID }) {
                    Text(variant.label).font(.caption2).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button(action: onFullscreen) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.14), in: Circle())
            }
            .accessibilityLabel(NSLocalizedString("player.fullscreen", comment: ""))
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    // MARK: 中间状态
    @ViewBuilder
    private var centerStatus: some View {
        if engine.status == .failed, let error = engine.error {
            ErrorStateView(error: error, onRetry: engine.retry)
        } else if engine.status == .loading {
            LoadingOverlay()
        } else if engine.isStalled {
            LoadingOverlay(compact: true,
                           text: NSLocalizedString("player.buffering", comment: ""))
        } else if !engine.isPlaying {
            Button {
                engine.togglePlayPause()
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 30))
                    .frame(width: 68, height: 68)
                    .background(.white.opacity(0.18), in: Circle())
            }
            .accessibilityLabel(NSLocalizedString("player.play", comment: ""))
        }
    }

    // MARK: 底部
    private var bottomPanel: some View {
        VStack(spacing: 12) {
            // 进度
            HStack(spacing: 10) {
                Text((isScrubbing ? scrubTime : engine.currentTime).playbackTimeString)
                    .font(.caption.monospacedDigit())
                    .accessibilityHidden(true)
                Slider(value: $scrubTime, in: 0...max(engine.duration, 1), onEditingChanged: { editing in
                    isScrubbing = editing
                    if !editing { engine.seek(to: scrubTime) }
                })
                .tint(.white)
                .disabled(!engine.isSeekable)
                .accessibilityLabel(NSLocalizedString("player.progress", comment: ""))
                .accessibilityValue("\((isScrubbing ? scrubTime : engine.currentTime).playbackTimeString)")
                Text(engine.isSeekable ? engine.duration.playbackTimeString
                                       : NSLocalizedString("player.live", comment: ""))
                    .font(.caption.monospacedDigit())
                    .accessibilityHidden(true)
            }

            // 音量（系统音量）+ 隔空播放
            HStack(spacing: 10) {
                Button {
                    engine.isMuted.toggle()
                } label: {
                    Image(systemName: engine.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel(NSLocalizedString("player.volume", comment: ""))
                .accessibilityValue(engine.isMuted ? "0" : "1")
                SystemVolumeView(showsRouteButton: false, tint: .white)
                    .frame(height: 34)
                    .accessibilityLabel(NSLocalizedString("player.volume", comment: ""))
                SystemVolumeView(showsRouteButton: true, tint: .white)
                    .frame(width: 40, height: 34)
                    .accessibilityLabel(NSLocalizedString("player.airplay", comment: ""))
            }

            // 主键 + 菜单
            HStack(spacing: 18) {
                Button { engine.skip(seconds: -10) } label: {
                    Image(systemName: "gobackward.10").font(.title3)
                }
                .disabled(!engine.isSeekable)
                .accessibilityLabel(NSLocalizedString("player.backward", comment: ""))

                Button { engine.togglePlayPause() } label: {
                    Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2).frame(width: 44, height: 44)
                }
                .accessibilityLabel(engine.isPlaying
                                    ? NSLocalizedString("player.pause", comment: "")
                                    : NSLocalizedString("player.play", comment: ""))

                Button { engine.skip(seconds: 10) } label: {
                    Image(systemName: "goforward.10").font(.title3)
                }
                .disabled(!engine.isSeekable)
                .accessibilityLabel(NSLocalizedString("player.forward", comment: ""))

                Spacer()

                speedMenu
                qualityMenu
                Button(action: onSelectSource) {
                    Image(systemName: "list.bullet.rectangle").font(.title3)
                }
                .accessibilityLabel(NSLocalizedString("player.sources", comment: ""))
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 24)
        .padding(.top, 8)
        .onChange(of: engine.currentTime) { newValue in
            if !isScrubbing { scrubTime = newValue }
        }
        .onChange(of: engine.duration) { _ in
            if !isScrubbing { scrubTime = engine.currentTime }
        }
    }

    private var speedMenu: some View {
        Menu {
            ForEach(speeds, id: \.self) { value in
                Button {
                    engine.setRate(Float(value))
                } label: {
                    if abs(Double(engine.rate) - value) < 0.01 {
                        Label(String(format: "%g×", value), systemImage: "checkmark")
                    } else {
                        Text(String(format: "%g×", value))
                    }
                }
            }
        } label: {
            Text(String(format: "%g×", engine.rate)).font(.subheadline.monospacedDigit())
        }
        .disabled(source.isLive)
        .accessibilityLabel(NSLocalizedString("player.speed", comment: ""))
    }

    private var qualityMenu: some View {
        Menu {
            Button {
                onSelectVariant(nil)
            } label: {
                if selectedVariantID == nil {
                    Label(NSLocalizedString("player.quality.auto", comment: ""), systemImage: "checkmark")
                } else {
                    Text(NSLocalizedString("player.quality.auto", comment: ""))
                }
            }
            ForEach(source.variants) { variant in
                Button {
                    onSelectVariant(variant)
                } label: {
                    if selectedVariantID == variant.id {
                        Label(variant.label, systemImage: "checkmark")
                    } else {
                        Text(variant.label)
                    }
                }
            }
        } label: {
            Image(systemName: "slider.horizontal.3").font(.title3)
        }
        .disabled(source.variants.isEmpty)
        .accessibilityLabel(NSLocalizedString("player.quality", comment: ""))
    }
}
