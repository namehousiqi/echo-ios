# Echo 本地大模型集成计划

## TL;DR

> **目标**: 为 Echo iOS 应用添加本地大模型推理能力，基于 llama.cpp 从 HuggingFace 下载模型，完全离线运行，保护隐私。

> **核心功能**:
> - 本地 LLM 推理 (llama.cpp)
> - HuggingFace 模型下载
> - 多模型切换
> - 本地/云端双模式

> **预计工作量**: Medium | **并行执行**: YES

---

## 背景

### 现有系统
- **平台**: iOS 16.0+, SwiftUI
- **现有 AI**: 火山引擎 API (云端)
- **架构**: App/ + Core/ + Features/

### 用户需求
- **核心目标**: 隐私安全 - 截图不上传云端
- **目标设备**: iPhone 13+ (A15/A16/A17)
- **模型**: 1-3B 参数小模型

---

## 技术方案

### 推荐模型
| 模型 | 参数 | 量化 | 大小 | 中文能力 |
|------|------|------|------|----------|
| Qwen2.5-1.5B | 1.5B | Q4_K_M | ~1GB | ⭐⭐⭐⭐⭐ |
| MiniCPM-2B | 2B | Q4_K_M | ~1.5GB | ⭐⭐⭐⭐⭐ |
| Llama-3.2-3B | 3B | Q4_K_M | ~2GB | ⭐⭐⭐⭐ |

### 集成方案
- **llama.cpp**: XCFramework 方式集成 (官方支持)
- **Swift 封装**: llama.swift 包
- **模型格式**: GGUF

---

## 功能范围

### IN (包含)
- [x] llama.cpp iOS 集成
- [x] HuggingFace 模型下载
- [x] 多模型切换
- [x] 本地/云端模式切换
- [x] 统一提示词配置 (复用现有)
- [x] 模型管理 (下载/删除)

### OUT (明确排除)
- [ ] 微调/训练功能
- [ ] 多模态输入 (图片/音频)
- [ ] 模型评估/基准测试 UI
- [ ] 云端模型同步
- [ ] 自定义模型导入

---

## Guardrails

| 限制项 | 推荐值 |
|--------|--------|
| 最大内存 | 1.5GB |
| 最大模型存储 | 2GB |
| 最小可用存储 | 500MB |
| 下载超时 | 10 分钟/模型 |
| 推理超时 | 30 秒 |
| 最低 iOS | 16.0+ |

---

## 验收标准

### 功能验收
- [ ] 模型从 HuggingFace 下载成功
- [ ] 模型在 10 秒内加载完成
- [ ] 推理输出正常生成
- [ ] 云端 fallback 正常工作
- [ ] 设置持久化正常

### 边界情况
- [ ] 下载中断处理 (删除/重试)
- [ ] 存储空间不足处理
- [ ] 内存不足警告处理
- [ ] App 后台/前台切换处理

---

## 执行策略

### Wave 1 (基础架构)
- [ ] 1. 项目配置更新 (添加 llama.cpp 依赖)
- [ ] 2. 创建 LocalLLMService 协议
- [ ] 3. 实现 llama.cpp 封装层
- [ ] 4. 创建 ModelManager 模型管理器

### Wave 2 (下载功能)
- [ ] 5. HuggingFace API 集成
- [ ] 6. 模型下载器实现
- [ ] 7. 下载进度 UI
- [ ] 8. 模型存储管理

### Wave 3 (核心推理)
- [ ] 9. 本地推理服务实现
- [ ] 10. 提示词处理 (复用现有)
- [ ] 11. 响应流式处理
- [ ] 12. 本地/云端切换逻辑

### Wave 4 (UI 集成)
- [ ] 13. 模型选择 UI
- [ ] 14. 设置页集成
- [ ] 15. 下载管理 UI

### Wave 5 (测试验收)
- [ ] 16. 功能验证
- [ ] 17. 边界测试
- [ ] 18. 清理优化

---

## 提交策略

- Wave 1: `feat(local-llm): add llama.cpp integration`
- Wave 2: `feat(local-llm): add model download`
- Wave 3: `feat(local-llm): add inference engine`
- Wave 4: `feat(local-llm): add model selection UI`
- Wave 5: `fix(local-llm): verification and polish`

---

## 成功标准

### 验证命令
- [ ] 模型下载成功: `llama.cpp 加载 GGUF 文件无报错`
- [ ] 推理正常: `输入提示词，返回有效输出`
- [ ] 模式切换: `本地/云端切换生效`
- [ ] 设置持久化: `重启 App 后配置保留`

### 最终检查
- [ ] 所有 IN 范围功能实现
- [ ] 所有 OUT 范围未实现
- [ ] Guardrails 满足
- [ ] 边界情况处理完整