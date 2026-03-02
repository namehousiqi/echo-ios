# Echo iOS 应用使用指南

## 环境要求

- iOS 16.0+
- Xcode 15.0+

## 快速开始

### 1. 获取 API Key

1. 访问 [火山引擎控制台](https://www.volcengine.com/docs/82379)
2. 注册/登录账号
3. 创建 API Key（需要开通 ARK 服务）

### 2. 构建项目

```bash
cd echo-ios
xcodegen generate
open Echo.xcodeproj
```

在 Xcode 中：
1. File → Open → 选择 `Echo.xcodeproj`
2. 连接 iPhone 或选择模拟器
3. 按 Cmd + R 运行

### 3. 配置 API Key

应用运行后：
1. 点击「设置 API Key」
2. 输入火山引擎 API Key
3. 点击「保存」
4. 可点击「测试 API」验证

---

## 使用流程

### 快捷指令（推荐）

1. 打开 iOS 「快捷指令」App
2. 创建新快捷指令
3. 添加操作：
   - **「获取最新截屏」**
   - **「运行 Echo 捷径」** → 点击红色参数框，选择「最新截屏」
4. 保存

### 轻点背面（更便捷）

1. 打开 iOS 「设置」→ 「辅助功能」→ 「触控」→ 「轻点背面」
2. 选择刚创建的快捷指令
3. 在微信聊天界面截屏
4. 双击背面
5. 回复自动复制到剪贴板
6. 长按输入框 → 粘贴 → 发送

---

## 配置提示词

在「设置」页面可以自定义 AI 回复的提示词：
1. 点击「设置 API Key」
2. 找到「提示词」部分
3. 编辑提示词
4. 点击「保存提示词」

---

## 故障排除

### API Key 无效
- 确保已在火山引擎控制台开通 ARK 服务
- 检查 API Key 是否正确复制

### 网络超时
- 确保手机已连接互联网
- 尝试切换 WiFi/移动网络

### 快捷指令找不到
- 确保应用已安装并运行过一次
- 在快捷指令 App 中搜索「Echo」

### 提示没有权限
- 首次运行快捷指令时允许照片权限

---

## 项目结构

```
Echo/
├── App/
│   ├── EchoApp.swift           # App 入口
│   ├── ContentView.swift       # 主界面
│   └── SceneDelegate.swift     # 场景代理
├── Core/
│   ├── AIService.swift         # 火山引擎 API
│   ├── EchoShortcuts.swift     # Siri 集成
│   ├── GenerateReplyIntent.swift # App Intent
│   └── ImageProcessor.swift    # 图片压缩
├── Features/
│   ├── Onboarding/             # 引导页
│   └── Settings/               # 设置页
└── Info.plist
```

---

## 技术细节

- **AI 模型**: doubao-seed-1-6-flash-250828
- **API 端点**: https://ark.cn-beijing.volces.com/api/v3/responses
- **文件上传**: https://ark.cn-beijing.volces.com/api/v3/files
- **超时设置**: 30 秒
- **图片压缩**: 长边 1024px, JPEG 80%
- **Thinking 模式**: 已禁用

---

## 更新日志

### v1.1.0
- 快捷指令直接传递截图给 App
- 支持文件上传方式调用 AI
- 可自定义提示词
- 禁用 thinking 模式
- 优化网络超时

### v1.0.0
- 初始版本
- 支持火山引擎 VL 模型
- 快捷指令集成
- 引导页 + 设置页
