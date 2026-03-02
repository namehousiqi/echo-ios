import SwiftUI

struct OnboardingView: View {
    @Binding var isCompleted: Bool
    
    var body: some View {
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
            
            // Steps
            VStack(alignment: .leading, spacing: 24) {
                StepRow(number: 1, title: "安装快捷指令", description: "点击下方按钮添加到 Siri")
                StepRow(number: 2, title: "设置轻点背面", description: "进入系统设置 > 辅助功能 > 触控 > 轻点背面")
                StepRow(number: 3, title: "开始使用", description: "在聊天界面轻敲手机背部两下")
            }
            .padding(.horizontal, 24)
            
            Spacer()
            
            // Install Button
            Button(action: installShortcut) {
                HStack {
                    Image(systemName: "bolt.fill")
                    Text("添加到 Siri")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(12)
            }
            .padding(.horizontal, 24)
            
            // Open Settings Button
            Button(action: openSettings) {
                Text("打开系统设置")
                    .font(.subheadline)
                    .foregroundColor(.blue)
            }
            .padding(.bottom, 32)
        }
    }
    
    func installShortcut() {
        // 通过 URL Scheme 打开快捷指令应用
        if let url = URL(string: "shortcuts://") {
            UIApplication.shared.open(url)
        }
    }
    
    func openSettings() {
        // 打开辅助功能设置
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

struct StepRow: View {
    let number: Int
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 28, height: 28)
                Text("\(number)")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 4) {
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
    OnboardingView(isCompleted: .constant(false))
}
