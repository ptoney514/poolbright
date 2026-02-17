import Foundation

enum MockDataProvider {

    // MARK: - Mock Pool

    static func mockPool() -> Pool {
        Pool(
            userId: "guest",
            name: "Backyard Pool",
            volumeGallons: 15_000,
            poolType: "inground",
            surfaceType: .plaster,
            sanitizerType: .chlorine,
            locationZip: "68106",
            locationCity: "Omaha",
            locationState: "NE",
            locationLat: 41.2565,
            locationLon: -95.9345
        )
    }

    // MARK: - Mock Readings

    /// 10 readings over 3 weeks with a green pool event and recovery arc.
    static func mockReadings(for pool: Pool) -> [Reading] {
        let calendar = Calendar.current
        let now = Date()

        func daysAgo(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: -days, to: now)!
        }

        let readings: [Reading] = [
            // Day 21 — Good baseline
            Reading(pool: pool, fc: 5.0, ph: 7.4, ta: 90, cya: 40, ch: 250, tempF: 82,
                    waterClarity: .clear, createdAt: daysAgo(21)),

            // Day 18 — Still good
            Reading(pool: pool, fc: 4.0, ph: 7.5, ta: 85, cya: 40, ch: 250, tempF: 84,
                    waterClarity: .clear, createdAt: daysAgo(18)),

            // Day 15 — FC starting to drop
            Reading(pool: pool, fc: 2.0, ph: 7.6, ta: 80, cya: 38, ch: 240, tempF: 88,
                    waterClarity: .clear, createdAt: daysAgo(15)),

            // Day 13 — Low FC, getting hazy
            Reading(pool: pool, fc: 1.0, ph: 7.7, ta: 75, cya: 35, ch: 240, tempF: 90,
                    waterClarity: .hazy, createdAt: daysAgo(13)),

            // Day 11 — GREEN POOL EVENT: FC crashed, algae bloom
            Reading(pool: pool, fc: 0.0, ph: 7.8, ta: 70, cya: 30, ch: 230, tempF: 92,
                    waterClarity: .green, createdAt: daysAgo(11)),

            // Day 10 — Shock treatment applied, still cloudy
            Reading(pool: pool, fc: 12.0, ph: 7.4, ta: 80, cya: 30, ch: 230, tempF: 88,
                    waterClarity: .cloudy, createdAt: daysAgo(10)),

            // Day 8 — Recovery in progress
            Reading(pool: pool, fc: 8.0, ph: 7.5, ta: 85, cya: 35, ch: 240, tempF: 86,
                    waterClarity: .hazy, createdAt: daysAgo(8)),

            // Day 5 — Clearing up
            Reading(pool: pool, fc: 5.0, ph: 7.4, ta: 90, cya: 38, ch: 250, tempF: 84,
                    waterClarity: .clear, createdAt: daysAgo(5)),

            // Day 2 — Back to normal
            Reading(pool: pool, fc: 4.5, ph: 7.4, ta: 90, cya: 40, ch: 250, tempF: 82,
                    waterClarity: .clear, createdAt: daysAgo(2)),

            // Today — Good reading
            Reading(pool: pool, fc: 5.0, ph: 7.4, ta: 90, cya: 40, ch: 250, tempF: 80,
                    waterClarity: .clear, createdAt: now),
        ]

        // Attach dosage outputs to each reading
        for (index, reading) in readings.enumerated() {
            reading.dosageOutput = mockDosageOutput(for: index)
        }

