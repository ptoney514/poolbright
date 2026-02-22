import SwiftUI
import SwiftData

struct PoolProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var appState: AppState
    @State private var viewModel = PoolProfileViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    if viewModel.isEditing {
                        editForm
                    } else {
                        profileDisplay
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.adaptiveBackground(colorScheme).ignoresSafeArea())
            .navigationTitle("Pool Profile")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if viewModel.isEditing {
                        Button("Save") {
                            Task {
                                await viewModel.saveEdits()
                            }
                        }
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.poolTeal)
                    } else {
                        Button("Edit") {
                            viewModel.startEditing()
                        }
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.poolTeal)
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.isEditing {
                        Button("Cancel") {
                            viewModel.cancelEditing()
                        }
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                    }
                }
            }
            .onChange(of: appState.currentPool) { _, newPool in
                viewModel.pool = newPool
            }
            .onAppear {
                viewModel.pool = appState.currentPool
            }
            .alert("Delete Pool?", isPresented: $viewModel.showingDeleteConfirmation) {
                Button("Delete", role: .destructive) {
                    viewModel.deletePool(from: modelContext, appState: appState)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete your pool and all its test history. This cannot be undone.")
            }
        }
    }

    // MARK: - Profile Display

    private var profileDisplay: some View {
            VStack(spacing: Theme.Spacing.lg) {
            // Pool header
            VStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "water.waves")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.Colors.ctaGradient)

                Text(viewModel.pool?.name ?? "My Pool")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                Text(viewModel.pool?.volumeFormatted ?? "--")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
            .padding(.top, Theme.Spacing.md)

            // Details card
            VStack(spacing: 0) {
                detailRow(label: "Pool Type", value: viewModel.poolTypeLabel, icon: "house.fill")
                Divider().padding(.leading, 52)
                detailRow(label: "Surface", value: viewModel.pool?.surface.label ?? "--", icon: viewModel.pool?.surface.icon ?? "square.fill")
                Divider().padding(.leading, 52)
                detailRow(label: "Sanitizer", value: viewModel.pool?.sanitizer.label ?? "--", icon: viewModel.pool?.sanitizer.icon ?? "drop.fill")
                Divider().padding(.leading, 52)
                detailRow(label: "Location", value: locationDisplayText, icon: "location.fill")
                Divider().padding(.leading, 52)
                detailRow(label: "Tests Recorded", value: "\(viewModel.readingCount)", icon: "testtube.2")
                Divider().padding(.leading, 52)
                detailRow(label: "Created", value: viewModel.createdDateFormatted, icon: "calendar")
            }
            .padding(.vertical, Theme.Spacing.xs)
            .adaptiveCardStyle(colorScheme)

            // Danger zone
            VStack(spacing: Theme.Spacing.sm) {
                Text("Danger Zone")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.error)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    viewModel.showingDeleteConfirmation = true
                } label: {
                    HStack {
                        Image(systemName: "trash.fill")
                        Text("Delete Pool")
                    }
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.error)
                    .frame(maxWidth: .infinity)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.error.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                }
            }
            .padding(Theme.Spacing.md)
            .adaptiveCardStyle(colorScheme)

            if let message = viewModel.saveMessage {
                Text(message)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.warning)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var locationDisplayText: String {
        guard let pool = viewModel.pool else { return "--" }
        if pool.locationCity.isEmpty && pool.locationState.isEmpty {
            return pool.locationZip.isEmpty ? "--" : pool.locationZip
        }
        var parts: [String] = []
        if !pool.locationCity.isEmpty { parts.append(pool.locationCity) }
        if !pool.locationState.isEmpty { parts.append(pool.locationState) }
        if !pool.locationZip.isEmpty { parts.append(pool.locationZip) }
        return parts.joined(separator: ", ")
    }

    private func detailRow(label: String, value: String, icon: String) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(Theme.Colors.poolTeal)
                .frame(width: 28, height: 28)

            Text(label)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

            Spacer()

            Text(value)
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
    }

    // MARK: - Edit Form

    private var editForm: some View {
        VStack(spacing: Theme.Spacing.lg) {
            // Name
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Pool Name")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                TextField("Pool name", text: $viewModel.editName)
                    .font(Theme.Typography.body)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.adaptiveCard(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                    .themed(shadow: Theme.Shadows.sm)
            }

            // Volume
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Volume (gallons)")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                TextField("Volume", text: $viewModel.editVolumeText)
                    .font(Theme.Typography.body)
                    .keyboardType(.numberPad)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.adaptiveCard(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                    .themed(shadow: Theme.Shadows.sm)
            }

            // Pool Type
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Pool Type")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                Picker("Pool Type", selection: $viewModel.editPoolType) {
                    Text("In-Ground").tag("inground")
                    Text("Above-Ground").tag("aboveground")
                    Text("Hot Tub / Spa").tag("spa")
                }
                .pickerStyle(.segmented)
            }

            // Surface Type
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Surface Type")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                Picker("Surface Type", selection: $viewModel.editSurfaceType) {
                    ForEach(SurfaceType.allCases, id: \.self) { surface in
                        Text(surface.label).tag(surface)
                    }
                }
                .pickerStyle(.segmented)
            }

            // Sanitizer Type
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Sanitizer Type")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                Picker("Sanitizer Type", selection: $viewModel.editSanitizerType) {
                    ForEach(SanitizerType.allCases, id: \.self) { sanitizer in
                        Text(sanitizer.label).tag(sanitizer)
                    }
                }
                .pickerStyle(.segmented)
            }

            // Location
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Location")
                    .font(Theme.Typography.footnote)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                TextField("Zip Code", text: $viewModel.editLocationZip)
                    .font(Theme.Typography.body)
                    .keyboardType(.numberPad)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.adaptiveCard(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                    .themed(shadow: Theme.Shadows.sm)

                HStack(spacing: Theme.Spacing.md) {
                    TextField("City", text: $viewModel.editLocationCity)
                        .font(Theme.Typography.body)
                        .padding(Theme.Spacing.md)
                        .background(Theme.Colors.adaptiveCard(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                        .themed(shadow: Theme.Shadows.sm)

                    TextField("ST", text: $viewModel.editLocationState)
                        .font(Theme.Typography.body)
                        .textInputAutocapitalization(.characters)
                        .padding(Theme.Spacing.md)
                        .background(Theme.Colors.adaptiveCard(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
                        .themed(shadow: Theme.Shadows.sm)
                        .frame(width: 80)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.top, Theme.Spacing.md)
    }
}
