import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct BrandMark: View {
    @Environment(\.appPalette) private var palette
    private let size: CGFloat

    public init(size: CGFloat = 28) {
        self.size = size
    }

    public var body: some View {
        if let image = loadBundledImage(named: palette.isDark ? "mark-dark" : "mark") {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityLabel("MedAIx")
        } else {
            Image(systemName: "cross.case.fill")
                .font(.system(size: size * 0.8))
                .foregroundStyle(palette.primary)
                .frame(width: size, height: size)
        }
    }
}

public struct BrandLockup: View {
    @Environment(\.appPalette) private var palette
    private let width: CGFloat

    public init(width: CGFloat = 200) {
        self.width = width
    }

    public var body: some View {
        if let image = loadBundledImage(named: palette.isDark ? "logo-dark" : "logo") {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: width)
                .accessibilityLabel("MedAIx")
        } else {
            HStack(spacing: AppSpace.md) {
                BrandMark(size: 32)
                Text("MedAIx")
                    .font(AppTypography.h1)
                    .foregroundStyle(palette.text)
            }
        }
    }
}

#if canImport(UIKit)
private func loadBundledImage(named name: String) -> UIImage? {
    guard let url = Bundle.module.url(forResource: name, withExtension: "png"),
          let data = try? Data(contentsOf: url)
    else {
        return nil
    }
    return UIImage(data: data)
}
#endif
