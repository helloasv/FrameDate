import UIKit
import SwiftUI

/// The two bundled illustration sheets are watercolors scanned on white.
/// Recover a premultiplied, translucent ink layer at display scale. No backdrop
/// RGB is stored here, so the same image also works when WidgetKit tints it.
enum WatercolorPaper {
    static func separate(_ original: CGImage) -> UIImage? {
        let width = original.width, height = original.height
        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let layout = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: space, bitmapInfo: layout),
              let memory = context.data else { return nil }
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(original, in: CGRect(x: 0, y: 0, width: width, height: height))
        let pixel = memory.assumingMemoryBound(to: UInt8.self)
        let inset = max(2, min(width, height) / 16)
        let ramp = (0...inset).map { distance -> Int in
            let t = Double(distance) / Double(inset)
            return Int((255 * t * t * (3 - 2 * t)).rounded())
        }
        for y in 0..<height {
            let vertical = ramp[min(inset, min(y, height - 1 - y))]
            for x in 0..<width {
                let i = (y * width + x) * 4
                let red = Int(pixel[i]), green = Int(pixel[i+1]), blue = Int(pixel[i+2])
                let low = min(red, min(green, blue))
                let density = 255 - low
                let chroma = max(red, max(green, blue)) - low
                // Keep dark ink and saturated pigments opaque. Subtract the
                // white matte from each component before reducing its alpha.
                let alpha = min(255, max(0, (density - 3) * 3 + chroma))
                let matte = 255 - alpha
                let edge = vertical * ramp[min(inset, min(x, width - 1 - x))] / 255
                pixel[i] = UInt8(max(0, red - matte) * edge / 255)
                pixel[i+1] = UInt8(max(0, green - matte) * edge / 255)
                pixel[i+2] = UInt8(max(0, blue - matte) * edge / 255)
                pixel[i+3] = UInt8(alpha * edge / 255)
            }
        }
        guard let result = context.makeImage() else { return nil }
        return UIImage(cgImage: result)
    }
}

struct WatercolorArt: View {
    let image: UIImage
    var body: some View {
        Image(uiImage: image).resizable().aspectRatio(1.5, contentMode: .fit).accessibilityHidden(true)
    }
}
