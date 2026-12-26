import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import Vision

struct FaceWarpParams: Equatable {
    var eyeScale: Float = 0.0        // -0.3 ... +0.5
    var lipScale: Float = 0.0        // -0.3 ... +0.5
    var noseSlim: Float = 0.0        //  0.0 ... +0.5
    var faceSlim: Float = 0.0        //  0.0 ... +0.5
    var smoothness: Float = 0.35     //  0.0 ...  1.0
    var brightness: Float = 0.05     // -0.3 ... +0.3

    static let natural = FaceWarpParams(eyeScale: 0.12, lipScale: 0.10, noseSlim: 0.12, faceSlim: 0.12, smoothness: 0.35, brightness: 0.05)
    static let dollEyes = FaceWarpParams(eyeScale: 0.32, lipScale: 0.14, noseSlim: 0.18, faceSlim: 0.18, smoothness: 0.45, brightness: 0.08)
    static let plumpLips = FaceWarpParams(eyeScale: 0.06, lipScale: 0.35, noseSlim: 0.08, faceSlim: 0.10, smoothness: 0.35, brightness: 0.06)
    static let vShape = FaceWarpParams(eyeScale: 0.10, lipScale: 0.08, noseSlim: 0.22, faceSlim: 0.35, smoothness: 0.40, brightness: 0.05)
    static let reset = FaceWarpParams(eyeScale: 0, lipScale: 0, noseSlim: 0, faceSlim: 0, smoothness: 0, brightness: 0)
}

struct BrushStroke: Identifiable {
    let id = UUID()
    var normalizedPoints: [CGPoint] // 0...1 arası görünüm koordinatı
    var radius: Float = 0.12
    var strength: Float = 0.25
}

final class BeautyFilterEngine {
    private let context = CIContext(options: [.useSoftwareRenderer: false])

    func detectFaceLandmarks(in cgImage: CGImage) -> VNFaceLandmarks2D? {
        let request = VNDetectFaceLandmarksRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])
        return (request.results?.first as? VNFaceObservation)?.landmarks
    }

    func renderPreview(
        from uiImage: UIImage,
        params: FaceWarpParams,
        strokes: [BrushStroke]
    ) -> UIImage? {
        guard let cgImage = uiImage.cgImage else { return nil }
        let input = CIImage(cgImage: cgImage)
        let extent = input.extent

        // Adım 1: Landmark'ları al (ileride Metal warp kernel'e merkez noktaları geçmek için)
        _ = detectFaceLandmarks(in: cgImage)

        // Adım 2: Yumuşatma + karışım
        var current = input
        if params.smoothness > 0.01 {
            let blur = CIFilter.gaussianBlur()
            blur.inputImage = input.clampedToExtent()
            blur.radius = params.smoothness * 5.0
            if let blurred = blur.outputImage?.cropped(to: extent) {
                let comp = CIFilter.sourceOverCompositing()
                comp.inputImage = blurred
                comp.backgroundImage = input
                current = comp.outputImage ?? current
            }
        }

        // Adım 3: Renk/aydınlatma
        let controls = CIFilter.colorControls()
        controls.inputImage = current
        controls.brightness = params.brightness
        controls.saturation = 1.05
        controls.contrast = 1.03
        current = controls.outputImage ?? current

        // Not: `params.eyeScale`, `lipScale`, `noseSlim`, `faceSlim` ve `strokes`
        // gerçek piksel bükme (liquify) için Metal CIKernel/compute shader'a bağlanmalı.
        guard let outCG = context.createCGImage(current, from: extent) else { return nil }
        return UIImage(cgImage: outCG, scale: uiImage.scale, orientation: uiImage.imageOrientation)
    }
}
