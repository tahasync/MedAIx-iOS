import AVFoundation
import PhotosUI
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct ScanLabelView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer

    @State private var isScanning = false
    @State private var scanResult: ScanResult?
    @State private var errorMessage: String?
    @State private var showPhotoPicker = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showCameraPicker = false

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(
                title: "Scan label",
                subtitle: "On-device OCR reads medicine packets",
                onBack: { dismiss() }
            )

            if isScanning {
                VStack(spacing: AppSpace.cardGap) {
                    AiSurface {
                        HStack(spacing: AppSpace.md) {
                            ProgressView().tint(palette.ai)
                            Text("Reading packet text…")
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                        }
                    }
                    SkeletonCard()
                }
            } else if let result = scanResult {
                AppCard(depth: .raised) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        StatusLabel(
                            status: result.safeWithCurrent ? .ok : .warn,
                            text: result.safeWithCurrent ? "No common conflict found" : "Possible interaction",
                            multiline: true
                        )

                        Text(result.dosage.isEmpty ? result.readName : "\(result.readName) · \(result.dosage)")
                            .font(AppTypography.h2)
                            .foregroundStyle(palette.text)

                        Text("Generic: \(result.genericName)")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.muted)

                        Text(result.note)
                            .font(AppTypography.body)
                            .foregroundStyle(palette.text)

                        PrimaryButton("Add to my medicines", systemImage: "plus") {
                            Task {
                                let med = Medicine(
                                    id: 0,
                                    name: result.readName,
                                    dosage: result.dosage,
                                    frequency: "Once daily",
                                    scheduleTimes: ["08:00"],
                                    notes: "Added via label scan"
                                )
                                _ = try? await container.medsRepository.add(med)
                                AppHaptics.shared.success()
                                container.toast.show("Saved \(result.readName) to Medicines.")
                                dismiss()
                            }
                        }

                        GhostButton("Scan another packet") {
                            scanResult = nil
                            errorMessage = nil
                        }
                    }
                }
            } else {
                VStack(spacing: AppSpace.cardGap) {
                    AppCard(depth: .raised) {
                        VStack(alignment: .leading, spacing: AppSpace.lg) {
                            IconTile(systemImage: "camera.viewfinder", size: 56, iconSize: 26)
                            Text("Point at the medicine label")
                                .font(AppTypography.h2)
                                .foregroundStyle(palette.text)
                            Text("Hold steady in even lighting. Text is read directly on your iPhone using Vision OCR.")
                                .font(AppTypography.body)
                                .foregroundStyle(palette.muted)

                            if let errorMessage {
                                InlineErrorBanner(errorMessage)
                            }

                            PrimaryButton("Open camera", systemImage: "camera.fill") {
                                openCamera()
                            }

                            GhostButton("Choose from Photos", systemImage: "photo.on.rectangle") {
                                showPhotoPicker = true
                            }
                        }
                    }
                }
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            Task { await handlePhoto(item) }
        }
        .sheet(isPresented: $showCameraPicker) {
            #if canImport(UIKit)
            LabelCameraPicker { image in
                showCameraPicker = false
                guard let image, let data = image.jpegData(compressionQuality: 0.9) else { return }
                Task { await processImageData(data) }
            }
            .ignoresSafeArea()
            #endif
        }
    }

    private func openCamera() {
        #if canImport(UIKit)
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            errorMessage = "Camera is unavailable on this device. Choose a photo instead."
            return
        }
        #endif
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showCameraPicker = true
        case .notDetermined:
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                if granted {
                    showCameraPicker = true
                } else {
                    errorMessage = "Camera permission was denied. Choose a photo from your library instead."
                }
            }
        default:
            errorMessage = "Camera access is off in Settings. Choose a photo from your library instead."
        }
    }

    private func handlePhoto(_ item: PhotosPickerItem) async {
        defer { selectedPhotoItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self) else {
            errorMessage = "Could not load the selected photo."
            return
        }
        await processImageData(data)
    }

    private func processImageData(_ data: Data) async {
        isScanning = true
        errorMessage = nil
        defer { isScanning = false }
        do {
            scanResult = try await container.medsRepository.scanLabel(imageData: data)
            AppHaptics.shared.success()
        } catch {
            AppHaptics.shared.error()
            errorMessage = error.localizedDescription
        }
    }
}

#if canImport(UIKit)
private struct LabelCameraPicker: UIViewControllerRepresentable {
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
            onCapture(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCapture(nil)
        }
    }
}
#endif
