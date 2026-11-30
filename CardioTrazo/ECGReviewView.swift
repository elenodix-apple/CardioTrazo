import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ECGReviewNote: Codable, Identifiable {
    let id: UUID
    let text: String
    let date: Date
}

struct ProfessionalECGReview: Codable {
    enum Outcome: String, CaseIterable, Codable {
        case confirmed = "Confirmada"
        case corrected = "Corregida"
    }

    let outcome: Outcome
    let reviewer: String
    let interpretation: String
    let date: Date
}

struct ECGReviewView: View {
    @Environment(\.horizontalSizeClass) private var size
    @State private var showReport = true
    let document: Data?
    let mime: String?
    let report: Reading

    var body: some View {
        if size == .regular {
            HStack(alignment: .top, spacing: 14) {
                trace.frame(maxWidth: .infinity)
                details.frame(maxWidth: .infinity)
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Picker("Vista de revisión", selection: $showReport) {
                    Text("Trazado").tag(false)
                    Text("Informe").tag(true)
                }.pickerStyle(.segmented)
                if showReport { details } else { trace }
            }
        }
    }

    private var trace: some View {
        ECGTraceView(document: document, mime: mime)
            .accessibilityLabel("Trazado del estudio")
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 8) {
            let rows = report.rows
            ForEach(rows.indices, id: \.self) { index in
                Divider()
                Text(rows[index].label).font(.subheadline.bold())
                Text(rows[index].value).font(.subheadline).textSelection(.enabled)
            }
        }
    }
}

struct ECGTraceView: View {
    let document: Data?
    let mime: String?

    var body: some View {
        if let document, mime == "application/pdf" {
            PDFPreview(data: document).frame(height: 270)
        } else if let document, let image = UIImage(data: document) {
            ZoomableECGImage(image: image).frame(height: 245)
        } else {
            Text("Sin trazado disponible.").font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct ProfessionalReviewSection: View {
    let entry: PatientEntry
    let archive: PatientArchive
    @State private var reviewer = ""
    @State private var interpretation = ""
    @State private var outcome = ProfessionalECGReview.Outcome.confirmed
    @State private var message: String?
    @State private var printable: ECGReportDocument?
    @State private var exporting = false

    var body: some View {
        Section("Revisión profesional") {
            if let saved = entry.review {
                LabeledContent("Estado", value: saved.outcome.rawValue)
                LabeledContent("Revisó", value: saved.reviewer)
                Text(saved.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.footnote).foregroundStyle(.secondary)
                if !saved.interpretation.isEmpty { Text(saved.interpretation).textSelection(.enabled) }
                Button("Exportar informe revisado (PDF)") { preparePDF(saved) }
            }
            DisclosureGroup(entry.review == nil ? "Registrar revisión" : "Editar revisión") {
                TextField("Nombre de quien revisa", text: $reviewer)
                Picker("Resultado", selection: $outcome) {
                    ForEach(ProfessionalECGReview.Outcome.allCases, id: \.self) { value in
                        Text(value.rawValue).tag(value)
                    }
                }
                TextField("Correcciones u observaciones", text: $interpretation, axis: .vertical)
                    .lineLimit(2...6)
                Button("Guardar revisión") { saveReview() }
                    .disabled(reviewer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              (outcome == .corrected && interpretation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
            }
            if let message { Text(message).font(.footnote) }
        }
        .onAppear {
            guard reviewer.isEmpty, interpretation.isEmpty, let saved = entry.review else { return }
            reviewer = saved.reviewer
            outcome = saved.outcome
            interpretation = saved.interpretation
        }
        .fileExporter(isPresented: $exporting, document: printable, contentType: .pdf, defaultFilename: "CardioTrazo-informe") { result in
            printable = nil
            if case .failure = result { message = "No se pudo exportar el PDF." }
        }
        if let notes = entry.notes, !notes.isEmpty {
            Section("Notas de revisión") {
                ForEach(notes) { note in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Respuesta de IA guardada").font(.caption.bold())
                        Text(note.text).textSelection(.enabled)
                    }
                }
            }
        }
    }

    private func saveReview() {
        let name = reviewer.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = interpretation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 160, text.count <= 8000,
              outcome != .corrected || !text.isEmpty else {
            message = "Revisa el nombre y las observaciones."
            return
        }
        do {
            try archive.saveReview(ProfessionalECGReview(outcome: outcome, reviewer: name,
                                                        interpretation: text, date: Date()), for: entry.id)
            message = "Revisión guardada."
        } catch { message = "No se pudo guardar la revisión." }
    }

    private func preparePDF(_ review: ProfessionalECGReview) {
        guard let report = entry.report else { return }
        let content = """
            CARDIOTRAZO
            INFORME DE ECG · REVISIÓN PROFESIONAL

            Paciente: \(entry.name)
            Edad: \(entry.age) años
            Sexo: \(entry.sex.rawValue)
            Evaluación: \(entry.dateText)
            Motivo: \(entry.reason)

            Estado: \(review.outcome.rawValue)
            Revisó: \(review.reviewer)
            Fecha de revisión: \(review.date.formatted(date: .abbreviated, time: .shortened))
            Observaciones: \(review.interpretation.isEmpty ? "Sin observaciones." : review.interpretation)

            LECTURA ORIGINAL ASISTIDA POR IA

            \(report.rows.map { "\($0.label): \($0.value)" }.joined(separator: "\n\n"))
            """
        let formatter = UISimpleTextPrintFormatter(text: content)
        formatter.font = .systemFont(ofSize: 12)
        let renderer = ECGPageRenderer()
        renderer.addPrintFormatter(formatter, startingAtPageAt: 0)
        let count = renderer.numberOfPages
        guard count > 0 else { message = "No se pudo preparar el PDF."; return }
        renderer.prepare(forDrawingPages: NSRange(location: 0, length: count))
        let data = UIGraphicsPDFRenderer(bounds: renderer.paperRect).pdfData { context in
            for page in 0..<count {
                context.beginPage()
                renderer.drawPage(at: page, in: renderer.paperRect)
            }
        }
        printable = ECGReportDocument(data: data)
        exporting = true
    }
}

private final class ECGPageRenderer: UIPrintPageRenderer {
    override var paperRect: CGRect { CGRect(x: 0, y: 0, width: 612, height: 792) }
    override var printableRect: CGRect { paperRect.insetBy(dx: 44, dy: 48) }
}

private struct ECGReportDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.pdf]
    let data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
