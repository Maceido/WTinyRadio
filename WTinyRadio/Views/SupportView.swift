import SwiftUI
import UIKit

struct SupportView: View {
    @EnvironmentObject private var model: AppModel
    @State private var name = ""
    @State private var email = ""
    @State private var category = "technical"
    @State private var subject = ""
    @State private var message = ""
    @State private var startedAt = Date()
    @State private var isSubmitting = false
    @State private var ticketNumber: String?

    private let categories = [
        ("technical", "Website or player"),
        ("chat", "Community chat"),
        ("schedule", "Schedule or show"),
        ("music", "Music or song"),
        ("general", "Something else")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                BrandHeader()
                RadioPanel {
                    VStack(alignment: .leading, spacing: 16) {
                        SectionTitle(symbol: "envelope", title: "Contact support")
                        Text("Send WTinyRadio a support ticket without leaving the app.")
                            .font(.subheadline)
                            .foregroundStyle(RadioTheme.muted)

                        field("Your name", text: $name, contentType: .name)
                        field("Email address", text: $email, contentType: .emailAddress, keyboard: .emailAddress)

                        VStack(alignment: .leading, spacing: 7) {
                            Text("CATEGORY").font(.caption.bold()).foregroundStyle(RadioTheme.orange)
                            Picker("Category", selection: $category) {
                                ForEach(categories, id: \.0) { value, label in Text(label).tag(value) }
                            }
                            .pickerStyle(.menu)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                        }

                        field("Subject", text: $subject)

                        VStack(alignment: .leading, spacing: 7) {
                            Text("HOW CAN WE HELP?").font(.caption.bold()).foregroundStyle(RadioTheme.orange)
                            TextEditor(text: $message)
                                .frame(minHeight: 140)
                                .scrollContentBackground(.hidden)
                                .padding(8)
                                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                        }

                        Button {
                            Task { await submit() }
                        } label: {
                            HStack {
                                if isSubmitting { ProgressView().tint(.white) }
                                else { Image(systemName: "paperplane.fill") }
                                Text(isSubmitting ? "Submitting…" : "Submit support ticket")
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(RadioTheme.orangeHot)
                        .disabled(!isValid || isSubmitting)

                        if let ticketNumber {
                            Label("Ticket \(ticketNumber) was submitted.", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.green)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
            .padding(16)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { startedAt = Date() }
    }

    private var isValid: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 &&
        email.contains("@") && email.contains(".") &&
        subject.trimmingCharacters(in: .whitespacesAndNewlines).count >= 4 &&
        message.trimmingCharacters(in: .whitespacesAndNewlines).count >= 10
    }

    private func field(_ label: String, text: Binding<String>, contentType: UITextContentType? = nil, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label.uppercased()).font(.caption.bold()).foregroundStyle(RadioTheme.orange)
            TextField(label, text: text)
                .textContentType(contentType)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .sentences)
                .autocorrectionDisabled(keyboard == .emailAddress)
                .padding(12)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private func submit() async {
        isSubmitting = true
        ticketNumber = nil
        defer { isSubmitting = false }
        do {
            ticketNumber = try await model.submitTicket(
                name: name,
                email: email,
                category: category,
                subject: subject,
                message: message,
                startedAt: startedAt
            )
            subject = ""
            message = ""
            startedAt = Date()
        } catch {
            model.errorMessage = error.localizedDescription
        }
    }
}
