import AVFoundation
import CoreGraphics
import CoreImage
import CoreVideo
import ImageIO
import UIKit
import UniformTypeIdentifiers
import Vision

struct ProcessedStickerImage {
    let data: Data
    let width: Int
    let height: Int
    let fileExtension: String
}

enum ImageProcessor {
    // Renders a square image that satisfies MSSticker limits (PNG preferred, JPEG fallback).
    static func renderStickerImage(
        source: UIImage,
        zoom: CGFloat,
        offset: CGPoint,
        targetSize: CGFloat = 618
    ) -> ProcessedStickerImage? {
        let size = CGSize(width: targetSize, height: targetSize)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let sourceHasAlpha = hasAlpha(source)

        let image = renderer.image { ctx in
            UIColor.clear.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            let minScale = max(size.width / source.size.width, size.height / source.size.height)
            let scale = max(minScale, minScale * zoom)

            let drawSize = CGSize(
                width: source.size.width * scale,
                height: source.size.height * scale
            )

            let origin = CGPoint(
                x: (size.width - drawSize.width) / 2 + offset.x,
                y: (size.height - drawSize.height) / 2 + offset.y
            )

            source.draw(in: CGRect(origin: origin, size: drawSize))
        }

        guard let data = image.pngData() else { return nil }

        if data.count > 500_000 {
            if let pngDownsampled = downsamplePNG(image: image, maxBytes: 500_000) {
                return pngDownsampled
            }
            // JPEG strips alpha, so only use it for non-transparent images.
            if !sourceHasAlpha {
                return compressJPEG(image: image, maxBytes: 500_000)
            }
            if let transparentCompressed = compressTransparentPNG(image: image, maxBytes: 500_000) {
                return transparentCompressed
            }
            return nil
        }

        return ProcessedStickerImage(
            data: data,
            width: Int(targetSize),
            height: Int(targetSize),
            fileExtension: "png"
        )
    }

