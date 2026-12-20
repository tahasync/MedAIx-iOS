import SwiftUI

public struct AppChip: View {
    @Environment(\.appPalette) private var palette

    private let title: String
    private let selected: Bool
    private let large: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        selected: Bool = false,
        large: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.selected = selected
        self.large = large
        self.action = action
    }

    public var body: some View {
        Button {
            AppHaptics.shared.selection()
            action()
        } label: {
            ClaySurface(
                depth: .raised,
                radius: AppRadius.pill,
                fill: selected ? palette.primary : palette.surface2
            ) {
                HStack(spacing: AppSpace.sm) {
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                    }
                    Text(title)
                        .font(AppTypography.chip)
                }
                .foregroundStyle(selected ? palette.onPrimary : palette.text)
                .padding(.horizontal, AppSize.chipPaddingX)
                .frame(minHeight: large ? AppSize.chipLarge : AppSize.chip)
            }
            .frame(minHeight: AppSize.button)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

public struct StatusLabel: View {
    @Environment(\.appPalette) private var palette

    private let status: ValueStatus
    private let text: String
    private let multiline: Bool

    public init(status: ValueStatus, text: String, multiline: Bool = false) {
        self.status = status
        self.text = text
        self.multiline = multiline
    }

    public var body: some View {
        let color = status.color(in: palette)
        HStack(alignment: multiline ? .top : .center, spacing: AppSpace.xs) {
            Image(systemName: status.systemImage)
                .font(.system(size: AppSize.statusIcon, weight: .semibold))
                .padding(.top, multiline ? 2 : 0)
            Text(text)
                .font(AppTypography.smallSemibold)
                .lineLimit(multiline ? nil : 1)
                .fixedSize(horizontal: false, vertical: multiline)
        }
        .foregroundStyle(color)
        .accessibilityElement(children: .combine)
    }
}

public struct InlineErrorBanner: View {
    @Environment(\.appPalette) private var palette

    private let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var body: some View {
        HStack(alignment: .top, spacing: AppSpace.sm) {
            Image(systemName: ValueStatus.error.systemImage)
                .font(.system(size: AppSize.statusIcon, weight: .semibold))
                .foregroundStyle(palette.error)
                .padding(.top, 2)
            Text(message)
                .font(AppTypography.smallSemibold)
                .foregroundStyle(palette.error)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppSpace.lg)
        .background(
            RoundedRectangle(cornerRadius: AppRadius.banner, style: .continuous)
                .fill(palette.errorTint)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppRadius.banner, style: .continuous)
                .strokeBorder(palette.error.opacity(0.35), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}

public struct AppSwitch: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding private var isOn: Bool
    private let accessibilityLabel: String

    public init(isOn: Binding<Bool>, accessibilityLabel: String = "Toggle") {
        self._isOn = isOn
        self.accessibilityLabel = accessibilityLabel
    }

    public var body: some View {
        Button {
            AppHaptics.shared.selection()
            withAnimation(AppMotion.animation(AppMotion.fast, reduceMotion: reduceMotion)) {
                isOn.toggle()
            }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule(style: .continuous)
                    .fill(isOn ? palette.primary : palette.surface2)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(isOn ? Color.clear : palette.outlineStrong, lineWidth: 2)
                    )
                    .frame(width: AppSize.switchWidth, height: AppSize.switchHeight)

                Circle()
                    .fill(isOn ? palette.onPrimary : palette.muted)
                    .frame(width: AppSize.switchThumb, height: AppSize.switchThumb)
                    .overlay {
                        if isOn {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(palette.primary)
                        }
                    }
                    .padding(3)
            }
            .frame(minWidth: AppSize.switchWidth, minHeight: AppSize.button)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
    }
}

public struct AppTextField: View {
    @Environment(\.appPalette) private var palette

    private let label: String
    private let placeholder: String
    @Binding private var text: String
    private let isSecure: Bool
    private let keyboardType: UIKeyboardType
    private let autocapitalization: TextInputAutocapitalization

    @State private var revealPassword = false

    public init(
        label: String,
        placeholder: String = "",
        text: Binding<String>,
        isSecure: Bool = false,
        keyboardType: UIKeyboardType = .default,
        autocapitalization: TextInputAutocapitalization = .sentences
    ) {
        self.label = label
        self.placeholder = placeholder
        self._text = text
        self.isSecure = isSecure
        self.keyboardType = keyboardType
        self.autocapitalization = autocapitalization
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpace.sm) {
            if !label.isEmpty {
                Text(label)
                    .font(AppTypography.smallSemibold)
                    .foregroundStyle(palette.text)
            }

            HStack(spacing: AppSpace.md) {
                Group {
                    if isSecure && !revealPassword {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                    }
                }
                .font(AppTypography.body)
                .foregroundStyle(palette.text)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(autocapitalization)
                .autocorrectionDisabled(isSecure || keyboardType == .emailAddress)

                if isSecure {
                    Button {
                        revealPassword.toggle()
                    } label: {
                        Image(systemName: revealPassword ? "eye.slash" : "eye")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(palette.muted)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel(revealPassword ? "Hide password" : "Show password")
                }
            }
            .padding(.horizontal, AppSpace.xl)
            .frame(minHeight: AppSize.button)
            .background(
                RoundedRectangle(cornerRadius: AppRadius.input, style: .continuous)
                    .fill(palette.surface2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.input, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
    }
}
