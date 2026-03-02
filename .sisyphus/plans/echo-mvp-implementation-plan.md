# Echo MVP 实施工作计划（纯iOS版）

## 项目概述

**项目名称**: Echo - 背部敲击无痕回复
**版本**: v0.1 (MVP)
**架构**: 纯iOS，无需后端服务器
**目标**: 实现通过 iOS 快捷指令触发的 AI 智能回复功能

**核心技术栈**:
- iOS: Swift 5.9+ / SwiftUI + App Intents
- AI: 火山引擎 (豆包大模型) - iOS 直接调用
- 部署: App Store（无需服务器）

**预计工期**: 8 个工作日

---

## 执行策略

### 并行执行 Waves

```
Wave 1 (第1天 - 项目初始化):
├── T1: XcodeGen 项目配置
├── T2: 项目目录结构创建
├── T3: Swift Package 依赖配置
└── T4: SwiftLint 代码规范配置

Wave 2 (第2-3天 - 核心功能):
├── T5: GenerateReplyIntent 实现
├── T6: 图片压缩服务 (ImageProcessor)
├── T7: 火山引擎 API 调用服务
├── T8: Prompt 模板管理
└── T9: 错误处理与降级策略

Wave 3 (第4-5天 - UI与快捷指令):
├── T10: 引导页 UI 开发
├── T11: 设置页 API Key 配置
├── T12: Shortcuts 模板生成
└── T13: App Shortcuts Provider 配置

Wave 4 (第6-7天 - 测试优化):
├── T14: 端到端流程测试
├── T15: 性能测试 (延迟优化)
├── T16: 异常场景测试
└── T17: 真机调试

Wave 5 (第8天 - 上架):
├── T18: App Store 配置
├── T19: 审核资料准备
└── T20: 提交审核
```

---

## Wave 1: 项目初始化（第1天）

### T1: XcodeGen 项目配置

**任务内容**:
- 创建 project.yml 配置文件
- 配置 iOS 16.0+ 部署目标
- 设置 App Intent 框架依赖
- 配置 Swift Package Manager 依赖

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `xcodegen`

**并行化**:
- **可并行**: 是（与 T2, T3, T4）
- **波次**: Wave 1
- **阻塞**: T5, T6, T7
- **依赖**: 无

**验收标准**:
- [ ] XcodeGen 生成成功
- [ ] 项目编译通过

---

### T2: 项目目录结构创建

**任务内容**:
- 创建 Features/ 目录（功能模块）
- 创建 Core/ 目录（核心逻辑）
- 创建 Resources/ 目录（资源文件）
- 创建 Shortcuts/ 目录（快捷指令模板）

**推荐智能体**:
- **分类**: `quick`

**并行化**:
- **可并行**: 是（与 T1, T3, T4）
- **波次**: Wave 1
- **阻塞**: T5, T6, T7
- **依赖**: 无

**验收标准**:
- [ ] 目录结构完整

---

### T3: Swift Package 依赖配置

**任务内容**:
- 添加 KeychainAccess (安全存储 API Key)
- 添加 Kingfisher (图片处理，可选)
- 配置本地 Package.swift

**并行化**:
- **可并行**: 是（与 T1, T2, T4）
- **波次**: Wave 1
- **阻塞**: T5, T6, T7
- **依赖**: T1

**验收标准**:
- [ ] Package 解析成功

---

### T4: SwiftLint 代码规范配置

**任务内容**:
- 配置 .swiftlint.yml
- 设置行长度限制 (120)
- 启用类型名称、函数名称检查
- 添加到 git pre-commit hook

**并行化**:
- **可并行**: 是（与 T1, T2, T3）
- **波次**: Wave 1
- **阻塞**: 无
- **依赖**: 无

**验收标准**:
- [ ] SwiftLint 配置生效

---

## Wave 2: 核心功能（第2-3天）

### T5: GenerateReplyIntent 实现

**任务内容**:
- 实现 GenerateReplyIntent 结构体
- 配置 AppIntent 参数定义 (image: IntentFile)
- 实现 perform() 异步方法
- 添加错误返回值处理

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `swift`, `app-intents`

**并行化**:
- **可并行**: 是（与 T6, T7, T8, T9）
- **波次**: Wave 2
- **阻塞**: T14, T15, T16
- **依赖**: T1, T2