    private static func downsamplePNG(image: UIImage, maxBytes: Int) -> ProcessedStickerImage? {
        var currentSize: CGFloat = 618
        while currentSize >= 300 {
            let format = UIGraphicsImageRendererFormat.default()
            format.opaque = false
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: currentSize, height: currentSize), format: format)
            let resized = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: CGSize(width: currentSize, height: currentSize)))
            }
            if let data = resized.pngData(), data.count <= maxBytes {
                return ProcessedStickerImage(
                    data: data,
                    width: Int(currentSize),
                    height: Int(currentSize),
                    fileExtension: "png"
                )
            }
            currentSize -= 24
        }
        return nil
    }

    private static func compressJPEG(image: UIImage, maxBytes: Int) -> ProcessedStickerImage? {
        var currentSize: CGFloat = 618
        while currentSize >= 300 {
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: currentSize, height: currentSize))
            let resized = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: CGSize(width: currentSize, height: currentSize)))
            }

            var quality: CGFloat = 0.92
            while quality >= 0.35 {
                if let data = resized.jpegData(compressionQuality: quality), data.count <= maxBytes {
                    return ProcessedStickerImage(
                        data: data,
                        width: Int(currentSize),
                        height: Int(currentSize),
                        fileExtension: "jpg"
                    )
                }
                quality -= 0.08
            }
            currentSize -= 24
        }
        return nil
    }

    // Keeps transparency while reducing PNG size via posterization + downscaling.
    private static func compressTransparentPNG(image: UIImage, maxBytes: Int) -> ProcessedStickerImage? {
        var currentSize: CGFloat = 618
        let step: CGFloat = 12

        // Phase 1: preserve full color fidelity and reduce size via pure downscaling.
        while currentSize >= 300 {
            let format = UIGraphicsImageRendererFormat.default()
            format.opaque = false
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: currentSize, height: currentSize), format: format)
            let resized = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: CGSize(width: currentSize, height: currentSize)))
            }

            if let raw = resized.pngData(), raw.count <= maxBytes {
                return ProcessedStickerImage(
                    data: raw,
                    width: Int(currentSize),
                    height: Int(currentSize),
                    fileExtension: "png"
                )
            }
            currentSize -= step
        }

        // Phase 2 (last resort): very mild posterization only.
        let posterizeLevels: [Float] = [128, 96, 80, 64]
        currentSize = 618
        while currentSize >= 300 {
            let format = UIGraphicsImageRendererFormat.default()
            format.opaque = false
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: currentSize, height: currentSize), format: format)
            let resized = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: CGSize(width: currentSize, height: currentSize)))
            }

            for level in posterizeLevels {
                guard let posterized = posterizedImage(resized, levels: level) else { continue }
                if let data = posterized.pngData(), data.count <= maxBytes {
                    return ProcessedStickerImage(
                        data: data,
                        width: Int(currentSize),
                        height: Int(currentSize),
                        fileExtension: "png"
                    )
                }
            }

            currentSize -= step
        }

        return nil
    }

    static func renderAnimatedStickerGIF(
        videoURL: URL,
        zoom: CGFloat,
        offset: CGPoint
    ) -> ProcessedStickerImage? {
        let durationCandidates: [Double] = [2.0, 1.5, 1.2, 1.0, 0.8, 0.6]
        let fpsCandidates: [Int] = [8, 7, 6, 5, 4, 3]
        let sizeCandidates: [CGFloat] = [512, 460, 420, 380, 340, 300]
        let posterizeCandidates: [Float?] = [nil, 128, 96, 80, 64, 48, 32]

        for posterizeLevel in posterizeCandidates {
            for duration in durationCandidates {
                for fps in fpsCandidates {
                    for side in sizeCandidates {
                        if let gifData = generateGIF(
                            from: videoURL,
                            side: side,
                            fps: fps,
                            duration: duration,
                            zoom: zoom,
                            offset: offset,
                            posterizeLevel: posterizeLevel
                        ), gifData.count <= 500_000 {
                            return ProcessedStickerImage(
                                data: gifData,
                                width: Int(side),
                                height: Int(side),
                                fileExtension: "gif"
                            )
                        }
                    }
                }
            }
        }

        return nil
    }

    @available(iOS 17.0, *)
    static func autoCutoutSubject(from source: UIImage) -> UIImage? {
        let normalized = normalizedImage(source)
        guard let cgImage = normalized.cgImage else { return nil }

        let handler = VNImageRequestHandler(cgImage: cgImage)

        do {
            // First choice: salient foreground instance cutout (Apple-like behavior).
            let request = VNGenerateForegroundInstanceMaskRequest()
            try handler.perform([request])
            if let observation = request.results?.first, !observation.allInstances.isEmpty {
                let maskedBuffer = try observation.generateMaskedImage(
                    ofInstances: observation.allInstances,
                    from: handler,
                    croppedToInstancesExtent: false
                )
                if let image = uiImage(from: maskedBuffer, scale: normalized.scale, orientation: .up) {
                    return image
                }
            }

            // Fallback: person segmentation for photos where salient-instance mask misses.
            let segmentation = VNGeneratePersonSegmentationRequest()
            segmentation.qualityLevel = .balanced
            segmentation.outputPixelFormat = kCVPixelFormatType_OneComponent8

            try handler.perform([segmentation])
            guard let maskObservation = segmentation.results?.first else { return nil }

            return applyMask(sourceImage: normalized, maskBuffer: maskObservation.pixelBuffer)
        } catch {
            return nil
        }
    }

    private static func applyMask(sourceImage: UIImage, maskBuffer: CVPixelBuffer) -> UIImage? {
        guard let sourceCI = CIImage(image: sourceImage) else { return nil }
        let maskCI = CIImage(cvPixelBuffer: maskBuffer)

        let scaleX = sourceCI.extent.width / max(maskCI.extent.width, 1)
        let scaleY = sourceCI.extent.height / max(maskCI.extent.height, 1)
        let scaledMask = maskCI.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

        let transparentBackground = CIImage(color: .clear).cropped(to: sourceCI.extent)

        guard let blend = CIFilter(name: "CIBlendWithMask") else { return nil }
        blend.setValue(sourceCI, forKey: kCIInputImageKey)
        blend.setValue(transparentBackground, forKey: kCIInputBackgroundImageKey)
        blend.setValue(scaledMask, forKey: kCIInputMaskImageKey)
        guard let output = blend.outputImage else { return nil }

        let context = CIContext(options: nil)
        guard let outputCG = context.createCGImage(output, from: sourceCI.extent) else { return nil }
        return UIImage(cgImage: outputCG, scale: sourceImage.scale, orientation: .up)
    }

    private static func uiImage(from pixelBuffer: CVPixelBuffer, scale: CGFloat, orientation: UIImage.Orientation) -> UIImage? {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext(options: nil)
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: scale, orientation: orientation)
    }

    private static func normalizedImage(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up { return image }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private static func posterizedImage(_ image: UIImage, levels: Float) -> UIImage? {
        guard let ciInput = CIImage(image: image) else { return nil }
        guard let filter = CIFilter(name: "CIColorPosterize") else { return nil }

        filter.setValue(ciInput, forKey: kCIInputImageKey)
        filter.setValue(levels, forKey: "inputLevels")

        guard let output = filter.outputImage else { return nil }
        let context = CIContext(options: nil)
        guard let cg = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cg, scale: image.scale, orientation: .up)
    }

    private static func hasAlpha(_ image: UIImage) -> Bool {
        guard let alphaInfo = image.cgImage?.alphaInfo else { return false }
        switch alphaInfo {
        case .first, .last, .premultipliedFirst, .premultipliedLast:
            return true
        default:
            return false
        }
    }

    private static func generateGIF(
        from videoURL: URL,
        side: CGFloat,
        fps: Int,
        duration: Double,
        zoom: CGFloat,
        offset: CGPoint,
        posterizeLevel: Float?
    ) -> Data? {
        let asset = AVURLAsset(url: videoURL)
        let totalDuration = CMTimeGetSeconds(asset.duration)
        guard totalDuration.isFinite, totalDuration > 0 else { return nil }

        let clipDuration = min(duration, totalDuration)
        let frameCount = max(2, Int(clipDuration * Double(fps)))
        let delay = 1.0 / Double(fps)

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("gif")

        guard let destination = CGImageDestinationCreateWithURL(
            tempURL as CFURL,
            UTType.gif.identifier as CFString,
            frameCount,
            nil
        ) else { return nil }

        let gifProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFLoopCount: 0
            ]
        ]
        CGImageDestinationSetProperties(destination, gifProps as CFDictionary)

        let frameProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: delay
            ]
        ]

        for i in 0..<frameCount {
            let seconds = min(Double(i) / Double(fps), clipDuration)
            let time = CMTime(seconds: seconds, preferredTimescale: 600)

            guard let cgFrame = try? generator.copyCGImage(at: time, actualTime: nil) else { continue }
            let frameImage = UIImage(cgImage: cgFrame)
            let rendered = renderFrame(
                source: frameImage,
                side: side,
                zoom: zoom,
                offset: offset,
                posterizeLevel: posterizeLevel
            )
            guard let outCG = rendered.cgImage else { continue }
            CGImageDestinationAddImage(destination, outCG, frameProps as CFDictionary)
        }

        guard CGImageDestinationFinalize(destination) else { return nil }
        defer { try? FileManager.default.removeItem(at: tempURL) }
        return try? Data(contentsOf: tempURL)
    }

    private static func renderFrame(
        source: UIImage,
        side: CGFloat,
        zoom: CGFloat,
        offset: CGPoint,
        posterizeLevel: Float?
    ) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)

        let rendered = renderer.image { ctx in
            UIColor.clear.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))

            let minScale = max(side / source.size.width, side / source.size.height)
            let scale = max(minScale, minScale * zoom)
            let drawSize = CGSize(width: source.size.width * scale, height: source.size.height * scale)
            let origin = CGPoint(
                x: (side - drawSize.width) / 2 + offset.x,
                y: (side - drawSize.height) / 2 + offset.y
            )
            source.draw(in: CGRect(origin: origin, size: drawSize))
        }

        guard let level = posterizeLevel else { return rendered }
        return posterizedImage(rendered, levels: level) ?? rendered
    }
}
