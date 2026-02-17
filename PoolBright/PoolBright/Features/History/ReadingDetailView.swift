import SwiftUI

/// Full detail view for a single past reading.
struct ReadingDetailView: View {
    let reading: Reading
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                // Header
                headerSection

                // Readings grid
                readingsGrid

                // Dosage output card
                if let output = reading.dosageOutput {
                    RecommendationCardView(output: output)
                }

                // Feedback
                feedbackSection

                // Metadata
                metadataSection
            }
            .padding(Theme.Spacing.md)
        }
        .background(Theme.Colors.adaptiveBackground(colorScheme))
        .navigationTitle("Reading Details")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                Text(reading.dateFormatted)
                    .font(Theme.Typography.title3)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                if let status = reading.dosageOutput?.status {
                    StatusBadgeView(status: status)
                }
            }

            Spacer()

            if let clarity = reading.waterClarity {
                VStack(spacing: Theme.Spacing.xxxs) {
                    Text(clarity.emoji)
                        .font(.title)
                    Text(clarity.label)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
        }
        .padding(Theme.Spacing.md)
        .adaptiveCardStyle(colorScheme)
    }

    // MARK: - Readings Grid

    private var readingsGrid: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: Theme.Spacing.sm) {
            if let fc = reading.fc {
                ReadingCell(label: "Free Chlorine", value: fc.chemValue, unit: "ppm", colorScheme: colorScheme)
            }
            if let ph = reading.ph {
                ReadingCell(label: "pH", value: ph.chemValue, unit: "", colorScheme: colorScheme)
            }
            if let ta = reading.ta {
                ReadingCell(label: "Alkalinity", value: ta.chemValue, unit: "ppm", colorScheme: colorScheme)
            }
            if let cya = reading.cya {
                ReadingCell(label: "CYA", value: cya.chemValue, unit: "ppm", colorScheme: colorScheme)
            }
            if let ch = reading.ch {
                ReadingCell(label: "Calcium", value: ch.chemValue, unit: "ppm", colorScheme: colorScheme)
            }
            if let salt = reading.salt {
                ReadingCell(label: "Salt", value: salt.chemValue, unit: "ppm", colorScheme: colorScheme)
            }
        }
    }

    // MARK: - Feedback

    @ViewBuilder
    private var feedbackSection: some View {
        if reading.userRating != nil || reading.userFeedback != nil {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("Your Feedback")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))

                if let rating = reading.userRating {
                    HStack(spacing: Theme.Spacing.xxxs) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .foregroundStyle(star <= rating ? Theme.Colors.warning : Theme.Colors.adaptiveTextSecondary(colorScheme))
                        }
                    }
                }

                if let feedback = reading.userFeedback {
                    Text(feedback)
                        .font(Theme.Typography.subheadline)
                        .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
                }
            }
            .padding(Theme.Spacing.md)
            .adaptiveCardStyle(colorScheme)
        }
    }

    // MARK: - Metadata

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
            Text("Engine v\(reading.engineVersion)")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Theme.Spacing.sm)
    }
}

// MARK: - Reading Cell

private struct ReadingCell: View {
    let label: String
    let value: String
    let unit: String
    let colorScheme: ColorScheme

    var body: some View {
        VStack(spacing: Theme.Spacing.xxs) {
            Text(label)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            Text(value)
                .font(Theme.Typography.monoMedium)
                .foregroundStyle(Theme.Colors.adaptiveTextPrimary(colorScheme))
            if !unit.isEmpty {
                Text(unit)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.adaptiveTextSecondary(colorScheme))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(Theme.Spacing.sm)
        .adaptiveCardStyle(colorScheme)
    }
}
