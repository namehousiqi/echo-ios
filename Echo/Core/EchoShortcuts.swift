import AppIntents

/// App Shortcuts Provider
/// 提供 Siri 快捷指令集成
struct EchoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GenerateReplyIntent(),
            phrases: [
                "用 Echo 回复消息",
                "生成回复",
                "Echo 智能回复"
            ],
            shortTitle: "Echo 智能回复",
            systemImageName: "bubble.left.and.bubble.right.fill"
        )
    }
}
