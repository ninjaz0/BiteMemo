import Foundation
import SwiftData
import SwiftUI

enum WheelKind: String, Codable, CaseIterable, Identifiable {
    case feast
    case normal
    case eco
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .feast: "大吃"
        case .normal: "正常"
        case .eco: "eco"
        case .custom: "自定义"
        }
    }

    var symbolName: String {
        switch self {
        case .feast: "flame.fill"
        case .normal: "fork.knife"
        case .eco: "leaf.fill"
        case .custom: "slider.horizontal.3"
        }
    }

    var defaultThemeHex: String {
        switch self {
        case .feast: "#E8664A"
        case .normal: "#4E9A8E"
        case .eco: "#7A9B4F"
        case .custom: "#9B6AB8"
        }
    }
}

enum MealSlot: String, Codable, CaseIterable, Identifiable {
    case breakfast
    case lunch
    case dinner
    case snack
    case unknown

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: "早餐"
        case .lunch: "午餐"
        case .dinner: "晚餐"
        case .snack: "加餐"
        case .unknown: "未分类"
        }
    }

    static func current(for date: Date = .now, calendar: Calendar = .current) -> MealSlot {
        let hour = calendar.component(.hour, from: date)
        switch hour {
        case 5..<10: return MealSlot.breakfast
        case 10..<15: return MealSlot.lunch
        case 15..<22: return MealSlot.dinner
        default: return MealSlot.snack
        }
    }
}

enum StatisticsPeriod: String, CaseIterable, Identifiable {
    case day
    case week
    case month
    case year
    case custom
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: "日"
        case .week: "周"
        case .month: "月"
        case .year: "年"
        case .custom: "自定义"
        case .all: "全部"
        }
    }

    func contains(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> Bool {
        switch self {
        case .day:
            calendar.isDate(date, inSameDayAs: now)
        case .week:
            calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear)
        case .month:
            calendar.isDate(date, equalTo: now, toGranularity: .month)
        case .year:
            calendar.isDate(date, equalTo: now, toGranularity: .year)
        case .custom:
            true
        case .all:
            true
        }
    }
}

enum BudgetCycle: String, Codable, CaseIterable, Identifiable {
    case week
    case month
    case quarter

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: "本周"
        case .month: "本月"
        case .quarter: "本季"
        }
    }

    var budgetTitle: String {
        "\(title)预算"
    }

    var reminderPrefix: String {
        switch self {
        case .week: "本周"
        case .month: "本月"
        case .quarter: "本季"
        }
    }
}

enum BudgetRuleScope: String, Codable, CaseIterable, Identifiable {
    case wheelKind
    case mealSlot
    case tag

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wheelKind: "转盘分类"
        case .mealSlot: "餐别"
        case .tag: "标签"
        }
    }
}

@Model
final class Wheel {
    var id: UUID = UUID()
    var title: String = ""
    var kindRaw: String = WheelKind.custom.rawValue
    var sortIndex: Int = 0
    var themeHex: String = WheelKind.custom.defaultThemeHex
    var smartAvoidRepeats: Bool = true
    var avoidRepeatDays: Int = 3
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \WheelOption.wheel)
    var options: [WheelOption]? = []

    init(
        id: UUID = UUID(),
        title: String,
        kind: WheelKind,
        sortIndex: Int,
        themeHex: String? = nil,
        smartAvoidRepeats: Bool = true,
        avoidRepeatDays: Int = 3
    ) {
        self.id = id
        self.title = title
        self.kindRaw = kind.rawValue
        self.sortIndex = sortIndex
        self.themeHex = themeHex ?? kind.defaultThemeHex
        self.smartAvoidRepeats = smartAvoidRepeats
        self.avoidRepeatDays = avoidRepeatDays
    }

    var kind: WheelKind {
        get { WheelKind(rawValue: kindRaw) ?? .custom }
        set { kindRaw = newValue.rawValue }
    }

    var sortedOptions: [WheelOption] {
        (options ?? [])
            .sorted {
                if $0.sortIndex == $1.sortIndex {
                    return $0.title.localizedStandardCompare($1.title) == .orderedAscending
                }
                return $0.sortIndex < $1.sortIndex
            }
    }
}

