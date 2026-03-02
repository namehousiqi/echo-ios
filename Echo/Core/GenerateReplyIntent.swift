import AppIntents
import UIKit

struct GenerateReplyIntent: AppIntent {
    static var title: LocalizedStringResource = "生成智能回复"
    static var description = IntentDescription("分析聊天截图，生成回复并复制")
    
    static var openAppWhenRun: Bool = false
    
    @Parameter(title: "截图")
    var image: IntentFile?
    
    static var parameterSummary: some ParameterSummary {
        Summary("分析截图生成回复")
    }
    
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[String]> {
        guard let imageFile = image else {
            return .result(value: ["⚠️ 未收到截图"])
        }
        
        let imageData = imageFile.data
        
        guard !imageData.isEmpty else {
            return .result(value: ["⚠️ 图片数据为空"])
        }
        
        guard let uiImage = UIImage(data: imageData),
              let compressed = ImageProcessor.compress(image: uiImage, maxEdge: 1024),
              let compressedData = compressed.jpegData(compressionQuality: 0.8) else {
            return .result(value: ["⚠️ 图片处理失败"])
        }
        
        let apiKey = UserDefaults.standard.string(forKey: "huoshan_api_key") ?? ""
        if apiKey.isEmpty {
            return .result(value: ["⚠️ 请先在 App 内设置 API Key"])
        }
        
        do {
            let replies = try await AIService.generateReply(imageData: compressedData)
            if let first = replies.first {
                UIPasteboard.general.string = first
            }
            return .result(value: replies)
        } catch let error as AIService.AIError {
            return .result(value: error.defaultReplies)
        } catch {
            return .result(value: ["⚠️ 错误: \(error.localizedDescription)"])
        }
    }
}
