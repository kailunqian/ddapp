import SwiftUI
import Photos

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var storeVM: StoreViewModel

    @StateObject private var processingVM = ProcessingViewModel()
    @State private var showPicker = false
    @State private var showResults = false
    @State private var showPaywall = false
    @State private var permissionDenied = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()

                // Logo / Headline
                VStack(spacing: 16) {
                    Image(systemName: "photo.stack.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.orange, .pink],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Text("Dump & Done")
                        .font(.largeTitle.bold())

                    Text("Drop your messy camera roll.\nGet back your 3 best shots, polished.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Spacer()

                // CTA
                VStack(spacing: 16) {
                    Button {
                        handlePickTap()
                    } label: {
                        Label("Pick Photos", systemImage: "photo.on.rectangle.angled")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: [.orange, .pink],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal, 32)

                    if !storeVM.isPro {
                        Button("Unlock Pro") { showPaywall = true }
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.bottom, 48)
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showPicker) {
            PhotoPickerView { assets in
                showPicker = false
                guard !assets.isEmpty else { return }
                showResults = true
                Task {
                    await processingVM.process(assets: assets, isPro: storeVM.isPro)
                }
            }
        }
        .fullScreenCover(isPresented: $showResults) {
            ResultsView(processingVM: processingVM)
                .environmentObject(storeVM)
                .environmentObject(appState)
                .onDisappear { processingVM.reset() }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
                .environmentObject(storeVM)
        }
        .alert("Daily Limit Reached", isPresented: $appState.showPaywall) {
            Button("Unlock Pro") { showPaywall = true }
            Button("Maybe Later", role: .cancel) {}
        } message: {
            Text("Free plan allows 1 session per day. Upgrade to Pro for unlimited processing.")
        }
        .alert("Photo Access Required", isPresented: $permissionDenied) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Please allow photo access in Settings to use Dump & Done.")
        }
    }

    private func handlePickTap() {
        // Check if free-tier user already used today
        if !storeVM.isPro && !appState.canProcessToday {
            appState.showPaywall = true
            return
        }

        // Check photo permission
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            showPicker = true
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { granted in
                DispatchQueue.main.async {
                    if granted == .authorized || granted == .limited {
                        showPicker = true
                    } else {
                        permissionDenied = true
                    }
                }
            }
        default:
            permissionDenied = true
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(AppState())
        .environmentObject(StoreViewModel())
}
