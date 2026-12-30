import SwiftUI

/// Expandable disclosure explaining how a deterministic lab insight or summary was derived.
/// Mirrors `MedAIx/app/lib/features/reports/ui/explainability_card.dart`.
public struct ExplainabilityCardView: View {
    @Environment(\.appPalette) private var palette

    private let reasoningFactors: [String]
    private let matchedTerms: [MatchedTermDTO]
    private let provenance: DataProvenanceDTO?
    private let confidence: Double?
    private let triggeringValue: String?

    @State private var isExpanded = false

    public init(
        reasoningFactors: [String] = [],
        matchedTerms: [MatchedTermDTO] = [],
        provenance: DataProvenanceDTO? = nil,
        confidence: Double? = nil,
        triggeringValue: String? = nil
    ) {
        self.reasoningFactors = reasoningFactors
        self.matchedTerms = matchedTerms
        self.provenance = provenance
        self.confidence = confidence
        self.triggeringValue = triggeringValue
    }

    public var body: some View {
        AppCard(depth: .calm, padding: AppSpace.lg) {
            DisclosureGroup(isExpanded: $isExpanded) {
                VStack(alignment: .leading, spacing: AppSpace.sm) {
                    if let triggeringValue, !triggeringValue.isEmpty {
                        Text("Triggering value: \(triggeringValue)")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                    }

                    if !reasoningFactors.isEmpty {
                        ForEach(reasoningFactors, id: \.self) { factor in
                            HStack(alignment: .top, spacing: AppSpace.xs) {
                                Text("•")
                                    .foregroundStyle(palette.muted)
                                Text(factor)
                                    .font(AppTypography.small)
                                    .foregroundStyle(palette.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    if let confidence = confidence ?? provenance?.ocrConfidence {
                        Text("Scan confidence: \(Int(confidence.rounded()))%")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.primary)
                            .padding(.horizontal, AppSpace.md)
                            .padding(.vertical, AppSpace.xs)
                            .background(Capsule().fill(palette.surface2))
                    }

                    if !matchedTerms.isEmpty {
                        Text("Glossary terms used")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                            .padding(.top, AppSpace.xs)
                        ForEach(Array(matchedTerms.prefix(6)), id: \.originalTerm) { term in
                            Text("\(term.originalTerm): \(term.plainLanguage)")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if let source = provenance?.source {
                        Text("Source: \(source)")
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)
                            .padding(.top, AppSpace.xs)
                    }

                    Text(provenance?.clinicalBoundary ?? "This is an informational explanation, not a diagnosis.")
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                        .padding(.top, AppSpace.xs)
                }
                .padding(.top, AppSpace.md)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Why this insight?")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Text("Explainable AI · how this was derived")
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                }
            }
            .tint(palette.primary)
        }
    }
}

/// Visual reference-range bar preserving exact printed numeric text.
public struct RangeGaugeBar: View {
    @Environment(\.appPalette) private var palette

    private let status: String
    private let label: String
    private let value: String?

    public init(status: String, label: String, value: String? = nil) {
        self.status = status
        self.label = label
        self.value = value
    }

    private var normalizedPosition: Double {
        let lower = status.lowercased()
        let fallback: Double = lower.contains("low") ? 0.18 : (lower.contains("high") ? 0.82 : 0.5)

        guard let value,
              let measuredMatch = value.range(of: #"-?\d+(?:\.\d+)?"#, options: .regularExpression),
              let measured = Double(value[measuredMatch]),
              let rangeMatch = label.range(of: #"(-?\d+(?:\.\d+)?)\s*[–-]\s*(-?\d+(?:\.\d+)?)"#, options: .regularExpression)
        else { return fallback }

        let nums = String(label[rangeMatch])
            .components(separatedBy: CharacterSet(charactersIn: "–- "))
            .compactMap(Double.init)
        guard nums.count >= 2 else { return fallback }
        let low = nums[0]
        let high = nums[1]
        let span = abs(high - low)
        guard span > 0 else { return 0.5 }
        if measured < low {
            return max(0.05, 0.30 - 0.25 * min(1.0, (low - measured) / span))
        }
        if measured > high {
            return min(0.95, 0.70 + 0.25 * min(1.0, (measured - high) / span))
        }
        return 0.30 + 0.40 * ((measured - low) / span)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpace.xs) {
            GeometryReader { geo in
                let width = geo.size.width
                let markerX = max(8, min(width - 8, width * normalizedPosition))
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(palette.warn.opacity(0.45))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(palette.ok.opacity(0.65))
                        .frame(width: width * 0.40, height: 6)
                        .offset(x: width * 0.30)
                    Circle()
                        .fill(palette.primary)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .frame(width: 14, height: 14)
                        .offset(x: markerX - 7)
                }
                .frame(height: 14)
            }
            .frame(height: 14)

            Text(label)
                .font(AppTypography.small)
                .foregroundStyle(palette.muted)
        }
    }
}
