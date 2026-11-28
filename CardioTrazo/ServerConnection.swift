import SwiftUI
import Security
import VisionKit
import Vision
import AVFoundation

struct ServerConnection: Codable {
    let endpoint: URL
    let token: String

    init?(endpoint: String, token: String) {
        let raw = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        let secret = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: raw), url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil,
              url.query == nil, url.fragment == nil, url.path.hasSuffix("/api/analizar"),
              !secret.isEmpty, secret.count <= 512, !secret.contains(where: { $0.isWhitespace }) else { return nil }
        self.endpoint = url
        self.token = secret
    }

    static func fromQR(_ value: String) -> ServerConnection? {
        struct Payload: Decodable { let app: String; let endpoint: String; let token: String }
        guard value.utf8.count < 2500,
              let payload = try? JSONDecoder().decode(Payload.self, from: Data(value.utf8)),
              payload.app == "CardioTrazo" else { return nil }
        return ServerConnection(endpoint: payload.endpoint, token: payload.token)
    }

    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.drelenes.cardiotrazo",
         kSecAttrAccount as String: "private-server-v1"]
    }

    static func stored() -> ServerConnection? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(ServerConnection.self, from: data)
    }

    func store() throws {
        let data = try JSONEncoder().encode(self)
        var addition = Self.query
        addition[kSecValueData as String] = data
        addition[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(addition as CFDictionary, nil)
        let result = status == errSecDuplicateItem
            ? SecItemUpdate(Self.query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
            : status
        guard result == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
    }

    func verify() async throws {
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let health = endpoint.deletingLastPathComponent().appendingPathComponent("estado")
        var request = URLRequest(url: health, timeoutInterval: 12)
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        let (data, response) = try await session.data(for: request)
        struct Status: Decodable { let ready: Bool }
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              (try? JSONDecoder().decode(Status.self, from: data))?.ready == true else {
            throw StudyError.response
        }
    }
}

struct ConnectionView: View {
    @ObservedObject var model: StudyModel
    @State private var endpoint = ""
    @State private var token = ""
    @State private var scanning = false
    @State private var verifying = false
    @State private var message: String?

    var body: some View {
        Form {
            Section("CardioTrazo") {
                Label("Creado por Dr. Elenes", systemImage: "waveform.path.ecg")
                Text("Prototipo educativo · 0.2.0")
            }
            Section {
                if let connection = model.connection {
                    Label(connection.endpoint.host ?? "Servidor vinculado", systemImage: "checkmark.circle")
                }
                Button { openScanner() } label: { Label("Escanear código QR", systemImage: "qrcode.viewfinder") }
                DisclosureGroup("Configurar manualmente") {
                    TextField("https://…/api/analizar", text: $endpoint)
                        .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("Token del servidor", text: $token)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                if !endpoint.isEmpty || !token.isEmpty {
                    Text("Servidor por vincular · \(URL(string: endpoint)?.host ?? "Dirección pendiente")")
                        .font(.footnote)
                    Button("Verificar y conectar") { Task { await connect() } }
                        .disabled(verifying)
                }
                if verifying { ProgressView("Comprobando servidor…") }
                if let message { Text(message).font(.footnote) }
            } header: {
                Text("Conexión con OpenAI")
            } footer: {
                Text("Usa el QR de tu propio servidor. La clave de OpenAI permanece en el servidor y el token se guarda en el llavero de este dispositivo.")
            }
            .disabled(verifying)
        }
        .sheet(isPresented: $scanning) {
            NavigationStack {
                QRScanner { raw in
                    scanning = false
                    guard let connection = ServerConnection.fromQR(raw) else {
                        message = "El QR no contiene una configuración válida de CardioTrazo."
                        return
                    }
                    endpoint = connection.endpoint.absoluteString
                    token = connection.token
                    message = "Confirma el servidor para terminar de vincularlo."
                } failed: {
                    scanning = false
                    message = "No se pudo iniciar la cámara. Usa la configuración manual."
                }
                .navigationTitle("Escanear QR")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { scanning = false } } }
            }
        }
    }

    private func openScanner() {
        message = nil
        guard DataScannerViewController.isSupported else {
            message = "Este dispositivo no admite el escáner. Usa la configuración manual."
            return
        }
        Task {
            let allowed: Bool
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: allowed = true
            case .notDetermined: allowed = await AVCaptureDevice.requestAccess(for: .video)
            default: allowed = false
            }
            if allowed && DataScannerViewController.isAvailable { scanning = true }
            else { message = "La cámara no está disponible. Puedes usar la configuración manual." }
        }
    }

    private func connect() async {
        guard !verifying, let connection = ServerConnection(endpoint: endpoint, token: token) else {
            message = "Revisa la dirección HTTPS y el token."
            return
        }
        verifying = true
        defer { verifying = false }
        do {
            try await connection.verify()
            try model.link(connection)
            endpoint = ""
            token = ""
            message = "Servidor vinculado."
        } catch {
            message = "No se pudo vincular. Comprueba la dirección, el token y la configuración del servidor."
        }
    }
}

private struct QRScanner: UIViewControllerRepresentable {
    let scanned: (String) -> Void
    let failed: () -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])],
                                                  recognizesMultipleItems: false, isHighlightingEnabled: true)
        controller.delegate = context.coordinator
        do { try controller.startScanning() }
        catch { DispatchQueue.main.async { failed() } }
        return controller
    }

    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {}
    static func dismantleUIViewController(_ controller: DataScannerViewController, coordinator: Coordinator) {
        controller.stopScanning()
    }
    func makeCoordinator() -> Coordinator { Coordinator(scanned: scanned, failed: failed) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let scanned: (String) -> Void
        let failed: () -> Void
        private var handled = false

        init(scanned: @escaping (String) -> Void, failed: @escaping () -> Void) {
            self.scanned = scanned
            self.failed = failed
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !handled, let item = addedItems.first, case let .barcode(barcode) = item,
                  let raw = barcode.payloadStringValue else { return }
            handled = true
            dataScanner.stopScanning()
            scanned(raw)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            guard !handled else { return }
            handled = true
            failed()
        }
    }
}
