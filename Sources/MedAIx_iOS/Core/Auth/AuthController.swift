import Foundation
import Observation

public enum AuthState: Equatable, Sendable {
    case signedOut
    case needsEmailVerification(email: String)
    case signedIn(uid: String, email: String, isDemo: Bool)
}

public struct SignUpHandoff: Sendable {
    public let name: String
    public let dateOfBirth: String
    public let sexAtBirth: String
    public let consentAccepted: Bool
}

@MainActor
@Observable
public final class AuthController {
    public private(set) var state: AuthState = .signedOut
    public var signUpHandoff: SignUpHandoff?

    private let keychain: KeychainStore
    private let firebaseClient: FirebaseAuthClient
    private let settings: SettingsStore
    private let appleService = AppleSignInService()
    private let googleService = GoogleSignInService()
    private var currentSession: StoredAuthSession?

    public var currentUserId: String {
        switch state {
        case .signedIn(let uid, _, _): uid
        default: "anonymous"
        }
    }

    public var isDemoMode: Bool {
        if case .signedIn(_, _, let isDemo) = state {
            return isDemo
        }
        return settings.demoModeEnabled
    }

    public init(keychain: KeychainStore, firebaseClient: FirebaseAuthClient, settings: SettingsStore) {
        self.keychain = keychain
        self.firebaseClient = firebaseClient
        self.settings = settings
        restoreSession()
    }

    public func restoreSession() {
        if settings.demoModeEnabled {
            state = .signedIn(uid: "demo-user", email: "alex@medaix.demo", isDemo: true)
            return
        }
        guard let stored = keychain.load() else {
            state = .signedOut
            return
        }
        currentSession = stored
        if stored.emailVerified {
            state = .signedIn(uid: stored.uid, email: stored.email, isDemo: false)
        } else {
            state = .needsEmailVerification(email: stored.email)
        }
    }

    public func enterDemoMode() {
        settings.demoModeEnabled = true
        state = .signedIn(uid: "demo-user", email: "alex@medaix.demo", isDemo: true)
    }

    public func signIn(email: String, password: String) async throws {
        settings.demoModeEnabled = false
        let session = try await firebaseClient.signIn(email: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
        currentSession = session
        keychain.save(session)
        if session.emailVerified {
            state = .signedIn(uid: session.uid, email: session.email, isDemo: false)
        } else {
            state = .needsEmailVerification(email: session.email)
            throw FirebaseAuthError.emailNotVerified
        }
    }

    public func signUp(email: String, password: String, handoff: SignUpHandoff) async throws {
        settings.demoModeEnabled = false
        let session = try await firebaseClient.signUp(email: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
        currentSession = session
        signUpHandoff = handoff
        keychain.save(session)
        state = .needsEmailVerification(email: session.email)
        do {
            try await firebaseClient.sendVerificationEmail(idToken: session.idToken)
        } catch {
            throw FirebaseAuthError.verificationEmailFailed
        }
    }

    public func signInWithApple() async throws {
        settings.demoModeEnabled = false
        let appleResult = try await appleService.signIn()
        let session = try await firebaseClient.signInWithApple(
            idToken: appleResult.idToken,
            rawNonce: appleResult.rawNonce
        )
        currentSession = session
        keychain.save(session)
        state = .signedIn(uid: session.uid, email: session.email, isDemo: false)
    }

    public func signInWithGoogle() async throws {
        settings.demoModeEnabled = false
        let googleIdToken = try await googleService.signIn(clientId: settings.effectiveGoogleIOSClientID)
        let session = try await firebaseClient.signInWithGoogle(idToken: googleIdToken)
        currentSession = session
        keychain.save(session)
        state = .signedIn(uid: session.uid, email: session.email, isDemo: false)
    }

    public func resendVerificationEmail() async throws {
        guard let session = currentSession else { throw FirebaseAuthError.invalidCredentials }
        try await firebaseClient.sendVerificationEmail(idToken: session.idToken)
    }

    public func checkEmailVerified() async throws -> Bool {
        guard let session = currentSession else { return false }
        let refreshed = try await firebaseClient.refreshSession(session)
        currentSession = refreshed
        keychain.save(refreshed)
        if refreshed.emailVerified {
            state = .signedIn(uid: refreshed.uid, email: refreshed.email, isDemo: false)
            return true
        }
        return false
    }

    public func validIDToken() async throws -> String? {
        if case .signedIn(_, _, true) = state {
            return "demo-token"
        }
        guard let session = currentSession else { return nil }
        if session.isExpiringSoon {
            let refreshed = try await firebaseClient.refreshSession(session)
            currentSession = refreshed
            keychain.save(refreshed)
            return refreshed.idToken
        }
        return session.idToken
    }

    /// Re-authenticates with password so Firebase issues a fresh `auth_time` (< 5 min) for `DELETE /account`.
    public func reauthenticate(password: String) async throws -> String {
        guard case .signedIn(_, let email, false) = state else {
            return "demo-token"
        }
        let fresh = try await firebaseClient.signIn(email: email, password: password)
        currentSession = fresh
        keychain.save(fresh)
        return fresh.idToken
    }

    public func deleteFirebaseUser() async throws {
        if case .signedIn(_, _, true) = state {
            signOut()
            return
        }
        if let token = try await validIDToken() {
            try await firebaseClient.deleteAccount(idToken: token)
        }
        signOut()
    }

    public func expireSession() {
        currentSession = nil
        keychain.clear()
        settings.demoModeEnabled = false
        state = .signedOut
    }

    public func signOut() {
        currentSession = nil
        signUpHandoff = nil
        keychain.clear()
        settings.demoModeEnabled = false
        state = .signedOut
    }
}
