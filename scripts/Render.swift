import SwiftUI
import AppKit

// Compile only for producing documentation with synthetic, read-only state.
@main struct Render {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        let fake = Power(read:{ .normal },write:{ _ in fatalError() })
        for mode in [Mode.normal, .awake] {
            let content = MainView(model: Controller(power: fake, preview: mode))
                .environment(\.colorScheme,mode == .normal ? .light : .dark)
            let renderer = ImageRenderer(content:content)
            renderer.scale = 2
            guard let cg = renderer.cgImage, let data = NSBitmapImageRep(cgImage:cg).representation(using:.png,properties:[:]) else { throw CocoaError(.fileWriteUnknown) }
            try data.write(to:URL(fileURLWithPath:mode == .normal ? "docs/normal.png" : "docs/awake.png"))
        }
    }
}
