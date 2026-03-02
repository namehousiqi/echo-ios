import UIKit

/// 图片处理服务
enum ImageProcessor {
    /// 压缩图片，保持比例，将长边控制在指定像素内
    /// - Parameters:
    ///   - image: 原始图片
    ///   - maxEdge: 最大边像素值
    /// - Returns: 压缩后的图片
    static func compress(image: UIImage, maxEdge: CGFloat) -> UIImage? {
        let size = image.size
        let ratio = max(size.width, size.height) / maxEdge
        
        if ratio <= 1.0 {
            return image // 无需压缩
        }
        
        let newSize = CGSize(
            width: size.width / ratio,
            height: size.height / ratio
        )
        
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let compressed = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return compressed
    }
    
    /// 将图片转换为 Base64 编码
    /// - Parameter image: 图片
    /// - Returns: Base64 字符串 (data:image/jpeg;base64,...)
    static func toBase64(_ image: UIImage, quality: CGFloat = 0.8) -> String? {
        guard let data = image.jpegData(compressionQuality: quality) else {
            return nil
        }
        return data.base64EncodedString()
    }
}
