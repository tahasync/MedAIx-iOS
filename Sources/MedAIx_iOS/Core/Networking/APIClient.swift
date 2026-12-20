import Foundation

public final class APIClient: Sendable {
    private let baseURLProvider: @Sendable () async -> String
    private let tokenProvider: @Sendable () async throws -> String?
    private let onRetryStateChanged: @Sendable (Bool) -> Void
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    public init(
        baseURLProvider: @escaping @Sendable () async -> String,
        tokenProvider: @escaping @Sendable () async throws -> String?,
        onRetryStateChanged: @escaping @Sendable (Bool) -> Void = { _ in }
    ) {
        self.baseURLProvider = baseURLProvider
        self.tokenProvider = tokenProvider
        self.onRetryStateChanged = onRetryStateChanged

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
        self.encoder = JSONEncoder()
    }

    public func get<T: Decodable & Sendable>(
        _ path: String,
        query: [URLQueryItem] = [],
        authenticated: Bool = true
    ) async throws -> T {
        let request = try await buildRequest(method: "GET", path: path, query: query, authenticated: authenticated)
        return try await executeWithRetry(request: request, maxAttempts: 3, retryTransportErrors: true)
    }

    public func post<Body: Encodable, T: Decodable & Sendable>(
        _ path: String,
        body: Body,
        authenticated: Bool = true
    ) async throws -> T {
        var request = try await buildRequest(method: "POST", path: path, authenticated: authenticated)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        return try await executeWithRetry(request: request, maxAttempts: 3, retryTransportErrors: true)
    }

    public func putJSON<T: Decodable & Sendable>(
        _ path: String,
        jsonObject: [String: Any],
        authenticated: Bool = true
    ) async throws -> T {
        var request = try await buildRequest(method: "PUT", path: path, authenticated: authenticated)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: jsonObject)
        return try await executeWithRetry(request: request, maxAttempts: 3, retryTransportErrors: true)
    }

    public func put<Body: Encodable, T: Decodable & Sendable>(
        _ path: String,
        body: Body,
        authenticated: Bool = true
    ) async throws -> T {
        var request = try await buildRequest(method: "PUT", path: path, authenticated: authenticated)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        return try await executeWithRetry(request: request, maxAttempts: 3, retryTransportErrors: true)
    }

    public func patch<Body: Encodable, T: Decodable & Sendable>(
        _ path: String,
        body: Body,
        authenticated: Bool = true
    ) async throws -> T {
        var request = try await buildRequest(method: "PATCH", path: path, authenticated: authenticated)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try encoder.encode(body)
        return try await executeWithRetry(request: request, maxAttempts: 3, retryTransportErrors: true)
    }

    public func delete<T: Decodable & Sendable>(
        _ path: String,
        query: [URLQueryItem] = [],
        authenticated: Bool = true
    ) async throws -> T {
        let request = try await buildRequest(method: "DELETE", path: path, query: query, authenticated: authenticated)
        return try await executeWithRetry(request: request, maxAttempts: 3, retryTransportErrors: true)
    }

    public func uploadReport(
        fileData: Data,
        filename: String,
        mimeType: String,
        uploadId: String
    ) async throws -> OcrUploadResultDTO {
        var request = try await buildRequest(method: "POST", path: "/upload-report", authenticated: true)
        request.timeoutInterval = 90

        var multipart = MultipartFormData()
        multipart.addField(name: "language", value: "english")
        multipart.addField(name: "upload_id", value: uploadId)
        multipart.addFile(name: "file", filename: filename, mimeType: mimeType, data: fileData)

        request.setValue("multipart/form-data; boundary=\(multipart.boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = multipart.finalize()

        // Upload only retries 502/503 (never client timeouts) to avoid duplicate work.
        return try await executeWithRetry(request: request, maxAttempts: 3, retryTransportErrors: false)
    }

    private func buildRequest(
        method: String,
        path: String,
        query: [URLQueryItem] = [],
        authenticated: Bool
    ) async throws -> URLRequest {
        let rawBase = (await baseURLProvider()).trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        guard var components = URLComponents(string: rawBase + path) else {
            throw APIError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if authenticated {
            if let token = try await tokenProvider(), !token.isEmpty {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            } else {
                throw APIError.unauthorized("Please sign in to continue.")
            }
        }
        return request
    }

    private func executeWithRetry<T: Decodable & Sendable>(
        request: URLRequest,
        maxAttempts: Int,
        retryTransportErrors: Bool
    ) async throws -> T {
        var attempt = 0
        defer { onRetryStateChanged(false) }

        while true {
            attempt += 1
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.unknown("Unexpected network response.")
                }

                if (200...299).contains(http.statusCode) {
                    do {
                        return try decoder.decode(T.self, from: data)
                    } catch {
                        throw APIError.decoding(error.localizedDescription)
                    }
                }

                // Cold-start 502/503 retry for Render free tier
                if (http.statusCode == 502 || http.statusCode == 503) && attempt < maxAttempts {
                    onRetryStateChanged(true)
                    try await Task.sleep(for: .seconds(attempt == 1 ? 2 : 3))
                    continue
                }

                throw mapHTTPError(statusCode: http.statusCode, data: data)
            } catch let error as APIError {
                throw error
            } catch let urlError as URLError {
                if urlError.code == .notConnectedToInternet || urlError.code == .networkConnectionLost {
                    throw APIError.offline
                }
                if retryTransportErrors && attempt < maxAttempts {
                    onRetryStateChanged(true)
                    try await Task.sleep(for: .seconds(attempt == 1 ? 2 : 3))
                    continue
                }
                throw APIError.unknown(urlError.localizedDescription)
            } catch {
                throw APIError.unknown(error.localizedDescription)
            }
        }
    }

    private func mapHTTPError(statusCode: Int, data: Data) -> APIError {
        let detail = (try? decoder.decode(APIDetailDTO.self, from: data))?.detail
        let fallback = detail ?? "Something went wrong (HTTP \(statusCode))."

        switch statusCode {
        case 401:
            return .unauthorized(detail ?? "Your session expired. Please sign in again.")
        case 403:
            if fallback.localizedCaseInsensitiveContains("verify") {
                return .emailUnverified(fallback)
            }
            return .unauthorized(fallback)
        case 404:
            return .notFound(detail ?? "That item could not be found.")
        case 413:
            return .payloadTooLarge(detail ?? "This file is too large (max 12 MB).")
        case 415:
            return .unsupportedMedia(detail ?? "Unsupported file type. Use JPG, PNG, or PDF.")
        case 422:
            return .validation(fallback)
        case 429:
            return .rateLimited(detail ?? "Too many requests right now. Please wait a moment.")
        case 500...599:
            return .serverError(statusCode, detail ?? "MedAIx is temporarily unavailable. Please try again.")
        default:
            return .unknown(fallback)
        }
    }
}
