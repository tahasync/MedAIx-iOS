import SwiftUI

public struct MedsListView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer

    @State private var meds: [Medicine] = []
    @State private var suggestions: [String] = []
    @State private var warnings: [InteractionWarning] = []
    @State private var hasCheckedInteractions = false
    @State private var isChecking = false
    @State private var isLoading = true
    @State private var showArchived = false
    @State private var editingMed: Medicine?
    @State private var showAddSheet = false

    public init(container: AppContainer) {
        self.container = container
    }

    private var visibleMeds: [Medicine] {
        meds.filter { showArchived ? $0.isArchived : !$0.isArchived }
    }

    public var body: some View {
        AppScreen(insetForNav: false, onRefresh: { await load() }) {
            ScreenHeader(
                title: "Medicines",
                subtitle: "Track doses and check combinations",
                onBack: { dismiss() }
            ) {
                AppIconButton(systemImage: "camera.viewfinder", accessibilityLabel: "Scan medicine label") {
                    container.router.push(.scanLabel, in: .settings)
                }
            }

            HStack(spacing: AppSpace.chipGap) {
                AppChip("Active", selected: !showArchived) { showArchived = false }
                AppChip("Archived", selected: showArchived) { showArchived = true }
            }
            .padding(.bottom, AppSpace.md)

            if isLoading && meds.isEmpty {
                SkeletonCard()
            } else if visibleMeds.isEmpty {
                EmptyStateView(
                    systemImage: "pills.fill",
                    title: showArchived ? "No archived medicines" : "No medicines added yet",
                    message: showArchived
                        ? "Archived medicines stay out of interaction checks."
                        : "Add your regular medicines or scan a packet label to check for interactions.",
                    primaryTitle: showArchived ? nil : "Add medicine",
                    primaryAction: showArchived ? nil : { showAddSheet = true },
                    secondaryTitle: showArchived ? nil : "Scan a label",
                    secondaryAction: showArchived ? nil : { container.router.push(.scanLabel, in: .settings) }
                )
            } else {
                VStack(spacing: AppSpace.cardGap) {
                    ForEach(visibleMeds) { med in
                        AppCard(depth: .calm, action: { editingMed = med }) {
                            HStack(spacing: AppSpace.lg) {
                                IconTile(systemImage: "pills.fill", accent: .note)
                                VStack(alignment: .leading, spacing: AppSpace.xxs) {
                                    Text(med.displayTitle)
                                        .font(AppTypography.h3)
                                        .foregroundStyle(palette.text)
                                    Text("\(med.frequency) · \(med.scheduleTimes.joined(separator: ", "))")
                                        .font(AppTypography.small)
                                        .foregroundStyle(palette.muted)
                                    if !med.notes.isEmpty {
                                        Text(med.notes)
                                            .font(AppTypography.small)
                                            .foregroundStyle(palette.muted)
                                            .lineLimit(2)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(palette.muted)
                            }
                        }
                    }

                    PrimaryButton("Add medicine", systemImage: "plus") {
                        showAddSheet = true
                    }

                    GhostButton("Scan medicine label", systemImage: "camera.viewfinder") {
                        container.router.push(.scanLabel, in: .settings)
                    }

                    AiSurface {
                        VStack(alignment: .leading, spacing: AppSpace.md) {
                            CardTag(systemImage: "sparkles", text: "Interaction checker", color: palette.ai)
                            if warnings.isEmpty && hasCheckedInteractions {
                                StatusLabel(status: .ok, text: "No common interactions found in your active list.", multiline: true)
                            } else if !warnings.isEmpty {
                                ForEach(warnings) { warning in
                                    VStack(alignment: .leading, spacing: 2) {
                                        StatusLabel(status: .error, text: warning.title, multiline: true)
                                        Text(warning.body)
                                            .font(AppTypography.small)
                                            .foregroundStyle(palette.text)
                                    }
                                }
                            } else {
                                Text("Run a quick check across your active medicines for known risky combinations.")
                                    .font(AppTypography.small)
                                    .foregroundStyle(palette.muted)
                            }

                            PrimaryButton("Check interactions", compact: true, isLoading: isChecking) {
                                Task { await runCheck() }
                            }
                        }
                    }
                }
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task { await load() }
        .sheet(isPresented: $showAddSheet) {
            MedicineFormSheet(
                existing: nil,
                suggestions: suggestions,
                onSave: { med in
                    Task {
                        _ = try? await container.medsRepository.add(med)
                        hasCheckedInteractions = false
                        await load()
                        container.toast.show("Medicine added.")
                    }
                }
            )
            .environment(\.appPalette, palette)
        }
        .sheet(item: $editingMed) { med in
            MedicineFormSheet(
                existing: med,
                suggestions: [],
                onSave: { updated in
                    Task {
                        _ = try? await container.medsRepository.update(updated)
                        hasCheckedInteractions = false
                        await load()
                        container.toast.show("Medicine updated.")
                    }
                },
                onDelete: {
                    Task {
                        try? await container.medsRepository.remove(id: med.id)
                        hasCheckedInteractions = false
                        await load()
                        container.toast.show("Medicine removed.")
                    }
                }
            )
            .environment(\.appPalette, palette)
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        meds = (try? await container.medsRepository.list()) ?? []
        suggestions = (try? await container.medsRepository.suggestions()) ?? []
    }

    private func runCheck() async {
        isChecking = true
        defer { isChecking = false }
        warnings = (try? await container.medsRepository.checkInteractions()) ?? []
        hasCheckedInteractions = true
        if warnings.isEmpty {
            AppHaptics.shared.success()
        } else {
            AppHaptics.shared.warning()
        }
    }
}

private struct MedicineFormSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let existing: Medicine?
    let suggestions: [String]
    let onSave: (Medicine) -> Void
    var onDelete: (() -> Void)?

    @State private var name: String
    @State private var dosage: String
    @State private var frequency: String
    @State private var timeText: String
    @State private var notes: String
    @State private var isArchived: Bool

    private let frequencies = ["Once daily", "Twice daily", "Three times daily", "As needed"]

    init(
        existing: Medicine?,
        suggestions: [String],
        onSave: @escaping (Medicine) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.existing = existing
        self.suggestions = suggestions
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: existing?.name ?? "")
        _dosage = State(initialValue: existing?.dosage ?? "")
        _frequency = State(initialValue: existing?.frequency ?? "Once daily")
        _timeText = State(initialValue: existing?.scheduleTimes.joined(separator: ", ") ?? "08:00")
        _notes = State(initialValue: existing?.notes ?? "")
        _isArchived = State(initialValue: existing?.isArchived ?? false)
    }

    var body: some View {
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(
                    title: existing == nil ? "Add medicine" : "Edit medicine",
                    subtitle: "Keep your list up to date"
                )

                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        if !suggestions.isEmpty {
                            Text("Quick picks")
                                .font(AppTypography.smallSemibold)
                                .foregroundStyle(palette.muted)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: AppSpace.chipGap) {
                                    ForEach(suggestions, id: \.self) { item in
                                        AppChip(item) {
                                            let parts = item.split(separator: " ", maxSplits: 1)
                                            name = String(parts.first ?? "")
                                            dosage = parts.count > 1 ? String(parts[1]) : ""
                                        }
                                    }
                                }
                            }
                        }

                        AppTextField(label: "Medicine name", placeholder: "e.g., Metformin", text: $name)
                        AppTextField(label: "Dosage", placeholder: "e.g., 500 mg", text: $dosage)

                        VStack(alignment: .leading, spacing: AppSpace.sm) {
                            Text("Frequency")
                                .font(AppTypography.smallSemibold)
                                .foregroundStyle(palette.text)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: AppSpace.chipGap) {
                                    ForEach(frequencies, id: \.self) { freq in
                                        AppChip(freq, selected: frequency == freq) { frequency = freq }
                                    }
                                }
                            }
                        }

                        AppTextField(
                            label: "Schedule times (HH:MM, comma-separated)",
                            placeholder: "08:00, 20:00",
                            text: $timeText,
                            autocapitalization: .never
                        )

                        AppTextField(label: "Notes (optional)", placeholder: "Take with food", text: $notes)

                        if existing != nil {
                            HStack {
                                Text("Archived")
                                    .font(AppTypography.bodyMedium)
                                    .foregroundStyle(palette.text)
                                Spacer()
                                AppSwitch(isOn: $isArchived, accessibilityLabel: "Archived medicine")
                            }
                        }

                        PrimaryButton("Save") {
                            let times = timeText
                                .split(separator: ",")
                                .map { $0.trimmingCharacters(in: .whitespaces) }
                                .filter { !$0.isEmpty }
                            let med = Medicine(
                                id: existing?.id ?? 0,
                                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                                dosage: dosage.trimmingCharacters(in: .whitespacesAndNewlines),
                                frequency: frequency,
                                scheduleTimes: times.isEmpty ? ["08:00"] : times,
                                isArchived: isArchived,
                                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
                            )
                            onSave(med)
                            dismiss()
                        }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        if let onDelete {
                            PrimaryButton("Remove medicine", destructive: true) {
                                onDelete()
                                dismiss()
                            }
                        }
                    }
                }
            }
        }
    }
}
