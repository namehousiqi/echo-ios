import SwiftUI
import KeychainAccess

struct SettingsView: View {
    @State private var apiKey: String = ""
    @State private var isVerifying: Bool = false
    @State private var verificationResult: String?
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""
    
    private let keychain = Keychain(service: "com.echo.app")
    
    var body: some View {
        NavigationView {
            Form {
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
                    Text("API 配置")
                }
                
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
                    Text("状态")
                }
                
                Section {
                    Link("获取火山引擎 API Key", destination: URL(string: "https://www.volcengine.com/docs/82379")!)
                        .foregroundColor(.blue)
                    
                    Link("查看使用文档", destination: URL(string: "https://www.volcengine.com/docs/82379")!)
                        .foregroundColor(.blue)
                } header: {
                    Text("帮助")
                }
                
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("关于 Echo")
                            .font(.headline)
                        Text("版本: 1.0.0")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("背部敲击无痕回复 - 利用 AI 生成智能回复")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
            .onAppear {
                loadAPIKey()
            }
            .alert("提示", isPresented: $showAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    func loadAPIKey() {
        // 从 UserDefaults 加载（简化版，生产环境建议用 Keychain）
        apiKey = UserDefaults.standard.string(forKey: "huoshan_api_key") ?? ""
    }
    
    func saveAPIKey() {
        guard !apiKey.isEmpty else { return }
        
        isVerifying = true
        verificationResult = nil
        
        // 保存到 UserDefaults
        UserDefaults.standard.set(apiKey, forKey: "huoshan_api_key")
        
        // 验证 API Key 是否有效
        Task {
            do {
                let testRequest: [String: Any] = [
                    "model": "doubao-seed-1-6-flash-250828",
                    "input": [
                        [
                            "role": "user",
                            "content": [
                                [
                                    "type": "input_text",
                                    "text": "hi"
                                ]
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
}

#Preview {
    SettingsView()
}
