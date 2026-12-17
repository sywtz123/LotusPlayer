import AVFoundation
import Foundation

/// 面向用户展示的错误类型，所有文案走 Localizable.strings。
enum PlayerError: LocalizedError, Identifiable, Equatable {
    case invalidURL
    case unsupportedScheme
    case networkUnavailable
    case sourceUnavailable
    case assetFailed(String)
    case playlistParseFailed(String)
    case importFailed(String)
    case duplicateSource
    case unknown

    var id: String {
        switch self {
        case .invalidURL: return "invalidURL"
        case .unsupportedScheme: return "unsupportedScheme"
        case .networkUnavailable: return "networkUnavailable"
        case .sourceUnavailable: return "sourceUnavailable"
        case .assetFailed(let m): return "assetFailed-\(m)"
        case .playlistParseFailed(let m): return "parse-\(m)"
        case .importFailed(let m): return "import-\(m)"
        case .duplicateSource: return "duplicateSource"
        case .unknown: return "unknown"
        }
    }

    private var titleKey: String {
        switch self {
        case .invalidURL: return "error.invalidURL"
        case .unsupportedScheme: return "error.unsupportedScheme"
        case .networkUnavailable: return "error.network"
        case .sourceUnavailable: return "error.source"
        case .assetFailed: return "error.asset"
        case .playlistParseFailed: return "error.parse"
        case .importFailed: return "error.import"
        case .duplicateSource: return "error.duplicate"
        case .unknown: return "common.error"
        }
    }

    private var recoveryKey: String {
        switch self {
        case .invalidURL: return "error.invalidURL.recovery"
        case .unsupportedScheme: return "error.unsupportedScheme.recovery"
        case .networkUnavailable: return "error.network.recovery"
        case .sourceUnavailable: return "error.source.recovery"
        case .assetFailed: return "error.asset.recovery"
        case .duplicateSource: return "error.duplicate.recovery"
        default: return "common.retryHint"
        }
    }

    var title: String { NSLocalizedString(titleKey, comment: "Error title") }
    var errorDescription: String? { title }
    var recoverySuggestion: String? { NSLocalizedString(recoveryKey, comment: "Error recovery hint") }

    /// 折叠到底层详情，便于「复制诊断信息」，不直接暴露给用户。
    var detail: String {
        switch self {
        case .assetFailed(let m), .playlistParseFailed(let m), .importFailed(let m): return m
        default: return title
        }
    }

    /// 把 AVFoundation / 网络错误映射成可展示的错误。
    static func map(_ error: Error) -> PlayerError {
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain {
            switch ns.code {
            case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost,
                 NSURLErrorTimedOut, NSURLErrorCannotConnectToHost,
                 NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
                return .networkUnavailable
            case NSURLErrorUnsupportedURL, NSURLErrorBadURL:
                return .invalidURL
            default:
                return .assetFailed("\(ns.domain)/\(ns.code)")
            }
        }
        if ns.domain == AVFoundationErrorDomain {
            return .assetFailed("AVFoundation/\(ns.code)")
        }
        return .assetFailed(ns.localizedDescription)
    }
}
