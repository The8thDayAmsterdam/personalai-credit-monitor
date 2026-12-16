import Foundation

enum Display {
    static let locale = Locale(identifier: "en_US")
    static func stamp(_ value: Date, timeOnly: Bool = false) -> String {
        value.formatted(Date.FormatStyle(date: timeOnly ? .omitted : .abbreviated, time: .standard, locale: locale))
    }
    private static let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.locale = Display.locale
        return formatter
    }()

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Display.locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter
    }()

    static func number(_ value: Int?) -> String {
        guard let value = value else { return "—" }
        return numberFormatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func reset(_ epoch: Int?) -> String {
        guard let epoch = epoch else { return "—" }
        return dateFormatter.string(from: Date(timeIntervalSince1970: TimeInterval(epoch)))
    }
}
