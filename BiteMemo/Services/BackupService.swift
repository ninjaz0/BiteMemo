import Foundation
import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct BackupPayload: Codable {
    var schemaVersion = 1
    var exportedAt = Date()
    var wheels: [BackupWheel]
    var options: [BackupWheelOption]
    var records: [BackupMealRecord]
    var settings: BackupCurrencySettings?
    var rates: [BackupExchangeRate]
    var budgetRules: [BackupBudgetRule]?
}

struct BackupWheel: Codable {
    let id: UUID
    let title: String
    let kindRaw: String
    let sortIndex: Int
    let themeHex: String
    let smartAvoidRepeats: Bool
    let avoidRepeatDays: Int
    let createdAt: Date
    let updatedAt: Date
}

struct BackupWheelOption: Codable {
    let id: UUID
    let wheelID: UUID?
    let title: String
    let detail: String
    let tags: [String]
    let defaultWeight: Double
    let isEnabled: Bool
    let avoidRepeatDays: Int
    let imageData: Data?
    let sortIndex: Int
    let createdAt: Date
    let updatedAt: Date
}

struct BackupMealRecord: Codable {
    let id: UUID
    let foodName: String
    let wheelTitle: String
    let wheelKindRaw: String
    let wheelID: UUID?
    let optionID: UUID?
    let date: Date
    let mealSlotRaw: String
    let originalAmount: Double?
    let originalCurrency: String
    let convertedAmount: Double?
    let statisticsCurrency: String
    let exchangeRate: Double?
    let exchangeRateDate: Date?
    let exchangeRateSource: String
    let exchangeRateIsManual: Bool
    let note: String
    let rating: Int
    let tags: [String]
    let imageData: Data?
    let createdAt: Date
    let updatedAt: Date
}

struct BackupCurrencySettings: Codable {
    let id: UUID
    let defaultEntryCurrency: String
    let statisticsCurrency: String
    let favoriteCurrencies: [String]
    let autoUpdateRates: Bool
    let lastUpdatedAt: Date?
    let appLockEnabled: Bool
    let weeklyBudgetAmount: Double?
    let monthlyBudgetAmount: Double?
    let quarterlyBudgetAmount: Double?
    let budgetAlertEnabled: Bool?
    let budgetAlertThreshold: Double?
    let budgetAlertSentKeys: [String]?
}

struct BackupExchangeRate: Codable {
    let id: UUID
    let baseCurrency: String
    let targetCurrency: String
    let rate: Double
    let rateDate: Date
    let source: String
    let isManual: Bool
    let fetchedAt: Date
}

