import Foundation

extension Double {
    /// Formats a chemical reading value with appropriate precision.
    var chemValue: String {
        if self == self.rounded() {
            return String(format: "%.0f", self)
        }
        return String(format: "%.1f", self)
    }

    /// Converts fluid ounces to a friendly description.
    var friendlyVolume: String {
        if self < 1 {
            return String(format: "%.1f fl oz", self)
        }
        if self < 16 {
            return String(format: "%.0f fl oz", self)
        }
        let cups = self / 8
        if cups < 4 {
            return String(format: "%.1f cups", cups)
        }
        let quarts = cups / 4
        if quarts < 4 {
            return String(format: "%.1f quarts", quarts)
        }
        let gallons = quarts / 4
        return String(format: "%.1f gallons", gallons)
    }

    /// Converts ounces (weight) to a friendly description for dry chemicals.
    var friendlyWeight: String {
        if self < 16 {
            return String(format: "%.0f oz", self)
        }
        let lbs = self / 16
        return String(format: "%.1f lbs", lbs)
    }
}
