import Foundation

/// 模型管理器 - 负责模型下载、存储和管理
final class ModelManager: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var downloadedModels: [LocalModel] = []
    @Published var currentModel: LocalModel?
    @Published var isDownloading: Bool = false
    @Published var downloadProgress: Double = 0.0
    @Published var downloadError: Error?
    
    // MARK: - Static Properties
    
    static let shared = ModelManager()
    
    static var modelsDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let modelsDir = appSupport.appendingPathComponent("Models", isDirectory: true)
        
        if !FileManager.default.fileExists(atPath: modelsDir.path) {
            try? FileManager.default.createDirectory(at: modelsDir, withIntermediateDirectories: true)
        }
        
        return modelsDir
    }
    
    // MARK: - Constants
    
    let maxStorageBytes: Int64 = 2_000_000_000 // 2GB max
    let minFreeStorageBytes: Int64 = 500_000_000 // 500MB minimum free
    
    // MARK: - Initialization
    
    private init() {
        loadDownloadedModels()
    }
    
    // MARK: - Model Management
    
    /// 获取所有可用模型
    func getAvailableModels() -> [LocalModel] {
        return LocalModel.availableModels
    }
    
    /// 加载已下载模型列表
    func loadDownloadedModels() {
        downloadedModels = LocalModel.availableModels.filter { $0.isDownloaded }
        
        // Load saved current model preference
        if let savedModelId = UserDefaults.standard.string(forKey: "current_model_id"),
           let model = downloadedModels.first(where: { $0.id == savedModelId }) {
            currentModel = model
            // Auto-load the model
            Task {
                try? await LocalLLMService.shared.loadModel(model)
            }
        } else if let firstDownloaded = downloadedModels.first {
            currentModel = firstDownloaded
            // Auto-load first available model
            Task {
                try? await LocalLLMService.shared.loadModel(firstDownloaded)
            }
        }
    }
    
    /// 设置当前使用的模型
    func setCurrentModel(_ model: LocalModel) async throws {
        guard model.isDownloaded else {
            throw LLMServiceError.modelNotLoaded
        }
        
        try await LocalLLMService.shared.loadModel(model)
        currentModel = model
        UserDefaults.standard.set(model.id, forKey: "current_model_id")
    }
    
    /// 删除模型
    func deleteModel(_ model: LocalModel) throws {
        guard model.isDownloaded else { return }
        
        do {
            try FileManager.default.removeItem(atPath: model.localPath)
            loadDownloadedModels()
            
            // If deleted model was current, switch to another
            if currentModel?.id == model.id {
                currentModel = downloadedModels.first
                if let newModel = currentModel {
                    UserDefaults.standard.set(newModel.id, forKey: "current_model_id")
                }
            }
        } catch {
            throw error
        }
    }
    
    // MARK: - Storage Management
    
    /// 检查存储空间是否足够
    func checkStorageSpace(requiredBytes: Int64) throws {
        let fileManager = FileManager.default
        let attributes = try fileManager.attributesOfFileSystem(forPath: NSHomeDirectory())
        
        guard let freeSize = attributes[.systemFreeSize] as? Int64 else {
            throw LLMServiceError.insufficientStorage(required: requiredBytes, available: 0)
        }
        
        let availableAfterDownload = freeSize - Int64(requiredBytes)
        
        guard availableAfterDownload >= minFreeStorageBytes else {
            throw LLMServiceError.insufficientStorage(
                required: requiredBytes + minFreeStorageBytes,
                available: freeSize
            )
        }
        
        // Check total storage used by models
        let totalUsed = downloadedModels.reduce(Int64(0)) { $0 + $1.fileSize }
        guard totalUsed + requiredBytes <= maxStorageBytes else {
            throw LLMServiceError.insufficientStorage(
                required: requiredBytes,
                available: maxStorageBytes - totalUsed
            )
        }
    }
    
    /// 获取已使用的存储空间
    func getUsedStorage() -> Int64 {
        return downloadedModels.reduce(Int64(0)) { $0 + $1.fileSize }
    }
    
    /// 获取可用存储空间
    func getFreeStorage() -> Int64 {
        guard let attributes = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let freeSize = attributes[.systemFreeSize] as? Int64 else {
            return 0
        }
        return freeSize
    }
    
    // MARK: - UserDefaults Keys
    
    private enum Keys {
        static let currentModelId = "current_model_id"
        static let downloadedModelIds = "downloaded_model_ids"
    }
}