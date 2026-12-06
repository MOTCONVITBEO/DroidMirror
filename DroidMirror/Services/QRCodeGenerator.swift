import Foundation
import CoreImage
import AppKit

enum QRCodeGenerator {
    static func pairingPayload(serviceName: String, password: String) -> String {
        "WIFI:T:ADB;S:\(serviceName);P:\(password);;"
    }

    static func generate(serviceName: String, password: String, size: CGFloat = 220) -> NSImage? {
        let payload = pairingPayload(serviceName: serviceName, password: password)
        return generateImage(from: payload, size: size)
    }

    static func generateImage(from string: String, size: CGFloat = 220) -> NSImage? {
        guard let data = string.data(using: .utf8),
              let filter = CIFilter(name: "CIQRCodeGenerator") else {
            return nil
        }

        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")

        guard let outputImage = filter.outputImage else {
            return nil
        }

        let extent = outputImage.extent.integral
        guard extent.width > 0, extent.height > 0 else {
            return nil
        }

        let scale = max(1, floor(size / extent.width))
        let targetWidth = Int(extent.width * scale)
        let targetHeight = Int(extent.height * scale)

        let context = CIContext(options: nil)
        guard let cgImage = context.createCGImage(outputImage, from: extent) else {
            return nil
        }

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let bitmapContext = CGContext(
                  data: nil,
                  width: targetWidth,
                  height: targetHeight,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: colorSpace,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return nil
        }

        bitmapContext.interpolationQuality = .none
        bitmapContext.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))

        guard let scaledCGImage = bitmapContext.makeImage() else {
            return nil
        }

        return NSImage(cgImage: scaledCGImage, size: NSSize(width: targetWidth, height: targetHeight))
    }
}
