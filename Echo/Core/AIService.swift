import Foundation

/// AI 服务 - 火山引擎 VL 模型调用
enum AIService {
    /// API 配置
    // 注意: 生产环境应该将 API Key 存储在 Keychain 中
    // 这里使用占位符，实际使用时替换
    static var apiKey: String {
        get { UserDefaults.standard.string(forKey: "huoshan_api_key") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "huoshan_api_key") }
    }
    
    static let endpoint = "https://ark.cn-beijing.volces.com/api/v3/responses"
    static let model = "doubao-seed-1-6-flash-250828"
    
    /// AI 错误类型
    enum AIError: Error {
        case noAPIKey
        case networkError
        case invalidResponse
        case contentBlocked
        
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
            }
        }
    }
    
    /// 生成回复
    /// - Parameter imageBase64: Base64 编码的图片
    /// - Returns: 回复字符串数组
    static func generateReply(imageBase64: String) async throws -> [String] {
        // 检查 API Key
        guard !apiKey.isEmpty else {
            throw AIError.noAPIKey
        }
        
        // 构建请求
        let requestBody: [String: Any] = [
            "model": model,
            "input": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "input_image",
                            "image_url": "data:image/jpeg;base64,\(imageBase64)"
                        ],
                        [
                            "type": "input_text",
                            "text": SystemPrompt.userPrompt
                        ]
                    ]
                ]
            ]
        ]
        
        // 发送请求
        guard let url = URL(string: endpoint) else {
            throw AIError.invalidResponse
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 8.0
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.networkError
        }
        
        // 检查内容安全
        if httpResponse.statusCode == 400 {
            throw AIError.contentBlocked
        }
        
        guard httpResponse.statusCode == 200 else {
            throw AIError.networkError
        }
        
        // 解析响应
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let output = json["output"] as? [String: Any],
              let choices = output["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? [[String: Any]],
              let textContent = content.first(where: { ($0["type"] as? String) == "output_text" }),
              let text = textContent["text"] as? String else {
            throw AIError.invalidResponse
        }
        
        // 解析 JSON 数组回复
        return parseReplies(from: text)
    }
    
    /// 解析回复文本为字符串数组
    private static func parseReplies(from text: String) -> [String] {
        // 尝试解析 JSON 数组
        if let data = text.data(using: .utf8),
           let array = try? JSONSerialization.jsonObject(with: data) as? [String] {
            return array
        }
        
        // 如果不是 JSON 格式，返回原始文本
        return [text]
    }
}

/// System Prompt 模板
enum SystemPrompt {
    static let systemPrompt = """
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
    
    static let userPrompt = "这是聊天截图，请生成回复建议。"
}
