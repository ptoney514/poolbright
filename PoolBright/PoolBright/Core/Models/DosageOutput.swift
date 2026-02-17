import Foundation

struct DosageOutput: Codable {
    let actions: [DosageAction]
    let status: PoolStatus
    let summary: String
    let whatIsGood: [String]
    let retestAdvice: String
    let engineVersion: String

    init(
        actions: [DosageAction],
        status: PoolStatus,
        summary: String,
        whatIsGood: [String] = [],
        retestAdvice: String = "Retest in 24 hours",
        engineVersion: String = "1.0.0"
    ) {
        self.actions = actions
        self.status = status
        self.summary = summary
        self.whatIsGood = whatIsGood
        self.retestAdvice = retestAdvice
        self.engineVersion = engineVersion
    }
}
