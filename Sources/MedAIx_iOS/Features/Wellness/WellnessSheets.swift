import SwiftUI

public struct CustomWaterSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let onSubmit: (Int) -> Void
    @State private var input = "350"

    public var body: some View {
        let value = Int(input.trimmingCharacters(in: .whitespaces)) ?? 0
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(title: "Add water", subtitle: "Enter 1 to 2,000 ml")
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.xl) {
                        AppTextField(label: "Amount (ml)", placeholder: "350", text: $input, keyboardType: .numberPad)
                        PrimaryButton("Add water") {
                            onSubmit(value)
                            dismiss()
                        }
                        .disabled(!(1...2000).contains(value))
                    }
                }
            }
        }
    }
}

public struct CustomStepsSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let onSubmit: (Int) -> Void
    @State private var input = "2000"

    public var body: some View {
        let value = Int(input.trimmingCharacters(in: .whitespaces)) ?? 0
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(title: "Add steps", subtitle: "Enter 1 to 50,000 steps")
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.xl) {
                        AppTextField(label: "Steps", placeholder: "2000", text: $input, keyboardType: .numberPad)
                        PrimaryButton("Add steps") {
                            onSubmit(value)
                            dismiss()
                        }
                        .disabled(!(1...50000).contains(value))
                    }
                }
            }
        }
    }
}

public struct CustomMovementSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let onSubmit: (String, Int) -> Void
    @State private var activity = "Walk"
    @State private var minutesInput = "20"

    public var body: some View {
        let minutes = Int(minutesInput.trimmingCharacters(in: .whitespaces)) ?? 0
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(title: "Log movement", subtitle: "1 to 480 minutes")
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.xl) {
                        AppTextField(label: "Activity", placeholder: "Walk, Cycling, Yoga…", text: $activity)
                        HStack(spacing: AppSpace.chipGap) {
                            ForEach([10, 20, 30], id: \.self) { preset in
                                AppChip("\(preset) min", selected: minutesInput == "\(preset)") {
                                    minutesInput = "\(preset)"
                                }
                            }
                        }
                        AppTextField(label: "Minutes", placeholder: "20", text: $minutesInput, keyboardType: .numberPad)
                        PrimaryButton("Save movement") {
                            let label = activity.trimmingCharacters(in: .whitespacesAndNewlines)
                            onSubmit(label.isEmpty ? "Movement" : String(label.prefix(40)), minutes)
                            dismiss()
                        }
                        .disabled(!(1...480).contains(minutes))
                    }
                }
            }
        }
    }
}

public struct CustomSleepSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let onSubmit: (Int) -> Void
    @State private var hoursInput = "7.5"

    public var body: some View {
        let hours = Double(hoursInput.trimmingCharacters(in: .whitespaces)) ?? 0
        let minutes = Int((hours * 60).rounded())
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(title: "Log sleep", subtitle: "Hours slept last night")
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.xl) {
                        AppTextField(label: "Hours", placeholder: "7.5", text: $hoursInput, keyboardType: .decimalPad)
                        PrimaryButton("Save sleep") {
                            onSubmit(minutes)
                            dismiss()
                        }
                        .disabled(!(1...1440).contains(minutes))
                    }
                }
            }
        }
    }
}

public struct WellnessDaySheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let day: WellnessDay
    let isFasting: Bool

    public var body: some View {
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(
                    title: AppDateFormatting.displayDate(from: day.date),
                    subtitle: isFasting ? "Fasting day · goals paused" : "Habit score \(day.habitScore) / 100"
                )
                AppCard(depth: .calm, padding: AppSpace.lg) {
                    VStack(spacing: 0) {
                        ListRow(systemImage: "drop.fill", title: "Water", showDivider: true) {
                            Text(day.waterGoalMl.map { "\(day.waterMl) / \($0) ml" } ?? "\(day.waterMl) ml")
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                        }
                        ListRow(systemImage: "figure.walk", title: "Steps", showDivider: true) {
                            Text("\(day.steps.formatted()) / \(day.stepGoal.formatted())")
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                        }
                        ListRow(systemImage: "flame.fill", title: "Movement", showDivider: true) {
                            Text("\(day.exerciseMinutes) min")
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                        }
                        ListRow(systemImage: "bed.double.fill", title: "Sleep", showDivider: day.checkIn != nil) {
                            Text(day.sleepMinutes.map { String(format: "%.1f h", Double($0) / 60.0) } ?? "Not logged")
                                .font(AppTypography.bodySemibold)
                                .foregroundStyle(palette.text)
                        }
                        if let checkIn = day.checkIn {
                            ListRow(systemImage: "face.smiling", title: "Check-in", subtitle: checkIn.note, showDivider: false) {
                                Text("\(checkIn.score) / 5")
                                    .font(AppTypography.bodySemibold)
                                    .foregroundStyle(palette.text)
                            }
                        }
                    }
                }
                PrimaryButton("Done") { dismiss() }
                    .padding(.top, AppSpace.xl)
            }
        }
    }
}
