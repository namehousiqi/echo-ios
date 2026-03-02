import SwiftUI
import UIKit

struct ContentView: View {
    @AppStorage("has_completed_onboarding") private var hasCompletedOnboarding: Bool = false
    @State private var showSettings: Bool = false
    @State private var isProcessing: Bool = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                if isProcessing {
                    ProgressView("正在生成回复...")
                } else {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                        .padding(.top, 60)
                    
                    VStack(spacing: 8) {
                        Text("Echo")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("智能回复，一敲即达")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .leading, spacing: 16) {
                        InstructionRow(icon: "1.circle.fill", title: "截屏", description: "在微信聊天界面截屏")
                        InstructionRow(icon: "2.circle.fill", title: "拷贝", description: "长按图片 → 拷贝")
                        InstructionRow(icon: "3.circle.fill", title: "捷径", description: "双击背面或运行 Echo 捷径")
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer()
                    
                    VStack(spacing: 12) {
                        Button(action: openShortcuts) {
                            HStack {
                                Image(systemName: "bolt.fill")
                                Text("运行 Echo 捷径")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                        }
                        
                        NavigationLink(destination: SettingsView(), isActive: $showSettings) {
                            HStack {
                                Image(systemName: "key.fill")
                                Text("设置 API Key")
                            }
                            .font(.subheadline)
                            .foregroundColor(.blue)
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer()
                }
            }
            .navigationDestination(isPresented: $hasCompletedOnboarding) { }
            .onAppear {
                checkClipboard()
            }
        }
    }
    
    func openShortcuts() {
        if let url = URL(string: "shortcuts://") {
            UIApplication.shared.open(url)
        }
    }
    
    func checkClipboard() {
        guard UIPasteboard.general.image != nil else { return }
        
        isProcessing = true
        
        guard let clipboardImage = UIPasteboard.general.image,
              let compressed = ImageProcessor.compress(image: clipboardImage, maxEdge: 1024),
              let imageData = compressed.jpegData(compressionQuality: 0.8) else {
            isProcessing = false
            return
        }
        
        Task {
            do {
                let replies = try await AIService.generateReply(imageData: imageData)
                if let first = replies.first {
                    UIPasteboard.general.string = first
                }
            } catch {
                print("Error: \(error)")
            }
            isProcessing = false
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


