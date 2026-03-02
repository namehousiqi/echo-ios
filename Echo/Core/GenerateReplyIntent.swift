import AppIntents
import UIKit

/// 生成智能回复的 App Intent
/// 供 iOS 快捷指令调用
struct GenerateReplyIntent: AppIntent {
    static var title: LocalizedStringResource = "生成智能回复"
    static var description = IntentDescription("分析聊天截图，生成智能回复建议")
    
    static var openAppWhenRun: Bool = false
    
    @Parameter(title: "截图", description: "需要分析的聊天截图")
    var image: IntentFile?
    
    static var parameterSummary: some ParameterSummary {
        Summary("分析截图生成回复")
    }
    
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[String]> {
        // 1. 检查是否有图片
        guard let imageFile = image,
              let imageData = try? Data(contentsOf: imageFile.fileURL),
              let uiImage = UIImage(data: imageData) else {
            return .result(value: ["⚠️ 图片读取失败，请重试"])
        }
        
        // 2. 图片压缩
        let compressedImage = ImageProcessor.compress(image: uiImage, maxEdge: 1024)
        guard let compressed = compressedImage,
              let imageBase64 = compressed.jpegData(compressionQuality: 0.8)?.base64EncodedString() else {
            return .result(value: ["⚠️ 图片处理失败"])
        }
        
        // 3. 调用 AI 生成回复
        do {
            let replies = try await AIService.generateReply(imageBase64: imageBase64)
            return .result(value: replies)
        } catch let error as AIService.AIError {
            return .result(value: error.defaultReplies)
        } catch {
            return .result(value: ["⚠️ 网络开小差了，请再敲两下重试"])
        }
    }
}
