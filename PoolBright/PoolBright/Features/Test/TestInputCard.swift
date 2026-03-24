import SwiftUI

/// Enum representing each chemical input step in the card-based test flow.
enum TestChemical: String, CaseIterable {
    case fc
    case ph
    case ta
    case cya

    var displayName: String {
        switch self {
        case .fc: "Free Chlorine"
        case .ph: "pH"
        case .ta: "Total Alkalinity"
        case .cya: "CYA / Stabilizer"
        }
    }

    var prompt: String {
        switch self {
        case .fc: "What's your FC reading?"
        case .ph: "What's the pH level?"
        case .ta: "What's your TA reading?"
        case .cya: "What's your CYA level?"
        }
    }

    var icon: String {
        switch self {
        case .fc: "drop.fill"
        case .ph: "gauge.with.dots.needle.bottom.50percent"
        case .ta: "waveform.path.ecg"
        case .cya: "shield.checkered"
        }
    }

    var unit: String {
        switch self {
        case .fc: "ppm"
        case .ph: ""
        case .ta: "ppm"
        case .cya: "ppm"
        }
    }
}

/// A full-page card for entering one chemical value via numeric input or quick-tap presets.
struct TestInputCard: View {
    let chemical: TestChemical
    @Binding var value: String
    let presets: [String]
    let onNext: () -> Void
    let onSkip: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()

            // Icon
            Image(systemName: chemical.icon)
                .font(.system(size: 36))
                .foregroundStyle(Theme.Colors.poolTeal)
                .accessibilityHidden(true)

            // Chemical name
            Text(chemical.displayName)
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                .accessibilityAddTraits(.isHeader)

            // Prompt subtitle
            Text(chemical.prompt)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            // Large numeric input
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs) {
                TextField("--", text: $value)
                    .font(.system(size: 48, weight: .bold, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .keyboardType(.decimalPad)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                    .focused($isFieldFocused)
                    .accessibilityIdentifier("test_input_\(chemical.rawValue)")
                    .accessibilityLabel("\(chemical.displayName) value")

                if !chemical.unit.isEmpty {
                    Text(chemical.unit)
                        .font(Theme.Typography.title3)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
            .frame(maxWidth: .infinity)

            // Preset capsule buttons
            HStack(spacing: Theme.Spacing.sm) {
                ForEach(presets, id: \.self) { preset in
                    Button {
                        HapticManager.impact(.light)
                        value = preset
                    } label: {
                        Text(preset)
                            .font(Theme.Typography.headline)
                            .foregroundStyle(
                                value == preset
                                    ? Theme.Colors.selectedChipText
                                    : Theme.Colors.poolTeal
                            )
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.vertical, Theme.Spacing.sm)
                            .background(
                                value == preset
                                    ? AnyShapeStyle(Theme.Colors.ctaGradient)
                                    : AnyShapeStyle(Theme.Colors.poolTeal.opacity(0.1))
                            )
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(
                                        value == preset
                                            ? Color.clear
                                            : Theme.Colors.poolTeal.opacity(0.25),
                                        lineWidth: 0.5
                                    )
                            )
                    }
                    .accessibilityLabel("\(preset) \(chemical.unit)")
                    .accessibilityHint("Sets \(chemical.displayName) to \(preset)")
                }
            }

            Spacer()

            // Skip button
            Button {
                HapticManager.impact(.light)
                onSkip()
            } label: {
                Text("Skip")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
            .accessibilityIdentifier("test_skip_\(chemical.rawValue)")
            .accessibilityLabel("Skip \(chemical.displayName)")

            // Next button
            GradientButtonView(title: "Next") {
                HapticManager.impact(.medium)
                isFieldFocused = false
                onNext()
            }
            .accessibilityIdentifier("test_next_\(chemical.rawValue)")
            .padding(.bottom, Theme.Spacing.md)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .background(Theme.Colors.adaptiveBackground(colorScheme))
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    isFieldFocused = false
                }
            }
        }
    }
}

/// Clarity input card with selectable option buttons instead of numeric input.
struct ClarityInputCard: View {
    let onSelect: (WaterClarity) -> Void
    @State private var selected: WaterClarity?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()

            // Icon
            Image(systemName: "eye.fill")
                .font(.system(size: 36))
                .foregroundStyle(Theme.Colors.poolTeal)
                .accessibilityHidden(true)

            // Title
            Text("Water Clarity")
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                .accessibilityAddTraits(.isHeader)

            // Prompt
            Text("How does your water look?")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            // Clarity option buttons
            VStack(spacing: Theme.Spacing.sm) {
                ForEach(WaterClarity.allCases, id: \.self) { clarity in
                    Button {
                        HapticManager.impact(.light)
                        selected = clarity
                    } label: {
                        HStack(spacing: Theme.Spacing.sm) {
                            Image(systemName: iconFor(clarity))
                                .font(.title3)
                                .foregroundStyle(colorFor(clarity))
                                .frame(width: 28)

                            Text(clarity.label)
                                .font(Theme.Typography.headline)
                                .foregroundStyle(
                                    selected == clarity
                                        ? .white
                                        : Theme.Colors.adaptiveTextPrimary(colorScheme)
                                )

                            Spacer()

                            if selected == clarity {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, Theme.Spacing.md)
                        .background(
                            selected == clarity
                                ? AnyShapeStyle(Theme.Colors.ctaGradient)
                                : AnyShapeStyle(Theme.Colors.adaptiveCard(colorScheme))
                        )
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
                                .strokeBorder(
                                    selected == clarity
                                        ? Color.clear
                                        : Theme.Colors.cardStroke(colorScheme),
                                    lineWidth: 0.8
                                )
                        )
                        .themed(shadow: Theme.Shadows.sm)
                    }
                    .accessibilityIdentifier("test_clarity_\(clarity.rawValue)")
                    .accessibilityLabel(clarity.label)
                    .accessibilityAddTraits(selected == clarity ? [.isSelected] : [])
                }
            }

            Spacer()

            // Next button
            GradientButtonView(title: "Next") {
                HapticManager.impact(.medium)
                if let clarity = selected {
                    onSelect(clarity)
                }
            }
            .opacity(selected == nil ? 0.5 : 1.0)
            .disabled(selected == nil)
            .accessibilityIdentifier("test_next_clarity")
            .padding(.bottom, Theme.Spacing.md)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .background(Theme.Colors.adaptiveBackground(colorScheme))
    }

    private func iconFor(_ clarity: WaterClarity) -> String {
        switch clarity {
        case .clear: "sparkles"
        case .hazy: "cloud.fog.fill"
        case .cloudy: "cloud.fill"
        case .green: "leaf.fill"
        }
    }

    private func colorFor(_ clarity: WaterClarity) -> Color {
        switch clarity {
        case .clear: Theme.Colors.success
        case .hazy: Theme.Colors.warning
        case .cloudy: Theme.Colors.warning
        case .green: Theme.Colors.error
        }
    }
}
