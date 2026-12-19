import SwiftUI

public struct OnboardingView: View {
    @Environment(\.appPalette) private var palette

    private let initialProfile: PatientProfile?
    private let handoff: SignUpHandoff?
    private let onSave: (ProfileDraft) async throws -> PatientProfile
    private let onComplete: (_ goToUpload: Bool) -> Void

    @State private var step: Int
    @State private var isSaving = false
    @State private var isFinished = false
    @State private var errorMessage: String?

    // Step 1: Account basics
    @State private var name: String
    @State private var dateOfBirth: Date
    @State private var sexAtBirth: String
    @State private var consentTerms: Bool
    @State private var consentHealth: Bool

    // Step 2: Health basics
    @State private var selectedConditions: Set<String> = []
    @State private var selectedAllergies: Set<String> = []
    @State private var takesMedicines = false
    @State private var medications = ""
    @State private var pregnancyStatus = "no"
    @State private var prostateIssue = "no"

    // Step 3: About you
    @State private var firstGoal = "reports"
    @State private var useImperial = false
    @State private var heightInput = ""
    @State private var weightInput = ""

    private let conditionOptions = ["Diabetes", "Hypertension", "Heart disease", "Asthma", "Thyroid", "Kidney disease", "None", "Prefer not to say"]
    private let allergyOptions = ["Penicillin", "Aspirin or NSAIDs", "Peanuts", "Dairy", "Seafood", "None", "Prefer not to say"]

    public init(
        initialProfile: PatientProfile?,
        handoff: SignUpHandoff?,
        onSave: @escaping (ProfileDraft) async throws -> PatientProfile,
        onComplete: @escaping (_ goToUpload: Bool) -> Void
    ) {
        self.initialProfile = initialProfile
        self.handoff = handoff
        self.onSave = onSave
        self.onComplete = onComplete

        let hasAccountBasics = (handoff != nil) || (
            !(initialProfile?.name ?? "").isEmpty &&
            !(initialProfile?.dateOfBirth ?? "").isEmpty &&
            !(initialProfile?.sexAtBirth ?? "").isEmpty &&
            initialProfile?.consent?.terms == true &&
            initialProfile?.consent?.healthData == true
        )
        _step = State(initialValue: hasAccountBasics ? 2 : 1)
        _name = State(initialValue: handoff?.name ?? initialProfile?.name ?? "")
        let parsedDOB = AppDateFormatting.parseISODay(handoff?.dateOfBirth ?? initialProfile?.dateOfBirth)
            ?? Calendar.current.date(byAdding: .year, value: -28, to: Date()) ?? Date()
        _dateOfBirth = State(initialValue: parsedDOB)
        _sexAtBirth = State(initialValue: handoff?.sexAtBirth ?? initialProfile?.sexAtBirth ?? "prefer_not_to_say")
        _consentTerms = State(initialValue: handoff?.consentAccepted ?? initialProfile?.consent?.terms ?? false)
        _consentHealth = State(initialValue: handoff?.consentAccepted ?? initialProfile?.consent?.healthData ?? false)
    }

