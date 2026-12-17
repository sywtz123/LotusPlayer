import AVFoundation
import Combine
import Foundation

/// AVPlayer 封装：对外只暴露可观察的 UI 状态，内部处理 KVO / 通知 / 时间观察者。
final class PlayerEngine: ObservableObject {

    enum Status { case idle, loading, ready, failed }

    let player = AVPlayer()

    @Published private(set) var status: Status = .idle
    @Published private(set) var isPlaying = false
    @Published private(set) var isStalled = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var isSeekable = false
    @Published private(set) var error: PlayerError?
    @Published var rate: Float = 1.0 {
        didSet { if isPlaying { player.rate = rate } }
    }
    @Published var isMuted = false {
        didSet { player.isMuted = isMuted }
    }

    private var currentSource: VideoSource?
    private var currentVariantURL: URL?
    private var shouldAutoPlay = true
    private var isSeeking = false
    private var pendingSeek: TimeInterval?

    private var timeObserver: Any?
    private var itemStatusObservation: NSKeyValueObservation?
    private var itemDurationObservation: NSKeyValueObservation?
    private var itemKeepUpObservation: NSKeyValueObservation?
    private var timeControlObservation: NSKeyValueObservation?
    private var notifications: [NSObjectProtocol] = []

    init() {
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        player.actionAtItemEnd = .pause
        observePlayer()
    }

    deinit {
        cleanupItem()
        if let token = timeObserver { player.removeTimeObserver(token) }
        timeControlObservation?.invalidate()
    }

    // MARK: - 加载 / 切换

    /// 加载视频源；variantURL 非空时表示用户切换了清晰度 / 备用线路。
    func load(_ source: VideoSource, variantURL: URL? = nil, autoPlay: Bool = true) {
        cleanupItem()
        currentSource = source
        currentVariantURL = variantURL
        shouldAutoPlay = autoPlay
        pendingSeek = nil
        error = nil
        status = .loading
        isStalled = false
        isPlaying = false
        currentTime = 0
        duration = 0
        isSeekable = false

        guard let url = variantURL ?? source.resolvedURL else {
            fail(.invalidURL)
            return
        }
        guard !url.isFileURL || FileManager.default.fileExists(atPath: url.path) else {
            fail(.sourceUnavailable)
            return
        }

        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        if source.isLive { item.preferredForwardBufferDuration = 2 }
        observe(item: item)
        player.replaceCurrentItem(with: item)
        player.isMuted = isMuted
    }

    func retry() {
        guard let source = currentSource else { return }
        load(source, variantURL: currentVariantURL, autoPlay: true)
    }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        cleanupItem()
        currentSource = nil
        currentVariantURL = nil
        status = .idle
        isPlaying = false
        error = nil
    }

    // MARK: - 播放控制

    func togglePlayPause() {
        guard status == .ready else {
            if status == .failed { retry() }
            return
        }
        if isPlaying { pause() } else { play() }
    }

    func play() {
        guard status == .ready else { return }
        if let item = player.currentItem, item.status == .readyToPlay,
           currentTime >= max(0, duration - 0.5), duration > 0 {
            seek(to: 0)
        }
        player.rate = currentSource?.isLive == true ? 1.0 : rate
        isPlaying = true
    }

    func pause() {
        player.pause()
        isPlaying = false
    }

    func setRate(_ value: Float) {
        guard currentSource?.isLive != true else { return }
        rate = value
        if isPlaying { player.rate = value }
    }

    /// 续播：等 item ready 后再 seek，避免早于资源就绪导致跳转失败。
    func play(from time: TimeInterval) {
        pendingSeek = time
        if status == .ready { applyPendingSeek() }
        play()
    }

    private func applyPendingSeek() {
        guard let time = pendingSeek else { return }
        pendingSeek = nil
        seek(to: time)
    }

    func skip(seconds: Double) {
        guard isSeekable else { return }
        seek(to: currentTime + seconds)
    }

    func seek(to time: TimeInterval) {
        guard status == .ready, isSeekable, duration > 0,
              let item = player.currentItem else { return }
        isSeeking = true
        let target = CMTime(seconds: min(max(time, 0), duration), preferredTimescale: 600)
        item.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] finished in
            DispatchQueue.main.async {
                self?.isSeeking = false
                if finished { self?.currentTime = CMTimeGetSeconds(target) }
            }
        }
    }

    // MARK: - 观察

    private func observePlayer() {
        timeControlObservation = player.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] player, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                switch player.timeControlStatus {
                case .playing:
                    self.isPlaying = true
                    self.isStalled = false
                    self.status = .ready
                case .paused:
                    self.isPlaying = false
                case .waitingToPlayAtSpecifiedRate:
                    self.isStalled = true
                @unknown default:
                    break
                }
            }
        }
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(value: 1, timescale: 2), queue: .main
        ) { [weak self] time in
            guard let self, !self.isSeeking else { return }
            let seconds = CMTimeGetSeconds(time)
            if seconds.isFinite, seconds >= 0 { self.currentTime = seconds }
            if let item = self.player.currentItem { self.refreshDuration(item) }
        }
    }

    private func observe(item: AVPlayerItem) {
        itemStatusObservation = item.observe(\.status, options: [.initial, .new]) { [weak self] item, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.status = .ready
                    self.error = nil
                    self.refreshDuration(item)
                    if self.shouldAutoPlay { self.play() }
                case .failed:
                    self.fail(item.error.map(PlayerError.map) ?? .sourceUnavailable)
                default:
                    self.status = .loading
                }
            }
        }

        itemDurationObservation = item.observe(\.duration, options: [.initial, .new]) { [weak self] item, _ in
            DispatchQueue.main.async { self?.refreshDuration(item) }
        }

        itemKeepUpObservation = item.observe(\.isPlaybackLikelyToKeepUp, options: [.initial, .new]) { [weak self] item, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                if item.isPlaybackLikelyToKeepUp { self.isStalled = false }
            }
        }

        let center = NotificationCenter.default
        notifications.append(center.addObserver(forName: .AVPlayerItemDidPlayToEndTime,
                                                object: item, queue: .main) { [weak self] _ in
            self?.isPlaying = false
        })
        notifications.append(center.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime,
                                                object: item, queue: .main) { [weak self] note in
            let err = (note.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error)
            self?.fail(err.map(PlayerError.map) ?? .sourceUnavailable)
        })
        notifications.append(center.addObserver(forName: .AVPlayerItemPlaybackStalled,
                                                object: item, queue: .main) { [weak self] _ in
            self?.isStalled = true
        })
    }

    private func refreshDuration(_ item: AVPlayerItem) {
        let seconds = CMTimeGetSeconds(item.duration)
        if seconds.isFinite, seconds > 0 {
            duration = seconds
            isSeekable = currentSource?.isLive != true && !item.seekableTimeRanges.isEmpty
        } else {
            duration = 0
            isSeekable = false
        }
        if pendingSeek != nil, isSeekable { applyPendingSeek() }
    }

    private func fail(_ error: PlayerError) {
        self.error = error
        status = .failed
        isPlaying = false
        isStalled = false
    }

    /// 仅清理与 currentItem 绑定的观察；player 级观察在引擎生命周期内保持一份。
    private func cleanupItem() {
        itemStatusObservation?.invalidate(); itemStatusObservation = nil
        itemDurationObservation?.invalidate(); itemDurationObservation = nil
        itemKeepUpObservation?.invalidate(); itemKeepUpObservation = nil
        notifications.forEach { NotificationCenter.default.removeObserver($0) }
        notifications.removeAll()
    }
}
