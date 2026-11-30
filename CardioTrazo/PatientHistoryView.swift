import SwiftUI

struct PatientHistoryView: View {
    @ObservedObject var archive: PatientArchive
    let groupID: UUID
    let newEvaluation: (PatientEntry) -> Void
    @State private var selected: Set<UUID> = []
    @State private var toDelete: PatientEntry?
    @State private var message: String?

    private var history: [PatientEntry] { archive.entries.filter { $0.groupID == groupID } }
    private var chosen: [PatientEntry] { history.filter { selected.contains($0.id) } }

    var body: some View {
        List {
            if let patient = history.first {
                Section {
                    Button("Nueva evaluación para este paciente", systemImage: "plus") { newEvaluation(patient) }
                }
            }
            Section("Evaluaciones") {
                ForEach(history) { entry in
                    NavigationLink {
                        EvaluationView(entry: entry, archive: archive)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.dateText).font(.headline)
                            Text(entry.reason).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button("Eliminar", role: .destructive) { toDelete = entry }
                    }
                }
            }
            let comparable = history.filter { $0.report != nil && $0.mime != nil }
            if comparable.count >= 2 {
                Section("Comparar dos ECG") {
                    ForEach(comparable) { entry in
                        Toggle(entry.dateText, isOn: Binding(
                            get: { selected.contains(entry.id) },
                            set: { enabled in
                                if enabled && chosen.count < 2 { selected.insert(entry.id) }
                                else if !enabled { selected.remove(entry.id) }
                            }
                        )).disabled(chosen.count >= 2 && !selected.contains(entry.id))
                    }
                    if chosen.count == 2 {
                        NavigationLink("Abrir comparación") {
                            ECGComparisonView(entries: chosen, archive: archive)
                        }
                    }
                }
            }
            if let message { Text(message).font(.footnote) }
        }
        .navigationTitle(history.first?.name ?? "Historial")
        .confirmationDialog("¿Eliminar esta evaluación?", isPresented: Binding(
            get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }
        ), titleVisibility: .visible, presenting: toDelete) { entry in
            Button("Eliminar evaluación", role: .destructive) {
                do { try archive.remove(entry); selected.remove(entry.id); message = nil }
                catch { message = "No se pudo eliminar la evaluación." }
            }
        }
    }
}

private struct ECGComparisonView: View {
    @Environment(\.horizontalSizeClass) private var size
    let entries: [PatientEntry]
    let archive: PatientArchive
    @State private var documents: [UUID: Data] = [:]

    var body: some View {
        ScrollView {
            let columns = size == .regular ? [GridItem(.flexible()), GridItem(.flexible())] : [GridItem(.flexible())]
            LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(entry.dateText).font(.headline)
                        ECGTraceView(document: documents[entry.id], mime: entry.mime)
                        if let report = entry.report {
                            Text("Impresión de IA").font(.subheadline.bold())
                            Text(report.impresion)
                            DisclosureGroup("Ver informe completo") {
                                let rows = report.rows
                                ForEach(rows.indices, id: \.self) { index in
                                    LabeledContent(rows[index].label, value: rows[index].value)
                                }
                            }
                        }
                        if let review = entry.review {
                            Text("Revisión profesional · \(review.outcome.rawValue)").font(.subheadline.bold())
                            Text(review.interpretation)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                }
            }.padding()
        }
        .navigationTitle("Comparar ECG")
        .task {
            for entry in entries { documents[entry.id] = try? archive.document(for: entry) }
        }
    }
}
