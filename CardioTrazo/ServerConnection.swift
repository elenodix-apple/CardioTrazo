import SwiftUI
import Security

enum OpenAIKey {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.drelenes.cardiotrazo",
         kSecAttrAccount as String: "personal-openai-api-key"]
    }

    static func read() -> String? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ key: String) throws {
        let data = Data(key.utf8)
        var addition = query
        addition[kSecValueData as String] = data
        addition[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(addition as CFDictionary, nil)
        let result = status == errSecDuplicateItem
            ? SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
            : status
        guard result == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
    }

    static func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw CocoaError(.fileWriteUnknown) }
    }
}

struct ConnectionView: View {
    @ObservedObject var model: StudyModel
    @State private var draft = ""
    @State private var message: String?
    @State private var confirmingRemoval = false

    var body: some View {
        Form {
            Section("CardioTrazo") {
                Label("Creado por Dr. Elenes", systemImage: "waveform.path.ecg")
                Text("Prototipo educativo · 0.4.0")
            }
            Section {
                if model.hasAPIKey {
                    Label("Clave guardada", systemImage: "checkmark.circle")
                }
                SecureField("Clave de la API de OpenAI", text: $draft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button(model.hasAPIKey ? "Reemplazar clave" : "Guardar clave", action: save)
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.busy)
                if model.hasAPIKey {
                    Button("Eliminar clave del dispositivo", role: .destructive) { confirmingRemoval = true }
                        .disabled(model.busy)
                }
                if let message { Text(message).font(.footnote) }
                Link("Administrar claves en OpenAI", destination: URL(string: "https://platform.openai.com/api-keys")!)
            } header: {
                Text("Conexión con OpenAI")
            } footer: {
                Text("La clave personal se guarda en el llavero del dispositivo. El estudio se envía directamente a OpenAI al confirmar el análisis. El uso se factura en tu cuenta de la API.")
            }
        }
        .confirmationDialog("¿Eliminar la clave guardada?", isPresented: $confirmingRemoval, titleVisibility: .visible) {
            Button("Eliminar clave", role: .destructive) {
                do {
                    try model.removeAPIKey()
                    draft = ""
                    message = "Clave eliminada de este dispositivo."
                } catch {
                    message = "No se pudo eliminar la clave."
                }
            }
        }
    }

    private func save() {
        let key = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard key.hasPrefix("sk-"), (12...512).contains(key.utf8.count),
              key.utf8.allSatisfy({ (33...126).contains($0) }) else {
            message = "Pega una clave de la API de OpenAI válida."
            return
        }
        do {
            try model.setAPIKey(key)
            draft = ""
            message = "Clave guardada. Se comprobará al analizar el primer ECG."
        } catch {
            message = "No se pudo guardar la clave en el llavero."
        }
    }
}
