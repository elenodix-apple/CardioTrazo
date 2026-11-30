import SwiftUI

enum PatientSex: String, CaseIterable, Codable {
    case female = "Femenino"
    case male = "Masculino"
    case other = "Otro"
    case unspecified = "Sin especificar"
}

struct PatientDraft {
    var patientID: UUID?
    var name = ""
    var age = ""
    var sex = PatientSex.unspecified
    var reason = ""

    var entry: PatientEntry? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let reason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 160, !reason.isEmpty, reason.count <= 500,
              let age = Int(age.trimmingCharacters(in: .whitespacesAndNewlines)),
              (18...130).contains(age) else { return nil }
        let id = UUID()
        return PatientEntry(id: id, name: name, age: age, sex: sex, reason: reason,
                            evaluatedAt: nil, mime: nil, report: nil, patientID: patientID ?? id)
    }
}

struct PatientEntry: Codable, Identifiable {
    let id: UUID
    let name: String
    let age: Int
    let sex: PatientSex
    let reason: String
    let evaluatedAt: Date?
    let mime: String?
    let report: Reading?
    var patientID: UUID? = nil
    var review: ProfessionalECGReview? = nil
    var notes: [ECGReviewNote]? = nil
    var groupID: UUID { patientID ?? id }
    var dateText: String { evaluatedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Sin fecha registrada" }

    func evaluated(with report: Reading, mime: String) -> PatientEntry {
        PatientEntry(id: id, name: name, age: age, sex: sex, reason: reason,
                     evaluatedAt: Date(), mime: mime, report: report, patientID: patientID)
    }
}

@MainActor
final class PatientArchive: ObservableObject {
    static let shared = PatientArchive()
    @Published private(set) var entries: [PatientEntry] = []
    @Published private(set) var unreadable = false
    private var loaded = false

    private init() {}

    func load() {
        guard !loaded else { return }
        do {
            let url = try fileURL()
            do {
                entries = try JSONDecoder().decode([PatientEntry].self, from: Data(contentsOf: url))
            } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
                entries = []
            }
            unreadable = false
            loaded = true
        } catch {
            unreadable = true
        }
    }

    func add(_ entry: PatientEntry, document: Data) throws {
        guard loaded else { throw CocoaError(.fileReadNoPermission) }
        if entries.contains(where: { $0.id == entry.id }) { return }
        let url = try documentURL(entry)
        try document.write(to: url, options: [.atomic, .completeFileProtection])
        do { try save([entry] + entries) }
        catch {
            try? FileManager.default.removeItem(at: url)
            throw error
        }
    }

    func document(for entry: PatientEntry) throws -> Data? {
        guard entry.mime != nil else { return nil }
        return try Data(contentsOf: documentURL(entry))
    }

    func addNote(_ note: ECGReviewNote, to id: UUID) throws {
        try update(id) { entry in
            var notes = entry.notes ?? []
            if !notes.contains(where: { $0.id == note.id }) { notes.append(note) }
            entry.notes = notes
        }
    }

    func saveReview(_ review: ProfessionalECGReview, for id: UUID) throws {
        try update(id) { $0.review = review }
    }

    private func update(_ id: UUID, changes: (inout PatientEntry) -> Void) throws {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { throw CocoaError(.fileNoSuchFile) }
        var updated = entries
        changes(&updated[index])
        try save(updated)
    }

    func remove(_ entry: PatientEntry) throws {
        if entry.mime != nil {
            let url = try documentURL(entry)
            if FileManager.default.fileExists(atPath: url.path) {
                let document = try Data(contentsOf: url)
                try FileManager.default.removeItem(at: url)
                do { try save(entries.filter { $0.id != entry.id }) }
                catch {
                    try? document.write(to: url, options: [.atomic, .completeFileProtection])
                    throw error
                }
                return
            }
        }
        try save(entries.filter { $0.id != entry.id })
    }

    private func documentURL(_ entry: PatientEntry) throws -> URL {
        try fileURL().deletingLastPathComponent().appendingPathComponent(entry.id.uuidString + ".ecg")
    }

