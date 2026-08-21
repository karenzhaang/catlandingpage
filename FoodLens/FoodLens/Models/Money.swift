import Foundation

/// Costs in this app are estimates, so they are Doubles and they are rounded
/// to cents at the edges. Nothing here settles a bill.
enum Money {
    static func string(_ value: Double) -> String {
        value.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD").precision(.fractionLength(2)))
    }

    /// "about $1.40" reads more honestly than "$1.40" for a guess.
    static func approximate(_ value: Double) -> String {
        "about " + string(value)
    }

    static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}
