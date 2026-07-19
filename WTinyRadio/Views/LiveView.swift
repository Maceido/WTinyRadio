import SwiftUI

struct LiveView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                BrandHeader()

                RadioPanel {
                    VStack(spacing: 20) {
                        liveBadge
                        artwork
                        trackCopy
                        PlayerControls(player: model.player)
                        serviceLinks
                    }
                }

                NavigationLink {
                    ChatView()
                } label: {
                    HStack {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                        VStack(alignment: .leading) {
                            Text("Community chat").font(.headline)
                            Text(model.messages.last?.text.isEmpty == false ? model.messages.last!.text : "Join the live conversation")
                                .font(.caption)
                                .lineLimit(1)
                                .foregroundStyle(RadioTheme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                    .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 18))
                }
            }
            .padding(16)
            .padding(.bottom, 18)
        }
        .background(Color.clear)
        .toolbar(.hidden, for: .navigationBar)
        .refreshable { await model.refreshLive() }
    }

    private var liveBadge: some View {
        HStack(spacing: 10) {
            Image(systemName: "waveform")
                .foregroundStyle(RadioTheme.orangeHot)
            Circle().fill(.red).frame(width: 10, height: 10)
            Text("LIVE").font(.title3.bold())
            Image(systemName: "waveform")
                .foregroundStyle(RadioTheme.orangeHot)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(.black.opacity(0.68), in: Capsule())
        .overlay(Capsule().stroke(RadioTheme.orangeHot, lineWidth: 1))
        .shadow(color: .red.opacity(0.35), radius: 10)
    }

    @ViewBuilder
    private var artwork: some View {
        if let url = model.track.artworkURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFill()
                case .failure: fallbackArtwork
                default: ProgressView().tint(RadioTheme.orange)
                }
            }
            .frame(maxWidth: 330)
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.18)))
        } else {
            fallbackArtwork
                .frame(maxWidth: 330)
                .aspectRatio(1, contentMode: .fit)
        }
    }

    private var fallbackArtwork: some View {
        BundledImage(name: "BrandBadge")
            .scaledToFit()
            .padding(34)
            .background(Color.black.opacity(0.72))
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var trackCopy: some View {
        VStack(spacing: 6) {
            Text(model.track.displayTitle)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text(model.track.displayArtist)
                .font(.headline)
                .foregroundStyle(RadioTheme.blue)
                .multilineTextAlignment(.center)
            if let album = model.track.album, !album.isEmpty {
                Text(album).font(.caption).foregroundStyle(RadioTheme.muted)
            }
        }
    }

    private var serviceLinks: some View {
        HStack(spacing: 8) {
            MusicServiceBadge(
                accessibilityName: "Listen on Apple Music",
                assetName: "AppleMusicBadge",
                hasContainer: false,
                url: appleURL
            )
            MusicServiceBadge(
                accessibilityName: "Open in Spotify",
                assetName: "SpotifyBadge",
                hasContainer: true,
                url: spotifyURL
            )
            MusicServiceBadge(
                accessibilityName: "Open in YouTube Music",
                assetName: "YouTubeMusicBadge",
                hasContainer: true,
                url: youtubeURL
            )
        }
        .padding(.top, 4)
    }

    private var query: String {
        "\(model.track.displayArtist) \(model.track.displayTitle)"
    }

    private var appleURL: URL {
        URL(string: "https://music.apple.com/us/search?term=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")!
    }

    private var spotifyURL: URL {
        if let id = model.track.spotifyTrackId { return URL(string: "https://open.spotify.com/track/\(id)")! }
        return URL(string: "https://open.spotify.com/search/\(query.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "")")!
    }

    private var youtubeURL: URL {
        if let id = model.track.youtubeVideoId { return URL(string: "https://music.youtube.com/watch?v=\(id)")! }
        return URL(string: "https://music.youtube.com/search?q=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")!
    }
}

private struct PlayerControls: View {
    @ObservedObject var player: RadioPlayer

    var body: some View {
        VStack(spacing: 10) {
            Button { player.toggle() } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 38, weight: .bold))
                    .offset(x: player.isPlaying ? 0 : 3)
                    .frame(width: 92, height: 92)
                    .foregroundStyle(.white)
                    .background(
                        Circle().fill(Color.black)
                            .overlay(Circle().stroke(RadioTheme.blue, lineWidth: 3))
                            .shadow(color: RadioTheme.blue.opacity(0.75), radius: 18)
                    )
            }
            .accessibilityLabel(player.isPlaying ? "Pause live radio" : "Play live radio")

            Text(player.status)
                .font(.caption)
                .foregroundStyle(RadioTheme.muted)
        }
    }
}

private struct MusicServiceBadge: View {
    let accessibilityName: String
    let assetName: String
    let hasContainer: Bool
    let url: URL

    var body: some View {
        Link(destination: url) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(hasContainer ? Color(red: 0.035, green: 0.039, blue: 0.043) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(hasContainer ? Color.white.opacity(0.18) : Color.clear)
                    )

                BundledImage(name: assetName)
                    .scaledToFit()
                    .padding(.horizontal, hasContainer ? 6 : 0)
                    .padding(.vertical, hasContainer ? 6 : 0)
            }
            .aspectRatio(140.62 / 41, contentMode: .fit)
            .frame(maxWidth: .infinity)
        }
        .accessibilityLabel(accessibilityName)
    }
}
