import Foundation
import Combine
import UIKit
import PDFKit

struct StudyUpload {
    let data: Data
    let mime: String
    let name: String
}

enum StudyError: LocalizedError {
    case invalid, endpoint, response
    var errorDescription: String? {
        switch self {
        case .invalid: return "Selecciona una imagen o un PDF válido de hasta 10 MB."
        case .endpoint: return "Vincula el servidor antes de analizar un ECG."
        case .response: return "El servidor devolvió una respuesta inesperada."
        }
    }
}

struct Reading: Decodable {
    let calidad, calibracion, frecuencia, ritmo, eje, intervalos, morfologia, repolarizacion, impresion, limitaciones: String

    var rows: [(label: String, value: String)] {
        let quality = ["evaluable": "Evaluable", "parcial": "Parcialmente evaluable", "no_evaluable": "No evaluable"]
        return [
            ("Calidad", quality[calidad] ?? calidad), ("Calibración y derivaciones", calibracion),
            ("Frecuencia", frecuencia), ("Ritmo", ritmo), ("Eje", eje), ("Intervalos", intervalos),
            ("Morfología y conducción", morfologia), ("ST y onda T", repolarizacion),
            ("Impresión descriptiva", impresion), ("Límites y verificación", limitaciones)
        ]
    }

    static let example = Reading(
        calidad: "parcial", calibracion: "Tira ficticia de derivación II. Escala sin confirmar.",
        frecuencia: "No evaluable", ritmo: "Intervalos R–R aparentemente regulares.",
        eje: "Requiere derivaciones adicionales.", intervalos: "PR, QRS, QT y QTc no evaluables.",
        morfologia: "La tira aislada limita la evaluación.", repolarizacion: "Sin evaluación regional.",
        impresion: "Regularidad aparente en un registro parcial.",
        limitaciones: "Revisar el trazado completo y confirmar la calibración."
    )
}

@MainActor
final class StudyModel: ObservableObject {
    static let limit = 10 * 1024 * 1024
    @Published private(set) var upload: StudyUpload?
    @Published private(set) var report: Reading?
    @Published private(set) var isDemo = false
    @Published private(set) var busy = false
    @Published var message: String?
    @Published var consent = false
    @Published var patient = PatientDraft()
    @Published private(set) var connection = ServerConnection.stored()
    @Published private(set) var pendingEntry: PatientEntry?
    let archive = PatientArchive.shared

    func link(_ connection: ServerConnection) throws {
        try connection.store()
        self.connection = connection
    }

    func loadFile(_ url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var data = Data()
        while let chunk = try handle.read(upToCount: min(64 * 1024, Self.limit + 1 - data.count)), !chunk.isEmpty {
            data.append(chunk)
            guard data.count <= Self.limit else { throw StudyError.invalid }
        }
        guard !data.isEmpty else { throw StudyError.invalid }
        if data.starts(with: Data("%PDF-".utf8)), let pdf = PDFDocument(data: data), !pdf.isLocked, pdf.pageCount > 0 {
            replace(with: StudyUpload(data: data, mime: "application/pdf", name: "Electrocardiograma.pdf"))
        } else if let image = UIImage(data: data) {
            try loadImage(image)
        } else {
            throw StudyError.invalid
        }
    }

    func loadImage(_ image: UIImage) throws {
        let width = image.size.width
        let height = image.size.height
        guard width > 0, height > 0 else { throw StudyError.invalid }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let pixels = max(width, height) * image.scale
        let scale = min(1, 3600 / pixels) * image.scale
        let size = CGSize(width: max(1, width * scale), height: max(1, height * scale))
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let data = renderer.jpegData(withCompressionQuality: 0.92) { context in
            let rect = CGRect(origin: .zero, size: size)
            UIColor.white.setFill()
            context.fill(rect)
            image.draw(in: rect)
        }
        guard data.count <= Self.limit else { throw StudyError.invalid }
        replace(with: StudyUpload(data: data, mime: "image/jpeg", name: "Electrocardiograma.jpg"))
    }

    private func replace(with study: StudyUpload) {
        if upload != nil { patient = PatientDraft() }
        upload = study
        consent = false
        report = nil
        isDemo = false
        message = nil
    }

    func demo() {
        report = .example
        isDemo = true
        message = nil
    }

    func analyze() async {
        guard !busy, pendingEntry == nil, consent, let upload else { return }
        guard let entry = patient.entry else {
            message = "Completa el nombre, la edad (18 a 130 años) y el motivo de consulta."
            return
        }
        archive.load()
        guard !archive.unreadable else {
            message = "No se puede abrir el archivo local para guardar la ficha."
            return
        }
        guard let connection else {
            message = StudyError.endpoint.localizedDescription
            return
        }
        busy = true
        message = nil
        report = nil
        isDemo = false
        defer { busy = false }
        do {
            var request = URLRequest(url: connection.endpoint, timeoutInterval: 135)
            request.httpMethod = "POST"
            request.httpBody = upload.data
            request.setValue(upload.mime, forHTTPHeaderField: "Content-Type")
            request.setValue("yes", forHTTPHeaderField: "X-ECG-Consent")
            request.setValue("Bearer " + connection.token, forHTTPHeaderField: "Authorization")
            let config = URLSessionConfiguration.ephemeral
            let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
            defer { session.finishTasksAndInvalidate() }
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw StudyError.response }
            let payload = try? JSONDecoder().decode(Envelope.self, from: data)
            if (200..<300).contains(http.statusCode), let reading = payload?.report {
                pendingEntry = entry
                savePendingEntry()
                report = reading
            } else {
                message = payload?.error ?? StudyError.response.localizedDescription
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func savePendingEntry() {
        guard let entry = pendingEntry else { return }
        do {
            try archive.add(entry)
            pendingEntry = nil
            message = "Ficha guardada en Archivo."
        } catch {
            message = "El informe está listo. Reintenta guardar la ficha local."
        }
    }
}

private struct Envelope: Decodable {
    let report: Reading?
    let error: String?
}

final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
