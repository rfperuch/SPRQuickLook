import SwiftUI

@main
struct SPRQuickLookApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.stack")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            
            Text("SPR QuickLook")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("SPR file viewer for macOS")
                .font(.body)
                .foregroundColor(.secondary)
            
            Text("This app provides QuickLook preview and thumbnails for SPR files.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
        .frame(minWidth: 300, minHeight: 250)
    }
}