struct BackupBudgetRule: Codable {
    let id: UUID
    let scopeRaw: String
    let targetValue: String
    let monthlyLimitAmount: Double
    let currency: String
    let isEnabled: Bool
    let createdAt: Date
    let updatedAt: Date
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

@MainActor
enum BackupService {
    static func makePayload(context: ModelContext) throws -> BackupPayload {
        let wheels = try context.fetch(FetchDescriptor<Wheel>())
        let options = try context.fetch(FetchDescriptor<WheelOption>())
        let records = try context.fetch(FetchDescriptor<MealRecord>())
        let settings = try context.fetch(FetchDescriptor<CurrencySettings>()).first
        let rates = try context.fetch(FetchDescriptor<ExchangeRateSnapshot>())
        let budgetRules = try context.fetch(FetchDescriptor<BudgetRule>())

        return BackupPayload(
            wheels: wheels.map {
                BackupWheel(
                    id: $0.id,
                    title: $0.title,
                    kindRaw: $0.kindRaw,
                    sortIndex: $0.sortIndex,
                    themeHex: $0.themeHex,
                    smartAvoidRepeats: $0.smartAvoidRepeats,
                    avoidRepeatDays: $0.avoidRepeatDays,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            options: options.map {
                BackupWheelOption(
                    id: $0.id,
                    wheelID: $0.wheel?.id,
                    title: $0.title,
                    detail: $0.detail,
                    tags: $0.tags,
                    defaultWeight: $0.defaultWeight,
                    isEnabled: $0.isEnabled,
                    avoidRepeatDays: $0.avoidRepeatDays,
                    imageData: $0.imageData,
                    sortIndex: $0.sortIndex,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            records: records.map {
                BackupMealRecord(
                    id: $0.id,
                    foodName: $0.foodName,
                    wheelTitle: $0.wheelTitle,
                    wheelKindRaw: $0.wheelKindRaw,
                    wheelID: $0.wheelID,
                    optionID: $0.optionID,
                    date: $0.date,
                    mealSlotRaw: $0.mealSlotRaw,
                    originalAmount: $0.originalAmount,
                    originalCurrency: $0.originalCurrency,
                    convertedAmount: $0.convertedAmount,
                    statisticsCurrency: $0.statisticsCurrency,
                    exchangeRate: $0.exchangeRate,
                    exchangeRateDate: $0.exchangeRateDate,
                    exchangeRateSource: $0.exchangeRateSource,
                    exchangeRateIsManual: $0.exchangeRateIsManual,
                    note: $0.note,
                    rating: $0.rating,
                    tags: $0.tags,
                    imageData: $0.imageData,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            },
            settings: settings.map {
                BackupCurrencySettings(
                    id: $0.id,
                    defaultEntryCurrency: $0.defaultEntryCurrency,
                    statisticsCurrency: $0.statisticsCurrency,
                    favoriteCurrencies: $0.favoriteCurrencies,
                    autoUpdateRates: $0.autoUpdateRates,
                    lastUpdatedAt: $0.lastUpdatedAt,
                    appLockEnabled: $0.appLockEnabled,
                    weeklyBudgetAmount: $0.weeklyBudgetAmount,
                    monthlyBudgetAmount: $0.monthlyBudgetAmount,
                    quarterlyBudgetAmount: $0.quarterlyBudgetAmount,
                    budgetAlertEnabled: $0.budgetAlertEnabled,
                    budgetAlertThreshold: $0.budgetAlertThreshold,
                    budgetAlertSentKeys: $0.budgetAlertSentKeys
                )
            },
            rates: rates.map {
                BackupExchangeRate(
                    id: $0.id,
                    baseCurrency: $0.baseCurrency,
                    targetCurrency: $0.targetCurrency,
                    rate: $0.rate,
                    rateDate: $0.rateDate,
                    source: $0.source,
                    isManual: $0.isManual,
                    fetchedAt: $0.fetchedAt
                )
            },
            budgetRules: budgetRules.map {
                BackupBudgetRule(
                    id: $0.id,
                    scopeRaw: $0.scopeRaw,
                    targetValue: $0.targetValue,
                    monthlyLimitAmount: $0.monthlyLimitAmount,
                    currency: $0.currency,
                    isEnabled: $0.isEnabled,
                    createdAt: $0.createdAt,
                    updatedAt: $0.updatedAt
                )
            }
        )
    }

    static func makeJSONData(context: ModelContext) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(makePayload(context: context))
    }

    static func importPayload(data: Data, context: ModelContext) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(BackupPayload.self, from: data)

        let existingWheels = try context.fetch(FetchDescriptor<Wheel>())
        let existingOptions = try context.fetch(FetchDescriptor<WheelOption>())
        let existingRecords = try context.fetch(FetchDescriptor<MealRecord>())
        let existingRates = try context.fetch(FetchDescriptor<ExchangeRateSnapshot>())
        let existingBudgetRules = try context.fetch(FetchDescriptor<BudgetRule>())
        let existingWheelIDs = Set(existingWheels.map(\.id))
        let existingOptionIDs = Set(existingOptions.map(\.id))
        let existingRecordIDs = Set(existingRecords.map(\.id))
        let existingRateIDs = Set(existingRates.map(\.id))
        let existingBudgetRuleIDs = Set(existingBudgetRules.map(\.id))

        var wheelMap = Dictionary(uniqueKeysWithValues: existingWheels.map { ($0.id, $0) })
        for item in payload.wheels where !existingWheelIDs.contains(item.id) {
            let wheel = Wheel(
                id: item.id,
                title: item.title,
                kind: WheelKind(rawValue: item.kindRaw) ?? .custom,
                sortIndex: item.sortIndex,
                themeHex: item.themeHex,
                smartAvoidRepeats: item.smartAvoidRepeats,
                avoidRepeatDays: item.avoidRepeatDays
            )
            wheel.createdAt = item.createdAt
            wheel.updatedAt = item.updatedAt
            context.insert(wheel)
            wheelMap[item.id] = wheel
        }

        for item in payload.options where !existingOptionIDs.contains(item.id) {
            let option = WheelOption(
                id: item.id,
                title: item.title,
                detail: item.detail,
                tags: item.tags,
                defaultWeight: item.defaultWeight,
                isEnabled: item.isEnabled,
                avoidRepeatDays: item.avoidRepeatDays,
                imageData: item.imageData,
                sortIndex: item.sortIndex,
                wheel: item.wheelID.flatMap { wheelMap[$0] }
            )
            option.createdAt = item.createdAt
            option.updatedAt = item.updatedAt
            context.insert(option)
        }

        for item in payload.records where !existingRecordIDs.contains(item.id) {
            let record = MealRecord(
                id: item.id,
                foodName: item.foodName,
                wheelTitle: item.wheelTitle,
                wheelKind: WheelKind(rawValue: item.wheelKindRaw) ?? .custom,
                wheelID: item.wheelID,
                optionID: item.optionID,
                date: item.date,
                mealSlot: MealSlot(rawValue: item.mealSlotRaw) ?? .unknown,
                originalAmount: item.originalAmount,
                originalCurrency: item.originalCurrency,
                convertedAmount: item.convertedAmount,
                statisticsCurrency: item.statisticsCurrency,
                exchangeRate: item.exchangeRate,
                exchangeRateDate: item.exchangeRateDate,
                exchangeRateSource: item.exchangeRateSource,
                exchangeRateIsManual: item.exchangeRateIsManual,
                note: item.note,
                rating: item.rating,
                tags: item.tags,
                imageData: item.imageData
            )
            record.createdAt = item.createdAt
            record.updatedAt = item.updatedAt
            context.insert(record)
        }

        for item in payload.rates where !existingRateIDs.contains(item.id) {
            context.insert(ExchangeRateSnapshot(
                id: item.id,
                baseCurrency: item.baseCurrency,
                targetCurrency: item.targetCurrency,
                rate: item.rate,
                rateDate: item.rateDate,
                source: item.source,
                isManual: item.isManual,
                fetchedAt: item.fetchedAt
            ))
        }

        for item in payload.budgetRules ?? [] where !existingBudgetRuleIDs.contains(item.id) {
            context.insert(BudgetRule(
                id: item.id,
                scope: BudgetRuleScope(rawValue: item.scopeRaw) ?? .wheelKind,
                targetValue: item.targetValue,
                monthlyLimitAmount: item.monthlyLimitAmount,
                currency: item.currency,
                isEnabled: item.isEnabled,
                createdAt: item.createdAt,
                updatedAt: item.updatedAt
            ))
        }

        if let importedSettings = payload.settings {
            let fetchedSettings = try context.fetch(FetchDescriptor<CurrencySettings>()).first
            let settings = fetchedSettings ?? CurrencySettings()
            settings.defaultEntryCurrency = importedSettings.defaultEntryCurrency
            settings.statisticsCurrency = importedSettings.statisticsCurrency
            settings.favoriteCurrencies = importedSettings.favoriteCurrencies
            settings.autoUpdateRates = importedSettings.autoUpdateRates
            settings.lastUpdatedAt = importedSettings.lastUpdatedAt
            settings.appLockEnabled = importedSettings.appLockEnabled
            settings.weeklyBudgetAmount = importedSettings.weeklyBudgetAmount
            settings.monthlyBudgetAmount = importedSettings.monthlyBudgetAmount
            settings.quarterlyBudgetAmount = importedSettings.quarterlyBudgetAmount
            settings.budgetAlertEnabled = importedSettings.budgetAlertEnabled ?? false
            settings.budgetAlertThreshold = importedSettings.budgetAlertThreshold ?? 0.8
            settings.budgetAlertSentKeys = importedSettings.budgetAlertSentKeys ?? []
            settings.updatedAt = .now
            if fetchedSettings == nil {
                context.insert(settings)
            }
        }

        try context.save()
    }

    static func makeCSV(records: [MealRecord]) -> String {
        let isoFormatter = ISO8601DateFormatter()
        var lines = ["date,food,wheel,slot,amount,currency,converted,statisticsCurrency,rate,rateDate,rateSource,rateIsManual,note,tags"]
        for record in records.sorted(by: { $0.date > $1.date }) {
            let originalAmount = record.originalAmount.map { String($0) } ?? ""
            let convertedAmount = record.convertedAmount.map { String($0) } ?? ""
            let exchangeRate = record.exchangeRate.map { String($0) } ?? ""
            let exchangeRateDate = record.exchangeRateDate.map { isoFormatter.string(from: $0) } ?? ""
            let columns: [String] = [
                isoFormatter.string(from: record.date),
                record.foodName,
                record.wheelTitle,
                record.mealSlot.title,
                originalAmount,
                record.originalCurrency,
                convertedAmount,
                record.statisticsCurrency,
                exchangeRate,
                exchangeRateDate,
                record.exchangeRateSource,
                String(record.exchangeRateIsManual),
                record.note,
                record.tags.joined(separator: "|")
            ]
            lines.append(columns.map(escapeCSV).joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    static func writeHistoryFiles(context: ModelContext) throws -> [URL] {
        let records = try context.fetch(FetchDescriptor<MealRecord>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        ))
        let options = try context.fetch(FetchDescriptor<WheelOption>())
        let json = try makeJSONData(context: context)
        let csv = makeCSV(records: records).data(using: .utf8) ?? Data()
        let pdfURL = try writeHistoryPDF(records: records)

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BiteMemoExport-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let jsonURL = directory.appendingPathComponent("bitememo-backup.json")
        let csvURL = directory.appendingPathComponent("bitememo-history.csv")
        try json.write(to: jsonURL)
        try csv.write(to: csvURL)
        let copiedPDFURL = directory.appendingPathComponent("bitememo-history.pdf")
        try FileManager.default.copyItem(at: pdfURL, to: copiedPDFURL)

        let archiveURL = directory.appendingPathComponent("bitememo-history-package.zip")
        try writeHistoryArchive(
            to: archiveURL,
            pdfURL: copiedPDFURL,
            json: json,
            csv: csv,
            records: records,
            options: options
        )
        return [archiveURL, copiedPDFURL, jsonURL, csvURL]
    }

    static func writeAnnualReportPDF(report: YearlyFoodReport) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("bitememo-annual-report-\(report.year)-\(UUID().uuidString).pdf")
        let pageBounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)

        try renderer.writePDF(to: url) { context in
            context.beginPage()

            var y: CGFloat = 44
            draw("食光记 \(String(report.year)) 年度报告", at: CGPoint(x: 44, y: y), font: .boldSystemFont(ofSize: 28))
            y += 38
            draw("导出时间 \(AppFormatters.date(.now))", at: CGPoint(x: 44, y: y), font: .systemFont(ofSize: 12), color: .secondaryLabel)
            y += 42

            let metrics: [(String, String)] = [
                ("记录", "\(report.records.count) 次"),
                ("年度总金额", AppFormatters.currency(report.totalConvertedAmount, code: report.displayCurrency)),
                ("年度均价", report.averageAmount.map { AppFormatters.currency($0, code: report.displayCurrency) } ?? "待补"),
                ("eco 次数", "\(report.ecoCount)"),
                ("大吃次数", "\(report.feastCount)"),
                ("主要币种", report.currencyDistribution.first?.0 ?? report.displayCurrency)
            ]
            drawMetricGrid(metrics, top: y)
            y += 130

            draw("月度节奏", at: CGPoint(x: 44, y: y), font: .boldSystemFont(ofSize: 18))
            y += 28
            drawMonthlyBars(
                counts: report.monthlyRecordCounts,
                amounts: report.monthlyConvertedAmounts,
                currency: report.displayCurrency,
                top: y
            )
            y += 150

            draw("年度关键词", at: CGPoint(x: 44, y: y), font: .boldSystemFont(ofSize: 18))
            y += 30
            let highlights = [
                ("最常吃", report.topFoodName ?? "暂无"),
                ("常用转盘", report.topWheelTitle ?? "暂无"),
                ("高频标签", report.topTag ?? "暂无"),
                ("主要币种", report.currencyDistribution.first?.0 ?? report.displayCurrency)
            ]
            for item in highlights {
                draw(item.0, at: CGPoint(x: 44, y: y), font: .systemFont(ofSize: 13), color: .secondaryLabel)
                draw(item.1, at: CGPoint(x: 160, y: y), font: .boldSystemFont(ofSize: 14))
                y += 26
            }

            if report.missingAmountCount > 0 || report.missingRateCount > 0 {
                y += 14
                draw(
                    "还有 \(report.missingAmountCount) 条待补金额，\(report.missingRateCount) 条待换算。",
                    at: CGPoint(x: 44, y: y),
                    font: .systemFont(ofSize: 13),
                    color: .systemOrange
                )
            }
        }

        return url
    }

    static func writeAnnualReportShareImage(report: YearlyFoodReport) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("bitememo-annual-report-\(report.year)-\(UUID().uuidString).png")
        let canvasSize = CGSize(width: 1080, height: 1920)
        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        let data = renderer.pngData { _ in
            UIColor(red: 0.98, green: 0.95, blue: 0.91, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: canvasSize)).fill()

            let cardRect = CGRect(x: 70, y: 86, width: 940, height: 1748)
            UIColor(red: 1, green: 0.99, blue: 0.96, alpha: 1).setFill()
            UIBezierPath(roundedRect: cardRect, cornerRadius: 36).fill()

            UIColor(red: 0.88, green: 0.34, blue: 0.25, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(x: 70, y: 86, width: 940, height: 18), cornerRadius: 9).fill()

            draw("食光记", at: CGPoint(x: 116, y: 150), font: .boldSystemFont(ofSize: 38), color: .secondaryLabel)
            draw("\(String(report.year)) 年度食光报告", at: CGPoint(x: 116, y: 210), font: .boldSystemFont(ofSize: 62))
            draw(
                "记录了 \(report.records.count) 次食光，最常出现的是 \(report.topFoodName ?? "还在积累中")。",
                at: CGPoint(x: 116, y: 300),
                font: .systemFont(ofSize: 30),
                color: .secondaryLabel
            )

            let metrics: [(String, String)] = [
                ("年度总金额", AppFormatters.currency(report.totalConvertedAmount, code: report.displayCurrency)),
                ("年度均价", report.averageAmount.map { AppFormatters.currency($0, code: report.displayCurrency) } ?? "待补"),
                ("记录次数", "\(report.records.count)"),
                ("eco 次数", "\(report.ecoCount)")
            ]
            drawShareMetrics(metrics, top: 405)

            draw("月度节奏", at: CGPoint(x: 116, y: 820), font: .boldSystemFont(ofSize: 38))
            drawShareMonthlyBars(counts: report.monthlyRecordCounts, top: 890)

            draw("年度关键词", at: CGPoint(x: 116, y: 1220), font: .boldSystemFont(ofSize: 38))
            let highlights = [
                ("最常吃", report.topFoodName ?? "暂无"),
                ("常用转盘", report.topWheelTitle ?? "暂无"),
                ("高频标签", report.topTag ?? "暂无"),
                ("主要币种", report.currencyDistribution.first?.0 ?? report.displayCurrency)
            ]
            var highlightY: CGFloat = 1300
            for item in highlights {
                draw(item.0, at: CGPoint(x: 116, y: highlightY), font: .systemFont(ofSize: 28), color: .secondaryLabel)
                draw(item.1, at: CGPoint(x: 360, y: highlightY - 4), font: .boldSystemFont(ofSize: 34))
                highlightY += 78
            }

            if report.missingAmountCount > 0 || report.missingRateCount > 0 {
                draw(
                    "还有 \(report.missingAmountCount) 条待补金额，\(report.missingRateCount) 条待换算。",
                    at: CGPoint(x: 116, y: 1640),
                    font: .systemFont(ofSize: 28),
                    color: .systemOrange
                )
            }

            draw("由食光记生成", at: CGPoint(x: 116, y: 1724), font: .systemFont(ofSize: 26), color: .secondaryLabel)
        }
        try data.write(to: url)
        return url
    }

    static func writeStatisticsChartsImage(
        trend: [SpendingTrendBucket],
        displayCurrency: String,
        budgetGuide: TrendBudgetGuide? = nil,
        wheelDistribution: [(String, Int)],
        currencyDistribution: [(String, Int)]
    ) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("bitememo-statistics-charts-\(UUID().uuidString).png")
        let canvasSize = CGSize(width: 1080, height: 1500)
        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        let totalAmount = trend.reduce(0) { $0 + $1.amount }
        let missingCount = trend.reduce(0) { $0 + $1.missingAmountCount + $1.missingRateCount }

        let data = renderer.pngData { _ in
            UIColor(red: 0.98, green: 0.95, blue: 0.91, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: canvasSize)).fill()

            let cardRect = CGRect(x: 70, y: 70, width: 940, height: 1360)
            UIColor(red: 1, green: 0.99, blue: 0.96, alpha: 1).setFill()
            UIBezierPath(roundedRect: cardRect, cornerRadius: 34).fill()

            UIColor(red: 0.22, green: 0.55, blue: 0.51, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(x: 70, y: 70, width: 940, height: 18), cornerRadius: 9).fill()

            draw("食光记", at: CGPoint(x: 116, y: 132), font: .boldSystemFont(ofSize: 34), color: .secondaryLabel)
            draw("统计图表", at: CGPoint(x: 116, y: 190), font: .boldSystemFont(ofSize: 58))
            draw("合计 \(AppFormatters.currency(totalAmount, code: displayCurrency))", at: CGPoint(x: 116, y: 276), font: .boldSystemFont(ofSize: 42))
            if missingCount > 0 {
                draw("\(missingCount) 条记录未计入金额", at: CGPoint(x: 116, y: 340), font: .systemFont(ofSize: 28), color: .systemOrange)
            } else if let budgetGuide {
                draw("\(budgetGuide.title) \(AppFormatters.currency(budgetGuide.amountPerBucket, code: displayCurrency))", at: CGPoint(x: 116, y: 340), font: .systemFont(ofSize: 28), color: UIColor(red: 0.46, green: 0.60, blue: 0.31, alpha: 1))
            } else {
                draw("所有已填金额都已计入图表", at: CGPoint(x: 116, y: 340), font: .systemFont(ofSize: 28), color: .secondaryLabel)
            }

            draw("花费趋势", at: CGPoint(x: 116, y: 430), font: .boldSystemFont(ofSize: 36))
            drawStatisticsTrendBars(trend: trend, currency: displayCurrency, budgetGuide: budgetGuide, top: 492)

            draw("转盘占比", at: CGPoint(x: 116, y: 850), font: .boldSystemFont(ofSize: 36))
            drawShareDistribution(items: wheelDistribution, top: 912, tint: UIColor(red: 0.22, green: 0.55, blue: 0.51, alpha: 1))

            draw("币种分布", at: CGPoint(x: 116, y: 1125), font: .boldSystemFont(ofSize: 36))
            drawShareDistribution(items: currencyDistribution, top: 1187, tint: UIColor(red: 0.46, green: 0.60, blue: 0.31, alpha: 1))

            draw("由食光记生成", at: CGPoint(x: 116, y: 1360), font: .systemFont(ofSize: 26), color: .secondaryLabel)
        }
        try data.write(to: url)
        return url
    }

