import SwiftUI

public struct SettingsView: View {
    @Environment(\.appPalette) private var palette

    @Bindable private var container: AppContainer

    @State private var showFastingDialog = false
    @State private var fastingStartInput = "05:00"
    @State private var fastingEndInput = "18:30"
    @State private var showConnectionSheet = false
    @State private var showSignOutConfirm = false
    @State private var showDeleteDataConfirm = false
    @State private var showDeleteAccountSheet = false
    @State private var deletePassword = ""
    @State private var isDeletingAccount = false
    @State private var deleteAccountError: String?
    @State private var showFAQSheet = false
    @State private var showTroubleshootingSheet = false

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        let followSystem = Binding<Bool>(
            get: { container.settings.themePreference == .system },
            set: { isSystem in
                container.settings.themePreference = isSystem ? .system : (palette.isDark ? .dark : .light)
            }
        )

        let darkMode = Binding<Bool>(
            get: { container.settings.themePreference == .dark || (container.settings.themePreference == .system && palette.isDark) },
            set: { isDark in
                container.settings.themePreference = isDark ? .dark : .light
            }
        )

        let fastingEnabled = Binding<Bool>(
            get: { container.fastingStore.isModeEnabled },
            set: { enabled in
                container.fastingStore.isModeEnabled = enabled
                if enabled {
                    fastingStartInput = container.fastingStore.startTime
                    fastingEndInput = container.fastingStore.endTime
                    showFastingDialog = true
                }
            }
        )

        let haptics = Binding<Bool>(
            get: { container.settings.hapticsEnabled },
            set: { container.settings.hapticsEnabled = $0 }
        )

        AppScreen {
            ScreenHeader(
                title: "More",
                subtitle: container.auth.isDemoMode ? "Demo Mode active" : nil
            )

            SectionTitle("Preferences", first: true)
            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(spacing: 0) {
                    ListRow(
                        systemImage: "moon.stars",
                        title: "Fasting mode",
                        subtitle: container.fastingStore.isModeEnabled
                            ? "Window \(container.fastingStore.startTime)–\(container.fastingStore.endTime)"
                            : "Pause daily goals on fasting days",
                        showDivider: true
                    ) {
                        AppSwitch(isOn: fastingEnabled, accessibilityLabel: "Fasting mode")
                    }

                    if container.fastingStore.isModeEnabled {
                        ListRow(
                            systemImage: "clock",
                            title: "Fasting schedule",
                            subtitle: "\(container.fastingStore.startTime) – \(container.fastingStore.endTime)",
                            showDivider: true,
                            action: {
                                fastingStartInput = container.fastingStore.startTime
                                fastingEndInput = container.fastingStore.endTime
                                showFastingDialog = true
                            }
                        )
                    }

                    ListRow(
                        systemImage: "circle.lefthalf.filled",
                        title: "Follow system theme",
                        showDivider: true
                    ) {
                        AppSwitch(isOn: followSystem, accessibilityLabel: "Follow system theme")
                    }

                    ListRow(
                        systemImage: "moon.fill",
                        title: "Dark appearance",
                        showDivider: true
                    ) {
                        AppSwitch(isOn: darkMode, accessibilityLabel: "Dark appearance")
                    }

                    ListRow(
                        systemImage: "hand.tap",
                        title: "Haptic feedback",
                        showDivider: false
                    ) {
                        AppSwitch(isOn: haptics, accessibilityLabel: "Haptic feedback")
                    }
                }
            }

