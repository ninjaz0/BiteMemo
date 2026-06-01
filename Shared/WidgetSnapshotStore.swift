import Foundation

struct WidgetWheelSnapshot: Codable, Equatable, Identifiable {
    let id: UUID
    let title: String
    let kindRaw: String
    let sortIndex: Int
    let options: [WidgetOptionSnapshot]
}

struct WidgetOptionSnapshot: Codable, Equatable, Identifiable {
    let id: UUID
    let title: String
    let detail: String
    let tags: [String]
    let sortIndex: Int
}

struct WidgetDataSnapshot: Codable, Equatable {
    let updatedAt: Date
    let wheels: [WidgetWheelSnapshot]
}

enum WidgetSnapshotStore {
    static let appGroupIdentifier = "group.com.yuxuanwu.bitememo"
    static let timelineKind = "TodayWheelWidget"

    private static let snapshotKey = "WidgetDataSnapshot.v1"

    static func load() -> WidgetDataSnapshot? {
        guard let data = sharedDefaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetDataSnapshot.self, from: data)
    }

    static func save(_ snapshot: WidgetDataSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        sharedDefaults.set(data, forKey: snapshotKey)
    }

    private static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}