    private static func writeHistoryArchive(
        to url: URL,
        pdfURL: URL,
        json: Data,
        csv: Data,
        records: [MealRecord],
        options: [WheelOption]
    ) throws {
        var archive = StoredZipArchive()
        try archive.addFile(path: "bitememo-history.pdf", data: Data(contentsOf: pdfURL))
        try archive.addFile(path: "bitememo-backup.json", data: json)
        try archive.addFile(path: "bitememo-history.csv", data: csv)

        for record in records {
            guard let imageData = record.imageData else { continue }
            try archive.addFile(
                path: "images/records/\(record.id.uuidString).\(imageFileExtension(for: imageData))",
                data: imageData
            )
        }

        for option in options {
            guard let imageData = option.imageData else { continue }
            try archive.addFile(
                path: "images/options/\(option.id.uuidString).\(imageFileExtension(for: imageData))",
                data: imageData
            )
        }

        try archive.write(to: url)
    }

    private static func writeHistoryPDF(records: [MealRecord]) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("bitememo-history-\(UUID().uuidString).pdf")
        let pageBounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)

        try renderer.writePDF(to: url) { context in
            var y: CGFloat = 44
            context.beginPage()
            draw("食光记历史", at: CGPoint(x: 44, y: y), font: .boldSystemFont(ofSize: 28))
            y += 44
            draw("导出时间 \(AppFormatters.date(.now))", at: CGPoint(x: 44, y: y), font: .systemFont(ofSize: 12), color: .secondaryLabel)
            y += 36

            for record in records.sorted(by: { $0.date > $1.date }) {
                if y > 760 {
                    context.beginPage()
                    y = 44
                }

                let amount = AppFormatters.currency(record.originalAmount, code: record.originalCurrency)
                draw(record.foodName, at: CGPoint(x: 44, y: y), font: .boldSystemFont(ofSize: 16))
                draw(amount, at: CGPoint(x: 430, y: y), font: .systemFont(ofSize: 14), color: .label)
                y += 22
                draw("\(AppFormatters.shortDate(record.date)) · \(record.wheelTitle) · \(record.mealSlot.title)", at: CGPoint(x: 44, y: y), font: .systemFont(ofSize: 11), color: .secondaryLabel)
                y += 18
                if !record.note.isEmpty {
                    draw(record.note, at: CGPoint(x: 44, y: y), font: .systemFont(ofSize: 12), color: .label)
                    y += 18
                }
                if let data = record.imageData, let image = UIImage(data: data) {
                    image.draw(in: CGRect(x: 44, y: y, width: 88, height: 66))
                    y += 76
                } else {
                    y += 12
                }
                UIColor.separator.setStroke()
                UIBezierPath(rect: CGRect(x: 44, y: y, width: 507, height: 0.5)).stroke()
                y += 16
            }
        }

        return url
    }

    private static func draw(_ text: String, at point: CGPoint, font: UIFont, color: UIColor = .label) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        text.draw(at: point, withAttributes: attributes)
    }

    private static func drawMetricGrid(_ metrics: [(String, String)], top: CGFloat) {
        let columnWidth: CGFloat = 250
        let rowHeight: CGFloat = 54

        for (index, metric) in metrics.enumerated() {
            let column = index % 2
            let row = index / 2
            let origin = CGPoint(
                x: 44 + CGFloat(column) * columnWidth,
                y: top + CGFloat(row) * rowHeight
            )
            UIColor.systemGray5.setFill()
            UIBezierPath(roundedRect: CGRect(x: origin.x, y: origin.y, width: 228, height: 42), cornerRadius: 8).fill()
            draw(metric.0, at: CGPoint(x: origin.x + 12, y: origin.y + 8), font: .systemFont(ofSize: 11), color: .secondaryLabel)
            draw(metric.1, at: CGPoint(x: origin.x + 12, y: origin.y + 22), font: .boldSystemFont(ofSize: 14))
        }
    }

    private static func drawMonthlyBars(
        counts: [Int],
        amounts: [Double],
        currency: String,
        top: CGFloat
    ) {
        let maxCount = max(counts.max() ?? 0, 1)
        let chartRect = CGRect(x: 44, y: top, width: 507, height: 96)
        UIColor.systemGray5.setStroke()
        UIBezierPath(rect: chartRect).stroke()

        let barWidth = chartRect.width / 12
        for index in 0..<12 {
            let count = index < counts.count ? counts[index] : 0
            let height = max(4, CGFloat(count) / CGFloat(maxCount) * (chartRect.height - 24))
            let x = chartRect.minX + CGFloat(index) * barWidth + 8
            let y = chartRect.maxY - height - 18
            let barRect = CGRect(x: x, y: y, width: max(10, barWidth - 16), height: height)
            UIColor(red: 0.88, green: 0.34, blue: 0.25, alpha: 1).setFill()
            UIBezierPath(roundedRect: barRect, cornerRadius: 4).fill()
            draw("\(index + 1)", at: CGPoint(x: x + 2, y: chartRect.maxY - 15), font: .systemFont(ofSize: 8), color: .secondaryLabel)
        }

        let yearlyAmount = amounts.reduce(0, +)
        draw(
            "年度图表金额合计 \(AppFormatters.currency(yearlyAmount, code: currency))",
            at: CGPoint(x: 44, y: top + 110),
            font: .systemFont(ofSize: 11),
            color: .secondaryLabel
        )
    }

    private static func drawShareMetrics(_ metrics: [(String, String)], top: CGFloat) {
        let metricWidth: CGFloat = 392
        let metricHeight: CGFloat = 148
        let columnGap: CGFloat = 40
        let rowGap: CGFloat = 34

        for (index, metric) in metrics.enumerated() {
            let column = index % 2
            let row = index / 2
            let origin = CGPoint(
                x: 116 + CGFloat(column) * (metricWidth + columnGap),
                y: top + CGFloat(row) * (metricHeight + rowGap)
            )
            UIColor(red: 0.96, green: 0.91, blue: 0.84, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(x: origin.x, y: origin.y, width: metricWidth, height: metricHeight), cornerRadius: 24).fill()
            draw(metric.0, at: CGPoint(x: origin.x + 28, y: origin.y + 28), font: .systemFont(ofSize: 26), color: .secondaryLabel)
            draw(metric.1, at: CGPoint(x: origin.x + 28, y: origin.y + 76), font: .boldSystemFont(ofSize: 40))
        }
    }

    private static func drawShareMonthlyBars(counts: [Int], top: CGFloat) {
        let maxCount = max(counts.max() ?? 0, 1)
        let chartRect = CGRect(x: 116, y: top, width: 848, height: 230)
        let barWidth = chartRect.width / 12

        UIColor(red: 0.92, green: 0.86, blue: 0.78, alpha: 1).setStroke()
        UIBezierPath(rect: chartRect).stroke()

        for index in 0..<12 {
            let count = index < counts.count ? counts[index] : 0
            let isPeak = count == maxCount && maxCount > 0
            let height = max(12, CGFloat(count) / CGFloat(maxCount) * (chartRect.height - 58))
            let x = chartRect.minX + CGFloat(index) * barWidth + 18
            let y = chartRect.maxY - height - 40
            let barRect = CGRect(x: x, y: y, width: max(20, barWidth - 36), height: height)
            UIColor(red: isPeak ? 0.88 : 0.22, green: isPeak ? 0.34 : 0.55, blue: isPeak ? 0.25 : 0.51, alpha: 1).setFill()
            UIBezierPath(roundedRect: barRect, cornerRadius: 10).fill()
            draw("\(index + 1)", at: CGPoint(x: x + 6, y: chartRect.maxY - 30), font: .systemFont(ofSize: 18), color: .secondaryLabel)
        }
    }

    private static func drawStatisticsTrendBars(
        trend: [SpendingTrendBucket],
        currency: String,
        budgetGuide: TrendBudgetGuide?,
        top: CGFloat
    ) {
        let buckets = Array(trend.suffix(12))
        let chartRect = CGRect(x: 116, y: top, width: 848, height: 260)
        UIColor(red: 0.92, green: 0.86, blue: 0.78, alpha: 1).setStroke()
        UIBezierPath(rect: chartRect).stroke()

        guard !buckets.isEmpty else {
            draw("暂无趋势数据", at: CGPoint(x: chartRect.midX - 86, y: chartRect.midY - 16), font: .systemFont(ofSize: 28), color: .secondaryLabel)
            return
        }

        let insight = StatisticsCalculator.trendInsight(for: buckets)
        let maxAmount = max(
            buckets.map(\.amount).max() ?? 0,
            insight.averageAmount ?? 0,
            budgetGuide?.amountPerBucket ?? 0,
            1
        )
        let barWidth = chartRect.width / CGFloat(max(buckets.count, 1))

        if let budgetGuide {
            let targetY = chartRect.maxY - CGFloat(budgetGuide.amountPerBucket / maxAmount) * (chartRect.height - 64) - 44
            let path = UIBezierPath()
            path.move(to: CGPoint(x: chartRect.minX, y: targetY))
            path.addLine(to: CGPoint(x: chartRect.maxX, y: targetY))
            path.lineWidth = 2
            path.setLineDash([5, 7], count: 2, phase: 0)
            UIColor(red: 0.46, green: 0.60, blue: 0.31, alpha: 0.85).setStroke()
            path.stroke()
            draw(
                "\(budgetGuide.title) \(AppFormatters.currency(budgetGuide.amountPerBucket, code: currency))",
                at: CGPoint(x: chartRect.minX + 14, y: max(chartRect.minY + 8, targetY - 34)),
                font: .systemFont(ofSize: 20),
                color: UIColor(red: 0.46, green: 0.60, blue: 0.31, alpha: 1)
            )
        }

        if let average = insight.averageAmount {
            let averageY = chartRect.maxY - CGFloat(average / maxAmount) * (chartRect.height - 64) - 44
            let path = UIBezierPath()
            path.move(to: CGPoint(x: chartRect.minX, y: averageY))
            path.addLine(to: CGPoint(x: chartRect.maxX, y: averageY))
            path.lineWidth = 2
            path.setLineDash([8, 8], count: 2, phase: 0)
            UIColor.secondaryLabel.withAlphaComponent(0.55).setStroke()
            path.stroke()
            draw(
                "均线 \(AppFormatters.currency(average, code: currency))",
                at: CGPoint(x: chartRect.maxX - 260, y: max(chartRect.minY + 8, averageY - 34)),
                font: .systemFont(ofSize: 20),
                color: .secondaryLabel
            )
        }

        for (index, bucket) in buckets.enumerated() {
            let height = max(8, CGFloat(bucket.amount / maxAmount) * (chartRect.height - 64))
            let x = chartRect.minX + CGFloat(index) * barWidth + 14
            let y = chartRect.maxY - height - 44
            let barRect = CGRect(x: x, y: y, width: max(18, barWidth - 28), height: height)
            if insight.isAnomalous(bucket) {
                UIColor.systemOrange.setFill()
            } else {
                UIColor(red: 0.88, green: 0.34, blue: 0.25, alpha: 1).setFill()
            }
            UIBezierPath(roundedRect: barRect, cornerRadius: 9).fill()

            if insight.isAnomalous(bucket) {
                draw("!", at: CGPoint(x: x + barRect.width / 2 - 4, y: max(chartRect.minY + 6, y - 28)), font: .boldSystemFont(ofSize: 24), color: .systemOrange)
            }

            let label = bucket.title.replacingOccurrences(of: "2026年", with: "")
            draw(String(label.suffix(4)), at: CGPoint(x: x, y: chartRect.maxY - 32), font: .systemFont(ofSize: 16), color: .secondaryLabel)
        }

        if insight.anomalyCount > 0 {
            draw(
                "\(insight.anomalyCount) 个金额偏高点",
                at: CGPoint(x: 116, y: chartRect.maxY + 22),
                font: .systemFont(ofSize: 24),
                color: .systemOrange
            )
        } else {
            draw(
                "无明显异常峰值",
                at: CGPoint(x: 116, y: chartRect.maxY + 22),
                font: .systemFont(ofSize: 24),
                color: .secondaryLabel
            )
        }

        draw(
            "趋势合计 \(AppFormatters.currency(buckets.reduce(0) { $0 + $1.amount }, code: currency))",
            at: CGPoint(x: 116, y: chartRect.maxY + 54),
            font: .systemFont(ofSize: 24),
            color: .secondaryLabel
        )
    }

    private static func drawShareDistribution(
        items: [(String, Int)],
        top: CGFloat,
        tint: UIColor
    ) {
        let rows = Array(items.prefix(5))
        guard !rows.isEmpty else {
            draw("暂无数据", at: CGPoint(x: 116, y: top), font: .systemFont(ofSize: 28), color: .secondaryLabel)
            return
        }

        let maxCount = max(rows.map(\.1).max() ?? 0, 1)
        for (index, item) in rows.enumerated() {
            let y = top + CGFloat(index) * 44
            draw(item.0, at: CGPoint(x: 116, y: y), font: .systemFont(ofSize: 25), color: .secondaryLabel)
            let barWidth = CGFloat(item.1) / CGFloat(maxCount) * 520
            tint.setFill()
            UIBezierPath(roundedRect: CGRect(x: 318, y: y + 7, width: max(12, barWidth), height: 18), cornerRadius: 9).fill()
            draw("\(item.1)", at: CGPoint(x: 866, y: y), font: .boldSystemFont(ofSize: 25))
        }
    }

    private static func escapeCSV(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        if escaped.contains(",") || escaped.contains("\n") || escaped.contains("\"") {
            return "\"\(escaped)\""
        }
        return escaped
    }

    private static func imageFileExtension(for data: Data) -> String {
        let bytes = [UInt8](data.prefix(12))
        if bytes.starts(with: [0xFF, 0xD8]) {
            return "jpg"
        }
        if bytes.starts(with: [0x89, 0x50, 0x4E, 0x47]) {
            return "png"
        }
        if bytes.starts(with: [0x47, 0x49, 0x46]) {
            return "gif"
        }
        if bytes.count >= 12,
           bytes[4] == 0x66,
           bytes[5] == 0x74,
           bytes[6] == 0x79,
           bytes[7] == 0x70,
           bytes[8] == 0x68,
           bytes[9] == 0x65,
           bytes[10] == 0x69 {
            return "heic"
        }
        return "image"
    }
}

