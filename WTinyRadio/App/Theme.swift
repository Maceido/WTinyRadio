import SwiftUI
import UIKit

enum RadioTheme {
    static let orange = Color(red: 1.0, green: 0.57, blue: 0.12)
    static let orangeHot = Color(red: 1.0, green: 0.25, blue: 0.05)
    static let blue = Color(red: 0.28, green: 0.58, blue: 1.0)
    static let panel = Color.black.opacity(0.84)
    static let muted = Color.white.opacity(0.62)
}

struct BundledImage: View {
    let name: String

    private var image: UIImage? {
        for fileExtension in ["png", "jpg", "jpeg"] {
            if let url = Bundle.main.url(forResource: name, withExtension: fileExtension),
               let image = UIImage(contentsOfFile: url.path) {
                return image
            }
        }
        return nil
    }

    @ViewBuilder
    var body: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
        } else {
            Color.clear
                .accessibilityLabel("Missing image: \(name)")
        }
    }
}

struct StudioBackground: View {
    var body: some View {
        GeometryReader { geometry in
            BundledImage(name: "StudioBackground")
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .overlay(Color.black.opacity(0.62))
                .overlay(
                    LinearGradient(
                        colors: [.black.opacity(0.15), .black.opacity(0.78)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
        .ignoresSafeArea()
    }
}

struct RadioPanel<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(RadioTheme.panel)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(RadioTheme.orange.opacity(0.72), lineWidth: 1)
                    )
                    .shadow(color: RadioTheme.orange.opacity(0.16), radius: 14)
            )
    }
}

struct SectionTitle: View {
    let symbol: String
    let title: String
    var trailing: String?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(RadioTheme.orange)
            Text(title.uppercased())
                .font(.headline.weight(.bold))
                .tracking(1.2)
                .foregroundStyle(RadioTheme.orange)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(RadioTheme.muted)
            }
        }
    }
}
