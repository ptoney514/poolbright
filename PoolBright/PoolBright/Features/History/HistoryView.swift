import SwiftUI
import SwiftData

/// Displays a searchable, filterable list of past readings.
struct HistoryView: View {
    @Bindable var vm: HistoryViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedMetric: ChartMetric = .fc

    var body: some View {
        VStack(spacing: 0) {
            // Filter chips
            filterBar

            if vm.readings.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: Theme.Spacing.lg) {
                        // Trend chart with metric picker
                        TrendChartView(readings: vm.readings, metric: selectedMetric)

                        // Metric picker
                        metricPicker

                        // Card-based reading rows
                        readingsCards
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.bottom, Theme.Spacing.xxl)
                }
            }
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme))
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
                        isSelected: vm.selectedFilter == filter,
                        colorScheme: colorScheme
                    ) {
                        withAnimation(Theme.Animations.snappy) {
                            vm.selectedFilter = filter
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
        }
    }

    // MARK: - Metric Picker

    private var metricPicker: some View {
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(ChartMetric.allCases) { metric in
                Button {
                    withAnimation(Theme.Animations.snappy) {
                        selectedMetric = metric
                    }
                } label: {
                    Text(metric.rawValue.uppercased())
                        .font(Theme.Typography.caption)
                        .fontWeight(selectedMetric == metric ? .bold : .medium)
                        .foregroundStyle(selectedMetric == metric ? .white : Theme.Colors.adaptiveTextSecondary(colorScheme))
                        .padding(.horizontal, Theme.Spacing.sm)
                        .padding(.vertical, Theme.Spacing.xs)
                        .background(
                            selectedMetric == metric
                                ? AnyShapeStyle(Theme.Colors.ctaGradient)
                                : AnyShapeStyle(Theme.Colors.adaptiveCard(colorScheme))
                        )
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.sm, style: .continuous))
                }
            }
        }
    }

    // MARK: - Card-Based Readings

    private var readingsCards: some View {
        VStack(spacing: Theme.Spacing.sm) {
            ForEach(vm.groupedByDay, id: \.0) { day, readings in
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text(day)
                        .font(Theme.Typography.footnote)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                        .padding(.top, Theme.Spacing.xs)

                    ForEach(readings) { reading in
                        NavigationLink {
                            ReadingDetailView(reading: reading)
                        } label: {
                            ReadingCardRow(reading: reading, colorScheme: colorScheme)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Text("No readings yet")
                .font(Theme.Typography.title3)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
            Text("Run your first test to see results here.")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Reading Card Row (with status color strip)

private struct ReadingCardRow: View {
    let reading: Reading
    let colorScheme: ColorScheme

    private var status: PoolStatus {
        reading.dosageOutput?.status ?? .good
    }

    var body: some View {
        HStack(spacing: 0) {
            // Left-edge status color strip
            RoundedRectangle(cornerRadius: 1.5)
                .fill(status.color)
                .frame(width: 3)
                .padding(.vertical, Theme.Spacing.xs)

            HStack(spacing: Theme.Spacing.sm) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                    Text(reading.dosageOutput?.summary ?? "Reading recorded")
                        .font(Theme.Typography.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
                        .lineLimit(1)

                    HStack(spacing: Theme.Spacing.md) {
                        if let fc = reading.fc {
                            miniValue("FC", fc.chemValue)
                        }
                        if let ph = reading.ph {
                            miniValue("pH", ph.chemValue)
                        }
                        if let ta = reading.ta {
                            miniValue("TA", ta.chemValue)
                        }
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: Theme.Spacing.xxxs) {
                    Text(reading.createdAt.formatted(date: .omitted, time: .shortened))
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))

                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
            .padding(.leading, Theme.Spacing.sm)
            .padding(.trailing, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
        }
        .background(Theme.Colors.adaptiveCard(colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radii.md, style: .continuous))
        .themed(shadow: Theme.Shadows.sm)
    }

    private func miniValue(_ label: String, _ value: String) -> some View {
        HStack(spacing: Theme.Spacing.xxxs) {
            Text(label)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Text(value)
                .font(Theme.Typography.monoCaption)
                .foregroundStyle(Theme.Colors.poolTeal)
        }
    }
}

// MARK: - Filter Chip

private struct FilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let colorScheme: ColorScheme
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
            .background(isSelected ? Theme.Colors.poolTeal : Theme.Colors.adaptiveCard(colorScheme))
            .foregroundStyle(isSelected ? .white : Theme.Colors.adaptiveTextPrimary(colorScheme))
            .clipShape(Capsule())
            .themed(shadow: Theme.Shadows.sm)
        }
    }
}
