import AppKit
import Foundation

@main struct Icon {
    static func main() throws {
        guard let image = NSImage(contentsOfFile:"Resources/Laptop.svg") else { throw CocoaError(.fileReadCorruptFile) }
        for pt in [16,32,128,256,512] {
            for scale in [1,2] {
                let n = pt * scale
                let surface = NSBitmapImageRep(bitmapDataPlanes:nil, pixelsWide:n, pixelsHigh:n, bitsPerSample:8, samplesPerPixel:4, hasAlpha:true, isPlanar:false, colorSpaceName:.deviceRGB, bytesPerRow:0, bitsPerPixel:0)!
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:surface)
                NSGraphicsContext.current?.imageInterpolation = .high
                image.draw(in:NSRect(x:0,y:0,width:n,height:n),from:.zero,operation:.sourceOver,fraction:1)
                NSGraphicsContext.restoreGraphicsState()
                let suffix = scale == 1 ? "" : "@2x"
                try surface.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:".build/Laptop.iconset/icon_\(pt)x\(pt)\(suffix).png"))
            }
        }
    }
}
