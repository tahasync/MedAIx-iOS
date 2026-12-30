import Foundation
#if canImport(UIKit)
import UIKit
#endif
#if canImport(Vision)
import Vision
#endif

// MARK: - Experimental Screening Repository (Live API v0.2.6)

public final class APIScreeningRepository: ScreeningRepository {
    private let client: APIClient

    public init(client: APIClient) {
        self.client = client
    }

    public func dengueScreening(_ input: DengueScreeningRequestDTO) async throws -> ExperimentalScreeningResponseDTO {
        try await client.post("/experimental/dengue-screening", body: input)
    }

    public func anemiaScreening(_ input: AnemiaScreeningRequestDTO) async throws -> ExperimentalScreeningResponseDTO {
        try await client.post("/experimental/anemia-screening", body: input)
    }
}

// MARK: - Medications Repository (On-device persisted + Vision OCR label reader)
// Note: MedAIx v0.2.6 backend does not yet expose /meds routes; this mirrors
// Flutter's `FakeMedsRepository` with real UserDefaults persistence per user
// and on-device Vision OCR for label scanning.

public actor LocalMedsRepository: MedsRepository {
    private let defaults = UserDefaults.standard
    private let userIdProvider: @Sendable () async -> String

    public static let catalogue: [String] = [
        "Metformin 500 mg",
        "Ibuprofen 400 mg",
        "Warfarin 5 mg",
        "Paracetamol 500 mg",
        "Amlodipine 5 mg",
        "Atorvastatin 20 mg",
    ]

    public init(userIdProvider: @escaping @Sendable () async -> String) {
        self.userIdProvider = userIdProvider
    }

    private func storageKey(for userId: String) -> String {
        "medaix.meds.v1.\(userId)"
    }

    private func loadItems(userId: String) -> [Medicine] {
        if let data = defaults.data(forKey: storageKey(for: userId)),
           let items = try? JSONDecoder().decode([Medicine].self, from: data)
        {
            return items
        }
        return [
            Medicine(id: 1, name: "Metformin", dosage: "500 mg", frequency: "Twice daily", scheduleTimes: ["08:00", "20:00"], notes: "Take with meals"),
            Medicine(id: 2, name: "Atorvastatin", dosage: "20 mg", frequency: "Once daily", scheduleTimes: ["21:00"]),
        ]
    }

    private func saveItems(_ items: [Medicine], userId: String) {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: storageKey(for: userId))
        }
    }

    public func list() async throws -> [Medicine] {
        let uid = await userIdProvider()
        return loadItems(userId: uid)
    }

    public func suggestions() async throws -> [String] {
        let uid = await userIdProvider()
        let existing = Set(loadItems(userId: uid).map { $0.displayTitle.lowercased() })
        return Self.catalogue.filter { !existing.contains($0.lowercased()) }
    }

    public func add(_ medicine: Medicine) async throws -> Medicine {
        let uid = await userIdProvider()
        var items = loadItems(userId: uid)
        let nextId = (items.map(\.id).max() ?? 0) + 1
        let created = Medicine(
            id: nextId,
            name: medicine.name.trimmingCharacters(in: .whitespacesAndNewlines),
            dosage: medicine.dosage.trimmingCharacters(in: .whitespacesAndNewlines),
            frequency: medicine.frequency,
            scheduleTimes: medicine.scheduleTimes,
            isArchived: medicine.isArchived,
            notes: medicine.notes
        )
        items.append(created)
        saveItems(items, userId: uid)
        return created
    }

    public func update(_ medicine: Medicine) async throws -> Medicine {
        let uid = await userIdProvider()
        var items = loadItems(userId: uid)
        if let idx = items.firstIndex(where: { $0.id == medicine.id }) {
            items[idx] = medicine
            saveItems(items, userId: uid)
        }
        return medicine
    }

    public func remove(id: Int) async throws {
        let uid = await userIdProvider()
        var items = loadItems(userId: uid)
        items.removeAll { $0.id == id }
        saveItems(items, userId: uid)
    }

    public func checkInteractions() async throws -> [InteractionWarning] {
        let uid = await userIdProvider()
        let active = loadItems(userId: uid).filter { !$0.isArchived }
        let tokens = Set(active.map { $0.name.lowercased().split(separator: " ").first.map(String.init) ?? "" })
        var warnings: [InteractionWarning] = []
        if tokens.contains("ibuprofen") && tokens.contains("warfarin") {
            warnings.append(InteractionWarning(
                title: "Ibuprofen with warfarin",
                body: "Together they raise the risk of serious bleeding. Don’t take both unless your doctor agrees."
            ))
        }
        if tokens.contains("metformin") && tokens.contains("ibuprofen") {
            warnings.append(InteractionWarning(
                title: "Ibuprofen with metformin",
                body: "Long courses of ibuprofen can strain the kidneys, which also clear metformin. Short use is usually fine; ask if it is more than a few days."
            ))
        }
        return warnings
    }

    public func scanLabel(imageData: Data) async throws -> ScanResult {
        let uid = await userIdProvider()
        let active = loadItems(userId: uid).filter { !$0.isArchived }

        #if canImport(UIKit) && canImport(Vision)
        if let uiImage = UIImage(data: imageData), let cgImage = uiImage.cgImage {
            let recognized = await recognizeText(in: cgImage)
            if !recognized.isEmpty {
                let parsed = parseScannedLabel(recognized, activeMeds: active)
                return parsed
            }
        }
        #endif

        return ScanResult(
            readName: "Panadol",
            genericName: "Paracetamol",
            dosage: "500 mg",
            safeWithCurrent: true,
            note: "On-device scan preview. Confirm the label text against the printed medicine packet."
        )
    }

    #if canImport(Vision)
    private func recognizeText(in cgImage: CGImage) async -> [String] {
        await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { req, _ in
                let strings = (req.results as? [VNRecognizedTextObservation])?.compactMap {
                    $0.topCandidates(1).first?.string
                } ?? []
                continuation.resume(returning: strings)
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: [])
            }
        }
    }
    #endif

    private func parseScannedLabel(_ lines: [String], activeMeds: [Medicine]) -> ScanResult {
        let combined = lines.joined(separator: " ")
        let dosageRegex = try? NSRegularExpression(pattern: #"\b\d+(?:\.\d+)?\s*(?:mg|mcg|g|ml|IU)\b"#, options: .caseInsensitive)
        let ns = combined as NSString
        let dosageMatch = dosageRegex?.firstMatch(in: combined, range: NSRange(location: 0, length: ns.length))
        let dosage = dosageMatch.map { ns.substring(with: $0.range) } ?? ""

        let firstName = lines.first { $0.trimmingCharacters(in: .whitespaces).count >= 3 }?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "Scanned medicine"
        let lower = combined.lowercased()
        let activeTokens = Set(activeMeds.map { $0.name.lowercased().split(separator: " ").first.map(String.init) ?? "" })

        let hasConflict = (lower.contains("ibuprofen") && (activeTokens.contains("warfarin") || activeTokens.contains("metformin")))
            || (lower.contains("warfarin") && activeTokens.contains("ibuprofen"))

        return ScanResult(
            readName: firstName,
            genericName: lower.contains("panadol") ? "Paracetamol" : firstName,
            dosage: dosage,
            safeWithCurrent: !hasConflict,
            note: hasConflict
                ? "Possible interaction with your current medicines. Check with your pharmacist or doctor before taking."
                : "No common conflicts detected with your active list. Always confirm with your pharmacist."
        )
    }
}

