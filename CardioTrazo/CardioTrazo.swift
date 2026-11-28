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
                                .foregroundStyle(dark ? Color.black : Color.white)
                                .background(green, in: Circle())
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
    case study = "Estudio", archive = "Archivo", library = "Compendio", about = "Acerca de"
    var id: Self { self }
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
    @StateObject private var study = StudyModel()
    var body: some View {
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
                page(selection).navigationTitle(selection.rawValue)
            }
        } else {
            TabView(selection: $selection) {
                ForEach(SectionPage.allCases) { item in
                    NavigationStack { page(item).navigationTitle(item.rawValue) }
                        .tabItem { Label(item.rawValue, systemImage: item.icon) }
                        .tag(item)
                }
            }
        }
    }

    @ViewBuilder private func page(_ page: SectionPage) -> some View {
        switch page {
        case .study: StudyView(model: study) { selection = .about }
        case .archive: ArchiveView(archive: study.archive)
        case .library: LibraryView()
        case .about: ConnectionView(model: study)
        }
    }
}

private struct StudyView: View {
    @ObservedObject var model: StudyModel
    let configure: () -> Void
    @State private var photo: PhotosPickerItem?
    @State private var importer = false
    @State private var camera = false

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Revisar un ECG").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    Text("Prototipo educativo para adultos. Si tienes dolor de pecho, falta de aire intensa o un desmayo reciente, busca atención de urgencia sin esperar el análisis.")
                        .font(.footnote)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
                    let columns = geometry.size.width >= 690 ? [GridItem(.flexible()), GridItem(.flexible())] : [GridItem(.flexible())]
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                        upload
                        report
                    }
                }
                .padding()
                .padding(.bottom, 54)
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
            }
            .background(paper)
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
                try model.loadImage(image)
            } catch {
                if !Task.isCancelled { model.message = error.localizedDescription }
            }
            if !Task.isCancelled { self.photo = nil }
        }
        .fullScreenCover(isPresented: $camera) {
            CameraPicker { image in
                camera = false
                if let image {
                    do { try model.loadImage(image) }
                    catch { model.message = error.localizedDescription }
                }
            }
            .ignoresSafeArea()
        }
    }

    private var upload: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cargar estudio").font(.title2.bold())
            Text("Foto o PDF").font(.subheadline).foregroundStyle(.secondary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 7) { sources }
                VStack(spacing: 7) { sources }
            }
            .buttonStyle(.plain)
            .disabled(model.busy || model.pendingEntry != nil || photo != nil)
            if model.connection == nil {
                Button(action: configure) { Label("Configurar OpenAI", systemImage: "link") }
                    .buttonStyle(.bordered)
            }
            if let study = model.upload {
                Text(study.name).font(.subheadline.bold())
                if study.mime == "application/pdf" {
                    PDFPreview(data: study.data).frame(height: 245)
                        .accessibilityLabel("Vista previa del PDF")
                } else if let image = UIImage(data: study.data) {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 245)
                        .accessibilityLabel("Foto del electrocardiograma")
                }
                patientFields.disabled(model.busy || model.pendingEntry != nil)
                Toggle("Confirmo que retiré los datos identificables y autorizo el envío a OpenAI.", isOn: $model.consent)
                    .font(.subheadline)
                    .disabled(model.busy || model.pendingEntry != nil)
                Button("Analizar ECG") { Task { await model.analyze() } }
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.consent || model.busy || model.pendingEntry != nil || model.connection == nil || photo != nil)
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
            Text("Se guarda en este dispositivo al completar el análisis.")
                .font(.footnote).foregroundStyle(.secondary)
            TextField("Nombre del paciente", text: $model.patient.name)
                .textContentType(.name).textInputAutocapitalization(.words).textFieldStyle(.roundedBorder)
            TextField("Edad en años", text: $model.patient.age)
                .keyboardType(.numberPad).textFieldStyle(.roundedBorder)
            Picker("Sexo", selection: $model.patient.sex) {
                ForEach(PatientSex.allCases, id: \.self) { value in
                    Text(value.rawValue).tag(value)
                }
            }
            .pickerStyle(.menu)
            TextField("Motivo de consulta", text: $model.patient.reason, axis: .vertical)
                .lineLimit(2...4).textFieldStyle(.roundedBorder)
        }
    }

    @ViewBuilder private var sources: some View {
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            Button { camera = true } label: { source("Cámara", icon: "camera") }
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
        .foregroundStyle(green)
        .background(green.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }

    private var report: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Informe de lectura").font(.title2.bold())
            if let report = model.report {
                Text(model.isDemo ? "Caso ficticio" : "Lectura por IA · Requiere verificación profesional")
                    .font(.footnote).foregroundStyle(.secondary)
                let rows = report.rows
                ForEach(rows.indices, id: \.self) { index in
                    let row = rows[index]
                    Divider()
                    Text(row.label).font(.subheadline.bold())
                    Text(row.value).font(.subheadline).textSelection(.enabled)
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

private struct PDFPreview: UIViewRepresentable {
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

private struct CameraPicker: UIViewControllerRepresentable {
    let finish: (UIImage?) -> Void
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let camera = UIImagePickerController()
        camera.sourceType = .camera
        camera.delegate = context.coordinator
        return camera
    }
    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(finish: finish) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let finish: (UIImage?) -> Void
        init(finish: @escaping (UIImage?) -> Void) { self.finish = finish }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { finish(nil) }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            finish(info[.originalImage] as? UIImage)
        }
    }
}

