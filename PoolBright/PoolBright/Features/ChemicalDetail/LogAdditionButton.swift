import SwiftUI

/// Full-width button for logging a chemical addition.
/// Transitions from blue "Log This Addition" to green "Logged" with checkmark.
struct LogAdditionButton: View {
    let hasLogged: Bool
    let isEnabled: Bool
    let onLog: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button {
            guard !hasLogged, isEnabled else { return }
            onLog()
        } label: {
            HStack(spacing: Theme.Spacing.xs) {
                if hasLogged {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                }

                Text(hasLogged ? "Logged" : "Log This Addition")
                    .font(.system(size: 15, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(backgroundColor)
            .foregroundStyle(foregroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(hasLogged || !isEnabled)
        .animation(.easeInOut(duration: 0.25), value: hasLogged)
    }

    // MARK: - Computed

    private var backgroundColor: Color {
        if hasLogged {
            return Theme.V7.green
        }
        if !isEnabled {
            return Theme.V7.blue.opacity(0.3)
        }
        return Theme.V7.blue
    }

    private var foregroundColor: Color {
        if !isEnabled && !hasLogged {
            return Theme.V7.textTertiary(colorScheme)
        }
        return .white
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        VStack(spacing: 16) {
            LogAdditionButton(
                hasLogged: false,
                isEnabled: true,
                onLog: {}
            )

            LogAdditionButton(
                hasLogged: true,
                isEnabled: true,
                onLog: {}
            )

            LogAdditionButton(
                hasLogged: false,
                isEnabled: false,
                onLog: {}
            )
        }
        .padding()
    }
}
