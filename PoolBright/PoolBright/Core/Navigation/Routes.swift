import Foundation

enum HomeRoute: Hashable {
    case readingDetail(Reading)
    case chemicalDetail(ChemicalType)
}

enum HistoryRoute: Hashable {
    case readingDetail(Reading)
}

enum PoolRoute: Hashable {
    case editField(String)
}

// Reading must conform to Hashable for NavigationStack routing
extension Reading: Hashable {
    static func == (lhs: Reading, rhs: Reading) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
