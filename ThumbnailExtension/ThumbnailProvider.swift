import QuickLookThumbnailing
import SPRParser
import CoreGraphics

class ThumbnailProvider: QLThumbnailProvider {
    
    override func provideThumbnail(
        for request: QLFileThumbnailRequest,
        _ handler: @escaping (QLThumbnailReply?, Error?) -> Void
    ) {
        let data: Data
        do {
            data = try Data(contentsOf: request.fileURL)
        } catch {
            handler(nil, error)
            return
        }
        
        let frames = SPRParser.parse(data: data)
        
        guard let frame = frames.first(where: { $0.width > 0 && $0.height > 0 }),
              let cgImage = frame.cgImage else {
            handler(nil, nil)
            return
        }
        
        let imageSize = CGSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
        
        let reply = QLThumbnailReply(
            contextSize: request.maximumSize,
            drawing: { (context: CGContext) -> Bool in
                let scaleX = request.maximumSize.width / imageSize.width
                let scaleY = request.maximumSize.height / imageSize.height
                let scale = min(scaleX, scaleY)
                
                let scaledWidth = imageSize.width * scale
                let scaledHeight = imageSize.height * scale
                let x = (request.maximumSize.width - scaledWidth) / 2
                let y = (request.maximumSize.height - scaledHeight) / 2
                
                context.draw(cgImage, in: CGRect(x: x, y: y, width: scaledWidth, height: scaledHeight))
                return true
            }
        )
        
        reply.extensionBadge = "SPR"
        
        handler(reply, nil)
    }
}
