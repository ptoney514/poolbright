import SwiftUI
import SwiftData

/// Displays a searchable, filterable list of past readings.
struct HistoryView: View {
    @Bindable var vm: HistoryViewModel
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        VStack(spacing: 0) {
            // Filter chips
            filterBar

            if vm.readings.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: Theme.Spacing.md) {
                        // Trend chart
                        TrendChartView(readings: vm.readings, metric: .fc)
                        TrendChartView(readings: vm.readings, metric: .ph)
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                }
                .frame(maxHeight: 320)

                readingsList
            }
        }
        .background(Theme.Colors.background)
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $vm.searchText, prompt: "Search readings")
        .onChange(of: vm.searchText) { vm.refresh() }
        .onChange(of: vm.selectedFilter) { vm.refresh() }
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(HistoryFilter.allCases, id: \.self) { filter in
                    FilterChip(
                        title: filter.rawValue,
                        icon: filter.icon,
                        isSelected: vm.selectedFilter == filter
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            vm.selectedFilter = filter
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
        }
    }

    // MARK: - Readings List

    private var readingsList: some View {
        List {
            ForEach(vm.groupedByDay, id: \.0) { day, readings in
                Section {
                    ForEach(readings) { reading in
                        NavigationLink {
                            ReadingDetailView(reading: reading)
                        } label: {
                            ReadingRow(reading: reading)
                        }
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            vm.deleteReading(readings[index], context: modelContext)
                        }
                    }
                } header: {
                    Text(day)
                        .font(Theme.Typography.footnote)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            }
        }
        .listStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.textSecondary)
            Text("No readings yet")
                .font(Theme.Typography.title3)
                .foregroundStyle(Theme.Colors.textPrimary)
            Text("Run your first test to see results here.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Reading Row

private struct ReadingRow: View {
    let reading: Reading

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            // Status indicator
            if let status = reading.dosageOutput?.status {
                Image(systemName: status.icon)
                    .foregroundStyle(status.color)
                    .font(.title3)
            } else {
                Image(systemName: "questionmark.circle")
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .font(.title3)
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.xxxs) {
                Text(reading.dosageOutput?.summary ?? "Reading recorded")
                    .font(Theme.Typography.subheadline)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)

                HStack(spacing: Theme.Spacing.sm) {
                    if let fc = reading.fc {
                        ChemicalValueCell(label: "FC", value: fc.chemValue, unit: "ppm")
                    }
                    if let ph = reading.ph {
                        ChemicalValueCell(label: "pH", value: ph.chemValue, unit: "")
                    }
                    if let ta = reading.ta {
                        ChemicalValueCell(label: "TA", value: ta.chemValue, unit: "ppm")
                    }
                }
            }

            Spacer()

            Text(reading.createdAt.timeAgoShort)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .padding(.vertical, Theme.Spacing.xxs)
    }
}

// MARK: - Filter Chip

private struct FilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.xxs) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(Theme.Typography.footnote)
            }
            .padding(.horizontal, Theme.Spacing.sm)
            .padding(.vertical, Theme.Spacing.xs)
            .background(isSelected ? Theme.Colors.poolTeal : Theme.Colors.card)
            .foregroundStyle(isSelected ? .white : Theme.Colors.textPrimary)
            .clipShape(Capsule())
            .themed(shadow: isSelected ? Theme.Shadows.sm : Theme.Shadows.sm)
        }
    }
}
