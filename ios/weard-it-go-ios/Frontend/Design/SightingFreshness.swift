import SwiftUI

enum SightingFreshness {
    static func color(for date: Date?, now: Date = .now) -> Color {
        guard let date else { return FrontendStyle.secondaryText }
        let age = now.timeIntervalSince(date)
        if age < 3600 { return FrontendStyle.accent }
        if age < 86400 { return FrontendStyle.amber }
        return FrontendStyle.secondaryText
    }

    static func compactAge(of date: Date, now: Date = .now) -> String {
        let minutes = max(0, Int(now.timeIntervalSince(date) / 60))
        if minutes < 1 { return "now" }
        if minutes < 60 { return "\(minutes)m" }
        if minutes < 48 * 60 { return "\(minutes / 60)h" }
        return "\(minutes / 1440)d"
    }

    static func spokenAge(of date: Date, now: Date = .now) -> String {
        if now.timeIntervalSince(date) < 60 { return "Just now" }
        return date.formatted(.relative(presentation: .named, unitsStyle: .abbreviated)).capitalizedFirstLetter
    }
}

extension String {
    var capitalizedFirstLetter: String { prefix(1).uppercased() + dropFirst() }
}
