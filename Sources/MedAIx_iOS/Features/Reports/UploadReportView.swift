import AVFoundation
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
#endif

public struct UploadReportView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer

    private enum UploadState {
        case idle
        case inProgress(UploadPhase)
        case failure(String)
    }

    @State private var uploadState: UploadState = .idle
    @State private var currentUploadId = UUID().uuidString
    @State private var pendingPayload: (data: Data, filename: String, mimeType: String)?

    @State private var showCameraExplainer = false
    @State private var cameraDenied = false
    @State private var showCameraPicker = false
    @State private var showPhotoPicker = false
    @State private var showFileImporter = false
    @State private var selectedPhotoItem: PhotosPickerItem?

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(
                title: "Add a report",
                subtitle: "OCR reads English text (JPG, PNG, or PDF up to 12 MB)",
                onBack: { dismiss() }
            )

            switch uploadState {
            case .idle:
                idleContent
            case .inProgress(let phase):
                progressContent(phase)
            case .failure(let message):
                ErrorCardView(
                    title: "Couldn't read this report",
                    message: message,
                    primaryTitle: pendingPayload != nil ? "Try again" : "Choose another file",
                    primaryAction: {
                        if let payload = pendingPayload {
                            Task { await performUpload(data: payload.data, filename: payload.filename, mimeType: payload.mimeType) }
                        } else {
                            uploadState = .idle
                        }
                    },
                    secondaryTitle: "Pick a different file",
                    secondaryAction: {
                        pendingPayload = nil
                        currentUploadId = UUID().uuidString
                        uploadState = .idle
                    }
                )
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showCameraPicker) {
            #if canImport(UIKit)
            CameraCaptureView { image in
                showCameraPicker = false
                guard let image else { return }
                let resized = resizeImageIfNeeded(image, maxWidth: 2500)
                if let jpeg = resized.jpegData(compressionQuality: 0.9) {
                    currentUploadId = UUID().uuidString
                    Task { await performUpload(data: jpeg, filename: "scan.jpg", mimeType: "image/jpeg") }
                }
            }
            .ignoresSafeArea()
            #endif
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.pdf, .jpeg, .png]
        ) { result in
            switch result {
            case .success(let url):
                Task { await handleImportedFile(url) }
            case .failure(let error):
                uploadState = .failure(error.localizedDescription)
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            Task { await handlePhotoItem(item) }
        }
    }

    private var idleContent: some View {
        VStack(alignment: .leading, spacing: AppSpace.xl) {
            if showCameraExplainer {
                AppCard(depth: .raised) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        IconTile(systemImage: "camera.fill")
                        Text(cameraDenied ? "Camera access is off" : "Allow camera access")
                            .font(AppTypography.h2)
                            .foregroundStyle(palette.text)
                        Text(
                            cameraDenied
                            ? "Turn on Camera for MedAIx in Settings, or choose a report from your photos or files instead."
                            : "MedAIx only uses the camera when you tap Scan a report. Photos are sent securely to extract lab values."
                        )
                        .font(AppTypography.body)
                        .foregroundStyle(palette.muted)

                        if cameraDenied {
                            PrimaryButton("Open Settings") {
                                #if canImport(UIKit)
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                                #endif
                            }
                        } else {
                            PrimaryButton("Continue to camera") {
                                Task { await requestCameraAccess() }
                            }
                        }

                        GhostButton("Choose from files instead") {
                            showCameraExplainer = false
                            showFileImporter = true
                        }
                    }
                }
            } else {
                AppCard(depth: .raised) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        IconTile(systemImage: "doc.viewfinder", size: 56, iconSize: 26)
                        Text("Scan or upload a lab report")
                            .font(AppTypography.h2)
                            .foregroundStyle(palette.text)
                        Text("Place the page flat in good light so numbers and reference ranges stay sharp.")
                            .font(AppTypography.body)
                            .foregroundStyle(palette.muted)

                        PrimaryButton("Scan a report", systemImage: "camera.fill") {
                            checkCameraPermission()
                        }

                        GhostButton("Choose from Photos", systemImage: "photo.on.rectangle") {
                            showPhotoPicker = true
                        }

                        GhostButton("Choose PDF or file", systemImage: "folder") {
                            showFileImporter = true
                        }
                    }
                }
            }
        }
    }

    private func progressContent(_ phase: UploadPhase) -> some View {
        let title: String
        let body: String
        switch phase {
        case .uploading:
            title = "Uploading your report…"
            body = "Sending your file securely to MedAIx."
        case .reading:
            title = "Reading lab values…"
            body = "Extracting text and numbers from the page."
        case .explaining:
            title = "Writing plain-language summary…"
            body = "Translating medical terms into clear notes."
        }

        return VStack(spacing: AppSpace.cardGap) {
            AiSurface {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    HStack(spacing: AppSpace.md) {
                        ProgressView().tint(palette.ai)
                        CardTag(systemImage: "sparkles", text: "Working on your report", color: palette.ai)
                    }
                    Text(title)
                        .font(AppTypography.h2)
                        .foregroundStyle(palette.text)
                    Text(body)
                        .font(AppTypography.body)
                        .foregroundStyle(palette.muted)
                }
            }
            SkeletonCard()
            SlowOperationHint()
        }
    }

    private func checkCameraPermission() {
        #if canImport(UIKit)
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            container.toast.show("Camera is unavailable on this device. Choose a photo or PDF.")
            return
        }
        #endif

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showCameraPicker = true
        case .notDetermined:
            cameraDenied = false
            showCameraExplainer = true
        default:
            cameraDenied = true
            showCameraExplainer = true
        }
    }

    private func requestCameraAccess() async {
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        if granted {
            showCameraExplainer = false
            showCameraPicker = true
        } else {
            cameraDenied = true
        }
    }

    private func handlePhotoItem(_ item: PhotosPickerItem) async {
        defer { selectedPhotoItem = nil }
        guard let rawData = try? await item.loadTransferable(type: Data.self) else {
            uploadState = .failure("Could not read the selected photo.")
            return
        }
        #if canImport(UIKit)
        let dataToSend: Data
        if let img = UIImage(data: rawData), let jpeg = resizeImageIfNeeded(img, maxWidth: 2500).jpegData(compressionQuality: 0.9) {
            dataToSend = jpeg
        } else {
            dataToSend = rawData
        }
        #else
        let dataToSend = rawData
        #endif
        currentUploadId = UUID().uuidString
        await performUpload(data: dataToSend, filename: "photo.jpg", mimeType: "image/jpeg")
    }

    private func handleImportedFile(_ url: URL) async {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        do {
            let data = try Data(contentsOf: url)
            let ext = url.pathExtension.lowercased()
            let mimeType: String
            switch ext {
            case "pdf": mimeType = "application/pdf"
            case "png": mimeType = "image/png"
            default: mimeType = "image/jpeg"
            }
            currentUploadId = UUID().uuidString
            await performUpload(data: data, filename: url.lastPathComponent, mimeType: mimeType)
        } catch {
            uploadState = .failure("Could not open that file: \(error.localizedDescription)")
        }
    }

    private func performUpload(data: Data, filename: String, mimeType: String) async {
        pendingPayload = (data, filename, mimeType)
        uploadState = .inProgress(.uploading)

        do {
            let report = try await container.reportsRepository.uploadAndExplain(
                fileData: data,
                filename: filename,
                mimeType: mimeType,
                uploadId: currentUploadId
            ) { phase in
                Task { @MainActor in
                    uploadState = .inProgress(phase)
                }
            }
            await container.insightsRepository.invalidateCache()
            AppHaptics.shared.success()
            container.toast.show(report.duplicate ? "Already uploaded — opened existing report." : "Report ready to review.")
            container.router.openReport(id: report.id)
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
        } catch {
            AppHaptics.shared.error()
            uploadState = .failure(error.localizedDescription)
        }
    }

    #if canImport(UIKit)
    private func resizeImageIfNeeded(_ image: UIImage, maxWidth: CGFloat) -> UIImage {
        let size = image.size
        guard size.width > maxWidth else { return image }
        let scale = maxWidth / size.width
        let newSize = CGSize(width: maxWidth, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
    #endif
}

#if canImport(UIKit)
private struct CameraCaptureView: UIViewControllerRepresentable {
    let onCapture: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onCapture: onCapture) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onCapture: (UIImage?) -> Void
        init(onCapture: @escaping (UIImage?) -> Void) { self.onCapture = onCapture }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            let image = info[.originalImage] as? UIImage
            onCapture(image)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCapture(nil)
        }
    }
}
#endif
