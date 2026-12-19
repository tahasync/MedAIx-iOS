import Foundation

public final class APIProfileRepository: ProfileRepository {
    private let client: APIClient

    public init(client: APIClient) {
        self.client = client
    }

    public func getProfile() async throws -> PatientProfile {
        let dto: ProfileDTO = try await client.get("/profile")
        return PatientProfile(dto: dto)
    }

    public func updateProfile(_ draft: ProfileDraft) async throws -> PatientProfile {
        let dto: ProfileDTO = try await client.putJSON("/profile", jsonObject: draft.toJSONDictionary())
        return PatientProfile(dto: dto)
    }

    public func deleteHealthData() async throws {
        let _: DeletedResponseDTO = try await client.delete("/profile")
    }

    public func deleteAccount() async throws {
        let _: DeletedResponseDTO = try await client.delete("/account")
    }
}
