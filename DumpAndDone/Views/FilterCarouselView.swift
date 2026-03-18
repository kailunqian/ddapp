import SwiftUI

struct FilterCarouselView: View {
    @Binding var selected: FilterPreset
    let isPro: Bool
    let onSelect: (FilterPreset) -> Void
    let onLockedTap: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(FilterPreset.allCases) { preset in
                    FilterChip(
                        preset: preset,
                        isSelected: selected == preset,
                        isLocked: !preset.isFree && !isPro
                    ) {
                        if !preset.isFree && !isPro {
                            onLockedTap()
                        } else {
                            selected = preset
                            onSelect(preset)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }
}

struct FilterChip: View {
    let preset: FilterPreset
    let isSelected: Bool
    let isLocked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Text(preset.icon)
                        .font(.system(size: 32))
                        .frame(width: 56, height: 56)
                        .background(isSelected ? Color.orange.opacity(0.2) : Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isSelected ? Color.orange : Color.clear, lineWidth: 2)
                        )

                    if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(.white)
                            .padding(3)
                            .background(Color.black.opacity(0.6))
                            .clipShape(Circle())
                            .offset(x: 4, y: -4)
                    }
                }

                Text(preset.rawValue)
                    .font(.caption)
                    .foregroundStyle(isSelected ? .orange : .secondary)
            }
        }
        .buttonStyle(.plain)
    }
}
