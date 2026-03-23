import SwiftUI
import SwiftData
import UIKit

/// Guided test chat -- collects readings via a finite-state-machine conversation.
struct TestChatView: View {
    @Bindable var vm: TestChatViewModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isInputFocused: Bool
    @State private var keyboardHeight: CGFloat = 0
    @State private var showingPaywall = false
    @State private var showingAuthSheet = false
    @State private var entitlementManager = EntitlementManager.shared

    private let bottomAnchorID = "chat-bottom-anchor"
    private let tabBarClearance: CGFloat = 64

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: Theme.Spacing.sm) {
                    if vm.hasActiveMission {
                        if entitlementManager.hasAccess(to: .missionCoach) {
                            MissionCommandCard(vm: vm) {
                                showingAuthSheet = true
                            }
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.top, Theme.Spacing.xs)
                        } else {
                            PremiumFeatureLockCard(
                                title: "Mission Coach is Pro",
                                subtitle: "Use guided SLAM checkpoint commands and mission automation with PoolBright Pro.",
                                buttonTitle: "Unlock Mission Coach",
                                icon: "scope"
                            ) {
                                showingPaywall = true
                            }
                            .padding(.horizontal, Theme.Spacing.md)
                            .padding(.top, Theme.Spacing.xs)
                        }
                    }

                    ForEach(vm.messages) { message in
                        ChatBubbleView(message: message)
                            .id(message.id)
                    }

                    if vm.chatState == .generating {
                        TypingIndicator()
                            .id("typing")
                            .accessibilityHidden(true)
                    }

                    Color.clear
                        .frame(height: 1)
                        .id(bottomAnchorID)
                }
                .padding(.vertical, Theme.Spacing.md)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                composer
                    .padding(.bottom, keyboardHeight > 0 ? 0 : tabBarClearance)
                    .background(.ultraThinMaterial)
            }
            .sheet(isPresented: $showingPaywall) {
                PremiumPaywallView(context: .mission)
            }
            .sheet(isPresented: $showingAuthSheet) {
                SignInView(allowsGuestContinue: false)
            }
            .onChange(of: vm.messages.count) {
                scrollToBottom(proxy)
            }
            .onChange(of: vm.chatState) {
                if vm.isInputDisabled {
                    isInputFocused = false
                }
                scrollToBottom(proxy)
            }
            .onChange(of: isInputFocused) {
                if isInputFocused {
                    scrollToBottom(proxy)
                }
            }
            .onChange(of: AuthManager.shared.isAuthenticated) { _, isAuthenticated in
                if isAuthenticated {
                    showingAuthSheet = false
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
                keyboardHeight = keyboardHeight(from: notification)
                if keyboardHeight > 0 {
                    scrollToBottom(proxy)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardHeight = 0
            }
            .background(Theme.Colors.adaptiveBackground(colorScheme))
            .navigationTitle("Test My Pool")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isInputFocused = false
                    }
                }
            }
            .onAppear {
                if vm.messages.isEmpty {
                    vm.startTest()
                }
            }
        }
    }

    // MARK: - Composer

    private var composer: some View {
        VStack(spacing: 0) {
            if !vm.chatState.quickReplies.isEmpty && !vm.isInputDisabled {
                quickReplyChips
            }
            inputBar
        }
    }

    private var quickReplyChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(vm.chatState.quickReplies, id: \.self) { reply in
                    Button {
                        HapticManager.impact(.light)
                        vm.inputText = reply
                        isInputFocused = false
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
                    .accessibilityHint("Sends \(reply).")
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
                    .focused($isInputFocused)
                    .disabled(vm.isInputDisabled)
                    .onSubmit {
                        isInputFocused = false
                        vm.send()
                    }
                    .accessibilityIdentifier("chat_input")
                    .accessibilityLabel("Test response")
                    .accessibilityHint("Type your water reading or response.")

                Button {
                    HapticManager.impact(.medium)
                    isInputFocused = false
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
                .accessibilityIdentifier("chat_send_button")
                .accessibilityLabel("Send message")
                .accessibilityHint("Submits your test response.")
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) {
            proxy.scrollTo(bottomAnchorID, anchor: .bottom)
        }
    }

    private func keyboardHeight(from notification: Notification) -> CGFloat {
        guard
            let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
        else {
            return 0
        }
        let screenMaxY = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?
            .screen
            .bounds
            .maxY ?? keyboardFrame.maxY
        let overlap = screenMaxY - keyboardFrame.minY
        return max(0, overlap)
    }

    private var canSend: Bool {
        !vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty && !vm.isInputDisabled
    }
}

// MARK: - Typing Indicator (Animated Dots)

