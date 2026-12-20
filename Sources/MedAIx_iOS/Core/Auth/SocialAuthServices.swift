import AuthenticationServices
import CryptoKit
import Foundation
import Security
#if canImport(UIKit)
import UIKit
#endif

public enum SocialAuthError: LocalizedError, Sendable {
    case cancelled
    case appleSignInUnavailable
    case missingGoogleClientID
    case invalidGoogleClientID
    case missingToken
    case stateMismatch
    case presentationUnavailable
    case tokenExchangeFailed(String)

    public var isCancelled: Bool {
        if case .cancelled = self { return true }
        return false
    }

    public var errorDescription: String? {
        switch self {
        case .cancelled:
            "Sign-in was cancelled."
        case .appleSignInUnavailable:
            "Sign in with Apple requires a paid Apple Developer provisioning profile and isn't available in free sideloaded builds. Please use Email & Password or Continue with Google instead."
        case .missingGoogleClientID:
            "Google Sign-In needs GOOGLE_IOS_CLIENT_ID. Tap the gear icon in the top-right corner of this screen to enter your iOS OAuth client ID from Google Cloud Console, or use Email & Password."
        case .invalidGoogleClientID:
            "Google iOS Client ID format looks invalid (expected *.apps.googleusercontent.com). Update it via the gear icon in the top-right corner."
        case .missingToken:
            "Could not read an identity token from the sign-in provider."
        case .stateMismatch:
            "Sign-in verification failed (state mismatch). Please try again."
        case .presentationUnavailable:
            "Unable to find an active window to present sign-in."
        case .tokenExchangeFailed(let detail):
            "Google token exchange failed: \(detail)"
        }
    }
}

public enum OAuthCrypto {
    public static func randomURLSafeString(byteCount: Int = 32) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        return base64URL(Data(bytes))
    }

    public static func sha256Hex(_ input: String) -> String {
        let digest = SHA256.hash(data: Data(input.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func sha256Base64URL(_ input: String) -> String {
        let digest = SHA256.hash(data: Data(input.utf8))
        return base64URL(Data(digest))
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

public struct AppleSignInResult: Sendable {
    public let idToken: String
    public let rawNonce: String
    public let fullName: String?
    public let email: String?
}

@MainActor
public final class AppleSignInService: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    private var continuation: CheckedContinuation<AppleSignInResult, Error>?
    private var currentRawNonce: String?

    public override init() {
        super.init()
    }

    public func signIn() async throws -> AppleSignInResult {
        let rawNonce = OAuthCrypto.randomURLSafeString(byteCount: 32)
        let hashedNonce = OAuthCrypto.sha256Hex(rawNonce)
        self.currentRawNonce = rawNonce

        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = hashedNonce

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            controller.performRequests()
        }
    }

    public func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        #if canImport(UIKit)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let keyWindow = scenes.flatMap(\.windows).first(where: { $0.isKeyWindow }) {
            return keyWindow
        }
        if let firstWindow = scenes.flatMap(\.windows).first {
            return firstWindow
        }
        return UIWindow()
        #else
        return ASPresentationAnchor()
        #endif
    }

    public func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let continuation = self.continuation else { return }
        self.continuation = nil

        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8),
              let rawNonce = self.currentRawNonce
        else {
            continuation.resume(throwing: SocialAuthError.missingToken)
            return
        }

        let formattedName: String?
        if let nameComponents = credential.fullName {
            let formatted = PersonNameComponentsFormatter().string(from: nameComponents)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            formattedName = formatted.isEmpty ? nil : formatted
        } else {
            formattedName = nil
        }

        continuation.resume(
            returning: AppleSignInResult(
                idToken: idToken,
                rawNonce: rawNonce,
                fullName: formattedName,
                email: credential.email
            )
        )
    }

    public func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        guard let continuation = self.continuation else { return }
        self.continuation = nil

        if let authError = error as? ASAuthorizationError {
            switch authError.code {
            case .canceled:
                continuation.resume(throwing: SocialAuthError.cancelled)
            case .unknown:
                // Code 1000 is thrown on iOS when signed with a free Apple ID without
                // the paid Sign in with Apple entitlement.
                continuation.resume(throwing: SocialAuthError.appleSignInUnavailable)
            default:
                if authError.errorCode == 1000 {
                    continuation.resume(throwing: SocialAuthError.appleSignInUnavailable)
                } else {
                    continuation.resume(throwing: error)
                }
            }
        } else {
            let nsError = error as NSError
            if nsError.domain == ASAuthorizationError.errorDomain && nsError.code == 1000 {
                continuation.resume(throwing: SocialAuthError.appleSignInUnavailable)
            } else {
                continuation.resume(throwing: error)
            }
        }
    }
}

