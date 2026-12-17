# 隐私与权限说明

> 用于 App Store Connect「App 隐私」问答、隐私政策页与应用内说明；`https://example.com/privacy` 为占位 URL，提交前需替换为可访问页面。

## 一、权限清单（最小化）

| 系统权限 | 是否申请 | 说明 |
|---|---|---|
| 相机 | ❌ | 不使用 |
| 麦克风 | ❌ | 不使用 |
| 定位 | ❌ | 不使用 |
| 相册 / 照片库 | ❌ | 不使用；本地视频通过系统「文件」选择器由用户主动选取 |
| 通讯录 / 日历 / 提醒事项 | ❌ | 不使用 |
| 蓝牙 | ❌ 单独申请 | 仅通过 `AVAudioSession` 的 `.allowBluetooth` 输出音频，不扫描/连接设备 |
| 本地网络 | ❌ 单独申请 | AirPlay 由系统 `MPVolumeView` 路由按钮处理 |
| 通知 | ❌ | 不发送推送 |
| 追踪（App Tracking Transparency） | ❌ | 无追踪、无广告 SDK，`NSPrivacyTracking = false` |
| 文件访问 | 用户主动授权 | `LSSupportsOpeningDocumentsInPlace` + `UIFileSharingEnabled`，仅用于导入 .m3u / .m3u8 列表与本地视频；所选文件由系统安全作用域临时授权读取 |

**因此 Info.plist 中不需要任何 `NS*UsageDescription` 权限描述字符串。**

## 二、后台能力

`UIBackgroundModes = [audio]`：切后台 / 锁屏后继续播放当前音频，配合 `AVAudioSession.Category.playback`。不申请后台刷新、后台定位、VoIP 等其他后台模式。

## 三、数据处理

| 数据 | 是否收集 | 存储位置 | 是否上传 | 删除方式 |
|---|---|---|---|---|
| 播放列表（用户输入的地址、名称、分组） | 否，仅本机创建 | `Application Support/playlist.json` | 否 | 应用内左滑删除 / 恢复默认列表 / 卸载 App |
| 播放历史（标题、位置、时长、时间） | 否，仅本机创建 | `Application Support/history.json`，上限 100 条 | 否 | 设置页「清空播放历史」/ 卸载 App |
| 导入的本地视频 | 否，仅本机创建 | `Application Support/LocalVideos/` | 否 | 卸载 App；或通过「文件」App 管理 |
| 播放偏好（默认倍速、自动续播） | 否 | `UserDefaults` | 否 | 设置页修改 / 卸载 App |
| 账号 / 设备标识 / 位置 / 联系人 / 诊断埋点 | 不收集 | — | — | — |

`PrivacyInfo.xcprivacy` 中 `NSPrivacyCollectedDataTypes` 为空数组；访问的 Required Reason API 仅 `NSPrivacyAccessedAPICategoryUserDefaults`，原因 `CA92.1`（仅访问本 App 自身信息以自定义功能）。

## 四、网络请求

App 本身**没有自有服务端**，唯一的网络请求是 `AVURLAsset` 对用户自行配置的视频地址发起的媒体请求（HTTP/HTTPS）。地址可能含用户自己的 token，App 不解析、不缓存、不回传这些参数；播放列表文本不会被发送到任何服务器。

`NSAppTransportSecurity.NSAllowsArbitraryLoads = true` 是为兼容用户自行录入的 http 视频源。审核时需在「审核备注」说明用途；更稳妥的做法是收敛到 `NSExceptionDomains` 域名白名单并关闭全局例外。

## 五、隐私政策页建议正文（可直接用）

> **莲影播放器隐私政策**
> 莲影播放器是一款本地优先的视频播放工具。我们不需要你注册账号，也不会收集、上传或共享你的个人信息。
> 你添加的视频源、导入的播放列表、播放历史、播放偏好以及导入的本地视频，全部仅保存在你的设备沙盒内，由你自行管理：可在应用内删除单条记录、清空历史、恢复默认列表，或卸载应用以一并删除。
> 应用不会向我们的服务器发送数据；唯一的联网行为是根据你配置的视频地址加载媒体内容，此时你的网络运营商与该地址的服务方可能依其自身政策处理请求。请勿在视频地址中填写与自己无关或无权使用的凭据。
> 应用不包含广告、追踪、数据分析或第三方 SDK，不申请相机、麦克风、定位、相册、通讯录等权限。
> 如对本政策有疑问，请通过设置页的「支持与反馈」与我们联系。

（英文版请按 `en.lproj` 风格另行翻译后一并上线。）

## 六、App Store Connect「App 隐私」问答建议

- 是否收集数据 → **否**（若商店表单要求选择，勾选「不收集数据」/ "No data collected"）。
- 若审核员询问视频地址是否属于用户内容 → 回答：视频地址由用户自行输入，仅存本机，不回传开发者，不构成开发者收集的数据。
- 第三方内容 → 内置演示流为 Apple / Google 公开示例流，不随 App 打包任何受版权保护的视频内容。