        return readings
    }

    // MARK: - Mock Dosage Outputs

    /// Returns a dosage output appropriate for each reading's scenario.
    private static func mockDosageOutput(for index: Int) -> DosageOutput {
        switch index {
        case 0: // Day 21 — Good baseline
            return DosageOutput(
                actions: [],
                status: .good,
                summary: "Your pool looks great! All levels are in the ideal range.",
                whatIsGood: ["Free Chlorine is perfect at 5.0 ppm",
                             "pH is ideal at 7.4",
                             "Total Alkalinity is balanced"],
                retestAdvice: "Retest in 2-3 days"
            )

        case 1: // Day 18 — Still good
            return DosageOutput(
                actions: [],
                status: .good,
                summary: "Water chemistry is well balanced. Keep up the routine.",
                whatIsGood: ["Chlorine holding steady", "pH and TA in range"],
                retestAdvice: "Retest in 2-3 days"
            )

        case 2: // Day 15 — FC dropping
            return DosageOutput(
                actions: [
                    DosageAction(
                        chemical: .liquidChlorine,
                        amountOz: 48,
                        amountFriendly: "6.0 cups",
                        reason: "FC is low at 2.0 ppm — raise to 5.0 ppm",
                        urgency: .soon,
                        safetyNote: nil
                    )
                ],
                status: .attention,
                summary: "Free Chlorine is getting low. Add chlorine soon to prevent algae.",
                whatIsGood: ["pH is acceptable", "CYA provides UV protection"],
                retestAdvice: "Retest tomorrow"
            )

        case 3: // Day 13 — Low FC, hazy
            return DosageOutput(
                actions: [
                    DosageAction(
                        chemical: .liquidChlorine,
                        amountOz: 64,
                        amountFriendly: "2.0 quarts",
                        reason: "FC critically low at 1.0 ppm — raise immediately",
                        urgency: .now,
                        safetyNote: "Add chlorine in the evening for best results"
                    )
                ],
                status: .urgent,
                summary: "Chlorine is critically low and water is getting hazy. Act now to prevent algae.",
                whatIsGood: ["Calcium Hardness is fine"],
                retestAdvice: "Retest in 12 hours"
            )

        case 4: // Day 11 — GREEN POOL EVENT
            return greenPoolDosageOutput()

        case 5: // Day 10 — Post-shock, cloudy
            return DosageOutput(
                actions: [
                    DosageAction(
                        chemical: .liquidChlorine,
                        amountOz: 32,
                        amountFriendly: "4.0 cups",
                        reason: "Maintain elevated FC during SLAM process",
                        urgency: .now,
                        safetyNote: "Keep pump running 24/7 during recovery"
                    )
                ],
                status: .attention,
                summary: "Recovery in progress. Keep FC elevated and filter running continuously.",
                whatIsGood: ["pH corrected to 7.4"],
                retestAdvice: "Retest every 12 hours during SLAM"
            )

        case 6: // Day 8 — Recovery
            return DosageOutput(
                actions: [
                    DosageAction(
                        chemical: .liquidChlorine,
                        amountOz: 16,
                        amountFriendly: "2.0 cups",
                        reason: "Continue maintaining elevated FC",
                        urgency: .soon,
                        safetyNote: nil
                    ),
                    DosageAction(
                        chemical: .cya,
                        amountOz: 8,
                        amountFriendly: "8 oz",
                        reason: "CYA is low at 35 ppm — raise to 40 ppm for UV protection",
                        urgency: .routine,
                        safetyNote: "Add CYA through skimmer sock"
                    )
                ],
                status: .attention,
                summary: "Pool is recovering well. Water clearing up. Continue treatment.",
                whatIsGood: ["Chlorine is holding", "pH is stable"],
                retestAdvice: "Retest tomorrow"
            )

        case 7: // Day 5 — Clearing up
            return DosageOutput(
                actions: [],
                status: .good,
                summary: "Pool has recovered! Water is clear and chemistry is balanced.",
                whatIsGood: ["FC back to ideal range", "Water is clear again",
                             "pH and TA balanced"],
                retestAdvice: "Retest in 2-3 days"
            )

        case 8: // Day 2 — Back to normal
            return DosageOutput(
                actions: [],
                status: .good,
                summary: "Everything looks great. Maintain your regular testing schedule.",
                whatIsGood: ["All levels in ideal range", "Water crystal clear"],
                retestAdvice: "Retest in 2-3 days"
            )

        case 9: // Today — Good
            return DosageOutput(
                actions: [],
                status: .good,
                summary: "Pool is in excellent condition. Great job maintaining it!",
                whatIsGood: ["Free Chlorine at 5.0 ppm", "pH perfect at 7.4",
                             "TA, CYA, and CH all balanced"],
                retestAdvice: "Retest in 2-3 days"
            )

        default:
            return DosageOutput(
                actions: [],
                status: .good,
                summary: "Pool looks good.",
                retestAdvice: "Retest in 2-3 days"
            )
        }
    }

    /// Standalone green-pool dosage output for use in previews.
    static func greenPoolDosageOutput() -> DosageOutput {
        DosageOutput(
            actions: [
                DosageAction(
                    chemical: .liquidChlorine,
                    amountOz: 192,
                    amountFriendly: "1.5 gallons",
                    reason: "SLAM — Shock Level And Maintain. FC is 0 with green water. Raise FC to shock level.",
                    urgency: .now,
                    safetyNote: "Wear gloves and eye protection. Add slowly with pump running."
                ),
                DosageAction(
                    chemical: .muriaticAcid,
                    amountOz: 16,
                    amountFriendly: "2.0 cups",
                    reason: "pH is high at 7.8 — lower to 7.2 before shocking",
                    urgency: .now,
                    safetyNote: "Never mix acid with chlorine. Add acid first, wait 30 minutes, then add chlorine."
                ),
                DosageAction(
                    chemical: .bakingSoda,
                    amountOz: 24,
                    amountFriendly: "1.5 lbs",
                    reason: "Raise TA from 70 to 80 ppm to stabilize pH during SLAM",
                    urgency: .soon,
                    safetyNote: nil
                )
            ],
            status: .urgent,
            summary: "Your pool has turned green — algae bloom detected. Start SLAM process immediately.",
            whatIsGood: [],
            retestAdvice: "Retest every 4-6 hours until FC holds overnight"
        )
    }
}
