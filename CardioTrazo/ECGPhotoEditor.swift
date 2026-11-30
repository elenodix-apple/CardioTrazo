import SwiftUI
import UIKit

struct PendingECGPhoto: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct ECGPhotoEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage
    @State private var horizontal = 0.0
    @State private var vertical = 0.0
    @State private var warning: String?
    let finish: (UIImage) -> Void

    init(image: UIImage, finish: @escaping (UIImage) -> Void) {
        _image = State(initialValue: Self.normalized(image))
        self.finish = finish
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let crop = cropped {
                        ZoomableECGImage(image: crop).frame(height: 280)
                    }
                    Button("Girar 90°", systemImage: "rotate.right") { rotate() }
                        .buttonStyle(PearlButtonStyle())
                    Slider(value: $horizontal, in: 0...0.38) { Text("Recorte lateral") }
                    Slider(value: $vertical, in: 0...0.38) { Text("Recorte superior e inferior") }
                    Text("Comprueba con zoom que se vean las derivaciones y la cuadrícula. Si hay reflejos o falta parte del trazado, toma otra foto.")
                        .font(.footnote).foregroundStyle(.secondary)
                    if let warning {
                        Label(warning, systemImage: "exclamationmark.triangle")
                            .font(.footnote)
                    }
                }
                .padding()
            }
            .navigationTitle("Preparar foto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Repetir") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Usar foto") { if let cropped { finish(cropped) } }
                        .disabled(cropped == nil)
                }
            }
            .task(id: CropState(horizontal: horizontal, vertical: vertical, width: image.size.width)) {
                warning = cropped.flatMap(Self.qualityWarning)
            }
        }
    }

    private struct CropState: Equatable {
        let horizontal, vertical: Double
        let width: CGFloat
    }

    private var cropped: UIImage? {
        guard let cg = image.cgImage else { return nil }
        let width = CGFloat(cg.width)
        let height = CGFloat(cg.height)
        let rect = CGRect(x: 0, y: 0, width: width, height: height)
            .insetBy(dx: width * CGFloat(horizontal), dy: height * CGFloat(vertical)).integral
        guard let cropped = cg.cropping(to: rect) else { return nil }
        return UIImage(cgImage: cropped)
    }

    private static func normalized(_ image: UIImage) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return image }
        let scale = min(image.scale, 5000 / longest)
        let size = CGSize(width: max(1, image.size.width * scale), height: max(1, image.size.height * scale))
        return render(size) { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    }

    private func rotate() {
        let old = image
        let size = CGSize(width: old.size.height, height: old.size.width)
        image = Self.render(size) { context in
            context.cgContext.translateBy(x: size.width, y: 0)
            context.cgContext.rotate(by: .pi / 2)
            old.draw(in: CGRect(origin: .zero, size: old.size))
        }
        horizontal = 0
        vertical = 0
    }

    private static func render(_ size: CGSize, actions: (UIGraphicsImageRendererContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            actions(context)
        }
    }

    private static func qualityWarning(_ image: UIImage) -> String? {
        guard let cg = image.cgImage else { return nil }
        if max(cg.width, cg.height) < 1400 || min(cg.width, cg.height) < 550 {
            return "La resolución es baja para un trazado completo. Considera tomar una foto más nítida o usar el PDF."
        }
        let w = 160
        let h = max(24, Int((Double(cg.height) / Double(cg.width) * Double(w)).clamped(to: 24...240)))
        var pixels = [UInt8](repeating: 0, count: w * h)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: w, height: h,
                bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.interpolationQuality = .high
            context.draw(cg, in: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)))
            return true
        }
        guard drawn else { return nil }
        var detail = 0
        for y in 1..<(h - 1) {
            for x in 1..<(w - 1) {
                let i = y * w + x
                let neighbors = Int(pixels[i - 1]) + Int(pixels[i + 1]) + Int(pixels[i - w]) + Int(pixels[i + w])
                detail += abs(4 * Int(pixels[i]) - neighbors)
            }
        }
        let mean = Double(detail) / Double((w - 2) * (h - 2))
        return mean < 4 ? "La foto tiene poco detalle visible. Revisa si hay desenfoque o reflejos antes de usarla." : nil
    }
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double { min(range.upperBound, max(range.lowerBound, self)) }
}

struct ZoomableECGImage: UIViewRepresentable {
    let image: UIImage

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        scroll.minimumZoomScale = 1
        scroll.maximumZoomScale = 6
        scroll.delegate = context.coordinator
        let imageView = context.coordinator.imageView
        imageView.contentMode = .scaleAspectFit
        imageView.isAccessibilityElement = true
        imageView.accessibilityLabel = "Trazado de electrocardiograma"
        imageView.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            imageView.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            imageView.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            imageView.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        return scroll
    }

    func updateUIView(_ view: UIScrollView, context: Context) {
        if context.coordinator.imageView.image !== image {
            view.setZoomScale(1, animated: false)
            context.coordinator.imageView.image = image
        }
    }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        let imageView = UIImageView()
        func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }
    }
}
