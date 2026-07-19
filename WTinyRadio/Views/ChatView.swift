import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var model: AppModel
    @State private var draft = ""
    @State private var isSending = false
    @State private var showNameSheet = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                SectionTitle(symbol: "bubble.left.and.bubble.right", title: "Community chat", trailing: "Live")
                Button(model.chatIdentity?.displayName ?? "Join") { showNameSheet = true }
                    .font(.caption.bold())
                    .buttonStyle(.bordered)
                    .tint(RadioTheme.blue)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.black.opacity(0.8))

            messages
            composer
        }
        .background(Color.black.opacity(0.52))
        .navigationTitle("Chat")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.refreshChat() }
        .sheet(isPresented: $showNameSheet) {
            ChatNameSheet(current: model.chatIdentity?.displayName ?? "") { name in
                try await model.chooseChatName(name)
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }

    private var messages: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    if model.isLoadingChat && model.messages.isEmpty {
                        ProgressView("Connecting to chat…").tint(RadioTheme.orange).padding(.top, 60)
                    }
                    ForEach(model.messages.suffix(100)) { message in
                        ChatMessageRow(message: message)
                            .id(message.id)
                    }
                }
                .padding(12)
            }
            .refreshable { await model.refreshChat() }
            .onChange(of: model.messages.last?.id) { _, id in
                guard let id else { return }
                withAnimation { proxy.scrollTo(id, anchor: .bottom) }
            }
            .onAppear {
                if let id = model.messages.last?.id { proxy.scrollTo(id, anchor: .bottom) }
            }
        }
    }

    private var composer: some View {
        HStack(spacing: 10) {
            TextField(model.chatIdentity == nil ? "Choose a name to join…" : "Message WTinyRadio…", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.plain)
                .padding(12)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .disabled(model.chatIdentity == nil)
                .onTapGesture { if model.chatIdentity == nil { showNameSheet = true } }

            Button {
                Task { await send() }
            } label: {
                if isSending { ProgressView().tint(.white) }
                else { Image(systemName: "paperplane.fill") }
            }
            .frame(width: 46, height: 46)
            .background(RadioTheme.blue, in: Circle())
            .foregroundStyle(.white)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending || model.chatIdentity == nil)
        }
        .padding(12)
        .background(.black.opacity(0.88))
    }

    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        isSending = true
        defer { isSending = false }
        do {
            try await model.sendMessage(text)
            draft = ""
        } catch {
            model.errorMessage = error.localizedDescription
        }
    }
}

private struct ChatMessageRow: View {
    let message: ChatMessage

    var body: some View {
        if message.isSystem {
            Text(message.text)
                .font(.caption2)
                .foregroundStyle(RadioTheme.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
        } else {
            HStack(alignment: .top, spacing: 10) {
                Circle()
                    .fill(LinearGradient(colors: [RadioTheme.blue, RadioTheme.orange], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 38, height: 38)
                    .overlay(Text(initials).font(.caption.bold()))

                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(message.displayName ?? "Listener").font(.caption.bold()).foregroundStyle(RadioTheme.blue)
                        Spacer()
                        Text(message.date.formatted(date: .omitted, time: .shortened)).font(.caption2).foregroundStyle(RadioTheme.muted)
                    }
                    if let url = message.gifURL {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            ProgressView().frame(height: 100)
                        }
                        .frame(maxHeight: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text(message.text).font(.subheadline).textSelection(.enabled)
                    }
                }
            }
            .padding(12)
            .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 15))
        }
    }

    private var initials: String {
        let parts = (message.displayName ?? "?").split(separator: " ")
        return parts.prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }
}

private struct ChatNameSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var isSaving = false
    @State private var error: String?
    let save: (String) async throws -> Void

    init(current: String, save: @escaping (String) async throws -> Void) {
        _name = State(initialValue: current)
        self.save = save
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Your display name") {
                    TextField("2–28 characters", text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Join the chat")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Saving…" : "Save") {
                        Task { await saveName() }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || isSaving)
                }
            }
        }
    }

    private func saveName() async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await save(name.trimmingCharacters(in: .whitespacesAndNewlines))
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