// MARK: - Share & Doctor Portal Repository (Local session backing until backend adds /share routes)

public actor LocalShareRepository: ShareRepository {
    private var current: ShareSession?
    private var counter = 0
    private let patientNameProvider: @Sendable () async -> String

    public init(patientNameProvider: @escaping @Sendable () async -> String = { "Patient" }) {
        self.patientNameProvider = patientNameProvider
    }

    public func active() async throws -> ShareSession? {
        if let s = current, s.isExpired() {
            current = nil
        }
        return current
    }

    public func create(minutes: Int) async throws -> ShareSession {
        let now = Date()
        counter += 1
        let code = "MDX-\(String(Int(now.timeIntervalSince1970), radix: 36).uppercased())-\(counter)"
        let session = ShareSession(
            code: code,
            minutes: minutes,
            createdAt: now,
            expiresAt: now.addingTimeInterval(TimeInterval(minutes * 60))
        )
        current = session
        return session
    }

    public func revoke() async throws {
        current = nil
    }

    public func portalView(code: String) async throws -> DoctorPortalViewData {
        let name = await patientNameProvider()
        let expires = (current?.code == code && current?.isExpired() == false)
            ? current!.expiresAt
            : Date().addingTimeInterval(30 * 60)
        return DoctorPortalViewData(
            patientName: name,
            summary: "Shared read-only clinical snapshot",
            records: [
                SharedRecord(kind: .report, title: "Recent lab reports"),
                SharedRecord(kind: .medicines, title: "Active medications"),
            ],
            expiresAt: expires
        )
    }
}

// MARK: - Doctor Match Repository (Matches Flutter `FakeDoctorRepository`)

public actor LocalDoctorRepository: DoctorRepository {
    private static let matches: [String: SpecialistMatch] = [
        "Thirst and tiredness": SpecialistMatch(
            specialist: "Endocrinologist",
            why: "Your HbA1c is rising and you mentioned thirst and tiredness. These often point to blood sugar changes."
        ),
        "Chest pain": SpecialistMatch(
            specialist: "Cardiologist",
            why: "Chest pain should be checked by a heart specialist first, even when it turns out to be muscular. If it is severe or sudden, go to emergency now."
        ),
        "Skin rash": SpecialistMatch(
            specialist: "Dermatologist",
            why: "A skin specialist can tell an allergy from an infection by looking, and you have a listed allergy."
        ),
        "Joint pain": SpecialistMatch(
            specialist: "Rheumatologist",
            why: "Pain in several joints, especially in the morning, is usually assessed by a joint and autoimmune specialist."
        ),
    ]

    public init() {}

    public func symptoms() async throws -> [String] {
        Array(Self.matches.keys).sorted()
    }

    public func match(symptom: String) async throws -> SpecialistMatch {
        Self.matches[symptom] ?? SpecialistMatch(
            specialist: "General physician",
            why: "A general physician can examine you and refer you to the right specialist."
        )
    }
}
