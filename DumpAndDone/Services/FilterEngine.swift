import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// Applies film-style CIFilter chains to a UIImage.
struct FilterEngine {
    private let context = CIContext(options: [.useSoftwareRenderer: false])

    func apply(_ preset: FilterPreset, to image: UIImage) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }
        let filtered: CIImage
        switch preset {
        case .fuji:  filtered = fuji(ciImage)
        case .kodak: filtered = kodak(ciImage)
        case .bw:    filtered = bw(ciImage)
        case .warm:  filtered = warm(ciImage)
        case .cool:  filtered = cool(ciImage)
        }
        return render(filtered, originalOrientation: image.imageOrientation) ?? image
    }

    // MARK: - Presets

    private func fuji(_ input: CIImage) -> CIImage {
        // Slightly muted saturation, warm tint, vignette, subtle fade
        var img = input
        img = colorControls(img, saturation: 0.80, brightness: 0.0, contrast: 1.05)
        img = temperatureAndTint(img, neutral: CIVector(x: 6500, y: 0), targetNeutral: CIVector(x: 6500, y: 0))
        img = vignette(img, intensity: 0.35, radius: 1.5)
        img = fade(img, amount: 0.07)
        img = addGrain(img, intensity: 0.03)
        return img
    }

    private func kodak(_ input: CIImage) -> CIImage {
        // Punchy contrast, warm highlights, slight grain
        var img = input
        img = colorControls(img, saturation: 0.90, brightness: 0.02, contrast: 1.12)
        img = temperatureAndTint(img, neutral: CIVector(x: 6200, y: 0), targetNeutral: CIVector(x: 6200, y: 0))
        img = vignette(img, intensity: 0.22, radius: 1.2)
        img = addGrain(img, intensity: 0.025)
        return img
    }

    private func bw(_ input: CIImage) -> CIImage {
        // Desaturate, boost contrast, strong vignette
        var img = input
        img = colorMonochrome(img, color: CIColor(red: 0.5, green: 0.5, blue: 0.5), intensity: 1.0)
        img = colorControls(img, saturation: 0, brightness: 0, contrast: 1.18)
        img = vignette(img, intensity: 0.45, radius: 1.8)
        return img
    }

    private func warm(_ input: CIImage) -> CIImage {
        var img = input
        img = colorControls(img, saturation: 0.88, brightness: 0.02, contrast: 1.0)
        img = temperatureAndTint(img, neutral: CIVector(x: 5000, y: 0), targetNeutral: CIVector(x: 5000, y: 0))
        return img
    }

    private func cool(_ input: CIImage) -> CIImage {
        var img = input
        img = colorControls(img, saturation: 0.85, brightness: -0.01, contrast: 1.0)
        img = temperatureAndTint(img, neutral: CIVector(x: 8000, y: 0), targetNeutral: CIVector(x: 8000, y: 0))
        return img
    }

    // MARK: - Filter Helpers

    private func colorControls(_ img: CIImage, saturation: Double, brightness: Double, contrast: Double) -> CIImage {
        let filter = CIFilter.colorControls()
        filter.inputImage = img
        filter.saturation = Float(saturation)
        filter.brightness = Float(brightness)
        filter.contrast = Float(contrast)
        return filter.outputImage ?? img
    }

    private func temperatureAndTint(_ img: CIImage, neutral: CIVector, targetNeutral: CIVector) -> CIImage {
        guard let filter = CIFilter(name: "CITemperatureAndTint") else { return img }
        filter.setValue(img, forKey: kCIInputImageKey)
        filter.setValue(neutral, forKey: "inputNeutral")
        filter.setValue(targetNeutral, forKey: "inputTargetNeutral")
        return filter.outputImage ?? img
    }

    private func vignette(_ img: CIImage, intensity: Double, radius: Double) -> CIImage {
        let filter = CIFilter.vignette()
        filter.inputImage = img
        filter.intensity = Float(intensity)
        filter.radius = Float(radius)
        return filter.outputImage ?? img
    }

    private func colorMonochrome(_ img: CIImage, color: CIColor, intensity: Double) -> CIImage {
        let filter = CIFilter.colorMonochrome()
        filter.inputImage = img
        filter.color = color
        filter.intensity = Float(intensity)
        return filter.outputImage ?? img
    }

    private func fade(_ img: CIImage, amount: Double) -> CIImage {
        // Lift shadows by blending a white overlay at low opacity
        guard let filter = CIFilter(name: "CIColorMatrix") else { return img }
        let a = Float(1.0 - amount)
        let b = Float(amount)
        filter.setValue(img, forKey: kCIInputImageKey)
        filter.setValue(CIVector(x: CGFloat(a), y: 0, z: 0, w: 0), forKey: "inputRVector")
        filter.setValue(CIVector(x: 0, y: CGFloat(a), z: 0, w: 0), forKey: "inputGVector")
        filter.setValue(CIVector(x: 0, y: 0, z: CGFloat(a), w: 0), forKey: "inputBVector")
        filter.setValue(CIVector(x: CGFloat(b), y: CGFloat(b), z: CGFloat(b), w: 0), forKey: "inputBiasVector")
        return filter.outputImage ?? img
    }

    private func addGrain(_ img: CIImage, intensity: Double) -> CIImage {
        guard let noiseFilter = CIFilter(name: "CIRandomGenerator"),
              let noiseImage = noiseFilter.outputImage else { return img }

        // Crop noise to image size
        let croppedNoise = noiseImage.cropped(to: img.extent)

        // Desaturate noise to grey
        guard let monoFilter = CIFilter(name: "CIColorMonochrome") else { return img }
        monoFilter.setValue(croppedNoise, forKey: kCIInputImageKey)
        monoFilter.setValue(CIColor(red: 0.5, green: 0.5, blue: 0.5), forKey: kCIInputColorKey)
        monoFilter.setValue(1.0, forKey: kCIInputIntensityKey)
        guard let greyNoise = monoFilter.outputImage else { return img }

        // Blend at low intensity using screen blending
        guard let blendFilter = CIFilter(name: "CIScreenBlendMode") else { return img }
        // Scale noise intensity via opacity workaround
        let scaledNoise = greyNoise.applyingFilter("CIColorControls", parameters: [
            kCIInputSaturationKey: 0,
            kCIInputBrightnessKey: -(1.0 - intensity),
            kCIInputContrastKey: 1.0
        ])
        blendFilter.setValue(scaledNoise, forKey: kCIInputImageKey)
        blendFilter.setValue(img, forKey: kCIInputBackgroundImageKey)
        return blendFilter.outputImage ?? img
    }

    // MARK: - Rendering

    private func render(_ ciImage: CIImage, originalOrientation: UIImage.Orientation) -> UIImage? {
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: 1.0, orientation: originalOrientation)
    }
}
