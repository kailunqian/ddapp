import SwiftUI

struct ResultsView: View {
    @ObservedObject var processingVM: ProcessingViewModel
    @EnvironmentObject var storeVM: StoreViewModel
    @EnvironmentObject var appState: AppState

    @State private var selectedPhoto: RankedPhoto?
    @State private var showPaywall = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch processingVM.phase {
                case .ranking, .filtering:
                    ProcessingView(phase: processingVM.phase)

                case .done:
                    doneView

                case .error(let msg):
                    ContentUnavailableView(msg, systemImage: "xmark.circle")

                case .idle:
                    ProgressView()
                }
            }
            .navigationTitle(processingVM.phase == .done ? "Your Best Shots" : "Processing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(item: $selectedPhoto) { photo in
            PhotoDetailView(photo: photo, processingVM: processingVM)
                .environmentObject(storeVM)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView().environmentObject(storeVM)
        }
        .onAppear {
            // Record usage when results appear (free plan gate)
            if !storeVM.isPro {
                appState.recordUsageToday()
            }
        }
    }

    @ViewBuilder
    private var doneView: some View {
        VStack(spacing: 0) {
            // Photo grid
            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: 8
                ) {
                    ForEach(processingVM.topPhotos) { photo in
                        PhotoThumbnail(photo: photo) {
                            selectedPhoto = photo
                        }
                    }
                }
                .padding(12)
            }

            Divider()

            // Filter carousel
            FilterCarouselView(
                selected: $processingVM.selectedFilter,
                isPro: storeVM.isPro,
                onSelect: { preset in processingVM.applyFilter(preset) },
                onLockedTap: { showPaywall = true }
            )
        }
    }
}

struct PhotoThumbnail: View {
    let photo: RankedPhoto
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let filtered = photo.filteredImage {
                        Image(uiImage: filtered)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(uiImage: photo.image)
                            .resizable()
                            .scaledToFill()
                    }
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fill)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 10))

                // Score badge
                Text(String(format: "%.0f%%", photo.score * 100))
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(4)
                    .background(Color.black.opacity(0.5))
                    .clipShape(Capsule())
                    .padding(6)
            }
        }
        .buttonStyle(.plain)
    }
}
