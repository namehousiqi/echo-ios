import Foundation

/// 本地大模型服务 - 基于 llama.cpp
final class LocalLLMService: LLMService {
    
    // MARK: - Properties
    
    let serviceType: LLMServiceType = .local
    
    var isAvailable: Bool {
        currentModel != nil && isModelLoaded
    }
    
    private(set) var currentModel: LocalModel?
    private(set) var isModelLoaded: Bool = false
    
    // llama.cpp Core instance
    private let llamaCore = LlamaCore.shared
    
    // Inference parameters
    private var inferenceParams = LlamaCore.InferenceParams(
        maxTokens: 256,
        temperature: 0.7,
        topP: 0.9,
        contextLength: 2048,
        gpuLayers: 0 // Set to higher value on devices with enough RAM
    )
    
    // MARK: - Singleton
    
    static let shared = LocalLLMService()
    
    private init() {
        // Configure for iOS - use less memory
        #if targetEnvironment(simulator)
        inferenceParams.gpuLayers = 0 // CPU only on simulator
        #else
        inferenceParams.gpuLayers = 17 // Use Metal on real device
        #endif
    }
    
    // MARK: - Model Management
    
    /// 加载模型
    /// - Parameter model: 要加载的模型
    func loadModel(_ model: LocalModel) async throws {
        // Release existing model
        unloadModel()
        
        // Check if model file exists
        guard FileManager.default.fileExists(atPath: model.localPath) else {
            throw LLMServiceError.modelNotLoaded
        }
        
        // Load model using llama.cpp
        do {
            try llamaCore.loadModel(at: model.localPath, params: inferenceParams)
            
            currentModel = model
            isModelLoaded = true
            
            print("✅ LocalLLMService: Model loaded \(model.name)")
            print("   GPU available: \(llamaCore.hasGPU)")
            print("   Memory usage: \(llamaCore.memoryUsage / 1024 / 1024)MB")
        } catch {
            throw LLMServiceError.modelLoadFailed(error)
        }
    }
    
    /// 卸载当前模型
    func unloadModel() {
        llamaCore.unloadModel()
        currentModel = nil
        isModelLoaded = false
    }
    
    /// 检查模型文件完整性
    func verifyModelIntegrity(_ model: LocalModel) -> Bool {
        guard model.isDownloaded else { return false }
        
        let path = model.localPath
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
              let fileSize = attributes[.size] as? Int64 else {
            return false
        }
        
        // Allow 5% tolerance for file size
        let tolerance = model.fileSize / 20
        return abs(fileSize - model.fileSize) <= tolerance
    }
    
    /// 释放内存
    func releaseMemory() {
        unloadModel()
        // Force garbage collection hint
        autoreleasepool {}
    }
    
    // MARK: - LLMService Protocol
    
    func generateReply(prompt: String, imageData: Data?) async throws -> [String] {
        guard isAvailable else {
            throw LLMServiceError.modelNotLoaded
        }
        
        // Build full prompt with system prompt
        let fullPrompt = buildPrompt(prompt: prompt)
        
        do {
            // Use LlamaCore for inference
            let output = try llamaCore.generate(prompt: fullPrompt, params: inferenceParams)
            return parseReplies(from: output)
        } catch {
            throw LLMServiceError.inferenceFailed(error)
        }
    }
    
    func generateReplyStream(prompt: String, imageData: Data?, onToken: @escaping (String) -> Void) async throws -> [String] {
        guard isAvailable else {
            throw LLMServiceError.modelNotLoaded
        }
        
        let fullPrompt = buildPrompt(prompt: prompt)
        
        do {
            let output = try llamaCore.generateStream(prompt: fullPrompt, params: inferenceParams, onToken: onToken)
            return parseReplies(from: output)
        } catch {
            throw LLMServiceError.inferenceFailed(error)
        }
    }
    
    // MARK: - Private Methods
    
