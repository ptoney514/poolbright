import SwiftUI

/// Interleaved treatment log showing chemical additions and readings
/// sorted by date descending. Additions show a drop icon with green accent,
/// readings show a chart icon with blue accent.
struct TreatmentLogView: View {
    let chemicalLogs: [ChemicalLog]
    let readings: [(date: Date, value: Double)]
    let chemicalType: ChemicalType
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Treatment Log")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.V7.textPrimary(colorScheme))

            if entries.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: Theme.Spacing.xs) {
                    ForEach(entries) { entry in
                        switch entry.kind {
                        case .addition(let log):
                            additionRow(log)
                        case .reading(let value):
                            readingRow(date: entry.date, value: value)
                        }
                    }
                }
            }
        }
        .v7Card()
    }

    // MARK: - Addition Row

    @ViewBuilder
    private func additionRow(_ log: ChemicalLog) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            // Icon
            Image(systemName: "drop.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.V7.green)
                .frame(width: 28, height: 28)
                .background(Theme.V7.green.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(log.productName ?? log.chemicalName)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.V7.textPrimary(colorScheme))

                HStack(spacing: 6) {
                    Text(log.amountFormatted)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(Theme.V7.textSecondary(colorScheme))

                    if let note = log.resultNote, !note.isEmpty {
                        Text("\u{2022} \(note)")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(Theme.V7.textTertiary(colorScheme))
                    }
                }
            }

            Spacer()

            Text(log.createdAt.formatted(.dateTime.month(.abbreviated).day()))
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
        }
        .padding(.vertical, 6)
    }

    // MARK: - Reading Row

    @ViewBuilder
    private func readingRow(date: Date, value: Double) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            // Icon
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.V7.blue)
                .frame(width: 28, height: 28)
                .background(Theme.V7.blue.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("Reading")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.V7.textPrimary(colorScheme))

                Text("\(formattedValue(value)) \(chemicalType.unit)")
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundStyle(Theme.V7.textSecondary(colorScheme))
            }

            Spacer()

            Text(date.formatted(.dateTime.month(.abbreviated).day()))
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(Theme.V7.textTertiary(colorScheme))
        }
        .padding(.vertical, 6)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        Text("No treatment history yet")
            .font(.system(size: 13))
            .foregroundStyle(Theme.V7.textTertiary(colorScheme))
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, Theme.Spacing.lg)
    }

    // MARK: - Helpers

    private var entries: [LogEntry] {
        var result: [LogEntry] = []

        // Add chemical logs
        for log in chemicalLogs {
            result.append(LogEntry(date: log.createdAt, kind: .addition(log)))
        }

        // Add readings
        for reading in readings {
            result.append(LogEntry(date: reading.date, kind: .reading(reading.value)))
        }

        // Sort by date descending
        return result.sorted { $0.date > $1.date }
    }

    private func formattedValue(_ value: Double) -> String {
        value.chemValue
    }
}

// MARK: - Log Entry

private struct LogEntry: Identifiable {
    let id = UUID()
    let date: Date
    let kind: Kind

    enum Kind {
        case addition(ChemicalLog)
        case reading(Double)
    }
}

#Preview {
    ZStack {
        Theme.V7.background(.dark).ignoresSafeArea()

        TreatmentLogView(
            chemicalLogs: [],
            readings: [
                (date: Date(), value: 3.5),
                (date: Calendar.current.date(byAdding: .day, value: -2, to: Date())!, value: 2.0),
            ],
            chemicalType: .fc
        )
        .padding()
    }
}
