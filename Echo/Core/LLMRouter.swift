import Foundation
import UIKit

/// LLM 路由器 - 管理本地/云端服务切换
final class LLMRouter {
    
    // MARK: - Singleton
    
    static let shared = LLMRouter()
    
    // MARK: - Types
    
    enum Mode: String, CaseIterable {
        case local = "本地优先"
        case cloud = "云端优先"
        case localOnly = "仅本地"
        
        var displayName: String { rawValue }
    }
    
    // MARK: - Properties
    
    var mode: Mode {
        get { Mode(rawValue: UserDefaults.standard.string(forKey: "llm_mode") ?? "local") ?? .local }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "llm_mode") }
    }
    
    private let localService = LocalLLMService.shared
    private let modelManager = ModelManager.shared
    
    // MARK: - Initialization
    
    private init() {}
    
    // MARK: - Public Methods
    
    /// 生成回复 - 自动选择本地或云端
    func generateReply(imageData: Data) async throws -> [String] {
        let prompt = SystemPrompt.userPrompt
        
        switch mode {
        case .local:
            // Try local first
            if localService.isAvailable {
                do {
                    return try await localService.generateReply(prompt: prompt, imageData: imageData)
                } catch {
                    // Fall back to cloud
                    print("Local inference failed, falling back to cloud: \(error)")
                    return try await callCloudService(imageData: imageData)
                }
            } else {
                // No local model, use cloud
                return try await callCloudService(imageData: imageData)
            }
            
        case .cloud:
            // Try cloud first
            do {
                return try await callCloudService(imageData: imageData)
            } catch {
                // Fall back to local
                print("Cloud failed, falling back to local: \(error)")
                if localService.isAvailable {
                    return try await localService.generateReply(prompt: prompt, imageData: imageData)
                }
                throw error
            }
            
        case .localOnly:
            // Local only
            guard localService.isAvailable else {
                throw LLMServiceError.modelNotLoaded
            }
            return try await localService.generateReply(prompt: prompt, imageData: imageData)
        }
    }
    
    /// 流式生成回复
    func generateReplyStream(imageData: Data, onToken: @escaping (String) -> Void) async throws -> [String] {
        let prompt = SystemPrompt.userPrompt
        
        switch mode {
        case .local:
            if localService.isAvailable {
                do {
                    return try await localService.generateReplyStream(prompt: prompt, imageData: imageData, onToken: onToken)
                } catch {
                    print("Local streaming failed, falling back to cloud: \(error)")
                    return try await callCloudService(imageData: imageData)
                }
            } else {
                return try await callCloudService(imageData: imageData)
            }
            
        case .cloud:
            do {
                return try await callCloudService(imageData: imageData)
            } catch {
                print("Cloud failed, falling back to local: \(error)")
                if localService.isAvailable {
                    return try await localService.generateReplyStream(prompt: prompt, imageData: imageData, onToken: onToken)
                }
                throw error
            }
            
        case .localOnly:
            guard localService.isAvailable else {
                throw LLMServiceError.modelNotLoaded
            }
            return try await localService.generateReplyStream(prompt: prompt, imageData: imageData, onToken: onToken)
        }
    }
    
    /// 获取当前服务状态
    func getServiceStatus() -> (localAvailable: Bool, cloudAvailable: Bool) {
        let localAvailable = localService.isAvailable
        let cloudAvailable = !AIService.apiKey.isEmpty
        
        return (localAvailable, cloudAvailable)
    }
    
    /// 获取推荐的 AI 模式
    func getRecommendedMode() -> Mode {
        let status = getServiceStatus()
        
        if status.localAvailable && status.cloudAvailable {
            return .local
        } else if status.localAvailable {
            return .localOnly
        } else {
            return .cloud
        }
    }
    
    /// 处理内存警告
    func handleMemoryWarning() {
        // Unload model to free memory
        localService.releaseMemory()
        print("⚠️ Memory warning received, model unloaded")
    }
    
    /// 应用进入后台时的处理
    func handleEnterBackground() {
        // Optionally unload model to save memory
        // Keep model loaded for faster resume
    }
    
    /// 应用恢复前台时的处理
    func handleEnterForeground() async {
        // Reload model if needed
        if let model = modelManager.currentModel, !localService.isAvailable {
            try? await localService.loadModel(model)
        }
    }
    
    // MARK: - Private Methods
    
    private func callCloudService(imageData: Data) async throws -> [String] {
        // Use existing AIService
        return try await AIService.generateReply(imageData: imageData)
    }
}

// MARK: - App Intent Integration

extension LLMRouter {
    
    /// 用于 App Intent 的简化调用
    @MainActor
    static func generateReplyForIntent(imageData: Data) async -> [String] {
        do {
            return try await shared.generateReply(imageData: imageData)
        } catch let error as LLMServiceError {
            return error.defaultReplies
        } catch let error as AIService.AIError {
            return error.defaultReplies
        } catch {
            return ["⚠️ 错误: \(error.localizedDescription)"]
        }
    }
}