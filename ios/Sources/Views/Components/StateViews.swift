import SwiftUI

/// 通用空状态：图标 + 标题 + 说明 + 1~2 个操作按钮。
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var primaryTitle: String? = nil
    var primaryAction: (() -> Void)? = nil
    var secondaryTitle: String? = nil
    var secondaryAction: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(title).font(.title3.weight(.semibold))
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)
            if let primaryTitle, let primaryAction {
                Button(primaryTitle, action: primaryAction)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
            if let secondaryTitle, let secondaryAction {
                Button(secondaryTitle, action: secondaryAction)
                    .buttonStyle(.borderless)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// 加载状态：全屏遮罩或缓冲指示。
struct LoadingOverlay: View {
    var compact = false
    var text: String = NSLocalizedString("player.loading", comment: "")

    var body: some View {
        Group {
            if compact {
                HStack(spacing: 8) {
                    ProgressView().tint(.white)
                    Text(text).font(.footnote)
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.black.opacity(0.55), in: Capsule())
            } else {
                VStack(spacing: 12) {
                    ProgressView().controlSize(.large).tint(.white)
                    Text(text).font(.footnote)
                }
                .foregroundStyle(.white)
                .padding(24)
                .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(text)
    }
}

/// 错误状态：标题 + 恢复建议 + 重试 / 关闭。
struct ErrorStateView: View {
    let error: PlayerError
    var onRetry: (() -> Void)? = nil
    var onClose: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 38))
                .foregroundStyle(.yellow)
                .accessibilityHidden(true)
            Text(error.title).font(.headline)
            if let hint = error.recoverySuggestion {
                Text(hint).font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: 12) {
                if let onRetry {
                    Button(NSLocalizedString("player.retry", comment: ""), action: onRetry)
                        .buttonStyle(.borderedProminent)
                }
                if let onClose {
                    Button(NSLocalizedString("common.cancel", comment: ""), action: onClose)
                        .buttonStyle(.bordered)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: 360)
        .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

/// 顶部轻量错误提示条，用于导入 / 校验失败等非阻断错误。
struct ErrorBanner: View {
    let error: PlayerError
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.red)
            VStack(alignment: .leading, spacing: 2) {
                Text(error.title).font(.subheadline.weight(.semibold))
                if let hint = error.recoverySuggestion {
                    Text(hint).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark").font(.caption.weight(.bold))
            }
            .accessibilityLabel(NSLocalizedString("common.cancel", comment: ""))
        }
        .padding(12)
        .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }
}
