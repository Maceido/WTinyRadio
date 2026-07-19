import Foundation

enum Station {
    static let apiBase = URL(string: "https://radio-api.wtinyradio.com")!
    static let streamURL = URL(string: "https://mixman.radiocult.fm/stream")!
    static let websiteURL = URL(string: "https://www.wtinyradio.com/")!
    static let fallbackArtworkName = "BrandBadge"
    static let timeZone = TimeZone(identifier: "America/Phoenix") ?? .current
}

struct LiveResponse: Decodable {
    let success: Bool?
    let result: LiveResult?
}

struct LiveResult: Decodable {
    let metadata: TrackMetadata?
    let musicRecognition: MusicRecognition?
}

struct MusicRecognition: Decodable {
    let status: String?
    let metadata: TrackMetadata?
}

struct TrackMetadata: Decodable, Equatable {
    let title: String?
    let album: String?
    let artist: String?
    let spotifyTrackId: String?
    let youtubeVideoId: String?
    let artwork: [String: String]?

    var displayTitle: String { clean(title) ?? "WTinyRadio Live" }
    var displayArtist: String { clean(artist) ?? "The best radio station you've never heard before" }
    var artworkURL: URL? {
        let value = artwork?["512x512"] ?? artwork?["default"] ?? artwork?["original"]
        return value.flatMap(URL.init(string:))
    }

    private func clean(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        return value
    }
}

struct ScheduleResponse: Decodable {
    let schedules: [ScheduleEvent]
}

struct ScheduleEvent: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let startDateUtc: String?
    let endDateUtc: String?
    let start: String?
    let end: String?
    let color: String?
    let artists: [ScheduleArtist]?

    var startDate: Date { ISODate.parse(startDateUtc ?? start) ?? .distantPast }
    var endDate: Date { ISODate.parse(endDateUtc ?? end) ?? startDate }
    var host: String? {
        artists?.compactMap { $0.name ?? $0.slug }.first
    }
}

struct ScheduleArtist: Decodable, Hashable {
    let name: String?
    let slug: String?
}

struct ChatResponse: Decodable {
    let messages: [ChatMessage]
}

struct ChatMessage: Decodable, Identifiable, Hashable {
    let id: String
    let userId: String?
    let displayName: String?
    let createdAt: Double?
    let type: String?
    let content: ChatContent?
    let station: String?
    let flagged: Bool?
    let isStationMessage: Bool?

    var date: Date { Date(timeIntervalSince1970: createdAt ?? 0) }
    var isSystem: Bool { type == "user_joined" || type == "user_name_change" }
    var text: String { content?.text ?? "" }
    var gifURL: URL? {
        guard type == "gif", let media = content?.media else { return nil }
        if let id = media.id, !id.isEmpty {
            return URL(string: "https://media.giphy.com/media/\(id)/giphy.gif")
        }
        return media.url.flatMap(URL.init(string:))
    }
}

struct ChatContent: Decodable, Hashable {
    let text: String?
    let media: ChatMedia?
}

struct ChatMedia: Decodable, Hashable {
    let id: String?
    let url: String?
    let aspectRatio: Double?
}

struct ChatIdentity: Codable, Equatable {
    let userId: String
    let displayName: String
    let token: String
}

struct ChatIdentityResponse: Decodable {
    let user: ChatIdentity
    let message: ChatMessage?
}

struct ChatMessageResponse: Decodable {
    let message: ChatMessage
}

struct SupportResponse: Decodable {
    let success: Bool?
    let ticketNumber: String?
    let error: String?
}

struct APIErrorResponse: Decodable {
    let error: String?
}

enum ISODate {
    private static let fractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let standard = ISO8601DateFormatter()

    static func parse(_ value: String?) -> Date? {
        guard let value else { return nil }
        return fractional.date(from: value) ?? standard.date(from: value)
    }

    static func string(_ date: Date) -> String {
        fractional.string(from: date)
    }
}

