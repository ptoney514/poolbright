import SwiftUI
import SwiftData

/// Guided test chat -- collects readings via a finite-state-machine conversation.
struct TestChatView: View {
    @Bindable var vm: TestChatViewModel
    @Environment(\.colorScheme) private var colorScheme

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

            // Quick-reply chips
            if !vm.chatState.quickReplies.isEmpty && !vm.isInputDisabled {
                quickReplyChips
            }

            // Glassmorphism input bar
            inputBar
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme))
        .navigationTitle("Test My Pool")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if vm.messages.isEmpty {
                vm.startTest()
            }
        }
    }

    // MARK: - Quick Reply Chips

    private var quickReplyChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(vm.chatState.quickReplies, id: \.self) { reply in
                    Button {
                        HapticManager.impact(.light)
                        vm.inputText = reply
                        vm.send()
                    } label: {
                        Text(reply)
                            .font(Theme.Typography.footnote)
                            .fontWeight(.medium)
                            .foregroundStyle(Theme.Colors.poolTeal)
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.vertical, Theme.Spacing.xs)
                            .background(
                                Theme.Colors.poolTeal.opacity(0.1),
                                in: RoundedRectangle(cornerRadius: Theme.Radii.pill, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: Theme.Radii.pill, style: .continuous)
                                    .strokeBorder(Theme.Colors.poolTeal.opacity(0.25), lineWidth: 0.5)
                            )
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.xs)
        }
    }

    // MARK: - Input Bar (Glassmorphism)

    private var inputBar: some View {
        VStack(spacing: 0) {
            Divider().opacity(0.3)

            HStack(spacing: Theme.Spacing.sm) {
                TextField("Type your answer...", text: $vm.inputText)
                    .font(Theme.Typography.body)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.Colors.adaptiveCard(colorScheme).opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.pill, style: .continuous))
                    .disabled(vm.isInputDisabled)
                    .onSubmit { vm.send() }

                Button {
                    HapticManager.impact(.medium)
                    vm.send()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(
                            canSend
                                ? Theme.Colors.poolTeal
                                : Theme.Colors.adaptiveTextSecondary(colorScheme)
                        )
                }
                .disabled(!canSend)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(.ultraThinMaterial)
        }
    }

    private var canSend: Bool {
        !vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty && !vm.isInputDisabled
    }
}

// MARK: - Typing Indicator (Animated Dots)

private struct TypingIndicator: View {
    @State private var activeDot = 0
    private let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.xs) {
            Image(systemName: "drop.circle.fill")
                .font(.title3)
                .foregroundStyle(Theme.Colors.poolTeal)

            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Theme.Colors.poolTeal)
                        .frame(width: 8, height: 8)
                        .scaleEffect(activeDot == index ? 1.3 : 0.7)
                        .opacity(activeDot == index ? 1.0 : 0.4)
                        .animation(Theme.Animations.snappy, value: activeDot)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radii.lg, style: .continuous)
                    .stroke(.white.opacity(0.2), lineWidth: 0.5)
            )

            Spacer(minLength: Theme.Spacing.xxxl)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .onReceive(timer) { _ in
            activeDot = (activeDot + 1) % 3
        }
    }
}
