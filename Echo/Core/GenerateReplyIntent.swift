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
        
        // Check if any AI service is available
        let status = LLMRouter.shared.getServiceStatus()
        if !status.localAvailable && !status.cloudAvailable {
            return .result(value: ["⚠️ 请先下载模型或配置 API Key"])
        }
        
        // Use LLMRouter to handle local/cloud selection
        let replies = await LLMRouter.generateReplyForIntent(imageData: compressedData)
        
        // Copy first reply to clipboard
        if let first = replies.first, !first.hasPrefix("⚠️") {
            UIPasteboard.general.string = first
        }
        
        return .result(value: replies)
    }
}