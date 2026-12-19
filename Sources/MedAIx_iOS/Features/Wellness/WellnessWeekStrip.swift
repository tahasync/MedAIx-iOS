import SwiftUI

public struct WellnessWeekStrip: View {
    @Environment(\.appPalette) private var palette

    private let days: [WellnessDay]
    private let fastingStore: FastingStore
    private let onSelectDay: (WellnessDay) -> Void

    public init(days: [WellnessDay], fastingStore: FastingStore, onSelectDay: @escaping (WellnessDay) -> Void) {
        self.days = days
        self.fastingStore = fastingStore
        self.onSelectDay = onSelectDay
    }

    public var body: some View {
        AppCard(depth: .calm, padding: AppSpace.lg) {
            HStack(spacing: 0) {
                ForEach(days) { day in
                    let isToday = day.date == AppDateFormatting.isoDay()
                    let isFasting = fastingStore.isFasting(day: day.date)
                    let score = day.habitScore
                    let progress = Double(score) / 100.0

                    Button {
                        AppHaptics.shared.selection()
                        onSelectDay(day)
                    } label: {
                        VStack(spacing: AppSpace.xs) {
                            ZStack {
                                if isFasting {
                                    Circle()
                                        .stroke(palette.muted.opacity(0.6), style: StrokeStyle(lineWidth: 3, dash: [4, 3]))
                                        .frame(width: 34, height: 34)
                                    Image(systemName: "moon.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(palette.muted)
                                } else {
                                    Circle()
                                        .stroke(palette.surface2, lineWidth: 3.5)
                                        .frame(width: 34, height: 34)
                                    Circle()
                                        .trim(from: 0, to: progress)
                                        .stroke(score >= 100 ? palette.ok : palette.primary, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                        .frame(width: 34, height: 34)
                                    if score >= 100 {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(palette.ok)
                                    }
                                }
                            }

                            Text(shortWeekday(day.date))
                                .font(isToday ? AppTypography.navLabelSelected : AppTypography.navLabel)
                                .foregroundStyle(isToday ? palette.text : palette.muted)

                            Circle()
                                .fill(day.checkIn != nil ? palette.ai : Color.clear)
                                .frame(width: 5, height: 5)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, AppSpace.xs)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func shortWeekday(_ iso: String) -> String {
        guard let date = AppDateFormatting.parseISODay(iso) else { return "·" }
        let f = DateFormatter()
        f.dateFormat = "E"
        return String(f.string(from: date).prefix(1))
    }
}
