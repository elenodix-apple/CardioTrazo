import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit
import PDFKit

private let green = Color(uiColor: UIColor { traits in
    traits.userInterfaceStyle == .dark ? UIColor(red: 0.57, green: 0.94, blue: 0.75, alpha: 1)
        : UIColor(red: 0.04, green: 0.38, blue: 0.30, alpha: 1)
})
private let paper = Color(uiColor: UIColor { traits in
    traits.userInterfaceStyle == .dark ? UIColor(red: 0.05, green: 0.11, blue: 0.09, alpha: 1)
        : UIColor(red: 0.94, green: 0.97, blue: 0.95, alpha: 1)
})

@main
struct CardioTrazoApp: App {
    var body: some Scene {
        WindowGroup { Home().tint(green) }
    }
}

struct Home: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var launch = true
    @State private var draw = false
    @AppStorage("darkAppearance") private var dark = false

    var body: some View {
        ZStack {
            MainNavigation()
                .accessibilityHidden(launch)
                .allowsHitTesting(!launch)
                .overlay(alignment: .bottomTrailing) {
                    if !launch {
                        Button { dark.toggle() } label: {
                            Image(systemName: dark ? "sun.max.fill" : "moon.fill")
                                .font(.title3.weight(.semibold))
                                .frame(width: 48, height: 48)
                                .foregroundStyle(PearlPalette.ink)
                                .background(PearlPalette.gradient, in: Circle())
                                .shadow(color: .black.opacity(0.24), radius: 6, y: 2)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(dark ? "Cambiar a modo claro" : "Cambiar a modo oscuro")
                        .padding(.trailing, 17)
                        .padding(.bottom, 64)
                    }
                }
            if launch {
                VStack(spacing: 13) {
                    ECGLine().trim(from: 0, to: draw ? 1 : 0)
                        .stroke(Color(red: 0.59, green: 1, blue: 0.79), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        .frame(width: 72, height: 38)
                        .padding(14)
                        .background(Color(red: 0.02, green: 0.22, blue: 0.13), in: RoundedRectangle(cornerRadius: 22))
                        .accessibilityHidden(true)
                    Text("CardioTrazo").font(.largeTitle.bold())
                    Text("Creado por Dr. Elenes").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(paper.ignoresSafeArea())
                .transition(reduceMotion ? .identity : .opacity)
            }
        }
        .preferredColorScheme(dark ? .dark : .light)
        .task {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.85)) { draw = true }
            do { try await Task.sleep(for: .milliseconds(reduceMotion ? 250 : 1300)) } catch { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) { launch = false }
        }
    }
}

private struct ECGLine: Shape {
    func path(in rect: CGRect) -> Path {
        let samples: [(CGFloat, CGFloat)] = [(0,0.62),(0.16,0.62),(0.22,0.46),(0.28,0.62),(0.38,0.62),(0.43,0.76),(0.5,0.08),(0.57,0.91),(0.63,0.62),(0.73,0.62),(0.81,0.38),(0.9,0.62),(1,0.62)]
        var path = Path()
        path.addLines(samples.map { CGPoint(x: rect.minX + $0.0 * rect.width, y: rect.minY + $0.1 * rect.height) })
        return path
    }
}

private enum SectionPage: String, CaseIterable, Identifiable {
    case study = "Estudio", archive = "Pacientes", library = "Compendio", about = "Acerca de"
    var id: Self { self }
    var title: String { self == .study ? "CardioTrazo" : rawValue }
    var icon: String {
        switch self {
        case .study: return "waveform.path.ecg"
        case .archive: return "folder"
        case .library: return "book"
        case .about: return "info.circle"
        }
    }
}

private struct MainNavigation: View {
    @Environment(\.horizontalSizeClass) private var size
    @State private var selection: SectionPage = .study
    @State private var camera = false
    @State private var capturedPhoto: UIImage?
    @StateObject private var study = StudyModel()
    var body: some View {
        navigation.fullScreenCover(isPresented: $camera, onDismiss: {
            if let capturedPhoto {
                study.pendingPhoto = PendingECGPhoto(image: capturedPhoto)
                self.capturedPhoto = nil
            }
        }) {
            ECGCamera { result in
                camera = false
                guard let result else { return }
                do { capturedPhoto = try result.get() }
                catch { study.message = error.localizedDescription }
            }
            .ignoresSafeArea()
        }
        .sheet(item: $study.pendingPhoto) { photo in
            ECGPhotoEditor(image: photo.image) { image in
                do { try study.loadImage(image); study.pendingPhoto = nil }
                catch { study.message = error.localizedDescription; study.pendingPhoto = nil }
            }
        }
    }

