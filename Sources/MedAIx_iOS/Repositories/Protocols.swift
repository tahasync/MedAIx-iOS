import Foundation

public protocol ReportsRepository: Sendable {
    func listReports() async throws -> [LabReport]
    func getReport(id: Int) async throws -> LabReport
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
    func undoEntry(clientId: String) async throws -> WellnessDay
    func flushPending() async
    func clearLocal() async
}
