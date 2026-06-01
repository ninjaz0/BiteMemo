import Foundation
import SwiftData
import XCTest
@testable import BiteMemo

@MainActor
final class BackupServiceTests: XCTestCase {
    func testBackupRoundTripRestoresCoreData() throws {
        let sourceContext = try makeContext()
        let wheel = Wheel(title: "旅行", kind: .custom, sortIndex: 9)
        let option = WheelOption(title: "拉面", tags: ["日本"], defaultWeight: 1.4, wheel: wheel)
        let record = MealRecord(
            foodName: "拉面",
            wheelTitle: "旅行",
            wheelKind: .custom,
            wheelID: wheel.id,
            optionID: option.id,
            originalAmount: 1200,
            originalCurrency: "JPY",
            convertedAmount: 58,
            statisticsCurrency: "CNY",
            exchangeRate: 0.048,
            tags: ["日本"]
        )
        let settings = CurrencySettings(
            defaultEntryCurrency: "JPY",
            statisticsCurrency: "CNY",
            weeklyBudgetAmount: 800,
            monthlyBudgetAmount: 3200,
            quarterlyBudgetAmount: 9000,
            budgetAlertEnabled: true,
            budgetAlertThreshold: 0.9,
            budgetAlertSentKeys: ["week-2026-W22-nearLimit"]
        )
        let rate = ExchangeRateSnapshot(baseCurrency: "JPY", targetCurrency: "CNY", rate: 0.048, rateDate: .now)
        let budgetRule = BudgetRule(
            scope: .tag,
            targetValue: "日本",
            monthlyLimitAmount: 600,
            currency: "CNY"
        )

        sourceContext.insert(wheel)
        sourceContext.insert(option)
        sourceContext.insert(record)
        sourceContext.insert(settings)
        sourceContext.insert(rate)
        sourceContext.insert(budgetRule)
        try sourceContext.save()

        let data = try BackupService.makeJSONData(context: sourceContext)
        let targetContext = try makeContext()
        try BackupService.importPayload(data: data, context: targetContext)

        let importedWheels = try targetContext.fetch(FetchDescriptor<Wheel>())
        let importedOptions = try targetContext.fetch(FetchDescriptor<WheelOption>())
        let importedRecords = try targetContext.fetch(FetchDescriptor<MealRecord>())
        let importedSettings = try targetContext.fetch(FetchDescriptor<CurrencySettings>())
        let importedRates = try targetContext.fetch(FetchDescriptor<ExchangeRateSnapshot>())
        let importedBudgetRules = try targetContext.fetch(FetchDescriptor<BudgetRule>())

        XCTAssertEqual(importedWheels.count, 1)
        XCTAssertEqual(importedOptions.count, 1)
        XCTAssertEqual(importedRecords.count, 1)
        XCTAssertEqual(importedSettings.first?.defaultEntryCurrency, "JPY")
        XCTAssertEqual(importedSettings.first?.weeklyBudgetAmount, 800)
        XCTAssertEqual(importedSettings.first?.monthlyBudgetAmount, 3200)
        XCTAssertEqual(importedSettings.first?.quarterlyBudgetAmount, 9000)
        XCTAssertEqual(importedSettings.first?.budgetAlertEnabled, true)
        XCTAssertEqual(importedSettings.first?.budgetAlertThreshold, 0.9)
        XCTAssertEqual(importedSettings.first?.budgetAlertSentKeys, ["week-2026-W22-nearLimit"])
        XCTAssertEqual(importedRates.first?.targetCurrency, "CNY")
        XCTAssertEqual(importedBudgetRules.first?.targetValue, "日本")
        XCTAssertEqual(importedBudgetRules.first?.monthlyLimitAmount, 600)
    }

