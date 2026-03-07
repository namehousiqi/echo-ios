import SwiftUI

struct SettingsView: View {
    @State private var apiKey: String = ""
    @State private var systemPrompt: String = ""
    @State private var isVerifying: Bool = false
    @State private var verificationResult: String?
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""
    
    // Local LLM Settings
    @State private var llmMode: LLMRouter.Mode = .local
    @ObservedObject var modelManager = ModelManager.shared
    
    var body: some View {
        NavigationView {
            Form {
                // AI Mode Section
                Section {
                    Picker("AI 模式", selection: $llmMode) {
                        ForEach(LLMRouter.Mode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .onChange(of: llmMode) { _, newValue in
                        LLMRouter.shared.mode = newValue
                    }
                    
                    // Service Status
                    let status = LLMRouter.shared.getServiceStatus()
                    HStack {
                        Text("本地模型")
                        Spacer()
                        if status.localAvailable {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "xmark.circle")
                                .foregroundColor(.red)
                        }
                    }
                    
                    HStack {
                        Text("云端 API")
                        Spacer()
                        if status.cloudAvailable {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "xmark.circle")
                                .foregroundColor(.red)
                        }
                    }
                } header: {
                    Text("AI 模式")
                } footer: {
                    Text("本地优先：优先使用本地模型，失败时自动切换云端\n云端优先：优先使用云端 API，失败时自动切换本地\n仅本地：只使用本地模型")
                }
                
                // Local Model Section
                Section {
                    if let currentModel = modelManager.currentModel {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(currentModel.name)
                                    .font(.headline)
                                Text(currentModel.parameterSize)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        }
                    } else {
                        Text("未选择模型")
                            .foregroundColor(.secondary)
                    }
                    
                    NavigationLink(destination: ModelManagementView()) {
                        Text("管理模型")
                    }
                } header: {
                    Text("本地模型")
                }
                
                // Cloud API Section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("火山引擎 API Key")
                            .font(.headline)
                        
                        SecureField("输入 API Key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                        
                        Text("在火山引擎控制台获取 API Key")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Button(action: saveAPIKey) {
                        HStack {
                            Text("保存")
                            if isVerifying {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(apiKey.isEmpty || isVerifying)
                } header: {
                    Text("云端 API (可选)")
                } footer: {
                    Text("配置云端 API 作为本地模型的备用方案")
                }
                
                // API Status
                Section {
                    HStack {
                        Text("API Key 状态")
                        Spacer()
                        if apiKey.isEmpty {
                            Text("未配置")
                                .foregroundColor(.red)
                        } else {
                            Text("已配置")
                                .foregroundColor(.green)
                        }
                    }
                    
                    if let result = verificationResult {
                        HStack {
                            Text("验证结果")
                            Spacer()
                            Text(result)
                                .foregroundColor(result == "有效" ? .green : .red)
                        }
                    }
                } header: {
                    Text("API 状态")
                }
                
                // Test API
                Section {
                    Button(action: testAPI) {
                        HStack {
                            Text("测试 API")
                            if isVerifying {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(apiKey.isEmpty || isVerifying)
                    
                    if let result = verificationResult {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("测试结果:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(result)
                                .font(.subheadline)
                                .foregroundColor(result.contains("成功") ? .green : .red)
                        }
                    }
                } header: {
                    Text("测试")
                }
                
                // Prompt Section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("提示词配置")
                            .font(.headline)
                        
                        TextEditor(text: $systemPrompt)
                            .frame(height: 200)
                            .font(.caption)
                            .border(Color.gray.opacity(0.3))
                        
                        Text("设置 AI 生成回复的提示词")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Button("保存提示词") {
                        UserDefaults.standard.set(systemPrompt, forKey: "system_prompt")
                        alertMessage = "提示词已保存"
                        showAlert = true
                    }
                } header: {
                    Text("提示词")
                }
                
                // Help Links
                Section {
                    Link("获取火山引擎 API Key", destination: URL(string: "https://www.volcengine.com/docs/82379")!)
                        .foregroundColor(.blue)
                    
                    Link("查看使用文档", destination: URL(string: "https://www.volcengine.com/docs/82379")!)
                        .foregroundColor(.blue)
                } header: {
                    Text("帮助")
                }
                
                // About
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("关于 Echo")
                            .font(.headline)
                        Text("版本: 1.1.0")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("本地大模型支持 - 保护隐私，离线可用")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
            .onAppear {
                loadSettings()
            }
            .alert("提示", isPresented: $showAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    func loadSettings() {
        apiKey = UserDefaults.standard.string(forKey: "huoshan_api_key") ?? ""
        llmMode = LLMRouter.shared.mode
        
        let defaultPrompt = """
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
        
        systemPrompt = UserDefaults.standard.string(forKey: "system_prompt") ?? defaultPrompt
    }
    
    func saveAPIKey() {
        guard !apiKey.isEmpty else { return }
        
        isVerifying = true
        verificationResult = nil
        
        UserDefaults.standard.set(apiKey, forKey: "huoshan_api_key")
        
        Task {
            do {
                let testRequest: [String: Any] = [
                    "model": "doubao-seed-1-6-flash-250828",
                    "input": [
                        [
                            "role": "user",
                            "content": [
                                ["type": "input_text", "text": "hi"]
                            ]
                        ]
                    ]
                ]
                
                guard let url = URL(string: "https://ark.cn-beijing.volces.com/api/v3/responses") else {
                    throw NSError(domain: "", code: -1)
                }
                
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.timeoutInterval = 10.0
                request.httpBody = try JSONSerialization.data(withJSONObject: testRequest)
                
                let (_, response) = try await URLSession.shared.data(for: request)
                
                if let httpResponse = response as? HTTPURLResponse {
                    if httpResponse.statusCode == 200 {
                        verificationResult = "有效"
                        alertMessage = "API Key 保存成功！"
                    } else {
                        verificationResult = "无效"
                        alertMessage = "API Key 验证失败，请检查后重试"
                    }
                }
            } catch {
                verificationResult = "无效"
                alertMessage = "API Key 保存成功，但验证失败: \(error.localizedDescription)"
            }
            
            isVerifying = false
            showAlert = true
        }
    }
    
    func testAPI() {
        isVerifying = true
        verificationResult = nil
        
        Task {
            do {
                let testRequest: [String: Any] = [
                    "model": "doubao-seed-1-6-flash-250828",
                    "input": [
                        [
                            "role": "user",
                            "content": [
                                ["type": "input_text", "text": "hi"]
                            ]
                        ]
                    ]
                ]
                
                guard let url = URL(string: "https://ark.cn-beijing.volces.com/api/v3/responses") else {
                    throw NSError(domain: "", code: -1)
                }
                
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.timeoutInterval = 30.0
                request.httpBody = try JSONSerialization.data(withJSONObject: testRequest)
                
                let (data, response) = try await URLSession.shared.data(for: request)
                
                if let httpResponse = response as? HTTPURLResponse {
                    if httpResponse.statusCode == 200 {
                        verificationResult = "API 测试成功！"
                    } else {
                        let errorMsg = String(data: data, encoding: .utf8) ?? "未知错误"
                        verificationResult = "失败: \(httpResponse.statusCode) - \(errorMsg)"
                    }
                }
            } catch {
                verificationResult = "网络错误: \(error.localizedDescription)"
            }
            
            isVerifying = false
        }
    }
}

#Preview {
    SettingsView()
}