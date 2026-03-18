import SwiftUI

struct PhotoDetailView: View {
    let photo: RankedPhoto
    @ObservedObject var processingVM: ProcessingViewModel
    @EnvironmentObject var storeVM: StoreViewModel

    @State private var showPaywall = false
    @State private var saved = false
    @State private var shareItem: UIImage?
    @Environment(\.dismiss) private var dismiss

    var displayImage: UIImage {
        photo.filteredImage ?? photo.image
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Main image
                GeometryReader { geo in
                    Image(uiImage: displayImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                }

                Divider()

                // Filter carousel
                FilterCarouselView(
                    selected: $processingVM.selectedFilter,
                    isPro: storeVM.isPro,
                    onSelect: { processingVM.applyFilter($0) },
                    onLockedTap: { showPaywall = true }
                )

                // Actions
                HStack(spacing: 24) {
                    // Save
                    Button {
                        Task {
                            await processingVM.savePhoto(photo)
                            saved = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { saved = false }
                        }
                    } label: {
                        Label(saved ? "Saved!" : "Save", systemImage: saved ? "checkmark.circle.fill" : "square.and.arrow.down")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    // Share
                    ShareLink(item: Image(uiImage: displayImage), preview: SharePreview("My best shot")) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                            )
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView().environmentObject(storeVM)
        }
    }
}