    private var calculatedAge: Int {
        Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year ?? 0
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            if isFinished {
                completionView
            } else {
                VStack(alignment: .leading, spacing: AppSpace.xl) {
                    ScreenHeader(
                        title: stepTitle,
                        subtitle: "Step \(step) of 3",
                        onBack: step > 1 ? { step -= 1 } : nil
                    )

                    ProgressBar(progress: Double(step) / 3.0)

                    if let errorMessage {
                        StatusLabel(status: .error, text: errorMessage)
                    }

                    switch step {
                    case 1: accountStep
                    case 2: healthStep
                    default: aboutStep
                    }
                }
            }
        }
    }

    private var stepTitle: String {
        switch step {
        case 1: "Account basics"
        case 2: "Health basics"
        default: "About you"
        }
    }

    private var accountStep: some View {
        AppCard(depth: .raised) {
            VStack(alignment: .leading, spacing: AppSpace.xl) {
                AppTextField(label: "Full name", placeholder: "Alex Rivera", text: $name)

                VStack(alignment: .leading, spacing: AppSpace.sm) {
                    Text("Date of birth")
                        .font(AppTypography.smallSemibold)
                        .foregroundStyle(palette.text)
                    DatePicker("Date of birth", selection: $dateOfBirth, displayedComponents: .date)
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
                        AppChip("Female", selected: sexAtBirth == "female") { sexAtBirth = "female" }
                        AppChip("Male", selected: sexAtBirth == "male") { sexAtBirth = "male" }
                        AppChip("Prefer not", selected: sexAtBirth == "prefer_not_to_say") { sexAtBirth = "prefer_not_to_say" }
                    }
                }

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

                PrimaryButton("Continue") { step = 2 }
                    .disabled(name.trimmingCharacters(in: .whitespaces).count < 2 || calculatedAge < 18 || !consentTerms || !consentHealth)
            }
        }
    }

    private var healthStep: some View {
        AppCard(depth: .raised) {
            VStack(alignment: .leading, spacing: AppSpace.xl) {
                Text("Ongoing conditions (optional)")
                    .font(AppTypography.h3)
                    .foregroundStyle(palette.text)

                chipGrid(options: conditionOptions, selection: $selectedConditions)

                Text("Allergies (optional)")
                    .font(AppTypography.h3)
                    .foregroundStyle(palette.text)

                chipGrid(options: allergyOptions, selection: $selectedAllergies)

                HStack {
                    Text("Do you take regular medicines?")
                        .font(AppTypography.bodyMedium)
                        .foregroundStyle(palette.text)
                    Spacer()
                    AppSwitch(isOn: $takesMedicines, accessibilityLabel: "Takes medicines")
                }

                if takesMedicines {
                    AppTextField(label: "Medicines", placeholder: "e.g., Metformin 500 mg", text: $medications)
                }

                if sexAtBirth == "female" {
                    VStack(alignment: .leading, spacing: AppSpace.sm) {
                        Text("Pregnancy or breastfeeding")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                        HStack(spacing: AppSpace.chipGap) {
                            AppChip("No", selected: pregnancyStatus == "no") { pregnancyStatus = "no" }
                            AppChip("Pregnant", selected: pregnancyStatus == "pregnant") { pregnancyStatus = "pregnant" }
                            AppChip("Breastfeeding", selected: pregnancyStatus == "breastfeeding") { pregnancyStatus = "breastfeeding" }
                        }
                    }
                } else if sexAtBirth == "male" && calculatedAge >= 40 {
                    VStack(alignment: .leading, spacing: AppSpace.sm) {
                        Text("Prostate or urinary concerns?")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                        HStack(spacing: AppSpace.chipGap) {
                            AppChip("No", selected: prostateIssue == "no") { prostateIssue = "no" }
                            AppChip("Yes", selected: prostateIssue == "yes") { prostateIssue = "yes" }
                            AppChip("Prefer not", selected: prostateIssue == "prefer_not_to_say") { prostateIssue = "prefer_not_to_say" }
                        }
                    }
                }

                PrimaryButton("Continue") { step = 3 }
                LinkButton("Skip for now") { step = 3 }
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var aboutStep: some View {
        AppCard(depth: .raised) {
            VStack(alignment: .leading, spacing: AppSpace.xl) {
                Text("What brings you to MedAIx?")
                    .font(AppTypography.h3)
                    .foregroundStyle(palette.text)

                VStack(spacing: AppSpace.sm) {
                    goalRow("reports", "Understand my lab reports")
                    goalRow("condition", "Track a health condition")
                    goalRow("habits", "Build daily wellness habits")
                    goalRow("medicines", "Organize my medicines")
                }

                HStack {
                    Text("Units")
                        .font(AppTypography.smallSemibold)
                        .foregroundStyle(palette.text)
                    Spacer()
                    AppChip("Metric (cm/kg)", selected: !useImperial) { useImperial = false }
                    AppChip("Imperial (in/lb)", selected: useImperial) { useImperial = true }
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

                PrimaryButton("Finish setup", isLoading: isSaving) {
                    Task { await finishOnboarding() }
                }

                LinkButton("Skip for now") {
                    Task { await finishOnboarding() }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var completionView: some View {
        EmptyStateView(
            systemImage: "checkmark.seal.fill",
            title: "You're all set",
            message: "Add your first lab report for a plain-language breakdown, or head to your dashboard.",
            primaryTitle: "Add my first report",
            primaryAction: { onComplete(true) },
            secondaryTitle: "Go to Home",
            secondaryAction: { onComplete(false) }
        )
        .padding(.top, AppSpace.huge)
    }

    private func goalRow(_ id: String, _ label: String) -> some View {
        AppChip(label, selected: firstGoal == id, large: true) {
            firstGoal = id
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chipGrid(options: [String], selection: Binding<Set<String>>) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: AppSpace.chipGap)], alignment: .leading, spacing: AppSpace.chipGap) {
            ForEach(options, id: \.self) { option in
                AppChip(option, selected: selection.wrappedValue.contains(option)) {
                    toggleExclusive(option: option, selection: selection)
                }
            }
        }
    }

    private func toggleExclusive(option: String, selection: Binding<Set<String>>) {
        let exclusives = Set(["None", "Prefer not to say"])
        if exclusives.contains(option) {
            if selection.wrappedValue.contains(option) {
                selection.wrappedValue.remove(option)
            } else {
                selection.wrappedValue = [option]
            }
        } else {
            selection.wrappedValue.subtract(exclusives)
            if selection.wrappedValue.contains(option) {
                selection.wrappedValue.remove(option)
            } else {
                selection.wrappedValue.insert(option)
            }
        }
    }

    private func finishOnboarding() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let parsedHeight = Double(heightInput.trimmingCharacters(in: .whitespaces))
        let heightCm = parsedHeight.map { useImperial ? $0 * 2.54 : $0 }
        let parsedWeight = Double(weightInput.trimmingCharacters(in: .whitespaces))
        let weightKg = parsedWeight.map { useImperial ? $0 * 0.45359237 : $0 }

        let cleanConditions = selectedConditions.filter { $0 != "None" && $0 != "Prefer not to say" }.sorted().joined(separator: ", ")
        let cleanAllergies = selectedAllergies.filter { $0 != "None" && $0 != "Prefer not to say" }.sorted().joined(separator: ", ")

        let draft = ProfileDraft(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            dateOfBirth: AppDateFormatting.isoDay(from: dateOfBirth),
            sexAtBirth: sexAtBirth,
            consentAccepted: true,
            conditions: cleanConditions,
            allergies: cleanAllergies,
            takesMedicines: takesMedicines,
            medications: takesMedicines ? medications.trimmingCharacters(in: .whitespacesAndNewlines) : "",
            pregnancyStatus: sexAtBirth == "female" ? pregnancyStatus : nil,
            prostateUrinaryIssue: (sexAtBirth == "male" && calculatedAge >= 40) ? prostateIssue : nil,
            firstGoal: firstGoal,
            heightCm: heightCm,
            weightKg: weightKg
        )

        do {
            _ = try await onSave(draft)
            AppHaptics.shared.success()
            isFinished = true
        } catch {
            AppHaptics.shared.error()
            errorMessage = error.localizedDescription
        }
    }
}
