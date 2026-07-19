import Combine
import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published var track = TrackMetadata(title: "WTinyRadio Live", album: nil, artist: nil, spotifyTrackId: nil, youtubeVideoId: nil, artwork: nil)
    @Published var schedule: [ScheduleEvent] = []
    @Published var messages: [ChatMessage] = []
    @Published var chatIdentity: ChatIdentity?
    @Published var isLoadingSchedule = false
    @Published var isLoadingChat = false
    @Published var errorMessage: String?

    let player = RadioPlayer()
    private let api = APIClient()
    private var metadataTask: Task<Void, Never>?
    private var chatTask: Task<Void, Never>?
    private let identityKey = "wtinyradio.chat.identity"

    init() {
        if let data = UserDefaults.standard.data(forKey: identityKey) {
            chatIdentity = try? JSONDecoder().decode(ChatIdentity.self, from: data)
        }
    }

    deinit {
        metadataTask?.cancel()
        chatTask?.cancel()
    }

    func start() {
        guard metadataTask == nil else { return }
        metadataTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshLive()
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
        chatTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshChat(showLoader: false)
                try? await Task.sleep(nanoseconds: 4_000_000_000)
            }
        }
        Task { await refreshSchedule() }
    }

    func refreshLive() async {
        do {
            let updated = try await api.live()
            track = updated
            player.updateNowPlaying(updated)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshSchedule() async {
        isLoadingSchedule = true
        defer { isLoadingSchedule = false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Station.timeZone
        let start = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: 7, to: start) ?? start.addingTimeInterval(604_800)
        do {
            schedule = try await api.schedule(from: start, to: end)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshChat(showLoader: Bool = true) async {
        if showLoader { isLoadingChat = true }
        defer { isLoadingChat = false }
        do {
            messages = try await api.chat()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func chooseChatName(_ name: String) async throws {
        do {
            let response = try await api.register(displayName: name, existing: chatIdentity)
            chatIdentity = response.user
            if let data = try? JSONEncoder().encode(response.user) {
                UserDefaults.standard.set(data, forKey: identityKey)
            }
        } catch APIError.server(let message) where message.contains("no longer valid") {
            chatIdentity = nil
            UserDefaults.standard.removeObject(forKey: identityKey)
            let response = try await api.register(displayName: name, existing: nil)
            chatIdentity = response.user
            if let data = try? JSONEncoder().encode(response.user) {
                UserDefaults.standard.set(data, forKey: identityKey)
            }
        }
        await refreshChat(showLoader: false)
    }

    func sendMessage(_ text: String) async throws {
        guard let identity = chatIdentity else { throw APIError.server("Choose a display name first") }
        let message = try await api.send(text: text, identity: identity)
        if !messages.contains(where: { $0.id == message.id }) { messages.append(message) }
    }

    func submitTicket(name: String, email: String, category: String, subject: String, message: String, startedAt: Date) async throws -> String {
        try await api.submitTicket(name: name, email: email, category: category, subject: subject, message: message, startedAt: startedAt)
    }
}
