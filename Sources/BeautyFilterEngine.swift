import CoreImage
import UIKit

final class BeautyFilterEngine {
    private let context = CIContext()

    func renderPreview(from uiImage: UIImage, smoothness: Double, brightness: Double) -> UIImage? {
        let baseImage: CIImage?
        if let cgImage = uiImage.cgImage {
            baseImage = CIImage(cgImage: cgImage)
        } else {
            baseImage = CIImage(image: uiImage)
        }
        guard let input = baseImage else { return nil }

        let clampedSmooth = max(0.0, min(1.0, smoothness))
        let clampedBright = max(-0.3, min(0.3, brightness))
        let extent = input.extent

        let composedImage: CIImage
        if clampedSmooth > 0.001,
           let blurFilter = CIFilter(name: "CIGaussianBlur"),
           let compositeFilter = CIFilter(name: "CISourceOverCompositing") {
            blurFilter.setValue(input.clampedToExtent(), forKey: kCIInputImageKey)
            blurFilter.setValue(clampedSmooth * 5.0, forKey: kCIInputRadiusKey)
            if let blurred = blurFilter.outputImage?.cropped(to: extent) {
                compositeFilter.setValue(blurred, forKey: kCIInputImageKey)
                compositeFilter.setValue(input, forKey: kCIInputBackgroundKey)
                composedImage = compositeFilter.outputImage ?? input
            } else {
                composedImage = input
            }
        } else {
            composedImage = input
        }

        let outputImage: CIImage
        if let colorFilter = CIFilter(name: "CIColorControls") {
            colorFilter.setValue(composedImage, forKey: kCIInputImageKey)
            colorFilter.setValue(clampedBright, forKey: kCIInputBrightnessKey)
            colorFilter.setValue(1.05, forKey: kCIInputSaturationKey)
            colorFilter.setValue(1.03, forKey: kCIInputContrastKey)
            outputImage = colorFilter.outputImage ?? composedImage
        } else {
            outputImage = composedImage
        }

        guard let cgImage = context.createCGImage(outputImage, from: extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: uiImage.scale, orientation: uiImage.imageOrientation)
    }
}