    private func save(_ updated: [PatientEntry]) throws {
        guard loaded else { throw CocoaError(.fileReadNoPermission) }
        try JSONEncoder().encode(updated).write(to: fileURL(), options: [.atomic, .completeFileProtection])
        entries = updated
    }

    private func fileURL() throws -> URL {
        let manager = FileManager.default
        let support = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                      appropriateFor: nil, create: true)
        var directory = support.appendingPathComponent("PatientArchive", isDirectory: true)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        return directory.appendingPathComponent("patients.json")
    }
}

struct ArchiveView: View {
    @ObservedObject var archive: PatientArchive
    let newEvaluation: (PatientEntry) -> Void
    @State private var search = ""
    @State private var filterDate = false
    @State private var date = Date()

    private var matches: [PatientEntry] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return archive.entries.filter { entry in
            if filterDate {
                guard let day = entry.evaluatedAt, Calendar.current.isDate(day, inSameDayAs: date) else { return false }
            }
            if query.isEmpty || entry.name.localizedStandardContains(query) { return true }
            guard let day = entry.evaluatedAt else { return false }
            let parts = Calendar.current.dateComponents([.year, .month, .day], from: day)
            let iso = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
            let local = String(format: "%02d/%02d/%04d", parts.day ?? 0, parts.month ?? 0, parts.year ?? 0)
            return [day.formatted(date: .abbreviated, time: .omitted), day.formatted(date: .numeric, time: .omitted), iso, local]
                .contains { $0.localizedStandardContains(query) }
        }
    }

    var body: some View {
        List {
            if archive.unreadable {
                Text("No se pudo abrir el registro de pacientes.")
                Button("Reintentar") { archive.load() }
            } else if archive.entries.isEmpty {
                ContentUnavailableView("Sin fichas", systemImage: "folder",
                                       description: Text("Aquí aparecerá una ficha después de cada análisis completado."))
            } else {
                Toggle("Filtrar por fecha de evaluación", isOn: $filterDate)
                if filterDate { DatePicker("Fecha", selection: $date, displayedComponents: .date) }
                if matches.isEmpty { ContentUnavailableView.search(text: search) }
                let unique = matches.reduce(into: [PatientEntry]()) { result, entry in
                    if !result.contains(where: { $0.groupID == entry.groupID }) { result.append(entry) }
                }
                ForEach(unique) { entry in
                    NavigationLink {
                        PatientHistoryView(archive: archive, groupID: entry.groupID, newEvaluation: newEvaluation)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(entry.name).font(.headline)
                            Text(entry.dateText)
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .searchable(text: $search, prompt: "Nombre o fecha")
        .task { archive.load() }
    }
}

struct EvaluationView: View {
    let entry: PatientEntry
    @ObservedObject var archive: PatientArchive
    @State private var document: Data?
    @State private var documentError = false

    var body: some View {
        List {
            Section("Evaluación") {
                LabeledContent("Nombre", value: entry.name)
                LabeledContent("Edad", value: "\(entry.age) años")
                LabeledContent("Sexo", value: entry.sex.rawValue)
                LabeledContent("Fecha", value: entry.evaluatedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Sin fecha registrada")
                LabeledContent("Motivo de consulta", value: entry.reason)
            }
            if let report = entry.report {
                Section("Lectura asistida por IA") {
                    ECGReviewView(document: document, mime: entry.mime, report: report)
                    if documentError { Text("No se pudo abrir el ECG guardado.") }
                }
                ProfessionalReviewSection(entry: archive.entries.first { $0.id == entry.id } ?? entry, archive: archive)
                ShockRoomSupport(reading: report)
                if let document, let mime = entry.mime {
                    Section {
                        ECGDiscussionView(report: report, upload: StudyUpload(data: document, mime: mime, name: "ECG")) { note in
                            try archive.addNote(note, to: entry.id)
                        }
                            .id(entry.id)
                    }
                }
            } else {
                Section("Informe") { Text("Sin informe guardado.") }
            }
        }
        .navigationTitle("Evaluación")
        .task {
            do { document = try archive.document(for: entry) }
            catch { documentError = true }
        }
    }
}