private struct TypingIndicator: View {
    @State private var activeDot = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
                guard !reduceMotion else { return }
                activeDot = (activeDot + 1) % 3
            }
        }
}

// MARK: - Mission Command Card

private struct MissionCommandCard: View {
    @Bindable var vm: TestChatViewModel
    let onRequireAuth: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                    Text("Treatment Mission")
                        .font(Theme.Typography.caption)
                        .fontWeight(.semibold)
                        .textCase(.uppercase)
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.76))

                    Text(vm.missionHeaderText)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(.white)
                }

                Spacer()

                Text(vm.missionPhaseLabel)
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Theme.Spacing.xs)
                    .padding(.vertical, Theme.Spacing.xxxs)
                    .background(.white.opacity(0.2), in: Capsule())
            }

            ProgressView(value: vm.missionProgress)
                .tint(.white)
                .scaleEffect(y: 1.25)

            Text(vm.missionCoachText)
                .font(Theme.Typography.footnote)
                .foregroundStyle(.white.opacity(0.9))

            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: "clock")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.86))
                Text("Next checkpoint: \(vm.missionNextCheckText)")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(.white.opacity(0.86))
            }

            if !vm.missionEvents.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    ForEach(vm.missionEvents.prefix(3), id: \.id) { event in
                        HStack(alignment: .top, spacing: Theme.Spacing.xs) {
                            Image(systemName: icon(for: event.kind))
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.85))
                                .frame(width: 14)
                            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                                Text(event.title)
                                    .font(Theme.Typography.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white.opacity(0.92))
                                Text(event.createdAt.relativeDescription)
                                    .font(Theme.Typography.caption)
                                    .foregroundStyle(.white.opacity(0.72))
                            }
                        }
                    }
                }
                .padding(.top, Theme.Spacing.xxxs)
            }

            HStack(spacing: Theme.Spacing.xs) {
                missionActionButton(
                    title: "Log Dose",
                    systemImage: "drop.fill",
                    background: .white.opacity(0.18)
                ) {
                    vm.logMissionChemicalAdded()
                }

                missionActionButton(
                    title: "Retest Now",
                    systemImage: "testtube.2",
                    foreground: Theme.Colors.poolTeal
                ) {
                    vm.launchRetestFlowFromMission()
                }

                missionActionButton(
                    title: "Complete",
                    systemImage: "checkmark.seal.fill",
                    background: Theme.Colors.success.opacity(0.3)
                ) {
                    vm.completeMissionFromTest()
                }
            }

            if let shareURL = vm.readOnlyMissionShareURL {
                Divider()
                    .overlay(.white.opacity(0.28))

                HStack(spacing: Theme.Spacing.xs) {
                    if AuthManager.shared.isAuthenticated {
                        ShareLink(item: shareURL) {
                            Label("Share Status", systemImage: "square.and.arrow.up")
                                .font(Theme.Typography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(Theme.Colors.poolTeal)
                                .padding(.horizontal, Theme.Spacing.sm)
                                .padding(.vertical, Theme.Spacing.xs)
                                .frame(maxWidth: .infinity)
                                .background(.white, in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    } else {
                        missionActionButton(
                            title: "Sign In to Share",
                            systemImage: "person.badge.key.fill",
                            foreground: Theme.Colors.poolTeal
                        ) {
                            onRequireAuth()
                        }
                    }

                    missionActionButton(
                        title: "Preview Web",
                        systemImage: "safari.fill",
                        background: .white.opacity(0.2)
                    ) {
                        openURL(shareURL)
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            LinearGradient(
                colors: [Theme.Colors.blueDepth.opacity(0.96), Theme.Colors.azure.opacity(0.95)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radii.xl, style: .continuous)
                .stroke(Theme.Colors.glassStroke.opacity(0.82), lineWidth: 0.8)
        )
        .shadow(color: Theme.Colors.midnight.opacity(colorScheme == .dark ? 0.5 : 0.28), radius: 12, x: 0, y: 6)
    }

    private func missionActionButton(
        title: String,
        systemImage: String,
        background: Color = .white,
        foreground: Color = .white,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            HapticManager.impact(.light)
            action()
        } label: {
            HStack(spacing: Theme.Spacing.xxxs) {
                Image(systemName: systemImage)
                    .font(.caption)
                Text(title)
                    .font(Theme.Typography.caption)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .frame(maxWidth: .infinity)
            .background(
                background,
                in: RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private func icon(for kind: MissionEventKind) -> String {
        switch kind {
        case .missionStarted: "flag.fill"
        case .testLogged: "testtube.2"
        case .chemicalAdded: "drop.fill"
        case .note: "note.text"
        case .phaseAdvanced: "arrow.triangle.2.circlepath"
        case .missionCompleted: "checkmark.seal.fill"
        }
    }
}
