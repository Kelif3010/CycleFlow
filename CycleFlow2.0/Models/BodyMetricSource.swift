import Foundation

enum BodyMetricSource: String, Codable, CaseIterable {
    case manual = "manual"
    case appleHealth = "apple_health"

    var localizedName: String {
        switch self {
        case .manual:
            return String(localized: "body.weight.source.manual", defaultValue: "Manuell")
        case .appleHealth:
            return String(localized: "body.weight.source.appleHealth", defaultValue: "Apple Health")
        }
    }
}
