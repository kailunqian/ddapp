import UIKit
import Photos

/// A photo that has been scored by the ranking engine.
struct RankedPhoto: Identifiable {
    let id: String          // PHAsset localIdentifier
    let asset: PHAsset
    var image: UIImage      // Full-size image loaded for display/export
    var score: Double       // Higher is better (normalized 0–1)
    var filteredImage: UIImage?  // Set after filter is applied
}
