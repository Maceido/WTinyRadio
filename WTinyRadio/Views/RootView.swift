import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            StudioBackground()
            TabView {
                NavigationStack { LiveView() }
                    .tabItem { Label("Live", systemImage: "dot.radiowaves.left.and.right") }

                NavigationStack { ScheduleView() }
                    .tabItem { Label("Schedule", systemImage: "calendar") }

                NavigationStack { ChatView() }
                    .tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }

                NavigationStack { SupportView() }
                    .tabItem { Label("Support", systemImage: "envelope") }
            }
            .tint(RadioTheme.orange)
        }
        .alert("WTinyRadio", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "Something went wrong")
        }
    }
}

struct BrandHeader: View {
    var body: some View {
        HStack(spacing: 12) {
            BundledImage(name: "BrandBadge")
                .scaledToFit()
                .frame(width: 50, height: 50)
            VStack(alignment: .leading, spacing: 2) {
                Text("WTinyRadio")
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                Text("THE BEST RADIO STATION YOU'VE NEVER HEARD BEFORE")
                    .font(.system(size: 8, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(RadioTheme.muted)
            }
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }
}