@MainActor
public final class GoogleSignInService: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var activeSession: ASWebAuthenticationSession?

    public override init() {
        super.init()
    }

    public func signIn(clientId: String) async throws -> String {
        let trimmedClientId = clientId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedClientId.isEmpty else {
            throw SocialAuthError.missingGoogleClientID
        }

        let parts = trimmedClientId.split(separator: ".")
        guard parts.count >= 2 else {
            throw SocialAuthError.invalidGoogleClientID
        }
        let reversedScheme = parts.reversed().joined(separator: ".")
        let redirectURI = "\(reversedScheme):/oauthredirect"

        let codeVerifier = OAuthCrypto.randomURLSafeString(byteCount: 32)
        let codeChallenge = OAuthCrypto.sha256Base64URL(codeVerifier)
        let state = OAuthCrypto.randomURLSafeString(byteCount: 16)

        guard var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth") else {
            throw SocialAuthError.invalidGoogleClientID
        }
        components.queryItems = [
            URLQueryItem(name: "client_id", value: trimmedClientId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "openid email profile"),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: state),
        ]

        guard let authURL = components.url else {
            throw SocialAuthError.invalidGoogleClientID
        }

        let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: authURL, callbackURLScheme: reversedScheme) { [weak self] url, error in
                Task { @MainActor in
                    self?.activeSession = nil
                    if let error {
                        if let webError = error as? ASWebAuthenticationSessionError, webError.code == .canceledLogin {
                            continuation.resume(throwing: SocialAuthError.cancelled)
                        } else {
                            continuation.resume(throwing: error)
                        }
                        return
                    }
                    guard let url else {
                        continuation.resume(throwing: SocialAuthError.missingToken)
                        return
                    }
                    continuation.resume(returning: url)
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = false
            self.activeSession = session
            if !session.start() {
                self.activeSession = nil
                continuation.resume(throwing: SocialAuthError.presentationUnavailable)
            }
        }

        guard let callbackComponents = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false) else {
            throw SocialAuthError.missingToken
        }
        let queryItems = callbackComponents.queryItems ?? []
        let returnedState = queryItems.first(where: { $0.name == "state" })?.value
        guard returnedState == state else {
            throw SocialAuthError.stateMismatch
        }
        if let err = queryItems.first(where: { $0.name == "error" })?.value {
            throw SocialAuthError.tokenExchangeFailed(err)
        }
        guard let code = queryItems.first(where: { $0.name == "code" })?.value, !code.isEmpty else {
            throw SocialAuthError.missingToken
        }

        return try await exchangeCodeForIDToken(
            code: code,
            clientId: trimmedClientId,
            codeVerifier: codeVerifier,
            redirectURI: redirectURI
        )
    }

    public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        #if canImport(UIKit)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let keyWindow = scenes.flatMap(\.windows).first(where: { $0.isKeyWindow }) {
            return keyWindow
        }
        if let firstWindow = scenes.flatMap(\.windows).first {
            return firstWindow
        }
        return UIWindow()
        #else
        return ASPresentationAnchor()
        #endif
    }

    private func exchangeCodeForIDToken(
        code: String,
        clientId: String,
        codeVerifier: String,
        redirectURI: String
    ) async throws -> String {
        guard let url = URL(string: "https://oauth2.googleapis.com/token") else {
            throw SocialAuthError.tokenExchangeFailed("Could not prepare the Google token request.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var form = URLComponents()
        form.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "code_verifier", value: codeVerifier),
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
        ]
        request.httpBody = form.percentEncodedQuery?.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "HTTP error"
            throw SocialAuthError.tokenExchangeFailed(text)
        }

        let decoded = try JSONDecoder().decode(GoogleTokenResponse.self, from: data)
        guard let idToken = decoded.idToken, !idToken.isEmpty else {
            throw SocialAuthError.missingToken
        }
        return idToken
    }
}

private struct GoogleTokenResponse: Decodable {
    let idToken: String?

    enum CodingKeys: String, CodingKey {
        case idToken = "id_token"
    }
}
