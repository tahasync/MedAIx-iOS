import Foundation

public enum FirebaseAuthError: LocalizedError, Sendable {
    case missingAPIKey
    case invalidEndpoint
    case invalidCredentials
    case emailInUse
    case weakPassword
    case emailNotVerified
    case verificationEmailFailed
    case network(String)
    case server(String)

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "Firebase Web API key is not configured yet. Tap the gear icon in the top-right corner to add it, or use Demo Mode."
        case .invalidEndpoint:
            "Could not build the sign-in request URL. Check your Firebase Web API key in Connection settings."
        case .invalidCredentials:
            "Email or password did not match. Please check and try again."
        case .emailInUse:
            "An account with this email already exists. Try signing in instead."
        case .weakPassword:
            "Password must be at least 10 characters with uppercase, lowercase, and a number."
        case .emailNotVerified:
            "Verify your email address before continuing."
        case .verificationEmailFailed:
            "Your account was created, but we couldn't send the verification email yet. Tap 'Send another link' to retry."
        case .network(let msg):
            msg
        case .server(let msg):
            msg
        }
    }
}

public final class FirebaseAuthClient: Sendable {
    private let apiKeyProvider: @Sendable () async -> String
    private let session: URLSession

    public init(apiKeyProvider: @escaping @Sendable () async -> String) {
        self.apiKeyProvider = apiKeyProvider
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        self.session = URLSession(configuration: config)
    }

