import AVFoundation
import CoreMedia
import SwiftUI
import UIKit

struct ECGCamera: UIViewControllerRepresentable {
    let finish: (Result<UIImage, CameraFailure>?) -> Void

    func makeUIViewController(context: Context) -> ECGCameraController {
        ECGCameraController(finish: finish)
    }

    func updateUIViewController(_ controller: ECGCameraController, context: Context) {}
}

enum CameraFailure: LocalizedError {
    case unavailable, permission, capture

    var errorDescription: String? {
        switch self {
        case .unavailable: return "No se pudo iniciar la cámara. Puedes elegir una imagen desde Fotos."
        case .permission: return "Permite acceso a la cámara en Configuración o elige una imagen desde Fotos."
        case .capture: return "No se pudo tomar la foto. Intenta de nuevo."
        }
    }
}

final class ECGCameraController: UIViewController, AVCapturePhotoCaptureDelegate {
    private let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "com.drelenes.cardiotrazo.camera")
    private lazy var preview = AVCaptureVideoPreviewLayer(session: session)
    private let shutter = UIButton(type: .system)
    private var rotation: AVCaptureDevice.RotationCoordinator?
    private var observation: NSKeyValueObservation?
    private var active = false
    private var configured = false
    private var captureDimensions: CMVideoDimensions?
    private var finished = false
    private let finish: (Result<UIImage, CameraFailure>?) -> Void
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .allButUpsideDown }

    init(finish: @escaping (Result<UIImage, CameraFailure>?) -> Void) {
        self.finish = finish
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Init with finish handler") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        preview.videoGravity = .resizeAspect
        view.layer.addSublayer(preview)

        let cancel = UIButton(type: .system)
        cancel.setTitle("Cancelar", for: .normal)
        cancel.addTarget(self, action: #selector(cancelCamera), for: .touchUpInside)
        shutter.setTitle("Tomar foto", for: .normal)
        shutter.addTarget(self, action: #selector(takePhoto), for: .touchUpInside)
        shutter.isEnabled = false
        for button in [cancel, shutter] {
            button.translatesAutoresizingMaskIntoConstraints = false
            button.tintColor = .white
            button.backgroundColor = UIColor.black.withAlphaComponent(0.75)
            button.layer.cornerRadius = 12
            view.addSubview(button)
        }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            cancel.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 16),
            cancel.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            cancel.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            cancel.widthAnchor.constraint(greaterThanOrEqualToConstant: 88),
            shutter.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            shutter.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -10),
            shutter.heightAnchor.constraint(greaterThanOrEqualToConstant: 48),
            shutter.widthAnchor.constraint(greaterThanOrEqualToConstant: 120)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        active = true
        if configured {
            start()
        } else {
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: configure()
            case .notDetermined:
                Task { [weak self] in
                    let allowed = await AVCaptureDevice.requestAccess(for: .video)
                    guard let self, self.active, !self.finished else { return }
                    if allowed { self.configure() } else { self.complete(.failure(.permission)) }
                }
            default: complete(.failure(.permission))
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        active = false
        let session = session
        sessionQueue.async { if session.isRunning { session.stopRunning() } }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        preview.frame = view.bounds
        CATransaction.commit()
        updatePreviewRotation()
    }

    private func configure() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else {
            complete(.failure(.unavailable))
            return
        }
        session.beginConfiguration()
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(photoOutput) else {
            session.commitConfiguration()
            complete(.failure(.unavailable))
            return
        }
        session.addInput(input)
        session.addOutput(photoOutput)
        if let dimensions = device.activeFormat.supportedMaxPhotoDimensions.last {
            photoOutput.maxPhotoDimensions = dimensions
            captureDimensions = dimensions
        }
        session.commitConfiguration()
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: preview)
        rotation = coordinator
        observation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async { [weak self] in self?.updatePreviewRotation() }
        }
        configured = true
        start()
    }

    private func start() {
        let session = session
        sessionQueue.async { [weak self] in
            if !session.isRunning { session.startRunning() }
            let running = session.isRunning
            DispatchQueue.main.async { [weak self] in
                guard let self, self.active, !self.finished else { return }
                if running { self.shutter.isEnabled = true }
                else { self.complete(.failure(.unavailable)) }
            }
        }
    }

    private func updatePreviewRotation() {
        guard let rotation, let connection = preview.connection else { return }
        let angle = rotation.videoRotationAngleForHorizonLevelPreview
        if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
    }

    @objc private func takePhoto() {
        guard active, shutter.isEnabled else { return }
        shutter.isEnabled = false
        if let rotation, let connection = photoOutput.connection(with: .video) {
            let angle = rotation.videoRotationAngleForHorizonLevelCapture
            if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
        }
        let settings = AVCapturePhotoSettings()
        if let captureDimensions { settings.maxPhotoDimensions = captureDimensions }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    @objc private func cancelCamera() { complete(nil) }

    private func complete(_ result: Result<UIImage, CameraFailure>?) {
        guard !finished else { return }
        finished = true
        finish(result)
    }

    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = error == nil ? photo.fileDataRepresentation() : nil
        DispatchQueue.main.async { [weak self] in
            guard let self, self.active, !self.finished else { return }
            if let data, let image = UIImage(data: data) { self.complete(.success(image)) }
            else { self.complete(.failure(.capture)) }
        }
    }
}
