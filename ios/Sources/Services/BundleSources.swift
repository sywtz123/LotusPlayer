import Foundation

/// 内置演示源：均为公开可用的官方示例流，保证首次启动 / 审核演示可播放。
/// ⚠️ 提交前请确认这些第三方地址的可用性，或替换为你有播放授权的正式源。
enum BundleSources {
    static let demoTag = "内置演示"

    static func defaults() -> [VideoSource] {
        [
            VideoSource(
                title: "HLS 多码率示例（Apple 官方）",
                urlString: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8",
                group: demoTag,
                isLive: false,
                variants: [
                    QualityVariant(label: "自动", urlString: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8"),
                    QualityVariant(label: "备用线路", urlString: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_ts/master.m3u8")
                ]
            ),
            VideoSource(
                title: "MP4 点播示例",
                urlString: "https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4",
                group: demoTag,
                isLive: false
            ),
            VideoSource(
                title: "HLS 直播示例（Apple 官方）",
                urlString: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8",
                group: demoTag,
                isLive: true
            )
        ]
    }

    /// 导入样例文件：随工程提供的 .m3u 模板（不含任何带 token 的真实频道地址）。
    static let samplePlaylist = """
    #EXTM3U
    #EXTINF:-1 tvg-name="DEMO-1" group-title="示例分组",示例 HLS 点播
    https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8
    #EXTINF:-1 tvg-name="DEMO-2" group-title="示例分组",示例 MP4 点播
    https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4
    """
}
