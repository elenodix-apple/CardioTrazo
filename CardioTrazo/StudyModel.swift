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
    case invalid
    var errorDescription: String? {
        switch self {
        case .invalid: return "Selecciona una imagen o un PDF válido de hasta 10 MB."
        }
    }
}

struct Reading: Codable {
    let calidad, calibracion, frecuencia, ritmo, eje, intervalos, morfologia, repolarizacion, impresion, limitaciones: String
    var orientacion: ClinicalRouting? = nil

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
    @Published var pendingPhoto: PendingECGPhoto?
    @Published private(set) var report: Reading?
    @Published private(set) var evaluationID: UUID?
    @Published private(set) var isDemo = false
    @Published private(set) var busy = false
    @Published var message: String?
    @Published var patient = PatientDraft()
    @Published private(set) var hasAPIKey = OpenAIKey.read() != nil
    @Published private(set) var pendingEntry: PatientEntry?
    let archive = PatientArchive.shared

    func setAPIKey(_ key: String) throws {
        try OpenAIKey.save(key)
        hasAPIKey = true
    }

    func removeAPIKey() throws {
        try OpenAIKey.remove()
        hasAPIKey = false
    }

    func selectPatient(_ entry: PatientEntry) {
        guard !busy, pendingEntry == nil else {
            message = "Termina o guarda el análisis en curso antes de cambiar de paciente."
            return
        }
        upload = nil
        report = nil
        evaluationID = nil
        isDemo = false
        patient = PatientDraft(patientID: entry.groupID, name: entry.name, age: String(entry.age), sex: entry.sex)
        message = "Paciente seleccionado. Confirma la edad para la nueva evaluación."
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
            pendingPhoto = PendingECGPhoto(image: image)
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
        let scale = min(1, 5000 / pixels) * image.scale
        let size = CGSize(width: max(1, width * scale), height: max(1, height * scale))
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let rendered = renderer.image { context in
            let rect = CGRect(origin: .zero, size: size)
            UIColor.white.setFill()
            context.fill(rect)
            image.draw(in: rect)
        }
        let compressionLevels: [CGFloat] = [0.97, 0.94, 0.88]
        guard let data = compressionLevels.lazy.compactMap({ rendered.jpegData(compressionQuality: $0) })
            .first(where: { $0.count <= Self.limit }) else { throw StudyError.invalid }
        replace(with: StudyUpload(data: data, mime: "image/jpeg", name: "Electrocardiograma.jpg"))
    }

    private func replace(with study: StudyUpload) {
        if upload != nil { patient = PatientDraft() }
        upload = study
        report = nil
        evaluationID = nil
        isDemo = false
        message = nil
    }

    func demo() {
        report = .example
        evaluationID = nil
        isDemo = true
        message = nil
    }

    func analyze() async {
        guard !busy, pendingEntry == nil, let upload else { return }
        guard let entry = patient.entry else {
            message = "Completa el nombre, la edad (18 a 130 años) y el motivo de consulta."
            return
        }
        archive.load()
        guard !archive.unreadable else {
            message = "No se puede abrir el archivo local para guardar la ficha."
            return
        }
        guard let key = OpenAIKey.read() else {
            hasAPIKey = false
            message = "Agrega tu clave de OpenAI antes de analizar un ECG."
            return
        }
        busy = true
        message = nil
        report = nil
        evaluationID = nil
        isDemo = false
        defer { busy = false }
        do {
            let reading = try await OpenAIClient.analyze(upload, key: key)
            pendingEntry = entry.evaluated(with: reading, mime: upload.mime)
            savePendingEntry()
            evaluationID = entry.id
            report = reading
        } catch is URLError {
            message = "No se pudo completar la conexión con OpenAI. Comprueba tu conexión e inténtalo de nuevo."
        } catch {
            message = error.localizedDescription
        }
    }

    func savePendingEntry() {
        guard let entry = pendingEntry, let upload else { return }
        do {
            try archive.add(entry, document: upload.data)
            pendingEntry = nil
            message = "Evaluación guardada en Pacientes."
        } catch {
            message = "El informe está listo. Reintenta guardar la ficha local."
        }
    }
}