**验收标准**:
- [ ] Intent 可被 Shortcuts 调用
- [ ] 返回字符串数组 [String]

---

### T6: 图片压缩服务

**任务内容**:
- 实现 ImageProcessor.compress() 方法
- 长边压缩算法（目标 1024px）
- JPEG 80% 质量压缩
- Base64 编码转换
- 后台线程处理

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `swift`

**并行化**:
- **可并行**: 是（与 T5, T7, T8, T9）
- **波次**: Wave 2
- **阻塞**: T14, T15
- **依赖**: T1, T2

**验收标准**:
- [ ] 压缩后长边 ≤ 1024px
- [ ] Base64 编码正确

---

### T7: 火山引擎 API 调用服务

**任务内容**:
- 实现 AIService.generateReply() 方法
- 集成火山引擎 HTTP 请求
- 处理 JSON 请求/响应
- 添加超时控制 (8秒)
- 实现 Keychain API Key 读取

**推荐智能体**:
- **分类**: `unspecified-high`
- **技能**: `ios`, `networking`, `ai-integration`

**并行化**:
- **可并行**: 是（与 T5, T6, T8, T9）
- **波次**: Wave 2
- **阻塞**: T14, T15
- **依赖**: T1, T2

**验收标准**:
- [ ] API 调用成功返回结果
- [ ] 超时处理正确

---

### T8: Prompt 模板管理

**任务内容**:
- 创建 SystemPrompt 枚举
- 实现中文 Prompt 模板
- 实现用户 Prompt 生成
- JSON 响应解析

**推荐智能体**:
- **分类**: `unspecified-high`
- **技能**: `prompt-engineering`

**并行化**:
- **可并行**: 是（与 T5, T6, T7, T9）
- **波次**: Wave 2
- **阻塞**: T14
- **依赖**: T1, T2

**验收标准**:
- [ ] Prompt 模板正确加载
- [ ] 正确解析 JSON 响应

---

### T9: 错误处理与降级策略

**任务内容**:
- 定义 ErrorType 枚举
- 实现网络超时降级
- 实现 API 错误降级
- 实现内容安全拦截处理
- 返回用户友好的错误提示

**推荐智能体**:
- **分类**: `unspecified-high`
- **技能**: `error-handling`

**并行化**:
- **可并行**: 是（与 T5, T6, T7, T8）
- **波次**: Wave 2
- **阻塞**: T14, T16
- **依赖**: T1, T2

**验收标准**:
- [ ] 所有异常场景返回正确提示

---

## Wave 3: UI与快捷指令（第4-5天）

### T10: 引导页 UI 开发

**任务内容**:
- 实现 OnboardingView 页面
- 添加功能介绍 GIF/图片
- 添加快捷指令安装按钮
- 添加"轻点背面"设置引导
- 跳转系统设置页面

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `swiftui`, `ui-design`

**并行化**:
- **可并行**: 是（与 T11, T12, T13）
- **波次**: Wave 3
- **阻塞**: T17
- **依赖**: T5, T6, T7

**验收标准**:
- [ ] 引导页 UI 完整展示
- [ ] 快捷指令安装功能可用
- [ ] 跳转设置页面可用

---

### T11: 设置页 API Key 配置

**任务内容**:
- 实现 SettingsView 页面
- API Key 输入框
- Keychain 安全存储
- API Key 验证功能
- 显示当前配置状态

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `swiftui`

**并行化**:
- **可并行**: 是（与 T10, T12, T13）
- **波次**: Wave 3
- **阻塞**: T17
- **依赖**: T5, T7

**验收标准**:
- [ ] API Key 正确保存到 Keychain
- [ ] API Key 验证功能正常

---

### T12: Shortcuts 模板生成

**任务内容**:
- 创建 EchoReply.shortcut 模板
- 实现 ShortcutInstaller 工具类
- 支持用户从 App 导入
- 配置 Shortcut 名称和图标

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `shortcuts`

**并行化**:
- **可并行**: 是（与 T10, T11, T13）
- **波次**: Wave 3
- **阻塞**: T17
- **依赖**: T5

**验收标准**:
- [ ] .shortcut 文件可正常导入
- [ ] 快捷指令流程完整

---

### T13: App Shortcuts Provider 配置

