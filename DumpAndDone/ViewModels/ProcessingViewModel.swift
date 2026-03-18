import Foundation
import Photos
import UIKit

@MainActor
class ProcessingViewModel: ObservableObject {

    enum Phase: Equatable {
        case idle
        case ranking(progress: Double)   // 0…1
        case filtering
        case done
        case error(String)
    }

    @Published var phase: Phase = .idle
    @Published var topPhotos: [RankedPhoto] = []
    @Published var selectedFilter: FilterPreset = .fuji

    private let ranker = PhotoRanker()
    private let filterEngine = FilterEngine()

    // MARK: - Main Flow

    /// Call with selected PHAssets and current Pro status.
    func process(assets: [PHAsset], isPro: Bool) async {
        guard !assets.isEmpty else { return }
        phase = .ranking(progress: 0)

        // Rank photos
        let ranked = await ranker.rank(assets: assets)

        phase = .filtering

        // Apply default filter
        var withFilters: [RankedPhoto] = []
        for var photo in ranked {
            photo.filteredImage = filterEngine.apply(selectedFilter, to: photo.image)
            withFilters.append(photo)
        }

        topPhotos = withFilters
        phase = .done
    }

    // MARK: - Filter Change

    func applyFilter(_ preset: FilterPreset) {
        selectedFilter = preset
        Task {
            var updated: [RankedPhoto] = []
            for var photo in topPhotos {
                photo.filteredImage = filterEngine.apply(preset, to: photo.image)
                updated.append(photo)
            }
            topPhotos = updated
        }
    }

    // MARK: - Save

    func savePhoto(_ photo: RankedPhoto) async {
        let image = photo.filteredImage ?? photo.image
        await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }
    }

    func reset() {
        topPhotos = []
        phase = .idle
    }
}
