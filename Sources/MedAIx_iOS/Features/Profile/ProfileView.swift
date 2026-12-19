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

    // Editable fields
    @State private var name = ""
    @State private var conditions = ""
    @State private var allergies = ""
    @State private var takesMedicines = false
    @State private var medications = ""
    @State private var heightCm = ""
    @State private var weightKg = ""

    public init(container: AppContainer, onProfileUpdated: @escaping (PatientProfile) -> Void = { _ in }) {
        self.container = container
        self.onProfileUpdated = onProfileUpdated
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
                    infoRow("Medicines", profile.takesMedicines == true ? (profile.medications.isEmpty ? "Yes" : profile.medications) : "None listed", divider: false)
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
        AppCard(depth: .raised) {
            VStack(alignment: .leading, spacing: AppSpace.xl) {
                AppTextField(label: "Full name", placeholder: "Alex Rivera", text: $name)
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

                HStack(spacing: AppSpace.lg) {
                    AppTextField(label: "Height (cm)", placeholder: "170", text: $heightCm, keyboardType: .decimalPad)
                    AppTextField(label: "Weight (kg)", placeholder: "70", text: $weightKg, keyboardType: .decimalPad)
                }

                if let errorMessage {
                    StatusLabel(status: .error, text: errorMessage)
                }

                PrimaryButton("Save changes", isLoading: isSaving) {
                    Task { await save() }
                }

                GhostButton("Cancel") {
                    isEditing = false
                }
            }
        }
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
        conditions = p.conditions
        allergies = p.allergies
        takesMedicines = p.takesMedicines ?? false
        medications = p.medications
        heightCm = p.heightCm.map { String(format: "%.0f", $0) } ?? ""
        weightKg = p.weightKg.map { String(format: "%.1f", $0) } ?? ""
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

        let draft = ProfileDraft(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            conditions: conditions.trimmingCharacters(in: .whitespacesAndNewlines),
            allergies: allergies.trimmingCharacters(in: .whitespacesAndNewlines),
            takesMedicines: takesMedicines,
            medications: takesMedicines ? medications.trimmingCharacters(in: .whitespacesAndNewlines) : "",
            heightCm: Double(heightCm.trimmingCharacters(in: .whitespaces)),
            weightKg: Double(weightKg.trimmingCharacters(in: .whitespaces))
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
