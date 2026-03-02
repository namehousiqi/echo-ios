import SwiftUI

struct ContentView: View {
    @AppStorage("has_completed_onboarding") private var hasCompletedOnboarding: Bool = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Logo
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                    .padding(.top, 60)
                
                // Title
                VStack(spacing: 8) {
                    Text("Echo")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("智能回复，一敲即达")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Instructions
                VStack(alignment: .leading, spacing: 16) {
                    InstructionRow(
                        icon: "1.circle.fill",
                        title: "轻点背面",
                        description: "在聊天界面轻敲手机背部两下"
                    )
                    
                    InstructionRow(
                        icon: "2.circle.fill",
                        title: "AI 生成回复",
                        description: "自动分析截图，生成智能回复"
                    )
                    
                    InstructionRow(
                        icon: "3.circle.fill",
                        title: "点击复制",
                        description: "选择回复自动复制到剪贴板"
                    )
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Action Buttons
                VStack(spacing: 12) {
                    Button(action: openShortcuts) {
                        HStack {
                            Image(systemName: "bolt.fill")
                            Text("打开快捷指令")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                    }
                    
                    Button(action: openSettings) {
                        HStack {
                            Image(systemName: "gear")
                            Text("设置 API Key")
                        }
                        .font(.subheadline)
                        .foregroundColor(.blue)
                    }
                }
                .padding(.horizontal, 24)
                
                Spacer()
            }
            .navigationDestination(isPresented: $hasCompletedOnboarding) {
                // Onboarding completed, show main view
            }
        }
    }
    
    func openShortcuts() {
        if let url = URL(string: "shortcuts://") {
            UIApplication.shared.open(url)
        }
    }
    
    func openSettings() {
        // Navigate to settings or open URL
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

struct InstructionRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    ContentView()
}
