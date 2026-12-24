import CoreImage
import UIKit

final class BeautyFilterEngine {
    private let context = CIContext(options: [.useSoftwareRenderer: false])

    func renderPreview(from uiImage: UIImage, smoothness: Double, brightness: Double) -> UIImage? {
        guard let ciImage = CIImage(image: uiImage) else { return nil }

        let clampedSmooth = max(0, min(1, smoothness))
        let clampedBright = max(-0.3, min(0.3, brightness))

        let blurred = ciImage
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: clampedSmooth * 5.0])
            .cropped(to: ciImage.extent)

        let blended = blurred.applyingFilter(
            "CISourceOverCompositing",
            parameters: [kCIInputBackgroundKey: ciImage]
        )

        let adjusted = blended.applyingFilter(
            "CIColorControls",
            parameters: [
                kCIInputBrightnessKey: clampedBright,
                kCIInputSaturationKey: 1.05,
                kCIInputContrastKey: 1.03
            ]
        )

        guard let cgImage = context.createCGImage(adjusted, from: ciImage.extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: uiImage.scale, orientation: uiImage.imageOrientation)
    }
}
