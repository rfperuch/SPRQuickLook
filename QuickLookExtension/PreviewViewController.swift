import Cocoa
import Quartz
import SPRParser

class PreviewViewController: NSViewController, QLPreviewingController {
    
    private let imageView = NSImageView()
    
    override func loadView() {
        view = NSView()
        view.addSubview(imageView)
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: view.topAnchor),
            imageView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.imageAlignment = .alignCenter
        imageView.wantsLayer = true
    }
    
    func preparePreviewOfFile(at url: URL) async throws {
        let data = try Data(contentsOf: url)
        let frames = SPRParser.parse(data: data)
        
        guard let frame = frames.first(where: { $0.width > 0 && $0.height > 0 }),
              let cgImage = frame.cgImage else {
            throw NSError(domain: "SPRQuickLook", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Could not decode SPR file"
            ])
        }
        
        let size = NSSize(width: CGFloat(frame.width), height: CGFloat(frame.height))
        let image = NSImage(cgImage: cgImage, size: size)
        
        await MainActor.run {
            imageView.image = image
            preferredContentSize = size
        }
    }
}