@Model
final class WheelOption {
    var id: UUID = UUID()
    var title: String = ""
    var detail: String = ""
    var tags: [String] = []
    var defaultWeight: Double = 1
    var isEnabled: Bool = true
    var avoidRepeatDays: Int = 0
    var imageData: Data?
    var sortIndex: Int = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var wheel: Wheel?

    init(
        id: UUID = UUID(),
        title: String,
        detail: String = "",
        tags: [String] = [],
        defaultWeight: Double = 1,
        isEnabled: Bool = true,
        avoidRepeatDays: Int = 0,
        imageData: Data? = nil,
        sortIndex: Int = 0,
        wheel: Wheel? = nil
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.tags = tags
        self.defaultWeight = defaultWeight
        self.isEnabled = isEnabled
        self.avoidRepeatDays = avoidRepeatDays
        self.imageData = imageData
        self.sortIndex = sortIndex
        self.wheel = wheel
    }
}

@Model
final class MealRecord {
    var id: UUID = UUID()
    var foodName: String = ""
    var wheelTitle: String = ""
    var wheelKindRaw: String = WheelKind.custom.rawValue
    var wheelID: UUID?
    var optionID: UUID?
    var date: Date = Date()
    var mealSlotRaw: String = MealSlot.unknown.rawValue
    var originalAmount: Double?
    var originalCurrency: String = "CNY"
    var convertedAmount: Double?
    var statisticsCurrency: String = "CNY"
    var exchangeRate: Double?
    var exchangeRateDate: Date?
    var exchangeRateSource: String = "Frankfurter"
    var exchangeRateIsManual: Bool = false
    var note: String = ""
    var rating: Int = 0
    var tags: [String] = []
    var imageData: Data?
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        foodName: String,
        wheelTitle: String,
        wheelKind: WheelKind,
        wheelID: UUID? = nil,
        optionID: UUID? = nil,
        date: Date = .now,
        mealSlot: MealSlot = .unknown,
        originalAmount: Double? = nil,
        originalCurrency: String = "CNY",
        convertedAmount: Double? = nil,
        statisticsCurrency: String = "CNY",
        exchangeRate: Double? = nil,
        exchangeRateDate: Date? = nil,
        exchangeRateSource: String = "Frankfurter",
        exchangeRateIsManual: Bool = false,
        note: String = "",
        rating: Int = 0,
        tags: [String] = [],
        imageData: Data? = nil
    ) {
        self.id = id
        self.foodName = foodName
        self.wheelTitle = wheelTitle
        self.wheelKindRaw = wheelKind.rawValue
        self.wheelID = wheelID
        self.optionID = optionID
        self.date = date
        self.mealSlotRaw = mealSlot.rawValue
        self.originalAmount = originalAmount
        self.originalCurrency = originalCurrency
        self.convertedAmount = convertedAmount
        self.statisticsCurrency = statisticsCurrency
        self.exchangeRate = exchangeRate
        self.exchangeRateDate = exchangeRateDate
        self.exchangeRateSource = exchangeRateSource
        self.exchangeRateIsManual = exchangeRateIsManual
        self.note = note
        self.rating = rating
        self.tags = tags
        self.imageData = imageData
    }

    var wheelKind: WheelKind {
        get { WheelKind(rawValue: wheelKindRaw) ?? .custom }
        set { wheelKindRaw = newValue.rawValue }
    }

    var mealSlot: MealSlot {
        get { MealSlot(rawValue: mealSlotRaw) ?? .unknown }
        set { mealSlotRaw = newValue.rawValue }
    }
}

@Model
final class BudgetRule {
    var id: UUID = UUID()
    var scopeRaw: String = BudgetRuleScope.wheelKind.rawValue
    var targetValue: String = WheelKind.feast.rawValue
    var monthlyLimitAmount: Double = 0
    var currency: String = "CNY"
    var isEnabled: Bool = true
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        scope: BudgetRuleScope = .wheelKind,
        targetValue: String = WheelKind.feast.rawValue,
        monthlyLimitAmount: Double,
        currency: String = "CNY",
        isEnabled: Bool = true,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.scopeRaw = scope.rawValue
        self.targetValue = targetValue
        self.monthlyLimitAmount = monthlyLimitAmount
        self.currency = currency.uppercased()
        self.isEnabled = isEnabled
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var scope: BudgetRuleScope {
        get { BudgetRuleScope(rawValue: scopeRaw) ?? .wheelKind }
        set { scopeRaw = newValue.rawValue }
    }

