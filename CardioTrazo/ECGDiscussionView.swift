import SwiftUI

struct ECGChatMessage: Identifiable {
    enum Role: String { case user, assistant }

    let id = UUID()
    let role: Role
    let text: String
}

struct ECGDiscussionView: View {
    let report: Reading
    let upload: StudyUpload

    @State private var messages: [ECGChatMessage] = []
    @State private var draft = ""
    @State private var pendingQuestion: String?
    @State private var errorMessage: String?
    @State private var sendTask: Task<Void, Never>?
    @FocusState private var editing: Bool

    private let maxQuestionLength = 2000
    private var question: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Label("Conversar sobre el ECG", systemImage: "bubble.left.and.bubble.right")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if messages.isEmpty {
                Text("Por ejemplo, ¿qué derivaciones respaldan el informe? ¿Qué intervalo debo revisar manualmente?")
                    .foregroundStyle(.secondary)
            }
            ForEach(messages) { message in
                bubble(message.text, role: message.role)
            }
            if let pendingQuestion {
                bubble(pendingQuestion, role: .user)
                ProgressView("Revisando el ECG…")
            }
            TextField("Escribe una pregunta sobre el trazado", text: $draft, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(2...5)
                .focused($editing)
                .disabled(pendingQuestion != nil)
            Text("Cada envío incluye el ECG, su informe y los últimos mensajes. Evita escribir datos identificables. La conversación se mantiene en esta pantalla.")
                .font(.footnote).foregroundStyle(.secondary)
            if question.count > maxQuestionLength {
                Text("La pregunta puede tener hasta \(maxQuestionLength) caracteres.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if let errorMessage { Text(errorMessage).font(.footnote).foregroundStyle(.secondary) }
            if pendingQuestion != nil {
                Button("Cancelar pregunta") { sendTask?.cancel() }.buttonStyle(.bordered)
            } else {
                Button { send() } label: { Label("Enviar pregunta", systemImage: "arrow.up") }
                    .buttonStyle(PearlButtonStyle())
                    .disabled(question.isEmpty || question.count > maxQuestionLength)
            }
        }
        .font(.subheadline)
        .onDisappear { sendTask?.cancel() }
    }

    private func bubble(_ text: String, role: ECGChatMessage.Role) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(role == .user ? "Tú" : "Asistente de ECG").font(.caption.bold())
            Text(text).textSelection(.enabled)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
    }

    private func send() {
        let submitted = question
        guard sendTask == nil, !submitted.isEmpty, submitted.count <= maxQuestionLength else { return }
        guard let key = OpenAIKey.read() else {
            errorMessage = "Agrega tu clave de OpenAI en Acerca de."
            return
        }
        editing = false
        errorMessage = nil
        pendingQuestion = submitted
        sendTask = Task { @MainActor in
            defer {
                pendingQuestion = nil
                sendTask = nil
            }
            do {
                let reply = try await OpenAIClient.discuss(submitted, history: messages, report: report, upload: upload, key: key)
                try Task.checkCancellation()
                messages.append(ECGChatMessage(role: .user, text: submitted))
                messages.append(ECGChatMessage(role: .assistant, text: reply))
                draft = ""
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = error is URLError
                    ? "No se pudo completar la conexión con OpenAI. Puedes volver a enviar la pregunta."
                    : error.localizedDescription
            }
        }
    }
}
