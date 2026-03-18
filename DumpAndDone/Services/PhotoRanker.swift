import UIKit
import Photos
import Vision

/// Scores a batch of PHAssets and returns them sorted best-first.
actor PhotoRanker {

    /// Maximum photos to return as top picks.
    static func topPickCount(for total: Int) -> Int {
        total < 20 ? 3 : 5
    }

    /// Load full-size UIImage from a PHAsset.
    func loadImage(asset: PHAsset) async throws -> UIImage {
        try await withCheckedThrowingContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = false
            options.isSynchronous = false
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: PHImageManagerMaximumSize,
                contentMode: .default,
                options: options
            ) { image, info in
                if let error = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: error)
                } else if let image {
                    continuation.resume(returning: image)
                } else {
                    continuation.resume(throwing: RankerError.imageLoadFailed)
                }
            }
        }
    }

    /// Score a single UIImage. Returns a value in [0, 1].
    func score(image: UIImage) async -> Double {
        guard let cgImage = image.cgImage else { return 0 }

        if #available(iOS 18, *) {
            return await scoreAesthetics(cgImage: cgImage)
        } else {
            return await scoreFallback(cgImage: cgImage)
        }
    }

    // MARK: - iOS 18+ Aesthetics API

    @available(iOS 18, *)
    private func scoreAesthetics(cgImage: CGImage) async -> Double {
        do {
            let request = CalculateImageAestheticsScoresRequest()
            let handler = ImageRequestHandler(cgImage)
            let observation = try await request.perform(on: handler)
            guard !observation.isUtility else { return 0.1 }
            // overallScore is in -1…1; normalize to 0…1
            let normalized = (observation.overallScore + 1.0) / 2.0
            return Double(normalized)
        } catch {
            return await scoreFallback(cgImage: cgImage)
        }
    }

    // MARK: - iOS 16/17 Fallback (face quality + saliency-based blur proxy)

    private func scoreFallback(cgImage: CGImage) async -> Double {
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        var faceScore: Double = 0.5
        var saliencyScore: Double = 0.5

        // Face quality
        let faceRequest = VNDetectFaceCaptureQualityRequest()
        if let _ = try? handler.perform([faceRequest]),
           let obs = faceRequest.results?.first,
           let quality = obs.faceCaptureQuality {
            faceScore = Double(quality)
        }

        // Saliency as proxy for sharpness/interest
        let saliencyRequest = VNGenerateAttentionBasedSaliencyImageRequest()
        if let _ = try? handler.perform([saliencyRequest]),
           let obs = saliencyRequest.results?.first {
            // salientObjects count and confidence give rough quality signal
            let confidence = obs.salientObjects?.first?.confidence ?? 0
            saliencyScore = Double(confidence).clamped(to: 0...1)
        }

        // Weighted blend: face quality matters more when faces are detected
        return (faceScore * 0.6 + saliencyScore * 0.4)
    }

    // MARK: - Main Entry Point

    /// Rank assets concurrently and return top picks with loaded images.
    func rank(assets: [PHAsset]) async -> [RankedPhoto] {
        var results: [(asset: PHAsset, image: UIImage, score: Double)] = []

        await withTaskGroup(of: (PHAsset, UIImage, Double)?.self) { group in
            let maxConcurrent = 4
            var index = 0

            func addNextTask() {
                guard index < assets.count else { return }
                let asset = assets[index]
                index += 1
                group.addTask {
                    guard let image = try? await self.loadImage(asset: asset) else { return nil }
                    let s = await self.score(image: image)
                    return (asset, image, s)
                }
            }

            // Seed initial tasks
            for _ in 0..<min(maxConcurrent, assets.count) { addNextTask() }

            for await result in group {
                if let r = result {
                    results.append(r)
                }
                addNextTask()
            }
        }

        let sorted = results.sorted { $0.score > $1.score }
        let topCount = Self.topPickCount(for: assets.count)
        return sorted.prefix(topCount).map { item in
            // Normalize scores so the best = 1.0
            let maxScore = sorted.first?.score ?? 1.0
            let normalized = maxScore > 0 ? item.score / maxScore : item.score
            return RankedPhoto(
                id: item.asset.localIdentifier,
                asset: item.asset,
                image: item.image,
                score: normalized
            )
        }
    }
}

enum RankerError: Error {
    case imageLoadFailed
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
