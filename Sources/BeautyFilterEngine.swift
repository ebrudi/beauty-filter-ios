import CoreImage
import UIKit

final class BeautyFilterEngine {
    private let context = CIContext(options: [.useSoftwareRenderer: false])

    func renderPreview(from uiImage: UIImage, smoothness: Double, brightness: Double) -> UIImage? {
        let ciImage: CIImage?
        if let cgImage = uiImage.cgImage {
            ciImage = CIImage(cgImage: cgImage)
        } else {
            ciImage = CIImage(image: uiImage)
        }
        guard let input = ciImage else { return nil }

        let clampedSmooth = max(0.0, min(1.0, smoothness))
        let clampedBright = max(-0.3, min(0.3, brightness))
        let extent = input.extent

        let blurred = input
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [
                kCIInputRadiusKey: clampedSmooth * 5.0
            ])
            .cropped(to: extent)

        let blended = blurred.applyingFilter("CISourceOverCompositing", parameters: [
            kCIInputBackgroundKey: input
        ])

        let adjusted = blended.applyingFilter("CIColorControls", parameters: [
            kCIInputBrightnessKey: clampedBright,
            kCIInputSaturationKey: 1.05,
            kCIInputContrastKey: 1.03
        ])

        guard let cgImage = context.createCGImage(adjusted, from: extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: uiImage.scale, orientation: uiImage.imageOrientation)
    }
}