    var targetTitle: String {
        switch scope {
        case .wheelKind:
            return WheelKind(rawValue: targetValue)?.title ?? targetValue
        case .mealSlot:
            return MealSlot(rawValue: targetValue)?.title ?? targetValue
        case .tag:
            return targetValue
        }
    }

    var title: String {
        "\(scope.title) · \(targetTitle)"
    }
}

@Model
final class CurrencySettings {
    var id: UUID = UUID()
    var defaultEntryCurrency: String = "CNY"
    var statisticsCurrency: String = "CNY"
    var favoriteCurrencies: [String] = ["CNY", "USD", "JPY", "EUR", "GBP", "HKD", "AUD", "CAD", "SGD"]
    var autoUpdateRates: Bool = true
    var lastUpdatedAt: Date?
    var appLockEnabled: Bool = false
    var weeklyBudgetAmount: Double?
    var monthlyBudgetAmount: Double?
    var quarterlyBudgetAmount: Double?
    var budgetAlertEnabled: Bool = false
    var budgetAlertThreshold: Double = 0.8
    var budgetAlertSentKeys: [String] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        defaultEntryCurrency: String = "CNY",
        statisticsCurrency: String = "CNY",
        favoriteCurrencies: [String] = ["CNY", "USD", "JPY", "EUR", "GBP", "HKD", "AUD", "CAD", "SGD"],
        autoUpdateRates: Bool = true,
        lastUpdatedAt: Date? = nil,
        appLockEnabled: Bool = false,
        weeklyBudgetAmount: Double? = nil,
        monthlyBudgetAmount: Double? = nil,
        quarterlyBudgetAmount: Double? = nil,
        budgetAlertEnabled: Bool = false,
        budgetAlertThreshold: Double = 0.8,
        budgetAlertSentKeys: [String] = []
    ) {
        self.id = id
        self.defaultEntryCurrency = defaultEntryCurrency
        self.statisticsCurrency = statisticsCurrency
        self.favoriteCurrencies = favoriteCurrencies
        self.autoUpdateRates = autoUpdateRates
        self.lastUpdatedAt = lastUpdatedAt
        self.appLockEnabled = appLockEnabled
        self.monthlyBudgetAmount = monthlyBudgetAmount
        self.weeklyBudgetAmount = weeklyBudgetAmount
        self.quarterlyBudgetAmount = quarterlyBudgetAmount
        self.budgetAlertEnabled = budgetAlertEnabled
        self.budgetAlertThreshold = budgetAlertThreshold
        self.budgetAlertSentKeys = budgetAlertSentKeys
    }
}

@Model
final class ExchangeRateSnapshot {
    var id: UUID = UUID()
    var baseCurrency: String = "CNY"
    var targetCurrency: String = "USD"
    var rate: Double = 1
    var rateDate: Date = Date()
    var source: String = "Frankfurter"
    var isManual: Bool = false
    var fetchedAt: Date = Date()

    init(
        id: UUID = UUID(),
        baseCurrency: String,
        targetCurrency: String,
        rate: Double,
        rateDate: Date,
        source: String = "Frankfurter",
        isManual: Bool = false,
        fetchedAt: Date = .now
    ) {
        self.id = id
        self.baseCurrency = baseCurrency.uppercased()
        self.targetCurrency = targetCurrency.uppercased()
        self.rate = rate
        self.rateDate = rateDate
        self.source = source
        self.isManual = isManual
        self.fetchedAt = fetchedAt
    }
}

extension Color {
    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&int)
        let red: UInt64
        let green: UInt64
        let blue: UInt64

        switch sanitized.count {
        case 3:
            red = (int >> 8) * 17
            green = (int >> 4 & 0xF) * 17
            blue = (int & 0xF) * 17
        default:
            red = int >> 16
            green = int >> 8 & 0xFF
            blue = int & 0xFF
        }

        self.init(
            .sRGB,
            red: Double(red) / 255,
            green: Double(green) / 255,
            blue: Double(blue) / 255,
            opacity: 1
        )
    }
}
