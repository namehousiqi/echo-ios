# Echo 产品技术设计文档 (MVP)

## 1. 系统架构设计

### 1.1 整体架构图 (纯iOS版本)

```
┌─────────────────────────────────────────────────────────────────────┐
│                           iOS 设备                                   │
│  ┌──────────────┐    ┌──────────────────┐    ┌────────────────┐    │
│  │ 轻点背面触发 │ -> │ Shortcuts 捷径   │ -> │ Echo App Intent│   │
│  │ (Back Tap)   │    │ 截图 + 调用AI    │    │ 处理响应返回   │    │
│  └──────────────┘    └──────────────────┘    └────────────────┘    │
│                                    │                                 │
│                                    ▼                                 │
│                        ┌──────────────────┐                         │
│                        │  火山引擎 (豆包)   │                         │
│                        │  (直接API调用)    │                         │
│                        └──────────────────┘                         │
└─────────────────────────────────────────────────────────────────────┘
```

### 1.2 技术选型总结

| 层次 | 技术选型 | 说明 |
|------|----------|------|
| iOS | Swift 5.9+ | 最低支持 iOS 16.0 |
| iOS Framework | App Intents | iOS 16+ 新特性 |
| AI 大模型 | 火山引擎 (豆包大模型) | iOS 直接调用 |
| 部署 | App Store | 无需服务器 |

---

## 2. iOS 客户端设计

### 2.1 项目结构

```
Echo/
├── App/
│   ├── EchoApp.swift              # App 入口
│   └── AppDelegate.swift          # 生命周期
├── Features/
│   ├── Onboarding/               # 引导页功能
│   │   ├── OnboardingView.swift
│   │   └── OnboardingViewModel.swift
│   └── Shortcuts/                # 快捷指令相关
│       └── ShortcutInstaller.swift
├── Core/
│   ├── Intents/                  # App Intents
│   │   ├── GenerateReplyIntent.swift
│   │   └── IntentDescriptor.swift
│   ├── Services/
│   │   ├── ImageProcessor.swift  # 图片压缩
│   │   └── APIClient.swift        # 网络请求
│   └── Models/
│       └── Reply.swift
├── Resources/
│   ├── Assets.xcassets
│   └── Localizable.strings
└── Shortcuts/                     # 快捷指令模板
    └── EchoReply.shortcut
```

### 2.2 App Intent 核心实现

```swift
// GenerateReplyIntent.swift
import AppIntents
import UIKit

struct GenerateReplyIntent: AppIntent {
    static var title: LocalizedStringResource = "生成智能回复"
    static var description = IntentDescription("分析聊天截图，生成智能回复建议")
    
    @Parameter(title: "截图", description: "需要分析的聊天截图")
    var image: IntentFile
    
    static var parameterSummary: some ParameterSummary {
        Summary("分析\(\.$image)生成回复")
    }
    
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[String]> {
        // 1. 接收图片
        guard let uiImage = UIImage(data: image.data) else {
            return .result(value: ["⚠️ 图片读取失败，请重试"])
        }
        
        // 2. 图片压缩 (长边 1024px)
        let compressedImage = ImageProcessor.compress(image: uiImage, maxEdge: 1024)
        guard let imageBase64 = compressedImage?.jpegData(compressionQuality: 0.8)?.base64EncodedString() else {
            return .result(value: ["⚠️ 图片处理失败"])
        }
        
        // 3. 调用后端 API
        let apiClient = APIClient()
        let response = try await apiClient.generateReply(
            imageBase64: imageBase64,
            userId: UserDefaults.standard.string(forKey: "user_id") ?? UUID().uuidString
        )
        
        // 4. 返回结果
        return .result(value: response.replies)
    }
}

// App Intents 注册
struct EchoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GenerateReplyIntent(),
            phrases: [
                "用 Echo 回复消息",
                "生成回复"
            ],
            shortTitle: "Echo 智能回复",
            systemImageName: "bubble.left.and.bubble.right.fill"
        )
    }
}
```

### 2.3 图片压缩服务

```swift
// ImageProcessor.swift
import UIKit

enum ImageProcessor {
    /// 压缩图片，保持比例，将长边控制在指定像素内
    static func compress(image: UIImage, maxEdge: CGFloat) -> UIImage? {
        let size = image.size
        let ratio = max(size.width, size.height) / maxEdge
        
        if ratio <= 1.0 {
            return image // 无需压缩
        }
        
        let newSize = CGSize(
            width: size.width / ratio,
            height: size.height / ratio
        )
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let compressed = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return compressed
    }
}
```

### 2.4 快捷指令模板生成

```swift
// ShortcutInstaller.swift
import Foundation

enum ShortcutInstaller {
    /// 生成 Echo 快捷指令的 JSON 定义
    /// 用户导入后，会自动配置完整的捷径流程
    static func generateShortcutDefinition() -> Data? {
        let shortcut: [String: Any] = [
            "name": "Echo 智能回复",
            "actions": [
                [
                    "type": "TakeScreenshot",
                    "title": "截图"
                ],
                [
                    "type": "Echo.GenerateReplyIntent",
                    "title": "生成智能回复",
                    "parameters": [
                        ["image": "$1"] // 引用截图结果
                    ]
                ],
                [
                    "type": "ChooseFromList",
                    "title": "选择回复"
                ],
                [
                    "type": "CopyToClipboard",
                    "title": "复制到剪贴板"
                ],
                [
                    "type": "VibrateDevice",
                    "title": "震动反馈"
                ]
            ]
        ]
        
        return try? JSONSerialization.data(withJSONObject: shortcut, options: .prettyPrinted)
    }
}
```

