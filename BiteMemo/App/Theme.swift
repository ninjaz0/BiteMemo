import SwiftUI
import UIKit

extension Color {
    static let sgjBackground = Color(uiColor: .systemBackground)
    static let sgjPanel = Color(uiColor: .secondarySystemBackground)
    static let sgjInk = Color(uiColor: .label)
    static let sgjMuted = Color(uiColor: .secondaryLabel)
    static let sgjCoral = Color(uiColor: .systemBlue)
    static let sgjTeal = Color(uiColor: .systemTeal)
    static let sgjLeaf = Color(uiColor: .systemGreen)
}

struct WarmBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(Color.sgjBackground.ignoresSafeArea())
    }
}

struct SGJGlassContainer<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    init(spacing: CGFloat = 16, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        content()
    }
}

struct SGJGlassSection<Content: View>: View {
    let title: String
    let systemImage: String?
    @ViewBuilder let content: () -> Content

    init(
        _ title: String,
        systemImage: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let systemImage {
                Label(title, systemImage: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.sgjMuted)
            } else {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.sgjMuted)
            }

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sgjCard()
    }
}

private struct SGJGlassButtonModifier: ViewModifier {
    let prominent: Bool
    let tint: Color

    @ViewBuilder
    func body(content: Content) -> some View {
        if prominent {
            content
                .buttonStyle(.borderedProminent)
                .tint(Color.sgjCoral)
        } else {
            content
                .buttonStyle(.bordered)
        }
    }
}

extension View {
    func warmBackground() -> some View {
        modifier(WarmBackground())
    }

    @ViewBuilder
    func sgjCard() -> some View {
        padding(14)
            .background(Color.sgjPanel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 0.5)
            )
    }

    @ViewBuilder
    func sgjGlassChip(tint: Color = Color.sgjPanel, isSelected: Bool = false) -> some View {
        background(isSelected ? Color.sgjCoral : Color.sgjPanel, in: Capsule())
            .overlay(
                Capsule()
                    .stroke(Color(uiColor: .separator).opacity(isSelected ? 0 : 0.35), lineWidth: 0.5)
            )
    }

    @ViewBuilder
    func sgjFieldBackground() -> some View {
        background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 0.5)
            )
    }

    func sgjGlassButton(prominent: Bool = false, tint: Color = Color.sgjCoral) -> some View {
        modifier(SGJGlassButtonModifier(prominent: prominent, tint: tint))
    }

    @ViewBuilder
    func sgjGlassListRow() -> some View {
        listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }

    @ViewBuilder
    func sgjBottomGlassBar() -> some View {
        background(Color(uiColor: .systemBackground))
            .overlay(alignment: .top) {
                Divider()
        }
    }
}

struct FoodImageView: View {
    let data: Data?
    var size: CGFloat = 72
    var cornerRadius: CGFloat = 8

    var body: some View {
        Group {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color(uiColor: .systemGray6))
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: size * 0.42))
                        .foregroundStyle(Color.sgjCoral)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}
