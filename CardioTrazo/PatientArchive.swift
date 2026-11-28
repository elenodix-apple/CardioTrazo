import SwiftUI

enum PatientSex: String, CaseIterable, Codable {
    case female = "Femenino"
    case male = "Masculino"
    case other = "Otro"
    case unspecified = "Sin especificar"
}

struct PatientDraft {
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
        return PatientEntry(id: UUID(), name: name, age: age, sex: sex, reason: reason)
    }
}

struct PatientEntry: Codable, Identifiable {
    let id: UUID
    let name: String
    let age: Int
    let sex: PatientSex
    let reason: String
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

    func add(_ entry: PatientEntry) throws {
        try save([entry] + entries)
    }

    func remove(_ entry: PatientEntry) throws {
        try save(entries.filter { $0.id != entry.id })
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
    @State private var toDelete: PatientEntry?
    @State private var message: String?

    var body: some View {
        List {
            if archive.unreadable {
                Text("No se pudo abrir el archivo local.")
                Button("Reintentar") { archive.load() }
            } else if archive.entries.isEmpty {
                ContentUnavailableView("Sin fichas", systemImage: "folder",
                                       description: Text("Aquí aparecerá una ficha después de cada análisis completado."))
            } else {
                ForEach(archive.entries) { entry in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(entry.name).font(.headline)
                        Text("\(entry.age) años · \(entry.sex.rawValue)").foregroundStyle(.secondary)
                        Text(entry.reason)
                    }
                    .swipeActions {
                        Button("Eliminar", role: .destructive) { toDelete = entry }
                    }
                }
            }
            if let message { Text(message).foregroundStyle(.secondary) }
        }
        .task { archive.load() }
        .confirmationDialog("¿Eliminar esta ficha del dispositivo?", isPresented: Binding(
            get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }
        ), titleVisibility: .visible, presenting: toDelete) { entry in
            Button("Eliminar ficha", role: .destructive) {
                do { try archive.remove(entry); message = nil }
                catch { message = "No se pudo eliminar la ficha." }
            }
        }
    }
}
