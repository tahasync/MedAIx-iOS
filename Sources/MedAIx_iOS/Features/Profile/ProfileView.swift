import SwiftUI

public struct ProfileView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer
    private let onProfileUpdated: (PatientProfile) -> Void

    @State private var profile: PatientProfile?
    @State private var isLoading = true
    @State private var isEditing = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showDeleteConfirm = false

    // Editable fields (full parity with api/profiles.py & profile_edit_form.dart)
    @State private var name = ""
    @State private var dateOfBirth = Calendar.current.date(byAdding: .year, value: -28, to: Date()) ?? Date()
    @State private var sexAtBirth = "prefer_not_to_say"
    @State private var conditions = ""
    @State private var allergies = ""
    @State private var takesMedicines = false
    @State private var medications = ""
    @State private var pregnancyStatus = "no"
    @State private var prostateUrinaryIssue = "no"
    @State private var firstGoal = "reports"
    @State private var useImperial = false
    @State private var heightInput = ""
    @State private var weightInput = ""
    @State private var consentTerms = false
    @State private var consentHealth = false

    public init(container: AppContainer, onProfileUpdated: @escaping (PatientProfile) -> Void = { _ in }) {
        self.container = container
        self.onProfileUpdated = onProfileUpdated
    }

    private var needsConsent: Bool {
        !(profile?.consent?.terms == true && profile?.consent?.healthData == true)
    }

    private var calculatedAge: Int {
        Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year ?? 0
    }

    public var body: some View {
        AppScreen(insetForNav: false, onRefresh: { await load() }) {
            ScreenHeader(
                title: "Profile",
                subtitle: "Your personal and health details",
                onBack: { dismiss() }
            ) {
                if profile != nil {
                    AppIconButton(
                        systemImage: isEditing ? "xmark" : "pencil",
                        accessibilityLabel: isEditing ? "Cancel editing" : "Edit profile"
                    ) {
                        if let profile, !isEditing {
                            populateForm(from: profile)
                        }
                        isEditing.toggle()
                    }
                }
            }

            if isLoading && profile == nil {
                VStack(spacing: AppSpace.cardGap) {
                    SkeletonCard()
                    SkeletonCard()
                }
            } else if let errorMessage, profile == nil {
                ErrorCardView(
                    title: "Couldn't load profile",
                    message: errorMessage,
                    primaryAction: { Task { await load() } }
                )
            } else if let profile {
                if isEditing {
                    editForm
                } else {
                    readView(profile)
                }
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task {
            await load()
        }
        .confirmationDialog(
            "Delete all health data?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete my health data", role: .destructive) {
                Task { await deleteHealthData() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes your uploaded reports, wellness logs, and health details from MedAIx. Your sign-in account remains active.")
        }
    }

    private func readView(_ profile: PatientProfile) -> some View {
        VStack(alignment: .leading, spacing: AppSpace.cardGap) {
            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(alignment: .leading, spacing: 0) {
                    SectionTitle("Account", first: true)
                    infoRow("Name", profile.name ?? "Not set")
                    infoRow("Email", profile.email ?? "Not set")
                    infoRow("Date of birth", profile.dateOfBirth.map { AppDateFormatting.displayDate(from: $0) } ?? "Not set")
                    infoRow("Sex at birth", formatSex(profile.sexAtBirth), divider: false)
                }
            }

            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(alignment: .leading, spacing: 0) {
                    SectionTitle("Health basics", first: true)
                    infoRow("Ongoing conditions", profile.conditions.isEmpty ? "None listed" : profile.conditions)
                    infoRow("Allergies", profile.allergies.isEmpty ? "None listed" : profile.allergies)
                    infoRow("Medicines", profile.takesMedicines == true ? (profile.medications.isEmpty ? "Yes" : profile.medications) : "None listed", divider: (profile.pregnancyStatus != nil || profile.prostateUrinaryIssue != nil))
                    if let pregnancy = profile.pregnancyStatus, profile.sexAtBirth == "female" {
                        infoRow("Pregnancy or breastfeeding", pregnancy.capitalized, divider: false)
                    } else if let prostate = profile.prostateUrinaryIssue, profile.sexAtBirth == "male" {
                        infoRow("Prostate or urinary concerns", prostate.capitalized, divider: false)
                    }
                }
            }

            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(alignment: .leading, spacing: 0) {
                    SectionTitle("About you", first: true)
                    infoRow("Primary goal", formatGoal(profile.firstGoal))
                    infoRow("Height", profile.heightCm.map { String(format: "%.0f cm", $0) } ?? "Not set")
                    infoRow("Weight", profile.weightKg.map { String(format: "%.1f kg", $0) } ?? "Not set", divider: false)
                }
            }

            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(alignment: .leading, spacing: 0) {
                    SectionTitle("Consent", first: true)
                    infoRow("Terms & Privacy", profile.consent?.terms == true ? "Accepted" : "Not accepted")
                    infoRow("Health data processing", profile.consent?.healthData == true ? "Accepted" : "Not accepted", divider: false)
                }
            }

            PrimaryButton("Delete my health data", destructive: true) {
                showDeleteConfirm = true
            }
            .padding(.top, AppSpace.md)
        }
    }

    private var editForm: some View {
        VStack(alignment: .leading, spacing: AppSpace.cardGap) {
            AppCard(depth: .raised) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    SectionTitle("Account", first: true)
                    AppTextField(label: "Full name", placeholder: "Alex Rivera", text: $name)

                    VStack(alignment: .leading, spacing: AppSpace.sm) {
                        Text("Date of birth")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                        DatePicker(
                            "Date of birth",
                            selection: $dateOfBirth,
                            in: (Calendar.current.date(from: DateComponents(year: 1900, month: 1, day: 1)) ?? Date.distantPast)...Date(),
                            displayedComponents: .date
                        )
                        .labelsHidden()
                        if calculatedAge < 18 {
                            StatusLabel(status: .warn, text: "You must be 18 or older.")
                        }
                    }

                    VStack(alignment: .leading, spacing: AppSpace.sm) {
                        Text("Sex at birth")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                        HStack(spacing: AppSpace.chipGap) {
                            AppChip("Female", selected: sexAtBirth == "female") {
                                sexAtBirth = "female"
                                prostateUrinaryIssue = "no"
                            }
                            AppChip("Male", selected: sexAtBirth == "male") {
                                sexAtBirth = "male"
                                pregnancyStatus = "no"
                            }
                            AppChip("Prefer not", selected: sexAtBirth == "prefer_not_to_say") {
                                sexAtBirth = "prefer_not_to_say"
                            }
                        }
                    }
                }
            }

            AppCard(depth: .raised) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    SectionTitle("Health basics", first: true)
                    AppTextField(label: "Ongoing conditions", placeholder: "e.g., Diabetes, Thyroid", text: $conditions)
                    AppTextField(label: "Allergies", placeholder: "e.g., Penicillin", text: $allergies)

                    HStack {
                        Text("Takes regular medicines")
                            .font(AppTypography.bodyMedium)
                            .foregroundStyle(palette.text)
                        Spacer()
                        AppSwitch(isOn: $takesMedicines, accessibilityLabel: "Takes regular medicines")
                    }

                    if takesMedicines {
                        AppTextField(label: "Medicines", placeholder: "e.g., Metformin 500 mg", text: $medications)
                    }

                    if sexAtBirth == "female" {
                        VStack(alignment: .leading, spacing: AppSpace.sm) {
                            Text("Pregnancy or breastfeeding")
                                .font(AppTypography.smallSemibold)
                                .foregroundStyle(palette.text)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: AppSpace.chipGap) {
                                    AppChip("No", selected: pregnancyStatus == "no") { pregnancyStatus = "no" }
                                    AppChip("Pregnant", selected: pregnancyStatus == "pregnant") { pregnancyStatus = "pregnant" }
                                    AppChip("Breastfeeding", selected: pregnancyStatus == "breastfeeding") { pregnancyStatus = "breastfeeding" }
                                }
                            }
                        }
                    } else if sexAtBirth == "male" && calculatedAge >= 40 {
                        VStack(alignment: .leading, spacing: AppSpace.sm) {
                            Text("Prostate or urinary concerns?")
                                .font(AppTypography.smallSemibold)
                                .foregroundStyle(palette.text)
                            HStack(spacing: AppSpace.chipGap) {
                                AppChip("No", selected: prostateUrinaryIssue == "no") { prostateUrinaryIssue = "no" }
                                AppChip("Yes", selected: prostateUrinaryIssue == "yes") { prostateUrinaryIssue = "yes" }
                                AppChip("Prefer not", selected: prostateUrinaryIssue == "prefer_not_to_say") { prostateUrinaryIssue = "prefer_not_to_say" }
                            }
                        }
                    }
                }
            }

            AppCard(depth: .raised) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    SectionTitle("About you", first: true)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: AppSpace.chipGap) {
                            AppChip("Reports", selected: firstGoal == "reports") { firstGoal = "reports" }
                            AppChip("Condition", selected: firstGoal == "condition") { firstGoal = "condition" }
                            AppChip("Habits", selected: firstGoal == "habits") { firstGoal = "habits" }
                            AppChip("Medicines", selected: firstGoal == "medicines") { firstGoal = "medicines" }
                        }
                    }

                    HStack(spacing: AppSpace.chipGap) {
                        Text("Units")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                        Spacer()
                        AppChip("Metric", selected: !useImperial) { convertUnits(toImperial: false) }
                        AppChip("Imperial", selected: useImperial) { convertUnits(toImperial: true) }
                    }

                    HStack(spacing: AppSpace.lg) {
                        AppTextField(
                            label: useImperial ? "Height (in)" : "Height (cm)",
                            placeholder: useImperial ? "68" : "172",
                            text: $heightInput,
                            keyboardType: .decimalPad
                        )
                        AppTextField(
                            label: useImperial ? "Weight (lb)" : "Weight (kg)",
                            placeholder: useImperial ? "155" : "70",
                            text: $weightInput,
                            keyboardType: .decimalPad
                        )
                    }
                }
            }

            if needsConsent {
                AppCard(depth: .raised) {
                    VStack(alignment: .leading, spacing: AppSpace.md) {
                        SectionTitle("Consent", first: true)
                        HStack {
                            Text("I agree to the Terms and Privacy Policy")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.text)
                            Spacer()
                            AppSwitch(isOn: $consentTerms, accessibilityLabel: "Terms consent")
                        }
                        HStack {
                            Text("I consent to health data processing")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.text)
                            Spacer()
                            AppSwitch(isOn: $consentHealth, accessibilityLabel: "Health data consent")
                        }
                    }
                }
            }

            if let errorMessage {
                InlineErrorBanner(errorMessage)
            }

            PrimaryButton("Save changes", isLoading: isSaving) {
                Task { await save() }
            }
            .disabled(name.trimmingCharacters(in: .whitespaces).count < 2 || calculatedAge < 18)

            GhostButton("Cancel") {
                isEditing = false
            }
        }
    }

    private func convertUnits(toImperial: Bool) {
        guard toImperial != useImperial else { return }
        if let h = Double(heightInput.trimmingCharacters(in: .whitespaces)) {
            heightInput = toImperial ? String(format: "%.1f", h / 2.54) : String(format: "%.0f", h * 2.54)
        }
        if let w = Double(weightInput.trimmingCharacters(in: .whitespaces)) {
            weightInput = toImperial ? String(format: "%.1f", w / 0.45359237) : String(format: "%.1f", w * 0.45359237)
        }
        useImperial = toImperial
    }

    private func infoRow(_ label: String, _ value: String, divider: Bool = true) -> some View {
        ListRow(title: label, subtitle: value, showDivider: divider) {
            EmptyView()
        }
    }

    private func formatSex(_ raw: String?) -> String {
        switch raw {
        case "female": "Female"
        case "male": "Male"
        case "prefer_not_to_say": "Prefer not to say"
        default: "Not set"
        }
    }

    private func formatGoal(_ raw: String?) -> String {
        switch raw {
        case "reports": "Understand my lab reports"
        case "condition": "Track a health condition"
        case "habits": "Build daily wellness habits"
        case "medicines": "Organize my medicines"
        default: "Not set"
        }
    }

    private func populateForm(from p: PatientProfile) {
        name = p.name ?? ""
        dateOfBirth = AppDateFormatting.parseISODay(p.dateOfBirth)
            ?? Calendar.current.date(byAdding: .year, value: -28, to: Date()) ?? Date()
        sexAtBirth = p.sexAtBirth ?? "prefer_not_to_say"
        conditions = p.conditions
        allergies = p.allergies
        takesMedicines = p.takesMedicines ?? false
        medications = p.medications
        pregnancyStatus = p.pregnancyStatus ?? "no"
        prostateUrinaryIssue = p.prostateUrinaryIssue ?? "no"
        firstGoal = p.firstGoal ?? "reports"
        useImperial = false
        heightInput = p.heightCm.map { String(format: "%.0f", $0) } ?? ""
        weightInput = p.weightKg.map { String(format: "%.1f", $0) } ?? ""
        consentTerms = p.consent?.terms ?? false
        consentHealth = p.consent?.healthData ?? false
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let loaded = try await container.profileRepository.getProfile()
            profile = loaded
            populateForm(from: loaded)
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        if needsConsent && (consentTerms != consentHealth) {
            errorMessage = "Turn on both consent switches, or leave both off."
            return
        }

        let parsedHeight = Double(heightInput.trimmingCharacters(in: .whitespaces))
        let heightCm = parsedHeight.map { useImperial ? $0 * 2.54 : $0 }
        let parsedWeight = Double(weightInput.trimmingCharacters(in: .whitespaces))
        let weightKg = parsedWeight.map { useImperial ? $0 * 0.45359237 : $0 }

        let draft = ProfileDraft(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            dateOfBirth: AppDateFormatting.isoDay(from: dateOfBirth),
            sexAtBirth: sexAtBirth,
            consentAccepted: (needsConsent && consentTerms && consentHealth) ? true : nil,
            conditions: conditions.trimmingCharacters(in: .whitespacesAndNewlines),
            allergies: allergies.trimmingCharacters(in: .whitespacesAndNewlines),
            takesMedicines: takesMedicines,
            medications: takesMedicines ? medications.trimmingCharacters(in: .whitespacesAndNewlines) : "",
            pregnancyStatus: sexAtBirth == "female" ? pregnancyStatus : nil,
            prostateUrinaryIssue: (sexAtBirth == "male" && calculatedAge >= 40) ? prostateUrinaryIssue : nil,
            firstGoal: firstGoal,
            heightCm: heightCm,
            weightKg: weightKg
        )

        do {
            let updated = try await container.profileRepository.updateProfile(draft)
            profile = updated
            onProfileUpdated(updated)
            isEditing = false
            AppHaptics.shared.success()
            container.toast.show("Profile saved.")
        } catch {
            AppHaptics.shared.error()
            errorMessage = error.localizedDescription
        }
    }

    private func deleteHealthData() async {
        do {
            try await container.profileRepository.deleteHealthData()
            await container.wellnessRepository.clearLocal()
            await container.insightsRepository.invalidateCache()
            container.widgetSnapshotStore.clearSnapshot()
            container.settings.onboardingSeen = false
            AppHaptics.shared.success()
            container.toast.show("Health data deleted.")
            await load()
        } catch {
            AppHaptics.shared.error()
            container.toast.show(error.localizedDescription)
        }
    }
}
