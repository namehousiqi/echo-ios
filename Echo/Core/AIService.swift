import Foundation

enum AIService {
    static var apiKey: String {
        get { UserDefaults.standard.string(forKey: "huoshan_api_key") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "huoshan_api_key") }
    }
    
    static let endpoint = "https://ark.cn-beijing.volces.com/api/v3/responses"
    static let uploadEndpoint = "https://ark.cn-beijing.volces.com/api/v3/files"
    static let model = "doubao-seed-1-6-flash-250828"
    
    enum AIError: Error {
        case noAPIKey
        case networkError
        case invalidResponse
        case contentBlocked
        case uploadFailed
        
        var defaultReplies: [String] {
            switch self {
            case .noAPIKey:
                return ["⚠️ 请先在设置中配置 API Key"]
            case .networkError:
                return ["⚠️ 网络开小差了，请再敲两下重试"]
            case .invalidResponse:
                return ["⚠️ AI 处理失败，请稍后重试"]
            case .contentBlocked:
                return ["🔒 对话包含敏感信息，AI 无法处理"]
            case .uploadFailed:
                return ["⚠️ 图片上传失败"]
            }
        }
    }
    
    static func uploadImage(imageData: Data) async throws -> String {
        guard !apiKey.isEmpty else {
            throw AIError.noAPIKey
        }
        
        guard let url = URL(string: uploadEndpoint) else {
            throw AIError.uploadFailed
        }
        
        let boundary = UUID().uuidString
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30.0
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"purpose\"\r\n\r\n".data(using: .utf8)!)
        body.append("user_data\r\n".data(using: .utf8)!)
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"screenshot.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.uploadFailed
        }
        
        print("Upload response: \(httpResponse.statusCode)")
        print("Upload data: \(String(data: data, encoding: .utf8) ?? "")")
        
        guard httpResponse.statusCode == 200 else {
            print("Upload failed: status \(httpResponse.statusCode)")
            throw AIError.uploadFailed
        }
        
        print("Parsing response...")
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            print("Parse failed: not a dictionary")
            throw AIError.uploadFailed
        }
        
        let fileId: String?
        if let fileData = json["data"] as? [String: Any] {
            fileId = fileData["id"] as? String
        } else {
            fileId = json["id"] as? String
        }
        
        guard let validFileId = fileId else {
            print("Parse failed: no file id found, json: \(json)")
            throw AIError.uploadFailed
        }
        
        print("Returning fileId: \(validFileId)")
        return validFileId
    }
    
    static func checkFileReady(fileId: String) async throws -> String? {
        guard let url = URL(string: "\(uploadEndpoint)/\(fileId)") else {
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        print("Check file response: \((response as? HTTPURLResponse)?.statusCode ?? 0)")
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let status = json["status"] as? String else {
            return nil
        }
        
        print("File status: \(status)")
        
        return (status == "ready" || status == "active") ? fileId : nil
    }
    
    static func generateReply(imageData: Data) async throws -> [String] {
        print("generateReply called, imageData size: \(imageData.count)")
        
        guard !apiKey.isEmpty else {
            print("No API key")
            throw AIError.noAPIKey
        }
        
        print("Uploading image...")
        var fileId = try await uploadImage(imageData: imageData)
        print("Uploaded file_id: \(fileId)")
        
        var fileReady = false
        for i in 0..<10 {
            try await Task.sleep(nanoseconds: 2_000_000_000)
            print("Checking file status, attempt \(i+1)")
            if let readyId = try? await checkFileReady(fileId: fileId) {
                fileId = readyId
                fileReady = true
                print("File ready: \(fileId)")
                break
            }
        }
        
        if !fileReady {
            print("File still processing after waiting, trying anyway...")
        }
        
        print("Calling AI API with file_id: \(fileId)")
        
        let requestBody: [String: Any] = [
            "model": model,
            "thinking": ["type": "disabled"],
            "input": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "input_image",
                            "file_id": fileId
                        ],
                        [
                            "type": "input_text",
                            "text": SystemPrompt.userPrompt
                        ]
                    ]
                ]
            ]
        ]
        
        guard let url = URL(string: endpoint) else {
            throw AIError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30.0
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        print("Calling AI API with file_id: \(fileId)")
        let (data, response) = try await URLSession.shared.data(for: request)
        
        print("AI API response: \((response as? HTTPURLResponse)?.statusCode ?? 0)")
        print("AI API response data: \(String(data: data, encoding: .utf8) ?? "")")
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.networkError
        }
        
        if httpResponse.statusCode == 400 {
            throw AIError.contentBlocked
        }
        
        guard httpResponse.statusCode == 200 else {
            if let errorText = String(data: data, encoding: .utf8) {
                print("API Error: \(httpResponse.statusCode) - \(errorText)")
            }
            throw AIError.networkError
        }
        
        print("Parsing AI response...")
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            print("AI response is not a dictionary")
            throw AIError.invalidResponse
        }
        
        if let error = json["error"] as? [String: Any] {
            print("AI error: \(error)")
            throw AIError.invalidResponse
        }
        
        guard let output = json["output"] as? [[String: Any]] else {
            print("No output array in response")
            throw AIError.invalidResponse
        }
        
        var replyText: String?
        
        for item in output {
            if let type = item["type"] as? String, type == "message",
               let content = item["content"] as? [[String: Any]] {
                for c in content {
                    if c["type"] as? String == "output_text",
                       let text = c["text"] as? String {
                        replyText = text
                        break
                    }
                }
            }
            if replyText != nil { break }
        }
        
        guard let validText = replyText else {
            print("No text found in output")
            throw AIError.invalidResponse
        }
        
        print("AI response text: \(validText)")
        
        return parseReplies(from: validText)
    }
    
    private static func parseReplies(from text: String) -> [String] {
        if let data = text.data(using: .utf8),
           let array = try? JSONSerialization.jsonObject(with: data) as? [String] {
            return array
        }
        return [text]
    }
}

enum SystemPrompt {
    static var userPrompt: String {
        get { UserDefaults.standard.string(forKey: "system_prompt") ?? defaultPrompt }
        set { UserDefaults.standard.set(newValue, forKey: "system_prompt") }
    }
    
    static let defaultPrompt = """
    你是一个顶级的高情商沟通专家。我将给你一张手机聊天截图。
    
    请严格按照以下步骤处理：
    
    1. 分析对话上下文：
       - 屏幕右侧/绿色/蓝色的气泡是"我"发出的
       - 左侧/白色气泡是"对方"发出的
       - 找出对方的最后一句话
    
    2. 洞察意图和情绪：
       - 判断对方这句话的目的（询问、分享、抱怨、调侃等）
       - 识别对方的情绪状态
    
    3. 生成回复建议：
       - 为"我"生成 3 条极其自然、口语化、不做作的回复
       - 第一条：偏幽默拉扯，带点俏皮
       - 第二条：偏真诚体贴，温暖回应
       - 第三条：简短的万能回复，适用于任何场景
    
    4. 输出格式：
       - 绝对不要输出任何分析过程
       - 仅以 JSON 数组格式输出这3条回复
       - 严格遵照格式：["回复1", "回复2", "回复3"]
    
    注意事项：
    - 回复要简短，每条不超过 20 个字
    - 不要使用表情符号
    - 不要使用网络用语
    - 保持自然对话感
    """
}
