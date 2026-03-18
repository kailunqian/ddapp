import SwiftUI

struct ProcessingView: View {
    let phase: ProcessingViewModel.Phase

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Animated icon
            ZStack {
                Circle()
                    .stroke(
                        LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing),
                        lineWidth: 4
                    )
                    .frame(width: 100, height: 100)
                    .rotationEffect(.degrees(isRanking ? 360 : 0))
                    .animation(.linear(duration: 1.5).repeatForever(autoreverses: false), value: isRanking)

                Image(systemName: "sparkles")
                    .font(.system(size: 40))
                    .foregroundStyle(
                        LinearGradient(colors: [.orange, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }

            VStack(spacing: 8) {
                Text(phaseTitle)
                    .font(.title2.bold())
                Text(phaseSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if case .ranking(let progress) = phase {
                ProgressView(value: progress)
                    .tint(.orange)
                    .padding(.horizontal, 48)
            }

            Spacer()
        }
        .padding()
    }

    private var isRanking: Bool {
        if case .ranking = phase { return true }
        return false
    }

    private var phaseTitle: String {
        switch phase {
        case .ranking: return "Analyzing photos..."
        case .filtering: return "Applying film style..."
        default: return "Working..."
        }
    }

    private var phaseSubtitle: String {
        switch phase {
        case .ranking: return "Finding your best shots"
        case .filtering: return "Adding the finishing touches"
        default: return ""
        }
    }
}
