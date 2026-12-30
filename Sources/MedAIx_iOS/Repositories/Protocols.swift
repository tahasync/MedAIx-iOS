import Foundation

public protocol ReportsRepository: Sendable {
    func listReports() async throws -> [LabReport]
    func getReport(id: Int) async throws -> LabReport
    func renameReport(id: Int, title: String) async throws -> String
    func uploadAndExplain(
        fileData: Data,
        filename: String,
        mimeType: String,
        uploadId: String,
        onPhase: @Sendable (UploadPhase) -> Void
    ) async throws -> LabReport
}

public protocol ProfileRepository: Sendable {
    func getProfile() async throws -> PatientProfile
    func updateProfile(_ draft: ProfileDraft) async throws -> PatientProfile
    func deleteHealthData() async throws
    func deleteAccount() async throws
}

public protocol InsightsRepository: Sendable {
    func getTrendOverview(forceRefresh: Bool) async throws -> TrendOverview
    func getTrendSeries(marker: String) async throws -> TrendSeries?
    func invalidateCache() async
}

public protocol WellnessRepository: Sendable {
    func today() async throws -> WellnessDay
    func week() async throws -> [WellnessDay]
    func logWater(ml: Int, clientId: String) async throws -> WellnessDay
    func logSteps(count: Int, clientId: String) async throws -> WellnessDay
    func logExercise(label: String, minutes: Int, clientId: String) async throws -> WellnessDay
    func logCheckIn(score: Int, note: String?, clientId: String) async throws -> WellnessDay
    func logSleep(minutes: Int, clientId: String) async throws -> WellnessDay
    func replaceImportedSteps(day: String, steps: Int) async throws -> WellnessDay
    func replaceImportedSleep(day: String, minutes: Int, source: String?) async throws -> WellnessDay
    func deleteImportedHealth() async throws -> Int
    func undoEntry(clientId: String) async throws -> WellnessDay
    func flushPending() async
    func clearLocal() async
}

public protocol MedsRepository: Sendable {
    func list() async throws -> [Medicine]
    func suggestions() async throws -> [String]
    func add(_ medicine: Medicine) async throws -> Medicine
    func update(_ medicine: Medicine) async throws -> Medicine
    func remove(id: Int) async throws
    func checkInteractions() async throws -> [InteractionWarning]
    func scanLabel(imageData: Data) async throws -> ScanResult
}

public protocol ShareRepository: Sendable {
    func active() async throws -> ShareSession?
    func create(minutes: Int) async throws -> ShareSession
    func revoke() async throws
    func portalView(code: String) async throws -> DoctorPortalViewData
}

public protocol DoctorRepository: Sendable {
    func symptoms() async throws -> [String]
    func match(symptom: String) async throws -> SpecialistMatch
}

public protocol ScreeningRepository: Sendable {
    func dengueScreening(_ input: DengueScreeningRequestDTO) async throws -> ExperimentalScreeningResponseDTO
    func anemiaScreening(_ input: AnemiaScreeningRequestDTO) async throws -> ExperimentalScreeningResponseDTO
}