    private func requireKey() async throws -> String {
        let key = (await apiKeyProvider()).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw FirebaseAuthError.missingAPIKey }
        return key
    }

    private func endpointURL(_ base: String, apiKey: String) throws -> URL {
        guard var components = URLComponents(string: base) else {
            throw FirebaseAuthError.invalidEndpoint
        }
        components.queryItems = [URLQueryItem(name: "key", value: apiKey)]
        guard let url = components.url else {
            throw FirebaseAuthError.invalidEndpoint
        }
        return url
    }

    public func signIn(email: String, password: String) async throws -> StoredAuthSession {
        let key = try await requireKey()
        let url = try endpointURL("https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword", apiKey: key)
        let payload: [String: Any] = [
            "email": email,
            "password": password,
            "returnSecureToken": true,
        ]
        let response: SignInResponse = try await post(url: url, payload: payload)
        let verified = try await lookupEmailVerified(idToken: response.idToken, apiKey: key)
        return StoredAuthSession(
            uid: response.localId,
            email: response.email,
            idToken: response.idToken,
            refreshToken: response.refreshToken,
            expiresAt: Date().addingTimeInterval(Double(response.expiresIn) ?? 3600),
            emailVerified: verified
        )
    }

    public func signUp(email: String, password: String) async throws -> StoredAuthSession {
        let key = try await requireKey()
        let url = try endpointURL("https://identitytoolkit.googleapis.com/v1/accounts:signUp", apiKey: key)
        let payload: [String: Any] = [
            "email": email,
            "password": password,
            "returnSecureToken": true,
        ]
        let response: SignInResponse = try await post(url: url, payload: payload)
        // Best-effort verification email; if sending fails, user can still resend from VerifyEmailView.
        try? await sendVerificationEmail(idToken: response.idToken)
        return StoredAuthSession(
            uid: response.localId,
            email: response.email,
            idToken: response.idToken,
            refreshToken: response.refreshToken,
            expiresAt: Date().addingTimeInterval(Double(response.expiresIn) ?? 3600),
            emailVerified: false
        )
    }

    public func sendVerificationEmail(idToken: String) async throws {
        let key = try await requireKey()
        let url = try endpointURL("https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode", apiKey: key)
        let payload: [String: Any] = [
            "requestType": "VERIFY_EMAIL",
            "idToken": idToken,
        ]
        let _: EmptyJSON = try await post(url: url, payload: payload)
    }

    public func refreshSession(_ current: StoredAuthSession) async throws -> StoredAuthSession {
        let key = try await requireKey()
        let url = try endpointURL("https://securetoken.googleapis.com/v1/token", apiKey: key)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "grant_type", value: "refresh_token"),
            URLQueryItem(name: "refresh_token", value: current.refreshToken),
        ]
        request.httpBody = form.percentEncodedQuery?.data(using: .utf8)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw FirebaseAuthError.network("Could not refresh your session. Check your connection.")
        }
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw mapFirebaseError(data: data)
        }
        let decoded = try JSONDecoder().decode(RefreshResponse.self, from: data)
        let verified = try await lookupEmailVerified(idToken: decoded.idToken, apiKey: key)
        return StoredAuthSession(
            uid: decoded.userId,
            email: current.email,
            idToken: decoded.idToken,
            refreshToken: decoded.refreshToken,
            expiresAt: Date().addingTimeInterval(Double(decoded.expiresIn) ?? 3600),
            emailVerified: verified
        )
    }

    public func deleteAccount(idToken: String) async throws {
        let key = try await requireKey()
        let url = try endpointURL("https://identitytoolkit.googleapis.com/v1/accounts:delete", apiKey: key)
        let _: EmptyJSON = try await post(url: url, payload: ["idToken": idToken])
    }

    public func signInWithApple(idToken: String, rawNonce: String) async throws -> StoredAuthSession {
        var components = URLComponents()
        components.queryItems = [
            URLQueryItem(name: "id_token", value: idToken),
            URLQueryItem(name: "nonce", value: rawNonce),
            URLQueryItem(name: "providerId", value: "apple.com"),
        ]
        let postBody = components.percentEncodedQuery ?? "id_token=\(idToken)&nonce=\(rawNonce)&providerId=apple.com"
        return try await signInWithIdp(postBody: postBody)
    }

    public func signInWithGoogle(idToken: String) async throws -> StoredAuthSession {
        var components = URLComponents()
        components.queryItems = [
            URLQueryItem(name: "id_token", value: idToken),
            URLQueryItem(name: "providerId", value: "google.com"),
        ]
        let postBody = components.percentEncodedQuery ?? "id_token=\(idToken)&providerId=google.com"
        return try await signInWithIdp(postBody: postBody)
    }

    private func signInWithIdp(postBody: String) async throws -> StoredAuthSession {
        let key = try await requireKey()
        let url = try endpointURL("https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp", apiKey: key)
        let payload: [String: Any] = [
            "postBody": postBody,
            "requestUri": "http://localhost",
            "returnIdpCredential": true,
            "returnSecureToken": true,
        ]
        let response: IdpSignInResponse = try await post(url: url, payload: payload)
        let verified = response.emailVerified ?? true
        return StoredAuthSession(
            uid: response.localId,
            email: response.email ?? "",
            idToken: response.idToken,
            refreshToken: response.refreshToken,
            expiresAt: Date().addingTimeInterval(Double(response.expiresIn) ?? 3600),
            emailVerified: verified
        )
    }

    private func lookupEmailVerified(idToken: String, apiKey: String) async throws -> Bool {
        let url = try endpointURL("https://identitytoolkit.googleapis.com/v1/accounts:lookup", apiKey: apiKey)
        let response: LookupResponse = try await post(url: url, payload: ["idToken": idToken])
        return response.users?.first?.emailVerified ?? false
    }

    private func post<T: Decodable>(url: URL, payload: [String: Any]) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw FirebaseAuthError.network("Could not reach the sign-in service. Check your connection.")
        }

        guard let http = response as? HTTPURLResponse else {
            throw FirebaseAuthError.server("Unexpected response from sign-in service.")
        }

        guard (200...299).contains(http.statusCode) else {
            throw mapFirebaseError(data: data)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw FirebaseAuthError.server("Unexpected sign-in response format.")
        }
    }

    private func mapFirebaseError(data: Data) -> FirebaseAuthError {
        if let parsed = try? JSONDecoder().decode(FirebaseErrorEnvelope.self, from: data) {
            let code = parsed.error.message
            if code.contains("INVALID_LOGIN_CREDENTIALS") || code.contains("INVALID_PASSWORD") || code.contains("EMAIL_NOT_FOUND") {
                return .invalidCredentials
            }
            if code.contains("EMAIL_EXISTS") {
                return .emailInUse
            }
            if code.contains("WEAK_PASSWORD") {
                return .weakPassword
            }
            if code.contains("API_KEY_INVALID") {
                return .missingAPIKey
            }
            return .server("Sign-in failed (\(code)).")
        }
        return .server("Sign-in failed. Please try again.")
    }
}

private struct SignInResponse: Decodable {
    let localId: String
    let email: String
    let idToken: String
    let refreshToken: String
    let expiresIn: String
}

private struct IdpSignInResponse: Decodable {
    let localId: String
    let email: String?
    let idToken: String
    let refreshToken: String
    let expiresIn: String
    let emailVerified: Bool?
}

private struct RefreshResponse: Decodable {
    let idToken: String
    let refreshToken: String
    let expiresIn: String
    let userId: String

    enum CodingKeys: String, CodingKey {
        case idToken = "id_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case userId = "user_id"
    }
}

private struct LookupResponse: Decodable {
    struct UserRecord: Decodable {
        let emailVerified: Bool?
    }
    let users: [UserRecord]?
}

private struct EmptyJSON: Decodable {}

private struct FirebaseErrorEnvelope: Decodable {
    struct Inner: Decodable {
        let message: String
    }
    let error: Inner
}
