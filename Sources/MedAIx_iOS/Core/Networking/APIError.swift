import Foundation

public enum APIError: LocalizedError, Sendable, Equatable {
    case unauthorized(String)
    case emailUnverified(String)
    case notFound(String)
    case payloadTooLarge(String)
    case unsupportedMedia(String)
    case validation(String)
    case rateLimited(String)
    case serverError(Int, String)
    case offline
    case invalidURL
    case decoding(String)
    case unknown(String)

    public var isUnauthorized: Bool {
        if case .unauthorized = self { return true }
        return false
    }

    public var isServerError: Bool {
        if case .serverError = self { return true }
        return false
    }

    public var errorDescription: String? {
        switch self {
        case .unauthorized(let msg): msg
        case .emailUnverified(let msg): msg
        case .notFound(let msg): msg
        case .payloadTooLarge(let msg): msg
        case .unsupportedMedia(let msg): msg
        case .validation(let msg): msg
        case .rateLimited(let msg): msg
        case .serverError(_, let msg): msg
        case .offline: "You appear to be offline. Check your connection and try again."
        case .invalidURL: "Invalid API server URL."
        case .decoding(let msg): "Could not read the server response (\(msg))."
        case .unknown(let msg): msg
        }
    }
}
