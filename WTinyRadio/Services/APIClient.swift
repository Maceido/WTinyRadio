import Foundation

struct APIClient {
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    func live() async throws -> TrackMetadata {
        let response: LiveResponse = try await get(path: "live")
        if response.result?.musicRecognition?.status == "match",
           let recognized = response.result?.musicRecognition?.metadata {
            return recognized
        }
        return response.result?.metadata ?? TrackMetadata(
            title: "WTinyRadio Live",
            album: nil,
            artist: nil,
            spotifyTrackId: nil,
            youtubeVideoId: nil,
            artwork: nil
        )
    }

    func schedule(from start: Date, to end: Date) async throws -> [ScheduleEvent] {
        var components = URLComponents(url: Station.apiBase.appendingPathComponent("schedule"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "start", value: ISODate.string(start)),
            URLQueryItem(name: "end", value: ISODate.string(end)),
            URLQueryItem(name: "timezone", value: Station.timeZone.identifier)
        ]
        let response: ScheduleResponse = try await request(URLRequest(url: components.url!))
        return response.schedules.sorted { $0.startDate < $1.startDate }
    }

    func chat() async throws -> [ChatMessage] {
        let response: ChatResponse = try await get(path: "chat")
        return response.messages.filter { $0.flagged != true }.sorted { $0.date < $1.date }
    }

    func register(displayName: String, existing: ChatIdentity?) async throws -> ChatIdentityResponse {
        var payload: [String: String] = ["displayName": displayName]
        if let existing {
            payload["userId"] = existing.userId
            payload["token"] = existing.token
        }
        return try await post(path: "chat/user", body: payload)
    }

    func send(text: String, identity: ChatIdentity) async throws -> ChatMessage {
        let payload = ["userId": identity.userId, "token": identity.token, "text": text]
        let response: ChatMessageResponse = try await post(path: "chat/message", body: payload)
        return response.message
    }

    func submitTicket(name: String, email: String, category: String, subject: String, message: String, startedAt: Date) async throws -> String {
        let payload = SupportTicketPayload(
            name: name,
            email: email,
            category: category,
            subject: subject,
            message: message,
            company: "",
            startedAt: Int(startedAt.timeIntervalSince1970 * 1000)
        )
        let response: SupportResponse = try await post(path: "support/ticket", body: payload)
        guard let ticket = response.ticketNumber else {
            throw APIError.server(response.error ?? "The ticket could not be submitted")
        }
        return ticket
    }

    private func get<T: Decodable>(path: String) async throws -> T {
        try await request(URLRequest(url: Station.apiBase.appendingPathComponent(path)))
    }

    private func post<Body: Encodable, Response: Decodable>(path: String, body: Body) async throws -> Response {
        var request = URLRequest(url: Station.apiBase.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.httpBody = try encoder.encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("https://www.wtinyradio.com", forHTTPHeaderField: "Origin")
        return try await self.request(request)
    }

    private func request<T: Decodable>(_ request: URLRequest) async throws -> T {
        var request = request
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = (try? decoder.decode(APIErrorResponse.self, from: data).error) ?? "Request failed (\(http.statusCode))"
            throw APIError.server(message)
        }
        return try decoder.decode(T.self, from: data)
    }
}

private struct SupportTicketPayload: Encodable {
    let name: String
    let email: String
    let category: String
    let subject: String
    let message: String
    let company: String
    let startedAt: Int
}

enum APIError: LocalizedError {
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: "The server returned an invalid response."
        case .server(let message): message
        }
    }
}

