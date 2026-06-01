import Foundation
import UserNotifications

enum BudgetAlertLevel: String, Equatable {
    case nearLimit
    case overBudget

    var title: String {
        switch self {
        case .nearLimit:
            "快到预算了"
        case .overBudget:
            "已经超预算"
        }
    }
}

struct BudgetAlert: Equatable {
    let key: String
    let cycle: BudgetCycle
    let level: BudgetAlertLevel
    let title: String
    let body: String
}

enum BudgetNotificationAuthorizationState: Equatable {
    case authorized
    case denied
}

enum BudgetNotificationService {
    private static let notificationPrefix = "budget-alert"

    static func pendingAlerts(
        for statuses: [BudgetStatus],
        threshold: Double,
        sentKeys: [String],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [BudgetAlert] {
        let sent = Set(sentKeys)
        let normalizedThreshold = min(max(threshold, 0.5), 1)

        return statuses.compactMap { status in
            let level: BudgetAlertLevel?
            if status.isOverBudget {
                level = .overBudget
            } else if status.usageRatio >= normalizedThreshold {
                level = .nearLimit
            } else {
                level = nil
            }

            guard let level else { return nil }
            let key = alertKey(for: status.cycle, level: level, now: now, calendar: calendar)
            guard !sent.contains(key) else { return nil }

            return BudgetAlert(
                key: key,
                cycle: status.cycle,
                level: level,
                title: "\(status.cycle.title)预算\(level.title)",
                body: alertBody(for: status)
            )
        }
    }

    static func requestAuthorizationIfNeeded() async -> BudgetNotificationAuthorizationState {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .notDetermined:
            do {
                let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
                return granted ? .authorized : .denied
            } catch {
                return .denied
            }
        case .denied:
            return .denied
        @unknown default:
            return .denied
        }
    }

    static func schedule(_ alerts: [BudgetAlert]) async -> [String] {
        guard !alerts.isEmpty else { return [] }

        let center = UNUserNotificationCenter.current()
        var scheduledKeys: [String] = []

        for alert in alerts {
            let content = UNMutableNotificationContent()
            content.title = alert.title
            content.body = alert.body
            content.sound = .default
            content.userInfo = [
                "type": "budgetAlert",
                "cycle": alert.cycle.rawValue,
                "level": alert.level.rawValue
            ]

            let request = UNNotificationRequest(
                identifier: notificationIdentifier(for: alert.key),
                content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            )

            do {
                try await center.add(request)
                scheduledKeys.append(alert.key)
            } catch {
                continue
            }
        }

        return scheduledKeys
    }

    static func removePendingBudgetAlerts() async {
        let center = UNUserNotificationCenter.current()
        let identifiers = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix("\(notificationPrefix)-") }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    static func mergedSentKeys(existing: [String], scheduled: [String], limit: Int = 120) -> [String] {
        guard !scheduled.isEmpty else { return existing }
        let merged = existing + scheduled.filter { !existing.contains($0) }
        if merged.count <= limit { return merged }
        return Array(merged.suffix(limit))
    }

    private static func alertKey(
        for cycle: BudgetCycle,
        level: BudgetAlertLevel,
        now: Date,
        calendar: Calendar
    ) -> String {
        [
            cycle.rawValue,
            periodIdentifier(for: cycle, now: now, calendar: calendar),
            level.rawValue
        ].joined(separator: "-")
    }

    private static func periodIdentifier(
        for cycle: BudgetCycle,
        now: Date,
        calendar: Calendar
    ) -> String {
        switch cycle {
        case .week:
            let year = calendar.component(.yearForWeekOfYear, from: now)
            let week = calendar.component(.weekOfYear, from: now)
            return "\(year)-W\(week)"
        case .month:
            let components = calendar.dateComponents([.year, .month], from: now)
            return "\(components.year ?? 0)-M\(components.month ?? 0)"
        case .quarter:
            let year = calendar.component(.year, from: now)
            let month = calendar.component(.month, from: now)
            let quarter = ((month - 1) / 3) + 1
            return "\(year)-Q\(quarter)"
        }
    }

    private static func alertBody(for status: BudgetStatus) -> String {
        let spent = AppFormatters.currency(status.spentAmount, code: status.summary.displayCurrency)
        let limit = AppFormatters.currency(status.limitAmount, code: status.summary.displayCurrency)

        if status.isOverBudget {
            return "\(status.cycle.title)已用 \(spent)，预算 \(limit)。可以去统计页看看是哪几餐花得多。"
        }

        let remaining = AppFormatters.currency(max(status.remainingAmount, 0), code: status.summary.displayCurrency)
        return "\(status.cycle.title)已用 \(spent) / \(limit)，还剩 \(remaining)。"
    }

    private static func notificationIdentifier(for key: String) -> String {
        "\(notificationPrefix)-\(key)"
    }
}
