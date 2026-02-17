import SwiftUI
import SwiftData

/// Guided test chat -- collects readings via a finite-state-machine conversation.
struct TestChatView: View {
    @Bindable var vm: TestChatViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Chat messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: Theme.Spacing.sm) {
                        ForEach(vm.messages) { message in
                            ChatBubbleView(message: message)
                                .id(message.id)
                        }

                        if vm.chatState == .generating {
                            TypingIndicator()
                                .id("typing")
                        }
                    }
                    .padding(.vertical, Theme.Spacing.md)
                }
                .onChange(of: vm.messages.count) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        if vm.chatState == .generating {
                            proxy.scrollTo("typing", anchor: .bottom)
                        } else if let last = vm.messages.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()

            // Input bar
            inputBar
        }
        .background(Theme.Colors.background)
        .navigationTitle("Test My Pool")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if vm.messages.isEmpty {
                vm.startTest()
            }
        }
    }

    // MARK: - Input Bar

    @ViewBuilder
    private var inputBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            TextField("Type your answer...", text: $vm.inputText)
                .font(Theme.Typography.body)
                .textFieldStyle(.plain)
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.sm)
                .background(Theme.Colors.card)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.pill))
                .themed(shadow: Theme.Shadows.sm)
                .disabled(vm.isInputDisabled)
                .onSubmit { vm.send() }

            Button {
                vm.send()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(
                        vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty || vm.isInputDisabled
                            ? Theme.Colors.textSecondary
                            : Theme.Colors.poolTeal
                    )
            }
            .disabled(vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty || vm.isInputDisabled)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
        .background(Theme.Colors.card)
    }
}

// MARK: - Typing Indicator

private struct TypingIndicator: View {
    @State private var phase = 0.0

    var body: some View {
        HStack(spacing: Theme.Spacing.xxs) {
            Image(systemName: "drop.circle.fill")
                .font(.title3)
                .foregroundStyle(Theme.Colors.poolTeal)

            HStack(spacing: Theme.Spacing.xxs) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Theme.Colors.poolTeal)
                        .frame(width: 8, height: 8)
                        .scaleEffect(phase == Double(index) ? 1.3 : 0.7)
                        .opacity(phase == Double(index) ? 1.0 : 0.4)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(Theme.Colors.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg))
            .themed(shadow: Theme.Shadows.sm)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: false)) {
                    phase = 3
                }
            }

            Spacer(minLength: Theme.Spacing.xxxl)
        }
        .padding(.horizontal, Theme.Spacing.md)
    }
}
