import AppIntents

/// App Shortcuts Provider
/// 提供 Siri 快捷指令集成
struct EchoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GenerateReplyIntent(),
            phrases: [
                "用 \(.applicationName) 回复消息",
                "\(.applicationName) 智能回复"
            ],
            shortTitle: "Echo 智能回复",
            systemImageName: "bubble.left.and.bubble.right.fill"
        )
    }
}