            SectionTitle("Tools & Care")
            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(spacing: 0) {
                    if container.features.meds {
                        ListRow(
                            systemImage: "pills.fill",
                            title: "Medicines & interactions",
                            subtitle: "Manage doses and scan labels",
                            showDivider: true,
                            action: { container.router.push(.meds, in: .settings) }
                        )
                    }
                    ListRow(
                        systemImage: "photo.stack",
                        title: "Records gallery",
                        subtitle: "Reports and scanned medicine labels",
                        showDivider: true,
                        action: { container.router.push(.gallery, in: .settings) }
                    )
                    if container.features.doctorMatch {
                        ListRow(
                            systemImage: "stethoscope",
                            title: "Find a specialist",
                            subtitle: "Match symptoms with a doctor type",
                            showDivider: true,
                            action: { container.router.push(.doctorMatch, in: .settings) }
                        )
                    }
                    if container.features.share {
                        ListRow(
                            systemImage: "qrcode",
                            title: "Share with doctor",
                            subtitle: "Time-limited read-only portal",
                            showDivider: true,
                            action: { container.router.push(.share, in: .settings) }
                        )
                    }
                    if container.features.reminders {
                        ListRow(
                            systemImage: "bell.badge",
                            title: "Reminders",
                            subtitle: "Hydration, movement, sleep & meds",
                            showDivider: false,
                            action: { container.router.push(.reminders, in: .settings) }
                        )
                    }
                }
            }

            if container.features.healthKitEnabled {
                SectionTitle("Apple Health")
                AppCard(depth: .calm, padding: AppSpace.lg) {
                    VStack(alignment: .leading, spacing: AppSpace.md) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(container.healthKit.isConnected ? "Connected" : "Not connected")
                                    .font(AppTypography.h3)
                                    .foregroundStyle(palette.text)
                                Text(container.healthKit.statusMessage ?? "Sync daily steps and sleep from Apple Health.")
                                    .font(AppTypography.small)
                                    .foregroundStyle(palette.muted)
                            }
                            Spacer()
                        }

                        if container.healthKit.isConnected {
                            HStack(spacing: AppSpace.chipGap) {
                                GhostButton("Sync now", compact: true, isLoading: container.healthKit.isSyncing) {
                                    Task {
                                        await container.healthKit.syncIfDue(
                                            wellnessRepository: container.wellnessRepository,
                                            force: true
                                        )
                                    }
                                }
                                LinkButton("Disconnect", destructive: true) {
                                    container.healthKit.disconnect()
                                }
                            }
                        } else {
                            PrimaryButton("Connect Apple Health", compact: true) {
                                Task {
                                    let ok = await container.healthKit.requestAuthorization()
                                    if ok {
                                        await container.healthKit.syncIfDue(
                                            wellnessRepository: container.wellnessRepository,
                                            force: true
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }

            SectionTitle("Connection")
            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(spacing: 0) {
                    ListRow(
                        systemImage: "server.rack",
                        title: "Backend & Firebase config",
                        subtitle: container.settings.effectiveAPIBaseURL,
                        showDivider: false,
                        action: { showConnectionSheet = true }
                    )
                }
            }

            SectionTitle("Account")
            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(spacing: 0) {
                    ListRow(
                        systemImage: "person.crop.circle",
                        title: "Profile and health details",
                        showDivider: true,
                        action: { container.router.push(.profile, in: .settings) }
                    )

                    ListRow(
                        systemImage: "rectangle.portrait.and.arrow.right",
                        title: container.auth.isDemoMode ? "Exit Demo Mode" : "Sign out",
                        showDivider: true,
                        action: { showSignOutConfirm = true }
                    )

                    ListRow(
                        systemImage: "trash",
                        title: "Delete my health data",
                        destructive: true,
                        showDivider: true,
                        action: { showDeleteDataConfirm = true }
                    )

                    ListRow(
                        systemImage: "person.crop.circle.badge.xmark",
                        title: "Delete my account",
                        destructive: true,
                        showDivider: false,
                        action: {
                            deletePassword = ""
                            deleteAccountError = nil
                            showDeleteAccountSheet = true
                        }
                    )
                }
            }

            SectionTitle("Help & Support")
            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(spacing: 0) {
                    ListRow(systemImage: "questionmark.circle", title: "Frequently asked questions", showDivider: true) {
                        showFAQSheet = true
                    }
                    ListRow(systemImage: "wrench.and.screwdriver", title: "Troubleshooting", showDivider: true) {
                        showTroubleshootingSheet = true
                    }
                    ListRow(systemImage: "envelope", title: "Contact support", showDivider: true) {
                        container.router.push(.support, in: .settings)
                    }
                    ListRow(systemImage: "doc.plaintext", title: "Terms of service", showDivider: true) {
                        container.router.push(.terms, in: .settings)
                    }
                    ListRow(systemImage: "hand.raised", title: "Privacy policy", showDivider: false) {
                        container.router.push(.privacy, in: .settings)
                    }
                }
            }

            Text("MedAIx iOS · Version \(AppConfig.appVersion)")
                .font(AppTypography.small)
                .foregroundStyle(palette.muted)
                .frame(maxWidth: .infinity)
                .padding(.top, AppSpace.xl)

            AppDisclaimer()
        }
        .sheet(isPresented: $showConnectionSheet) {
            ConnectionConfigSheet(settings: container.settings)
                .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showFastingDialog) {
            NavigationStack {
                AppScreen(insetForNav: false) {
                    ScreenHeader(title: "Fasting window", subtitle: "Use 24-hour HH:MM format")
                    AppCard(depth: .calm) {
                        VStack(alignment: .leading, spacing: AppSpace.xl) {
                            AppTextField(label: "Fast starts (HH:MM)", placeholder: "05:00", text: $fastingStartInput, autocapitalization: .never)
                            AppTextField(label: "Fast ends (HH:MM)", placeholder: "18:30", text: $fastingEndInput, autocapitalization: .never)
                            PrimaryButton("Save schedule") {
                                container.fastingStore.startTime = fastingStartInput.trimmingCharacters(in: .whitespaces)
                                container.fastingStore.endTime = fastingEndInput.trimmingCharacters(in: .whitespaces)
                                showFastingDialog = false
                                container.toast.show("Fasting schedule saved.")
                            }
                        }
                    }
                }
            }
            .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showDeleteAccountSheet) {
            deleteAccountSheet
                .environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showFAQSheet) {
            FAQSheet().environment(\.appPalette, palette)
        }
        .sheet(isPresented: $showTroubleshootingSheet) {
            TroubleshootingSheet().environment(\.appPalette, palette)
        }
        .confirmationDialog("Sign out of MedAIx?", isPresented: $showSignOutConfirm, titleVisibility: .visible) {
            Button(container.auth.isDemoMode ? "Exit Demo Mode" : "Sign out", role: .destructive) {
                container.auth.signOut()
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete all health data?", isPresented: $showDeleteDataConfirm, titleVisibility: .visible) {
            Button("Delete my health data", role: .destructive) {
                Task { await deleteHealthData() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Deletes all uploaded reports, wellness logs, and health details while keeping your account.")
        }
    }

    private var deleteAccountSheet: some View {
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(
                    title: "Delete account",
                    subtitle: "Permanent and cannot be undone"
                )
                AppCard(depth: .raised) {
                    VStack(alignment: .leading, spacing: AppSpace.xl) {
                        Text("This permanently deletes your reports, wellness history, profile, and login account.")
                            .font(AppTypography.body)
                            .foregroundStyle(palette.muted)

                        if !container.auth.isDemoMode {
                            AppTextField(
                                label: "Confirm your password",
                                placeholder: "Enter password to verify identity",
                                text: $deletePassword,
                                isSecure: true,
                                autocapitalization: .never
                            )
                        }

                        if let deleteAccountError {
                            StatusLabel(status: .error, text: deleteAccountError)
                        }

                        PrimaryButton("Delete my account permanently", isLoading: isDeletingAccount, destructive: true) {
                            Task { await performAccountDeletion() }
                        }
                        .disabled(!container.auth.isDemoMode && deletePassword.isEmpty)

                        GhostButton("Cancel") {
                            showDeleteAccountSheet = false
                        }
                    }
                }
            }
        }
    }

    private func deleteHealthData() async {
        do {
            try await container.profileRepository.deleteHealthData()
            await container.wellnessRepository.clearLocal()
            await container.insightsRepository.invalidateCache()
            container.settings.onboardingSeen = false
            AppHaptics.shared.success()
            container.toast.show("Health data deleted.")
        } catch {
            AppHaptics.shared.error()
            container.toast.show(error.localizedDescription)
        }
    }

    private func performAccountDeletion() async {
        isDeletingAccount = true
        deleteAccountError = nil
        defer { isDeletingAccount = false }

        do {
            if !container.auth.isDemoMode {
                _ = try await container.auth.reauthenticate(password: deletePassword)
            }
            try await container.profileRepository.deleteAccount()
            await container.wellnessRepository.clearLocal()
            await container.insightsRepository.invalidateCache()
            try await container.auth.deleteFirebaseUser()
            showDeleteAccountSheet = false
            AppHaptics.shared.success()
        } catch {
            AppHaptics.shared.error()
            deleteAccountError = error.localizedDescription
        }
    }
}