---

## 3. iOS 本地 AI 调用设计

### 3.1 AI 服务集成

由于采用纯 iOS 架构，AI 调用直接在 App Intent 中完成：

```swift
// AIService.swift - 直接调用火山引擎 API
import Foundation

enum AIService {
    private static let apiKey = Bundle.main.object(forInfoDictionaryKey: "DASHSCOPE_API_KEY") as? String ?? ""
    private static let endpoint = "https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation"
    
    /// 直接调用火山引擎生成回复
    static func generateReply(imageBase64: String) async throws -> [String] {
        let request = AIRequest(
            model: "qwen-vl-max",
            input: AIInput(
                messages: [
                    Message(
                        role: "system",
                        content: SystemPrompt.text
                    ),
                    Message(
                        role: "user",
                        content: [
                            ImageContent(image: "data:image/jpeg;base64,\(imageBase64)"),
                            TextContent(text: "这是聊天截图，请生成回复建议。")
                        ]
                    )
                ]
            ),
            parameters: Parameters(
                result_format: "message"
            )
        )
        
        let response = try await sendRequest(request)
        return try parseResponse(response)
    }
}
```

### 3.2 API 密钥管理

- **存储方式**: iOS Keychain (安全) 或 Info.plist (简化版 MVP)
- **获取方式**: 用户在阿里云 DashScope 控制台获取 API Key
- **配置入口**: 引导页提供 API Key 输入框

### 3.3 错误码定义

| 错误码 | 说明 | 返回的默认回复 |
|--------|------|----------------|
| API_KEY_MISSING | 未配置 API Key | "⚠️ 请先在设置中配置 API Key" |
| IMAGE_INVALID | 图片格式无效 | "⚠️ 图片格式不正确，请重试" |
| NOT_CHAT_SCREEN | 非聊天截图 | "❌ 未检测到聊天记录，请在聊天界面使用" |
| NETWORK_ERROR | 网络超时 | "⚠️ 网络开小差了，请再敲两下重试" |
| MODEL_ERROR | 大模型处理失败 | "⚠️ AI 处理失败，请稍后重试" |
| CONTENT_SAFE | 内容安全拦截 | "🔒 对话包含敏感信息，AI 无法处理" |

---

## 4. 本地数据存储

### 4.1 UserDefaults 存储

```swift
enum Storage {
    /// 用户 API Key (实际项目建议用 Keychain)
    static var apiKey: String {
        get { UserDefaults.standard.string(forKey: "api_key") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "api_key") }
    }
    
    /// 用户 ID (设备唯一标识)
    static var userId: String {
        get {
            if let id = UserDefaults.standard.string(forKey: "user_id") {
                return id
            }
            let newId = UUID().uuidString
            UserDefaults.standard.set(newId, forKey: "user_id")
            return newId
        }
    }
    
    /// 是否已完成引导
    static var hasCompletedOnboarding: Bool {
        get { UserDefaults.standard.bool(forKey: "has_completed_onboarding") }
        set { UserDefaults.standard.set(newValue, forKey: "has_completed_onboarding") }
    }
}
```

---

## 5. 大模型 Prompt 设计

### 5.1 System Prompt

```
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
```

### 5.2 用户 Prompt (含图片)

```
这是聊天截图，请生成回复建议。
```

---

## 6. 性能优化策略

### 6.1 延迟优化 (目标: 2-3 秒)

| 优化点 | 方案 | 预期收益 |
|--------|------|----------|
| 图片压缩 | iOS 端压缩到长边 1024px, JPEG 80% | 减少 70% 传输量 |
| API 超时 | 后端设置 8 秒超时 | 避免用户长时间等待 |
| 模型选择 | Qwen-VL-Max (比 Plus 更快) | 首 token 延迟 < 500ms |
| 连接复用 | HTTP Keep-Alive | 减少 TCP 握手 |
| CDN 加速 | 静态资源走 CDN | 图片加载更快 |

### 6.2 可靠性

- **重试机制**: API 请求失败自动重试 2 次
- **降级策略**: 大模型不可用时返回默认回复
- **监控告警**: 错误率 > 5% 自动告警

---

## 7. 安全考虑

### 7.1 数据安全

- **图片不存储**: 后端收到图片后立即处理，处理完立即删除
- **日志脱敏**: 请求日志不记录任何图片内容
- **用户 ID 匿名化**: 可选，不强制要求登录

### 7.2 内容安全

- 大模型内置内容过滤
- 自定义敏感词过滤
- 用户举报机制 (后续版本)

---

## 8. 开发里程碑

| 阶段 | 任务 | 预估时间 |
|------|------|----------|
| Phase 1 | 后端 API + VLM 集成 | 3 天 |
| Phase 2 | iOS App Intent 开发 | 3 天 |
| Phase 3 | Shortcuts 集成 + 引导页 | 2 天 |
| Phase 4 | 测试 + 优化 + 上架 | 3 天 |

**总计: 约 11 个工作日 (MVP)**

---

## 9. 后续迭代方向

- **v0.2**: 专用键盘插件 (解决数据盲区)
- **v0.3**: 自定义回复风格 (幽默/正式/简洁)
- **v0.4**: 支持语音输入
- **v0.5**: 多语言支持

---

*文档版本: v1.0*
*创建日期: 2026-03-02*
