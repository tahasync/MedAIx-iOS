import SwiftUI

public struct RemindersView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer
    @State private var settings = ReminderScheduler.shared.loadSettings()

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(
                title: "Reminders",
                subtitle: "Delivered on this device",
                onBack: { dismiss() }
            )

            AppCard(depth: .calm, padding: AppSpace.lg) {
                VStack(spacing: 0) {
                    ListRow(
                        title: "Take medicines",
                        subtitle: "Every day at 8:00 am",
                        showDivider: true
                    ) {
                        AppSwitch(isOn: binding(\.medicines), accessibilityLabel: "Take medicines")
                    }

                    ListRow(
                        title: "Drink water",
                        subtitle: "Every \(settings.waterIntervalHours) hours, 9 am to 9 pm",
                        showDivider: true
                    ) {
                        AppSwitch(isOn: binding(\.water), accessibilityLabel: "Drink water")
                    }

                    ListRow(
                        title: "Hydration interval",
                        subtitle: "During waking hours",
                        showDivider: true
                    ) {
                        Picker("Interval", selection: intervalBinding) {
                            ForEach([1, 2, 3, 4], id: \.self) { h in
                                Text("Every \(h)h").tag(h)
                            }
                        }
                        .pickerStyle(.menu)
                        .disabled(!settings.water)
                    }

                    ListRow(
                        title: "Movement break",
                        subtitle: "A short walk or stretch at \(settings.movementHour):00",
                        showDivider: true
                    ) {
                        AppSwitch(isOn: binding(\.movement), accessibilityLabel: "Movement break")
                    }

                    ListRow(
                        title: "Sleep wind-down",
                        subtitle: "Daily at \(settings.sleepHour):00",
                        showDivider: true
                    ) {
                        AppSwitch(isOn: binding(\.sleep), accessibilityLabel: "Sleep wind-down")
                    }

                    ListRow(
                        title: "Doctor follow-up",
                        subtitle: "3 days before your visit",
                        showDivider: false
                    ) {
                        AppSwitch(isOn: binding(\.followUp), accessibilityLabel: "Doctor follow-up")
                    }
                }
            }

            Text("Notification permission is requested the first time you turn a reminder on.")
                .font(AppTypography.small)
                .foregroundStyle(palette.muted)
                .padding(.top, AppSpace.md)

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
    }

    private func binding(_ keyPath: WritableKeyPath<ReminderSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { settings[keyPath: keyPath] },
            set: { newValue in
                settings[keyPath: keyPath] = newValue
                syncNow()
            }
        )
    }

    private var intervalBinding: Binding<Int> {
        Binding(
            get: { settings.waterIntervalHours },
            set: { newValue in
                settings.waterIntervalHours = newValue
                syncNow()
            }
        )
    }

    private func syncNow() {
        let snapshot = settings
        let fastingOn = container.fastingStore.isModeEnabled
        let start = container.fastingStore.startTime
        let end = container.fastingStore.endTime
        Task {
            let granted = await ReminderScheduler.shared.sync(
                settings: snapshot,
                fastingEnabled: fastingOn,
                fastingStart: start,
                fastingEnd: end
            )
            if !granted {
                container.toast.show("Enable notifications in iOS Settings to receive reminders.")
            }
        }
    }
}