private struct StoredZipArchive {
    private struct Entry {
        let pathData: Data
        let data: Data
        let crc32: UInt32
        let localHeaderOffset: UInt32
    }

    private enum ArchiveError: LocalizedError {
        case fileNameTooLong
        case fileTooLarge
        case archiveTooLarge
        case tooManyFiles

        var errorDescription: String? {
            switch self {
            case .fileNameTooLong:
                return "导出文件名过长"
            case .fileTooLarge:
                return "单个导出文件过大"
            case .archiveTooLarge:
                return "导出数据包过大"
            case .tooManyFiles:
                return "导出文件数量过多"
            }
        }
    }

    private var entries: [Entry] = []
    private var body = Data()

    mutating func addFile(path: String, data: Data) throws {
        guard let pathData = path.data(using: .utf8), pathData.count <= Int(UInt16.max) else {
            throw ArchiveError.fileNameTooLong
        }
        guard data.count <= Int(UInt32.max) else {
            throw ArchiveError.fileTooLarge
        }
        guard body.count <= Int(UInt32.max) else {
            throw ArchiveError.archiveTooLarge
        }

        let crc32 = Self.crc32(for: data)
        let offset = UInt32(body.count)
        let size = UInt32(data.count)

        body.appendLittleEndian(UInt32(0x04034B50))
        body.appendLittleEndian(UInt16(20))
        body.appendLittleEndian(UInt16(0x0800))
        body.appendLittleEndian(UInt16(0))
        body.appendLittleEndian(UInt16(0))
        body.appendLittleEndian(UInt16(33))
        body.appendLittleEndian(crc32)
        body.appendLittleEndian(size)
        body.appendLittleEndian(size)
        body.appendLittleEndian(UInt16(pathData.count))
        body.appendLittleEndian(UInt16(0))
        body.append(pathData)
        body.append(data)

        entries.append(Entry(pathData: pathData, data: data, crc32: crc32, localHeaderOffset: offset))
    }