**任务内容**:
- 实现 EchoShortcuts AppShortcutsProvider
- 配置 AppShortcut 短语
- 设置系统图标
- 集成到主 App 入口

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `app-intents`

**并行化**:
- **可并行**: 是（与 T10, T11, T12）
- **波次**: Wave 3
- **阻塞**: T17
- **依赖**: T5

**验收标准**:
- [ ] Siri 建议显示正常

---

## Wave 4: 测试优化（第6-7天）

### T14: 端到端流程测试

**任务内容**:
- Shortcuts 触发测试
- 图片压缩链路测试
- AI API 调用测试
- 结果返回测试

**推荐智能体**:
- **分类**: `unspecified-high`
- **技能**: `testing`, `qa`

**并行化**:
- **可并行**: 是（与 T15, T16, T17）
- **波次**: Wave 4
- **阻塞**: T19
- **依赖**: T5, T6, T7, T8, T9

**验收标准**:
- [ ] 完整流程跑通
- [ ] 返回 3 条回复建议

---

### T15: 性能测试

**任务内容**:
- 测试 API 响应延迟
- 测试图片压缩性能
- 测试内存占用
- 优化瓶颈

**推荐智能体**:
- **分类**: `unspecified-high`
- **技能**: `performance-testing`

**并行化**:
- **可并行**: 是（与 T14, T16, T17）
- **波次**: Wave 4
- **阻塞**: T19
- **依赖**: T6, T7

**验收标准**:
- [ ] 总延迟 < 5秒

---

### T16: 异常场景测试

**任务内容**:
- 测试无 API Key 场景
- 测试网络超时场景
- 测试无效图片场景
- 测试内容安全拦截

**推荐智能体**:
- **分类**: `unspecified-high`
- **技能**: `testing`, `qa`

**并行化**:
- **可并行**: 是（与 T14, T15, T17）
- **波次**: Wave 4
- **阻塞**: T19
- **依赖**: T9

**验收标准**:
- [ ] 所有异常场景返回正确提示

---

### T17: 真机调试

**任务内容**:
- 真机安装测试
- "轻点背面"触发测试
- 快捷指令流程测试
- UI 显示验证

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `debugging`

**并行化**:
- **可并行**: 是（与 T14, T15, T16）
- **波次**: Wave 4
- **阻塞**: T18, T19
- **依赖**: T10, T11, T12, T13

**验收标准**:
- [ ] 真机测试通过

---

## Wave 5: 上架（第8天）

### T18: App Store 配置

**任务内容**:
- 创建 App Store Connect 应用
- 配置 App 信息
- 上传屏幕截图
- 设置 App 定价和分发

**推荐智能体**:
- **分类**: `visual-engineering`
- **技能**: `ios`, `app-store`

**并行化**:
- **可并行**: 是（与 T19, T20）
- **波次**: Wave 5
- **阻塞**: 无
- **依赖**: T17

**验收标准**:
- [ ] App Store 应用创建成功

---

### T19: 审核资料准备

**任务内容**:
- 准备审核截图
- 编写 App 描述
- 准备测试账号（可选）
- 检查合规性问题

**推荐智能体**:
- **分类**: `writing`
- **技能**: `documentation`

**并行化**:
- **可并行**: 是（与 T18, T20）
- **波次**: Wave 5
- **阻塞**: 无
- **依赖**: T14, T15, T16

**验收标准**:
- [ ] 审核资料准备完成

---

### T20: 提交审核

**任务内容**:
- 构建发布版本
- 上传至 App Store Connect
- 提交审核
- 监控审核状态

**推荐智能体**:
- **分类**: `unspecified-high`
- **技能**: `deployment`

**并行化**:
- **可并行**: 是（与 T18, T19）
- **波次**: Wave 5
- **阻塞**: 无
- **依赖**: T18, T19

**验收标准**:
- [ ] 审核提交成功

---

## 最终验收

### 验收命令
```bash
# 在 Shortcuts App 中手动测试
1. 轻点背面两下
2. 选择 "Echo 智能回复"
3. 验证返回 3 条回复建议
```

### 成功标准
- [ ] iOS 快捷指令可正常调用
- [ ] AI 响应时间 < 5秒
- [ ] 错误场景返回正确提示
- [ ] App Store 审核通过