    func testHistoryExportCreatesZipPackageWithImagesAndRateMetadata() throws {
        let context = try makeContext()
        let imageData = Data([0xFF, 0xD8, 0xFF, 0xD9])
        let wheel = Wheel(title: "手动汇率轮", kind: .normal, sortIndex: 1)
        let option = WheelOption(title: "越南粉", imageData: imageData, wheel: wheel)
        let record = MealRecord(
            foodName: "越南粉",
            wheelTitle: wheel.title,
            wheelKind: .normal,
            wheelID: wheel.id,
            optionID: option.id,
            originalAmount: 12,
            originalCurrency: "USD",
            convertedAmount: 86.4,
            statisticsCurrency: "CNY",
            exchangeRate: 7.2,
            exchangeRateDate: .now,
            exchangeRateSource: "Manual Override",
            exchangeRateIsManual: true,
            tags: ["测试"],
            imageData: imageData
        )

        context.insert(wheel)
        context.insert(option)
        context.insert(record)
        try context.save()

        let urls = try BackupService.writeHistoryFiles(context: context)
        let zipURL = try XCTUnwrap(urls.first { $0.pathExtension == "zip" })
        let csvURL = try XCTUnwrap(urls.first { $0.lastPathComponent == "bitememo-history.csv" })

        let zipData = try Data(contentsOf: zipURL)
        XCTAssertEqual(Array(zipData.prefix(4)), [0x50, 0x4B, 0x03, 0x04])
        XCTAssertNotNil(zipData.range(of: Data("bitememo-history.pdf".utf8)))
        XCTAssertNotNil(zipData.range(of: Data("bitememo-backup.json".utf8)))
        XCTAssertNotNil(zipData.range(of: Data("bitememo-history.csv".utf8)))
        XCTAssertNotNil(zipData.range(of: Data("images/records/\(record.id.uuidString).jpg".utf8)))
        XCTAssertNotNil(zipData.range(of: Data("images/options/\(option.id.uuidString).jpg".utf8)))

        let csv = try XCTUnwrap(String(data: Data(contentsOf: csvURL), encoding: .utf8))
        XCTAssertTrue(csv.contains("rateSource"))
        XCTAssertTrue(csv.contains("rateIsManual"))
        XCTAssertTrue(csv.contains("Manual Override"))
        XCTAssertTrue(csv.contains("true"))
    }

    func testAnnualReportExportCreatesPDF() throws {
        let report = makeAnnualReport()

        let url = try BackupService.writeAnnualReportPDF(report: report)
        let data = try Data(contentsOf: url)

        XCTAssertEqual(Array(data.prefix(4)), [0x25, 0x50, 0x44, 0x46])
        XCTAssertTrue(url.lastPathComponent.contains("annual-report-2026"))
        XCTAssertGreaterThan(data.count, 1000)
    }

    func testAnnualReportShareImageCreatesPNG() throws {
        let report = makeAnnualReport()

        let url = try BackupService.writeAnnualReportShareImage(report: report)
        let data = try Data(contentsOf: url)

        XCTAssertEqual(Array(data.prefix(8)), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        XCTAssertTrue(url.lastPathComponent.contains("annual-report-2026"))
        XCTAssertGreaterThan(data.count, 10_000)
    }

    func testStatisticsChartsImageCreatesPNG() throws {
        let trend = [
            SpendingTrendBucket(
                startDate: Date(timeIntervalSince1970: 1_767_225_600),
                title: "2026年1月",
                amount: 88,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            ),
            SpendingTrendBucket(
                startDate: Date(timeIntervalSince1970: 1_769_904_000),
                title: "2026年2月",
                amount: 42,
                pricedRecordCount: 1,
                missingAmountCount: 1,
                missingRateCount: 0
            )
        ]

        let url = try BackupService.writeStatisticsChartsImage(
            trend: trend,
            displayCurrency: "CNY",
            budgetGuide: TrendBudgetGuide(amountPerBucket: 50, title: "月预算线", cycle: .month),
            wheelDistribution: [("正常", 2), ("大吃", 1)],
            currencyDistribution: [("CNY", 2), ("USD", 1)]
        )
        let data = try Data(contentsOf: url)

        XCTAssertEqual(Array(data.prefix(8)), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        XCTAssertTrue(url.lastPathComponent.contains("statistics-charts"))
        XCTAssertGreaterThan(data.count, 10_000)
    }

    private func makeContext() throws -> ModelContext {
        let schema = Schema([
            Wheel.self,
            WheelOption.self,
            MealRecord.self,
            BudgetRule.self,
            CurrencySettings.self,
            ExchangeRateSnapshot.self
        ])
        let configuration = ModelConfiguration(
            "BackupServiceTests-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return ModelContext(container)
    }

    private func makeAnnualReport() -> YearlyFoodReport {
        let records = [
            MealRecord(
                foodName: "寿司",
                wheelTitle: "大吃",
                wheelKind: .feast,
                originalAmount: 88,
                originalCurrency: "CNY",
                convertedAmount: 88,
                statisticsCurrency: "CNY",
                tags: ["海鲜"]
            )
        ]
        return YearlyFoodReport(
            year: 2026,
            records: records,
            displayCurrency: "CNY",
            totalConvertedAmount: 88,
            pricedRecordCount: 1,
            missingAmountCount: 0,
            missingRateCount: 0,
            topFoodName: "寿司",
            topWheelTitle: "大吃",
            topTag: "海鲜",
            ecoCount: 0,
            feastCount: 1,
            currencyDistribution: [("CNY", 1)],
            monthlyRecordCounts: [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            monthlyConvertedAmounts: [88, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        )
    }
}
