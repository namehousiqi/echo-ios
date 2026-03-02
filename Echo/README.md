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
# 进入项目目录
cd C:/workplace/echo-app

# 生成 Xcode 项目
xcodegen generate

# 用 Xcode 打开
open Echo.xcodeproj
```

或在 Xcode 中：
1. File → Open → 选择 `Echo.xcodeproj`
2. 选择模拟器或真机
3. 按 Cmd + R 运行

### 3. 配置 API Key

应用运行后：
1. 点击「设置 API Key」按钮
2. 输入您的火山引擎 API Key
3. 点击「保存」
4. 系统会自动验证 Key 是否有效

---

## 使用流程

### 方法一：快捷指令 App

1. 打开 iOS 「快捷指令」App
2. 点击「创建快捷指令」
3. 添加操作：
   - 「获取屏幕截图」
   - 「运行 Echo 捷径」（在快捷指令库中找到）
   - 「从列表中选择」
   - 「拷贝到剪贴板」
   - 「震动」
4. 保存快捷指令

### 方法二：轻点背面（推荐）

1. 打开 iOS 「设置」
2. 前往「辅助功能」→「触控」→「轻点背面」
3. 选择您刚创建的快捷指令
4. 在微信/短信等聊天界面
5. 轻敲手机背部两下
6. 从列表中选择回复
7. 自动复制到剪贴板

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

---

## 项目结构

```
Echo/
├── App/
│   ├── main.swift              # App 入口
│   └── ContentView.swift       # 主界面
├── Core/
│   ├── AIService.swift         # 火山引擎 API
│   ├── EchoShortcuts.swift    # Siri 集成
│   ├── GenerateReplyIntent.swift # App Intent
│   └── ImageProcessor.swift   # 图片压缩
├── Features/
│   ├── Onboarding/            # 引导页
│   └── Settings/              # 设置页
└── Info.plist
```

---

## 技术细节

- **AI 模型**: doubao-seed-1-6-flash-250828
- **API 端点**: https://ark.cn-beijing.volces.com/api/v3/responses
- **超时设置**: 8 秒
- **图片压缩**: 长边 1024px, JPEG 80%

---

## 更新日志

### v1.0.0 (当前版本)
- 初始版本
- 支持火山引擎 VL 模型
- 快捷指令集成
- 引导页 + 设置页
