import CoreText
import SwiftUI

public enum AppTypography {
    private static let fontFiles = [
        "Figtree-Regular",
        "Figtree-Medium",
        "Figtree-SemiBold",
        "Figtree-Bold",
    ]

    public static func registerBundledFonts() {
        for name in fontFiles {
            guard let url = Bundle.module.url(forResource: name, withExtension: "ttf") else {
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    public static func font(size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        let postScriptName: String
        switch weight {
        case .bold, .heavy, .black:
            postScriptName = "Figtree-Bold"
        case .semibold:
            postScriptName = "Figtree-SemiBold"
        case .medium:
            postScriptName = "Figtree-Medium"
        default:
            postScriptName = "Figtree-Regular"
        }
        return .custom(postScriptName, size: size, relativeTo: style)
    }

    public static var h1: Font { font(size: 28, weight: .bold, relativeTo: .title) }
    public static var h2: Font { font(size: 19, weight: .semibold, relativeTo: .title3) }
    public static var h3: Font { font(size: 16, weight: .semibold, relativeTo: .headline) }
    public static var body: Font { font(size: 15, weight: .regular, relativeTo: .body) }
    public static var bodyMedium: Font { font(size: 15, weight: .medium, relativeTo: .body) }
    public static var bodySemibold: Font { font(size: 15, weight: .semibold, relativeTo: .body) }
    public static var small: Font { font(size: 13, weight: .regular, relativeTo: .footnote) }
    public static var smallSemibold: Font { font(size: 13, weight: .semibold, relativeTo: .footnote) }
    public static var button: Font { font(size: 16, weight: .semibold, relativeTo: .callout) }
    public static var chip: Font { font(size: 13, weight: .medium, relativeTo: .footnote) }
    public static var navLabel: Font { font(size: 11, weight: .medium, relativeTo: .caption2) }
    public static var navLabelSelected: Font { font(size: 11, weight: .semibold, relativeTo: .caption2) }
}