    mutating func write(to url: URL) throws {
        guard entries.count <= Int(UInt16.max) else {
            throw ArchiveError.tooManyFiles
        }

        let centralDirectoryOffset = body.count
        var centralDirectory = Data()
        for entry in entries {
            guard entry.data.count <= Int(UInt32.max) else {
                throw ArchiveError.fileTooLarge
            }
            let size = UInt32(entry.data.count)

            centralDirectory.appendLittleEndian(UInt32(0x02014B50))
            centralDirectory.appendLittleEndian(UInt16(20))
            centralDirectory.appendLittleEndian(UInt16(20))
            centralDirectory.appendLittleEndian(UInt16(0x0800))
            centralDirectory.appendLittleEndian(UInt16(0))
            centralDirectory.appendLittleEndian(UInt16(0))
            centralDirectory.appendLittleEndian(UInt16(33))
            centralDirectory.appendLittleEndian(entry.crc32)
            centralDirectory.appendLittleEndian(size)
            centralDirectory.appendLittleEndian(size)
            centralDirectory.appendLittleEndian(UInt16(entry.pathData.count))
            centralDirectory.appendLittleEndian(UInt16(0))
            centralDirectory.appendLittleEndian(UInt16(0))
            centralDirectory.appendLittleEndian(UInt16(0))
            centralDirectory.appendLittleEndian(UInt16(0))
            centralDirectory.appendLittleEndian(UInt32(0))
            centralDirectory.appendLittleEndian(entry.localHeaderOffset)
            centralDirectory.append(entry.pathData)
        }

        guard centralDirectoryOffset <= Int(UInt32.max),
              centralDirectory.count <= Int(UInt32.max) else {
            throw ArchiveError.archiveTooLarge
        }

        body.append(centralDirectory)
        body.appendLittleEndian(UInt32(0x06054B50))
        body.appendLittleEndian(UInt16(0))
        body.appendLittleEndian(UInt16(0))
        body.appendLittleEndian(UInt16(entries.count))
        body.appendLittleEndian(UInt16(entries.count))
        body.appendLittleEndian(UInt32(centralDirectory.count))
        body.appendLittleEndian(UInt32(centralDirectoryOffset))
        body.appendLittleEndian(UInt16(0))
        try body.write(to: url, options: .atomic)
    }

    private static func crc32(for data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                let mask = UInt32(bitPattern: -Int32(crc & 1))
                crc = (crc >> 1) ^ (0xEDB8_8320 & mask)
            }
        }
        return ~crc
    }
}

private extension Data {
    mutating func appendLittleEndian<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { bytes in
            append(contentsOf: bytes)
        }
    }
}