    private func buildPrompt(prompt: String) -> String {
        let systemPrompt = SystemPrompt.userPrompt
        
        // Format based on model type (Qwen uses specific format)
        if currentModel?.name.contains("Qwen") == true {
            return "<|im_start|>system\n\(systemPrompt)<|im_end|>\n<|im_start|>user\n\(prompt)<|im_end|>\n<|im_start|>assistant\n"
        }
        
        // Default format
        return "\(systemPrompt)\n\nUser: \(prompt)\nAssistant:"
    }
    
    private func parseReplies(from text: String) -> [String] {
        // Try to parse as JSON array
        if let data = text.data(using: .utf8),
           let array = try? JSONSerialization.jsonObject(with: data) as? [String] {
            return array
        }
        
        // If output is a JSON-like structure, try to extract
        if text.contains("[") && text.contains("]") {
            // Extract content between brackets
            if let start = text.firstIndex(of: "["),
               let end = text.lastIndex(of: "]") {
                let jsonStr = String(text[start...end])
                if let data = jsonStr.data(using: .utf8),
                   let array = try? JSONSerialization.jsonObject(with: data) as? [String] {
                    return array
                }
            }
        }
        
        // Fallback: split by newlines
        let lines = text.components(separatedBy: .newlines).filter { !$0.isEmpty }
        if lines.count >= 3 {
            return Array(lines.prefix(3))
        }
        
        return [text]
    }
}

// MARK: - Local Model Definition

/// 本地模型定义
struct LocalModel: Identifiable, Codable {
    let id: String
    let name: String
    let description: String
    let huggingFaceRepo: String
    let filename: String
    let parameterSize: String  // e.g., "1.5B"
    let quantization: String   // e.g., "Q4_K_M"
    let fileSize: Int64        // in bytes
    let chineseLevel: Int      // 1-5 stars
    let downloadURL: URL?
    
    var localPath: String {
        ModelManager.modelsDirectory.appendingPathComponent(filename).path
    }
    
    var isDownloaded: Bool {
        let path = localPath
        guard FileManager.default.fileExists(atPath: path) else {
            return false
        }
        // Verify file is not a partial download
        if path.hasSuffix(".download") {
            return false
        }
        return true
    }
    
    var fileSizeFormatted: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }
    
    static let availableModels: [LocalModel] = [
        LocalModel(
            id: "qwen2.5-1.5b-q4",
            name: "Qwen2.5-1.5B",
            description: "阿里通义千问 1.5B 参数模型，中文能力顶级，适合日常对话",
            huggingFaceRepo: "Qwen/Qwen2.5-1.5B-Instruct-GGUF",
            filename: "qwen2.5-1.5b-instruct-q4_k_m.gguf",
            parameterSize: "1.5B",
            quantization: "Q4_K_M",
            fileSize: 1_000_000_000, // ~1GB
            chineseLevel: 5,
            downloadURL: URL(string: "https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf")
        ),
        LocalModel(
            id: "minicpm-2b-q4",
            name: "MiniCPM-2B",
            description: "清华开源 2B 参数模型，专为移动端优化，低内存占用",
            huggingFaceRepo: "openbmb/MiniCPM-V-2_6-gguf",
            filename: "minicpm-2b-q4_k_m.gguf",
            parameterSize: "2B",
            quantization: "Q4_K_M",
            fileSize: 1_500_000_000, // ~1.5GB
            chineseLevel: 5,
            downloadURL: nil
        ),
        LocalModel(
            id: "llama-3.2-3b-q4",
            name: "Llama-3.2-3B",
            description: "Meta Llama 3.2 3B 参数模型，多语言支持好",
            huggingFaceRepo: "hugging-quants/Llama-3.2-3B-Instruct-Q4_K_M-GGUF",
            filename: "llama-3.2-3b-instruct-q4_k_m.gguf",
            parameterSize: "3B",
            quantization: "Q4_K_M",
            fileSize: 2_000_000_000, // ~2GB
            chineseLevel: 4,
            downloadURL: nil
        )
    ]
}