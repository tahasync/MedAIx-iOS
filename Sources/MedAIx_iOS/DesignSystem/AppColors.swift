import SwiftUI

// MARK: - Hex Color Helper

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }

    static func blend(_ foreground: Color, alpha: Double, over background: Color) -> Color {
        let fg = foreground.rgbComponents
        let bg = background.rgbComponents
        let a = max(0, min(1, alpha))
        return Color(
            .sRGB,
            red: fg.r * a + bg.r * (1 - a),
            green: fg.g * a + bg.g * (1 - a),
            blue: fg.b * a + bg.b * (1 - a),
            opacity: 1.0
        )
    }

    static func lerp(_ a: Color, _ b: Color, t: Double) -> Color {
        let ca = a.rgbComponents
        let cb = b.rgbComponents
        let clamped = max(0, min(1, t))
        return Color(
            .sRGB,
            red: ca.r + (cb.r - ca.r) * clamped,
            green: ca.g + (cb.g - ca.g) * clamped,
            blue: ca.b + (cb.b - ca.b) * clamped,
            opacity: 1.0
        )
    }

    var rgbComponents: (r: Double, g: Double, b: Double) {
        #if canImport(UIKit)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
        #else
        return (0, 0, 0)
        #endif
    }
}

// MARK: - Brand Palette (Decorative / Logo Only)

public enum BrandPalette {
    public static let ink = Color(hex: 0x0E0D15)
    public static let navy = Color(hex: 0x182346)
    public static let steel = Color(hex: 0x3D5387)
    public static let slate = Color(hex: 0x7C83AD)
    public static let lavender = Color(hex: 0xE6B8DC)
    public static let white = Color(hex: 0xFFFFFF)
    public static let surfaceLight = Color(hex: 0xF7F5FA)

    // Existing names retained for UI components that use the decorative palette.
    public static let mauve = lavender
    public static let paper = surfaceLight
}

// MARK: - Semantic Value Status

public enum ValueStatus: String, Codable, Sendable, CaseIterable {
    case ok
    case warn
    case error
    case neutral

    public var systemImage: String {
        switch self {
        case .ok: "checkmark.circle.fill"
        case .warn: "exclamationmark.triangle.fill"
        case .error: "exclamationmark.triangle.fill"
        case .neutral: "info.circle.fill"
        }
    }

    public func color(in palette: AppPalette) -> Color {
        switch self {
        case .ok: palette.ok
        case .warn: palette.warn
        case .error: palette.error
        case .neutral: palette.muted
        }
    }
}

// MARK: - Wellness Clay Accents

public enum ClayAccentKind: String, Sendable {
    case water
    case steps
    case movement
    case note
}

public struct ClayAccent: Sendable {
    public let tint: Color
    public let ink: Color
}

// MARK: - Ink & Paper Palette (Light & Dark Authored Independently)

public struct AppPalette: Sendable {
    public let isDark: Bool

    public let background: Color
    public let surface: Color
    public let surface2: Color
    public let surfaceModal: Color
    public let primary: Color
    public let onPrimary: Color
    public let text: Color
    public let muted: Color
    public let hairline: Color
    public let outlineStrong: Color

    public let ai: Color
    public let aiFill: Color
    public let onAiFill: Color

    public let ok: Color
    public let warn: Color
    public let error: Color

    public static let viewfinder = Color(hex: 0x05050A)
    public static let onViewfinder = Color.white
    public static let scanFrame = Color(hex: 0xBFA9BA)
    public static let qrInk = Color(hex: 0x0E0D15)
    public static let qrPaper = Color.white

    public var aiTint: Color {
        Color.blend(ai, alpha: isDark ? 0.10 : 0.04, over: surface)
    }

    public var aiGlow: Color {
        Color(hex: 0x9B4A8B, opacity: 0.25)
    }

    public var warnTint: Color {
        warn.opacity(0.18)
    }

    public var okTint: Color {
        ok.opacity(isDark ? 0.18 : 0.12)
    }

    public var errorTint: Color {
        error.opacity(isDark ? 0.18 : 0.12)
    }

    public func accent(_ kind: ClayAccentKind) -> ClayAccent {
        switch (kind, isDark) {
        case (.water, false): ClayAccent(tint: Color(hex: 0xDCE4F5), ink: Color(hex: 0x1F3A73))
        case (.water, true): ClayAccent(tint: Color(hex: 0x1F2B4A), ink: Color(hex: 0xB9C6F5))
        case (.steps, false): ClayAccent(tint: Color(hex: 0xD9EBE3), ink: Color(hex: 0x14573F))
        case (.steps, true): ClayAccent(tint: Color(hex: 0x15372F), ink: Color(hex: 0x9BE0C4))
        case (.movement, false): ClayAccent(tint: Color(hex: 0xF4DFD8), ink: Color(hex: 0x7A3420))
        case (.movement, true): ClayAccent(tint: Color(hex: 0x40251F), ink: Color(hex: 0xF2B9A6))
        case (.note, false): ClayAccent(tint: Color(hex: 0xEBDDE8), ink: Color(hex: 0x5E2E56))
        case (.note, true): ClayAccent(tint: Color(hex: 0x35263A), ink: Color(hex: 0xE6BDD9))
        }
    }

    public static let light = AppPalette(
        isDark: false,
        background: Color(hex: 0xEFEAEB),
        surface: Color(hex: 0xFCFAFA),
        surface2: Color(hex: 0xE4DEE2),
        surfaceModal: Color(hex: 0xFFFFFF),
        primary: Color(hex: 0x182346),
        onPrimary: Color(hex: 0xFFFFFF),
        text: Color(hex: 0x15131C),
        muted: Color(hex: 0x5B566A),
        hairline: Color(hex: 0xDDD6DB),
        outlineStrong: Color(hex: 0x767084),
        ai: Color(hex: 0x7E3B70),
        aiFill: Color(hex: 0x7E3B70),
        onAiFill: Color(hex: 0xFFFFFF),
        ok: Color(hex: 0x17694F),
        warn: Color(hex: 0x7F5200),
        error: Color(hex: 0xA8243B)
    )

    public static let dark = AppPalette(
        isDark: true,
        background: Color(hex: 0x0E0D15),
        surface: Color(hex: 0x1E1D2B),
        surface2: Color(hex: 0x2A293C),
        surfaceModal: Color(hex: 0x353449),
        primary: Color(hex: 0xB4BDEE),
        onPrimary: Color(hex: 0x0E0D15),
        text: Color(hex: 0xF1EEF4),
        muted: Color(hex: 0xB2AEC3),
        hairline: Color(hex: 0x383750),
        outlineStrong: Color(hex: 0x8E8AA6),
        ai: Color(hex: 0xE6B8DC),
        aiFill: Color(hex: 0x9B4A8B),
        onAiFill: Color(hex: 0xFFFFFF),
        ok: Color(hex: 0x6FCFAE),
        warn: Color(hex: 0xE7B65C),
        error: Color(hex: 0xF58C9A)
    )

    public static func forScheme(_ colorScheme: ColorScheme) -> AppPalette {
        colorScheme == .dark ? .dark : .light
    }
}

private struct AppPaletteKey: EnvironmentKey {
    static let defaultValue: AppPalette = .light
}

public extension EnvironmentValues {
    var appPalette: AppPalette {
        get { self[AppPaletteKey.self] }
        set { self[AppPaletteKey.self] = newValue }
    }
}
