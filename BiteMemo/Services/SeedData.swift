import Foundation
import SwiftData

enum SeedData {
    @MainActor
    static func ensureDefaults(in context: ModelContext) {
        let wheelDescriptor = FetchDescriptor<Wheel>()
        let existingWheels = (try? context.fetch(wheelDescriptor)) ?? []
        if existingWheels.isEmpty {
            createDefaultWheels(in: context)
        }

        let settingsDescriptor = FetchDescriptor<CurrencySettings>()
        let existingSettings = (try? context.fetch(settingsDescriptor)) ?? []
        if existingSettings.isEmpty {
            context.insert(CurrencySettings())
        }

        try? context.save()
    }

    @MainActor
    private static func createDefaultWheels(in context: ModelContext) {
        let defaults: [(WheelKind, String, [String])] = [
            (.feast, "大吃", ["火锅", "烤肉", "寿司", "小龙虾", "牛排", "泰餐"]),
            (.normal, "正常", ["盖饭", "面条", "饺子", "麻辣烫", "轻食碗", "汉堡"]),
            (.eco, "eco", ["食堂", "便利店饭团", "自煮面", "鸡蛋三明治", "炒饭", "豆浆油条"])
        ]

        for (index, item) in defaults.enumerated() {
            let wheel = Wheel(
                title: item.1,
                kind: item.0,
                sortIndex: index,
                themeHex: item.0.defaultThemeHex,
                smartAvoidRepeats: true,
                avoidRepeatDays: item.0 == .eco ? 1 : 3
            )
            context.insert(wheel)

            for (optionIndex, name) in item.2.enumerated() {
                let option = WheelOption(
                    title: name,
                    detail: "默认选项，可替换图片和权重",
                    tags: [item.0.title],
                    defaultWeight: item.0 == .eco ? 1.15 : 1,
                    avoidRepeatDays: item.0 == .feast ? 7 : 0,
                    sortIndex: optionIndex,
                    wheel: wheel
                )
                context.insert(option)
            }
        }
    }
}

