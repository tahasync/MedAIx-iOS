import SwiftUI

public struct DoctorView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    private let container: AppContainer

    @State private var symptoms: [String] = []
    @State private var selectedSymptom: String?
    @State private var match: SpecialistMatch?
    @State private var isLoading = false

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(
                title: "Find a specialist",
                subtitle: "Match symptoms with the right visit",
                onBack: { dismiss() }
            )

            AppCard(depth: .calm) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    Text("What are you noticing?")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: AppSpace.chipGap)], alignment: .leading, spacing: AppSpace.chipGap) {
                        ForEach(symptoms, id: \.self) { symptom in
                            AppChip(symptom, selected: selectedSymptom == symptom) {
                                selectedSymptom = symptom
                                Task { await findMatch(symptom) }
                            }
                        }
                    }
                }
            }

            if isLoading {
                SkeletonCard().padding(.top, AppSpace.cardGap)
            } else if let match {
                AiSurface {
                    VStack(alignment: .leading, spacing: AppSpace.md) {
                        CardTag(systemImage: "sparkles", text: "Suggested specialist", color: palette.ai)
                        Text(match.specialist)
                            .font(AppTypography.h1)
                            .foregroundStyle(palette.text)
                        Text("Why: \(match.why)")
                            .font(AppTypography.body)
                            .foregroundStyle(palette.muted)
                        PrimaryButton("Share records with doctor", systemImage: "qrcode", compact: true) {
                            container.router.push(.share, in: .settings)
                        }
                    }
                }
                .padding(.top, AppSpace.cardGap)
            }

            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
        .task {
            symptoms = (try? await container.doctorRepository.symptoms()) ?? []
        }
    }

    private func findMatch(_ symptom: String) async {
        isLoading = true
        defer { isLoading = false }
        match = try? await container.doctorRepository.match(symptom: symptom)
    }
}