    @ViewBuilder private var navigation: some View {
        if size == .regular {
            NavigationSplitView {
                List {
                    ForEach(SectionPage.allCases) { page in
                        Button { selection = page } label: {
                            Label(page.rawValue, systemImage: page.icon)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(selection == page ? paper : Color.clear)
                        .accessibilityAddTraits(selection == page ? .isSelected : [])
                    }
                }
                .navigationTitle("CardioTrazo")
            } detail: {
                NavigationStack {
                    page(selection).navigationTitle(selection.title)
                }
                .id(selection)
            }
        } else {
            TabView(selection: $selection) {
                ForEach(SectionPage.allCases) { item in
                    NavigationStack { page(item).navigationTitle(item.title) }
                        .tabItem { Label(item.rawValue, systemImage: item.icon) }
                        .tag(item)
                }
            }
        }
    }

    @ViewBuilder private func page(_ page: SectionPage) -> some View {
        switch page {
        case .study: StudyView(model: study, configure: { selection = .about }, openCamera: { camera = true })
        case .archive: ArchiveView(archive: study.archive) { entry in
            study.selectPatient(entry)
            selection = .study
        }
        case .library: LibraryView()
        case .about: ConnectionView(model: study)
        }
    }
}

private struct StudyView: View {
    @ObservedObject var model: StudyModel
    let configure: () -> Void
    let openCamera: () -> Void
    @State private var photo: PhotosPickerItem?
    @State private var importer = false
    @FocusState private var focusedField: PatientField?
    private enum PatientField: Hashable { case name, age, reason }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Lectura de ECG").font(.title.bold()).accessibilityAddTraits(.isHeader)
                    Text("Prototipo educativo para adultos. Si tienes dolor de pecho, falta de aire intensa o un desmayo reciente, busca atención de urgencia sin esperar el análisis.")
                        .font(.footnote)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
                    let canSplit = geometry.size.width >= 690 && model.report == nil
                    let columns = canSplit ? [GridItem(.flexible()), GridItem(.flexible())] : [GridItem(.flexible())]
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                        upload
                        report
                    }
                    ECGLessonCard()
                }
                .padding()
                .padding(.bottom, 54)
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
            }
            .background(paper)
            .scrollDismissesKeyboard(.interactively)
        }
        .fileImporter(isPresented: $importer, allowedContentTypes: [.pdf, .image]) { result in
            do { try model.loadFile(result.get()) }
            catch { model.message = error.localizedDescription }
        }
        .task(id: photo) {
            guard let photo else { return }
            do {
                guard let data = try await photo.loadTransferable(type: Data.self),
                      data.count <= StudyModel.limit, let image = UIImage(data: data) else { throw StudyError.invalid }
                guard !Task.isCancelled else { return }
                model.pendingPhoto = PendingECGPhoto(image: image)
            } catch {
                if !Task.isCancelled { model.message = error.localizedDescription }
            }
            if !Task.isCancelled { self.photo = nil }
        }
    }

    private var upload: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cargar estudio").font(.title2.bold())
            Text("Foto o PDF").font(.subheadline).foregroundStyle(.secondary)
            Text("Incluye las 12 derivaciones, la calibración y el papel completo, sin reflejos.")
                .font(.footnote).foregroundStyle(.secondary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 7) { sources }
                VStack(spacing: 7) { sources }
            }
            .buttonStyle(.plain)
            .disabled(model.busy || model.pendingEntry != nil || photo != nil)
            if !model.hasAPIKey {
                Button(action: configure) { Label("Configurar OpenAI", systemImage: "link") }
                    .buttonStyle(PearlButtonStyle())
            }
            if let study = model.upload {
                Text(study.name).font(.subheadline.bold())
                if model.report == nil || model.isDemo { ECGTraceView(document: study.data, mime: study.mime) }
                patientFields.disabled(model.busy || model.pendingEntry != nil)
                Text("Analizar ECG envía la foto o el PDF a OpenAI. Retira los datos identificables del archivo antes de enviarlo.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Analizar ECG") {
                    focusedField = nil
                    Task { await model.analyze() }
                }
                    .buttonStyle(PearlButtonStyle())
                    .disabled(model.busy || model.pendingEntry != nil || !model.hasAPIKey || photo != nil)
            }
            Button("Ver ejemplo") { model.demo() }.buttonStyle(.bordered)
                .disabled(model.busy || model.pendingEntry != nil)
            if model.pendingEntry != nil && !model.busy {
                Button("Reintentar guardar ficha") { model.savePendingEntry() }.buttonStyle(.bordered)
            }
            if model.busy { ProgressView("Revisando el trazado…") }
            if let message = model.message { Text(message).font(.footnote).foregroundStyle(.secondary) }
        }
        .clinicalCard()
    }

    private var patientFields: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Ficha del paciente").font(.headline)
            if model.patient.patientID != nil {
                Button("Usar otra ficha") { model.patient = PatientDraft() }
                    .buttonStyle(.bordered)
            }
            Text("Se guarda en este dispositivo al completar el análisis.")
                .font(.footnote).foregroundStyle(.secondary)
            TextField("Nombre del paciente", text: $model.patient.name)
                .textContentType(.name).textInputAutocapitalization(.words).textFieldStyle(.roundedBorder)
                .focused($focusedField, equals: .name)
                .disabled(model.patient.patientID != nil)
            TextField("Edad en años", text: $model.patient.age)
                .keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                .focused($focusedField, equals: .age)
            Picker("Sexo", selection: $model.patient.sex) {
                ForEach(PatientSex.allCases, id: \.self) { value in
                    Text(value.rawValue).tag(value)
                }
            }
            .pickerStyle(.menu)
            .disabled(model.patient.patientID != nil)
            TextField("Motivo de consulta", text: $model.patient.reason, axis: .vertical)
                .lineLimit(2...4).textFieldStyle(.roundedBorder)
                .focused($focusedField, equals: .reason)
        }
    }

    @ViewBuilder private var sources: some View {
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            Button {
                focusedField = nil
                openCamera()
            } label: { source("Cámara", icon: "camera") }
        }
        PhotosPicker(selection: $photo, matching: .images) { source("Fotos", icon: "photo.on.rectangle") }
        Button { importer = true } label: { source("Archivos", icon: "doc") }
    }

    private func source(_ title: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.title3)
            Text(title).font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 10)
        .fixedSize(horizontal: true, vertical: false)
        .frame(maxWidth: .infinity)
        .foregroundStyle(PearlPalette.ink)
        .background(PearlPalette.gradient, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(0.65)).allowsHitTesting(false) }
    }

    private var report: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Informe de lectura").font(.title2.bold())
            if let report = model.report {
                Text(model.isDemo ? "Caso ficticio" : "Lectura por IA · Requiere verificación profesional")
                    .font(.footnote).foregroundStyle(.secondary)
                ECGReviewView(document: model.isDemo ? nil : model.upload?.data,
                              mime: model.isDemo ? nil : model.upload?.mime, report: report)
                if !model.isDemo {
                    ShockRoomSupport(reading: report)
                    if let upload = model.upload, let evaluationID = model.evaluationID {
                        if let entry = model.archive.entries.first(where: { $0.id == evaluationID }) {
                            NavigationLink("Abrir evaluación y registrar revisión") {
                                EvaluationView(entry: entry, archive: model.archive)
                            }
                            .buttonStyle(PearlButtonStyle())
                        }
                        Divider()
                        ECGDiscussionView(report: report, upload: upload) { note in
                            try model.archive.addNote(note, to: evaluationID)
                        }.id(evaluationID)
                    }
                }
            } else {
                ECGLine().stroke(green, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                    .frame(height: 44).accessibilityHidden(true)
                Text("El informe aparecerá aquí al analizar un trazado.").foregroundStyle(.secondary)
            }
        }
        .clinicalCard()
    }
}

private extension View {
    func clinicalCard() -> some View {
        self.padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 17))
    }
}

struct PDFPreview: UIViewRepresentable {
    let data: Data
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.document = PDFDocument(data: data)
        return view
    }
    func updateUIView(_ view: PDFView, context: Context) {
        if context.coordinator.data != data {
            view.document = PDFDocument(data: data)
            context.coordinator.data = data
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(data: data) }
    final class Coordinator {
        var data: Data
        init(data: Data) { self.data = data }
    }
}


