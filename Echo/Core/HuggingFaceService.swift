import Foundation

/// HuggingFace API 服务
final class HuggingFaceService {
    
    // MARK: - Types
    
    struct FileInfo: Codable {
        let type: String
        let oid: String
        let size: Int64
        let lfs: LFSInfo?
        
        struct LFSInfo: Codable {
            let sha256: String
            let size: Int64
        }
    }
    
    enum HFError: Error, LocalizedError {
        case invalidURL
        case networkError(Error)
        case invalidResponse
        case fileNotFound
        
        var errorDescription: String? {
            switch self {
            case .invalidURL: return "无效的 URL"
            case .networkError(let error): return "网络错误: \(error.localizedDescription)"
            case .invalidResponse: return "无效响应"
            case .fileNotFound: return "文件未找到"
            }
        }
    }
    
    // MARK: - Properties
    
    static let shared = HuggingFaceService()
    
    private let baseURL = "https://huggingface.co"
    private let session: URLSession
    
    // MARK: - Initialization
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 300 // 5 minutes for large files
        config.httpMaximumConnectionsPerHost = 1
        session = URLSession(configuration: config)
    }
    
    // MARK: - API Methods
    
    /// 获取模型仓库文件列表
    /// - Parameter repo: 仓库名称 (e.g., "Qwen/Qwen2.5-1.5B-Instruct-GGUF")
    func getRepositoryFiles(repo: String) async throws -> [FileInfo] {
        let urlString = "\(baseURL)/api/models/\(repo)/tree/main"
        
        guard let url = URL(string: urlString) else {
            throw HFError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                throw HFError.invalidResponse
            }
            
            let files = try JSONDecoder().decode([FileInfo].self, from: data)
            return files
        } catch let error as HFError {
            throw error
        } catch {
            throw HFError.networkError(error)
        }
    }
    
    /// 获取模型下载 URL
    /// - Parameters:
    ///   - repo: 仓库名称
    ///   - filename: 文件名
    func getDownloadURL(repo: String, filename: String) -> URL {
        return URL(string: "\(baseURL)/\(repo)/resolve/main/\(filename)")!
    }
    
    /// 下载模型文件
    /// - Parameters:
    ///   - model: 要下载的模型
    ///   - progressHandler: 进度回调
    /// - Returns: 下载文件路径
    @discardableResult
    func downloadModel(_ model: LocalModel, progressHandler: @escaping (Double) -> Void) async throws -> URL {
        guard let downloadURL = model.downloadURL ?? createDownloadURL(repo: model.huggingFaceRepo, filename: model.filename) else {
            throw HFError.invalidURL
        }
        
        let destinationURL = ModelManager.modelsDirectory.appendingPathComponent(model.filename)
        
        // Check if already downloaded
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            return destinationURL
        }
        
        // Check storage space
        try ModelManager.shared.checkStorageSpace(requiredBytes: model.fileSize)
        
        // Create temporary file for download
        let tempURL = destinationURL.appendingPathExtension("download")
        
        do {
            let (asyncBytes, response) = try await session.bytes(from: downloadURL)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                throw HFError.invalidResponse
            }
            
            // Get expected content length
            let expectedLength = response.expectedContentLength
            var receivedLength: Int64 = 0
            
            // Create file handle for writing
            FileManager.default.createFile(atPath: tempURL.path, contents: nil)
            let fileHandle = try FileHandle(forWritingTo: tempURL)
            
            defer {
                try? fileHandle.close()
            }
            
            // Download with progress
            for try await byte in asyncBytes {
                try fileHandle.write(contentsOf: [byte])
                receivedLength += 1
                
                // Update progress every 1MB
                if receivedLength % 1_000_000 == 0 {
                    let progress = expectedLength > 0 ? Double(receivedLength) / Double(expectedLength) : 0
                    await MainActor.run {
                        progressHandler(progress)
                    }
                }
            }
            
            // Move temp file to final location
            try FileManager.default.moveItem(at: tempURL, to: destinationURL)
            
            await MainActor.run {
                progressHandler(1.0)
            }
            
            return destinationURL
            
        } catch let error as HFError {
            // Clean up temp file
            try? FileManager.default.removeItem(at: tempURL)
            throw error
        } catch {
            // Clean up temp file
            try? FileManager.default.removeItem(at: tempURL)
            throw HFError.networkError(error)
        }
    }
    
    // MARK: - Private Methods
    
    private func createDownloadURL(repo: String, filename: String) -> URL? {
        return URL(string: "\(baseURL)/\(repo)/resolve/main/\(filename)")
    }
    
    /// 取消下载
    func cancelDownload() {
        session.getAllTasks { tasks in
            tasks.forEach { $0.cancel() }
        }
    }
    
    /// 验证模型文件完整性
    func verifyModelFile(at url: URL, expectedSize: Int64) -> Bool {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let fileSize = attributes[.size] as? Int64 else {
            return false
        }
        
        // Allow 1% tolerance for file size
        let tolerance: Int64 = expectedSize / 100
        return abs(fileSize - expectedSize) <= tolerance
    }
    
    /// 清理未完成的下载文件
    func cleanupIncompleteDownloads() {
        let modelsDir = ModelManager.modelsDirectory
        guard let files = try? FileManager.default.contentsOfDirectory(at: modelsDir, includingPropertiesForKeys: nil) else {
            return
        }
        
        for file in files {
            if file.pathExtension == "download" {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }
}