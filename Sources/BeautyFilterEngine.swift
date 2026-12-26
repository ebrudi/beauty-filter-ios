import CoreImage
import UIKit

final class BeautyFilterEngine {
    private let context = CIContext(options: [.useSoftwareRenderer: false])

    func renderPreview(from uiImage: UIImage, smoothness: Double, brightness: Double) -> UIImage? {
        let baseCIImage: CIImage?
        if let cgImage = uiImage.cgImage {
            baseCIImage = CIImage(cgImage: cgImage)
        } else {
            baseCIImage = CIImage(image: uiImage)
        }
        guard let ciImage = baseCIImage else { return nil }

        let clampedSmooth = max(0, min(1, smoothness))
        let clampedBright = max(-0.3, min(0.3, brightness))

        let blurred = ciImage
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: clampedSmooth * 5.0])
            .cropped(to: ciImage.extent)

        let blended = blurred.applyingFilter(
            "CISourceOverCompositing",
            parameters: [
                kCIInputImageKey: blurred,
                kCIInputBackgroundKey: ciImage
            ]
        )

        let adjusted = blended.applyingFilter(
            "CIColorControls",
            parameters: [
                kCIInputImageKey: blended,
                kCIInputBrightnessKey: clampedBright,
                kCIInputSaturationKey: 1.05,
                kCIInputContrastKey: 1.03
            ]
        )

        guard let cgImage = context.createCGImage(adjusted, from: ciImage.extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: uiImage.scale, orientation: uiImage.imageOrientation)
    }
}
