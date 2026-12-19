import SwiftUI

public enum AppSpace {
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 6
    public static let md: CGFloat = 8
    public static let lg: CGFloat = 12
    public static let xl: CGFloat = 16
    public static let xxl: CGFloat = 20
    public static let xxxl: CGFloat = 24
    public static let huge: CGFloat = 32

    public static let screen: CGFloat = 18
    public static let card: CGFloat = 18
    public static let cardPadding: CGFloat = 20
    public static let cardGap: CGFloat = 12
    public static let gridGap: CGFloat = 10
    public static let chipGap: CGFloat = 8
    public static let headerGap: CGFloat = 18
    public static let sectionTop: CGFloat = 20
    public static let sectionBottom: CGFloat = 10
    public static let contentMaxWidth: CGFloat = 560
}

public enum AppRadius {
    public static let card: CGFloat = 28
    public static let tile: CGFloat = 24
    public static let button: CGFloat = 24
    public static let chip: CGFloat = 17
    public static let iconTile: CGFloat = 18
    public static let nav: CGFloat = 36
    public static let navItem: CGFloat = 26
    public static let bar: CGFloat = 4
    public static let skeleton: CGFloat = 12
    public static let banner: CGFloat = 16
    public static let toast: CGFloat = 18
    public static let qr: CGFloat = 20
    public static let emptyIcon: CGFloat = 22
    public static let viewfinder: CGFloat = 26
    public static let input: CGFloat = 16
    public static let pill: CGFloat = 999
}

public enum AppSize {
    public static let button: CGFloat = 48
    public static let iconButton: CGFloat = 48
    public static let buttonSmall: CGFloat = 44
    public static let chip: CGFloat = 36
    public static let chipLarge: CGFloat = 44
    public static let chipPaddingX: CGFloat = 13

    public static let navHeight: CGFloat = 64
    public static let navInset: CGFloat = 14
    public static let navPaddingX: CGFloat = 6
    public static let navItemWidth: CGFloat = 56
    public static let navIndicatorWidth: CGFloat = 64
    public static let navIndicatorHeight: CGFloat = 32
    public static let navIndicatorGap: CGFloat = 2
    public static let navClearance: CGFloat = 110

    public static let tile: CGFloat = 92
    public static let iconTile: CGFloat = 44
    public static let iconTileIcon: CGFloat = 20
    public static let emptyIconTile: CGFloat = 64
    public static let emptyIcon: CGFloat = 28
    public static let icon: CGFloat = 20
    public static let iconSmall: CGFloat = 16
    public static let iconTiny: CGFloat = 14
    public static let iconTileLarge: CGFloat = 22
    public static let statusIcon: CGFloat = 15

    public static let progressBar: CGFloat = 10
    public static let ring: CGFloat = 64
    public static let ringStroke: CGFloat = 4
    public static let habitRing: CGFloat = 96
    public static let habitRingStroke: CGFloat = 9

    public static let switchWidth: CGFloat = 52
    public static let switchHeight: CGFloat = 30
    public static let switchThumb: CGFloat = 24
    public static let qr: CGFloat = 200
    public static let qrPadding: CGFloat = 12
    public static let viewfinder: CGFloat = 300
}

public enum AppMotion {
    public static let fast: Double = 0.15
    public static let normal: Double = 0.20
    public static let slow: Double = 0.25
    public static let shimmer: Double = 1.30
    public static let scanSweep: Double = 2.00
    public static let splashMinimum: Double = 1.40
    public static let toast: Double = 1.80

    public static func animation(_ duration: Double, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: duration)
    }
}
