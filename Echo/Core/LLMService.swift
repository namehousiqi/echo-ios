import Foundation

/// LLM 服务协议 - 支持本地和云端实现
protocol LLMService {
    /// 服务是否可用
    var isAvailable: Bool { get }
    
    /// 服务类型
    var serviceType: LLMServiceType { get }
    
    /// 生成回复
    /// - Parameters:
    ///   - prompt: 提示词
    ///   - imageData: 图片数据 (可选，用于多模态模型)
    /// - Returns: 生成的回复数组
    func generateReply(prompt: String, imageData: Data?) async throws -> [String]
    
    /// 流式生成回复
    /// - Parameters:
    ///   - prompt: 提示词
    ///   - imageData: 图片数据 (可选)
    ///   - onToken: token 回调
    func generateReplyStream(prompt: String, imageData: Data?, onToken: @escaping (String) -> Void) async throws -> [String]
}

/// LLM 服务类型
enum LLMServiceType: String, CaseIterable {
    case local = "本地模型"
    case cloud = "云端 API"
    
    var displayName: String { rawValue }
}

/// LLM 服务错误
enum LLMServiceError: Error, LocalizedError {
    case modelNotLoaded
    case modelLoadFailed(Error)
    case inferenceFailed(Error)
    case noModelAvailable
    case downloadFailed(Error)
    case insufficientStorage(required: Int64, available: Int64)
    case networkError
    case invalidResponse
    case timeout
    
    var errorDescription: String? {
        switch self {
        case .modelNotLoaded:
            return "模型未加载"
        case .modelLoadFailed(let error):
            return "模型加载失败: \(error.localizedDescription)"
        case .inferenceFailed(let error):
            return "推理失败: \(error.localizedDescription)"
        case .noModelAvailable:
            return "没有可用的模型"
        case .downloadFailed(let error):
            return "下载失败: \(error.localizedDescription)"
        case .insufficientStorage(let required, let available):
            return "存储空间不足，需要 \(required / 1024 / 1024)MB，可用 \(available / 1024 / 1024)MB"
        case .networkError:
            return "网络错误"
        case .invalidResponse:
            return "无效响应"
        case .timeout:
            return "操作超时"
        }
    }
    
    var defaultReplies: [String] {
        switch self {
        case .modelNotLoaded:
            return ["⚠️ 模型未加载，请先下载模型"]
        case .modelLoadFailed, .inferenceFailed:
            return ["⚠️ 模型处理失败，请重试"]
        case .noModelAvailable:
            return ["⚠️ 没有可用的模型，请先下载"]
        case .downloadFailed:
            return ["⚠️ 下载失败，请检查网络"]
        case .insufficientStorage:
            return ["⚠️ 存储空间不足"]
        case .networkError:
            return ["⚠️ 网络错误"]
        case .invalidResponse:
            return ["⚠️ 响应无效"]
        case .timeout:
            return ["⚠️ 操作超时"]
        }
    }
}