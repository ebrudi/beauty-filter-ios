import CoreImage
import UIKit
import CoreImage.CIFilterBuiltins

final class BeautyFilterEngine {
    private let context = CIContext()

    func renderPreview(from uiImage: UIImage, smoothness: Double, brightness: Double) -> UIImage? {
        let source = uiImage.cgImage.map { CIImage(cgImage: $0) } ?? CIImage(image: uiImage)
        guard let input = source else { return nil }

        let clampedSmooth = max(0.0, min(1.0, smoothness))
        let clampedBright = max(-0.3, min(0.3, brightness))
        let extent = input.extent

        var result = input

        if clampedSmooth > 0.001 {
            let blur = CIFilter.gaussianBlur()
            blur.inputImage = input.clampedToExtent()
            blur.radius = Float(clampedSmooth * 5.0)

            if let blurred = blur.outputImage?.cropped(to: extent) {
                let composite = CIFilter.sourceOverCompositing()
                composite.inputImage = blurred
                composite.backgroundImage = input
                if let composited = composite.outputImage {
                    result = composited
                }
            }
        }

        let controls = CIFilter.colorControls()
        controls.inputImage = result
        controls.brightness = Float(clampedBright)
        controls.saturation = 1.05
        controls.contrast = 1.03

        let finalImage = controls.outputImage ?? result
        guard let cgImage = context.createCGImage(finalImage, from: extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: uiImage.scale, orientation: uiImage.imageOrientation)
    }
}
