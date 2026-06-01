import XCTest
@testable import BiteMemo

final class StatisticsCalculatorTests: XCTestCase {
    func testSummaryAggregatesAmountsAndMissingCounts() {
        let usdCny = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7,
            rateDate: .now
        )
        let records = [
            MealRecord(
                foodName: "面条",
                wheelTitle: "正常",
                wheelKind: .normal,
                originalAmount: 20,
                originalCurrency: "CNY",
                convertedAmount: 20,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "汉堡",
                wheelTitle: "大吃",
                wheelKind: .feast,
                originalAmount: 10,
                originalCurrency: "USD"
            ),
            MealRecord(
                foodName: "食堂",
                wheelTitle: "eco",
                wheelKind: .eco
            )
        ]

        let summary = StatisticsCalculator.summary(
            records: records,
            period: .all,
            displayCurrency: "CNY",
            rates: [usdCny]
        )

        XCTAssertEqual(summary.totalConvertedAmount, 90, accuracy: 0.001)
        XCTAssertEqual(summary.pricedRecordCount, 2)
        XCTAssertEqual(summary.missingAmountCount, 1)
        XCTAssertEqual(summary.ecoCount, 1)
    }

    func testYearlyReportScopesRecordsAndBuildsHighlights() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        let usdCny = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7,
            rateDate: .now
        )
        let records = [
            MealRecord(
                foodName: "寿司",
                wheelTitle: "大吃",
                wheelKind: .feast,
                date: date(year: 2026, month: 1, day: 10, calendar: calendar),
                originalAmount: 10,
                originalCurrency: "USD",
                tags: ["海鲜"]
            ),
            MealRecord(
                foodName: "寿司",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 1, day: 11, calendar: calendar),
                originalAmount: 20,
                originalCurrency: "CNY",
                convertedAmount: 20,
                statisticsCurrency: "CNY",
                tags: ["海鲜"]
            ),
            MealRecord(
                foodName: "食堂",
                wheelTitle: "eco",
                wheelKind: .eco,
                date: date(year: 2026, month: 5, day: 2, calendar: calendar),
                originalAmount: nil,
                originalCurrency: "CNY",
                tags: ["工作日"]
            ),
            MealRecord(
                foodName: "去年饭",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2025, month: 12, day: 31, calendar: calendar),
                originalAmount: 99,
                originalCurrency: "CNY",
                convertedAmount: 99,
                statisticsCurrency: "CNY"
            )
        ]

        let report = StatisticsCalculator.yearlyReport(
            records: records,
            year: 2026,
            displayCurrency: "CNY",
            rates: [usdCny],
            calendar: calendar
        )

        XCTAssertEqual(report.records.count, 3)
        XCTAssertEqual(report.totalConvertedAmount, 90, accuracy: 0.001)
        XCTAssertEqual(report.pricedRecordCount, 2)
        XCTAssertEqual(report.missingAmountCount, 1)
        XCTAssertEqual(report.topFoodName, "寿司")
        XCTAssertEqual(report.topTag, "海鲜")
        XCTAssertEqual(report.ecoCount, 1)
        XCTAssertEqual(report.feastCount, 1)
        XCTAssertEqual(report.monthlyRecordCounts[0], 2)
        XCTAssertEqual(report.monthlyRecordCounts[4], 1)
        XCTAssertEqual(report.mostActiveMonthTitle, "1月")
    }

    func testSummarySupportsCustomDateInterval() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let start = date(year: 2026, month: 5, day: 10, calendar: calendar)
        let end = date(year: 2026, month: 5, day: 13, calendar: calendar)
        let records = [
            MealRecord(
                foodName: "太早",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 9, calendar: calendar),
                originalAmount: 10,
                originalCurrency: "CNY",
                convertedAmount: 10,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "面条",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: start,
                originalAmount: 20,
                originalCurrency: "CNY",
                convertedAmount: 20,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "饺子",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 12, calendar: calendar),
                originalAmount: nil,
                originalCurrency: "CNY"
            ),
            MealRecord(
                foodName: "太晚",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 14, calendar: calendar),
                originalAmount: 30,
                originalCurrency: "CNY",
                convertedAmount: 30,
                statisticsCurrency: "CNY"
            )
        ]

        let summary = StatisticsCalculator.summary(
            records: records,
            period: .custom,
            displayCurrency: "CNY",
            rates: [],
            customInterval: DateInterval(start: start, end: end),
            calendar: calendar
        )

        XCTAssertEqual(summary.records.map(\.foodName), ["面条", "饺子"])
        XCTAssertEqual(summary.totalConvertedAmount, 20, accuracy: 0.001)
        XCTAssertEqual(summary.missingAmountCount, 1)
    }

    func testStatisticsComparisonUsesPreviousPeriod() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 5, day: 22, calendar: calendar)
        let usdCny = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7,
            rateDate: now
        )
        let records = [
            MealRecord(
                foodName: "本月面",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 10, calendar: calendar),
                originalAmount: 80,
                originalCurrency: "CNY",
                convertedAmount: 80,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "本月汉堡",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 11, calendar: calendar),
                originalAmount: 10,
                originalCurrency: "USD"
            ),
            MealRecord(
                foodName: "上月饭",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 4, day: 12, calendar: calendar),
                originalAmount: 90,
                originalCurrency: "CNY",
                convertedAmount: 90,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "更早",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 3, day: 12, calendar: calendar),
                originalAmount: 999,
                originalCurrency: "CNY",
                convertedAmount: 999,
                statisticsCurrency: "CNY"
            )
        ]

        let comparison = try XCTUnwrap(StatisticsCalculator.comparison(
            records: records,
            period: .month,
            displayCurrency: "CNY",
            rates: [usdCny],
            now: now,
            calendar: calendar
        ))

        XCTAssertEqual(comparison.current.records.map(\.foodName).sorted(), ["本月汉堡", "本月面"])
        XCTAssertEqual(comparison.previous.records.map(\.foodName), ["上月饭"])
        XCTAssertEqual(comparison.current.totalConvertedAmount, 150, accuracy: 0.001)
        XCTAssertEqual(comparison.previous.totalConvertedAmount, 90, accuracy: 0.001)
        XCTAssertEqual(comparison.amountDelta, 60, accuracy: 0.001)
        XCTAssertEqual(comparison.recordCountDelta, 1)
        XCTAssertEqual(try XCTUnwrap(comparison.averageAmountDelta), -15, accuracy: 0.001)
        XCTAssertEqual(comparison.previousInterval.start, date(year: 2026, month: 4, day: 1, calendar: calendar))
        XCTAssertEqual(comparison.previousInterval.end, date(year: 2026, month: 5, day: 1, calendar: calendar))
    }

    func testMonthlyBudgetStatusUsesCurrentMonthAndFlagsLimits() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 5, day: 22, calendar: calendar)

        let records = [
            MealRecord(
                foodName: "面条",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 1, calendar: calendar),
                originalAmount: 40,
                originalCurrency: "CNY",
                convertedAmount: 40,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "寿司",
                wheelTitle: "大吃",
                wheelKind: .feast,
                date: date(year: 2026, month: 5, day: 20, calendar: calendar),
                originalAmount: 45,
                originalCurrency: "CNY",
                convertedAmount: 45,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "上月饭",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 4, day: 30, calendar: calendar),
                originalAmount: 90,
                originalCurrency: "CNY",
                convertedAmount: 90,
                statisticsCurrency: "CNY"
            )
        ]

        let status = StatisticsCalculator.monthlyBudgetStatus(
            records: records,
            monthlyBudgetAmount: 100,
            displayCurrency: "CNY",
            rates: [],
            now: now,
            calendar: calendar
        )

        let unwrappedStatus = try XCTUnwrap(status)
        XCTAssertEqual(unwrappedStatus.spentAmount, 85, accuracy: 0.001)
        XCTAssertEqual(unwrappedStatus.remainingAmount, 15, accuracy: 0.001)
        XCTAssertEqual(unwrappedStatus.usageRatio, 0.85, accuracy: 0.001)
        XCTAssertEqual(unwrappedStatus.isNearLimit, true)
        XCTAssertEqual(unwrappedStatus.isOverBudget, false)

        let overBudget = StatisticsCalculator.monthlyBudgetStatus(
            records: records,
            monthlyBudgetAmount: 80,
            displayCurrency: "CNY",
            rates: [],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(try XCTUnwrap(overBudget).isOverBudget, true)
    }

    func testBudgetStatusSupportsWeekAndQuarterCycles() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 5, day: 22, calendar: calendar)

        let records = [
            MealRecord(
                foodName: "周内饭",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 20, calendar: calendar),
                originalAmount: 30,
                originalCurrency: "CNY",
                convertedAmount: 30,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "季度饭",
                wheelTitle: "大吃",
                wheelKind: .feast,
                date: date(year: 2026, month: 4, day: 2, calendar: calendar),
                originalAmount: 70,
                originalCurrency: "CNY",
                convertedAmount: 70,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "同月但非本周",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 1, calendar: calendar),
                originalAmount: 60,
                originalCurrency: "CNY",
                convertedAmount: 60,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "上季度饭",
                wheelTitle: "eco",
                wheelKind: .eco,
                date: date(year: 2026, month: 3, day: 31, calendar: calendar),
                originalAmount: 90,
                originalCurrency: "CNY",
                convertedAmount: 90,
                statisticsCurrency: "CNY"
            )
        ]

        let weekly = try XCTUnwrap(StatisticsCalculator.budgetStatus(
            records: records,
            cycle: .week,
            limitAmount: 50,
            displayCurrency: "CNY",
            rates: [],
            now: now,
            calendar: calendar
        ))
        XCTAssertEqual(weekly.spentAmount, 30, accuracy: 0.001)
        XCTAssertEqual(weekly.remainingAmount, 20, accuracy: 0.001)
        XCTAssertEqual(weekly.cycle, .week)

        let quarterly = try XCTUnwrap(StatisticsCalculator.budgetStatus(
            records: records,
            cycle: .quarter,
            limitAmount: 150,
            displayCurrency: "CNY",
            rates: [],
            now: now,
            calendar: calendar
        ))
        XCTAssertEqual(quarterly.spentAmount, 160, accuracy: 0.001)
        XCTAssertEqual(quarterly.isOverBudget, true)
        XCTAssertEqual(Set(quarterly.summary.records.map(\.foodName)), Set(["周内饭", "季度饭", "同月但非本周"]))
    }

    func testBudgetNotificationPendingAlertsDeduplicateByCyclePeriodAndLevel() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 5, day: 22, calendar: calendar)
        let records = [
            MealRecord(
                foodName: "周内饭",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 20, calendar: calendar),
                originalAmount: 85,
                originalCurrency: "CNY",
                convertedAmount: 85,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "月内饭",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 10, calendar: calendar),
                originalAmount: 35,
                originalCurrency: "CNY",
                convertedAmount: 35,
                statisticsCurrency: "CNY"
            )
        ]
        let limits: [BudgetCycle: Double] = [
            .week: 100,
            .month: 100,
            .quarter: 300
        ]
        let statuses = try BudgetCycle.allCases.map { cycle in
            try XCTUnwrap(StatisticsCalculator.budgetStatus(
                records: records,
                cycle: cycle,
                limitAmount: limits[cycle],
                displayCurrency: "CNY",
                rates: [],
                now: now,
                calendar: calendar
            ))
        }

        let alerts = BudgetNotificationService.pendingAlerts(
            for: statuses,
            threshold: 0.8,
            sentKeys: [],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(alerts.map(\.cycle), [.week, .month])
        XCTAssertEqual(alerts.map(\.level), [.nearLimit, .overBudget])

        let deduplicated = BudgetNotificationService.pendingAlerts(
            for: statuses,
            threshold: 0.8,
            sentKeys: [try XCTUnwrap(alerts.first?.key)],
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(deduplicated.map(\.cycle), [.month])
        XCTAssertTrue(BudgetNotificationService.mergedSentKeys(existing: [alerts[0].key], scheduled: [alerts[0].key, alerts[1].key]).contains(alerts[1].key))
    }

    func testMonthlyBudgetRuleStatusesTrackScopesAndLimits() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 5, day: 22, calendar: calendar)
        let usdCny = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7,
            rateDate: now
        )
        let records = [
            MealRecord(
                foodName: "寿司",
                wheelTitle: "大吃",
                wheelKind: .feast,
                date: date(year: 2026, month: 5, day: 20, calendar: calendar),
                mealSlot: .dinner,
                originalAmount: 10,
                originalCurrency: "USD",
                tags: ["海鲜"]
            ),
            MealRecord(
                foodName: "烤鱼",
                wheelTitle: "大吃",
                wheelKind: .feast,
                date: date(year: 2026, month: 5, day: 21, calendar: calendar),
                mealSlot: .dinner,
                originalAmount: 35,
                originalCurrency: "CNY",
                convertedAmount: 35,
                statisticsCurrency: "CNY",
                tags: ["海鲜"]
            ),
            MealRecord(
                foodName: "食堂",
                wheelTitle: "eco",
                wheelKind: .eco,
                date: date(year: 2026, month: 5, day: 22, calendar: calendar),
                mealSlot: .lunch,
                originalAmount: nil,
                originalCurrency: "CNY",
                tags: ["工作日"]
            ),
            MealRecord(
                foodName: "上月大餐",
                wheelTitle: "大吃",
                wheelKind: .feast,
                date: date(year: 2026, month: 4, day: 30, calendar: calendar),
                originalAmount: 999,
                originalCurrency: "CNY",
                convertedAmount: 999,
                statisticsCurrency: "CNY",
                tags: ["海鲜"]
            )
        ]
        let rules = [
            BudgetRule(
                scope: .wheelKind,
                targetValue: WheelKind.feast.rawValue,
                monthlyLimitAmount: 100,
                currency: "CNY"
            ),
            BudgetRule(
                scope: .tag,
                targetValue: "海鲜",
                monthlyLimitAmount: 90,
                currency: "CNY"
            ),
            BudgetRule(
                scope: .mealSlot,
                targetValue: MealSlot.lunch.rawValue,
                monthlyLimitAmount: 30,
                currency: "CNY"
            )
        ]

        let statuses = StatisticsCalculator.monthlyBudgetRuleStatuses(
            records: records,
            rules: rules,
            displayCurrency: "CNY",
            rates: [usdCny],
            now: now,
            calendar: calendar
        )

        let feast = try XCTUnwrap(statuses.first { $0.title == "转盘分类 · 大吃" })
        XCTAssertEqual(feast.spentAmount, 105, accuracy: 0.001)
        XCTAssertEqual(feast.pricedRecordCount, 2)
        XCTAssertEqual(feast.isOverBudget, true)

        let seafood = try XCTUnwrap(statuses.first { $0.title == "标签 · 海鲜" })
        XCTAssertEqual(seafood.spentAmount, 105, accuracy: 0.001)
        XCTAssertEqual(seafood.isNearLimit, false)
        XCTAssertEqual(seafood.isOverBudget, true)

        let lunch = try XCTUnwrap(statuses.first { $0.title == "餐别 · 午餐" })
        XCTAssertEqual(lunch.spentAmount, 0, accuracy: 0.001)
        XCTAssertEqual(lunch.missingAmountCount, 1)
    }

    func testSpendingTrendBucketsAggregateAmountsAndMissingStates() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 5, day: 22, calendar: calendar)
        let usdCny = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7,
            rateDate: now
        )
        let records = [
            MealRecord(
                foodName: "面条",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 1, calendar: calendar),
                originalAmount: 20,
                originalCurrency: "CNY",
                convertedAmount: 20,
                statisticsCurrency: "CNY"
            ),
            MealRecord(
                foodName: "汉堡",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 1, calendar: calendar),
                originalAmount: 10,
                originalCurrency: "USD"
            ),
            MealRecord(
                foodName: "食堂",
                wheelTitle: "eco",
                wheelKind: .eco,
                date: date(year: 2026, month: 5, day: 2, calendar: calendar),
                originalAmount: nil,
                originalCurrency: "CNY"
            ),
            MealRecord(
                foodName: "上月饭",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 4, day: 30, calendar: calendar),
                originalAmount: 99,
                originalCurrency: "CNY",
                convertedAmount: 99,
                statisticsCurrency: "CNY"
            )
        ]

        let trend = StatisticsCalculator.spendingTrend(
            records: records,
            period: .month,
            displayCurrency: "CNY",
            rates: [usdCny],
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(trend.count, 2)
        XCTAssertEqual(trend[0].title, "5月1日")
        XCTAssertEqual(trend[0].amount, 90, accuracy: 0.001)
        XCTAssertEqual(trend[0].pricedRecordCount, 2)
        XCTAssertEqual(trend[0].recordCount, 2)
        XCTAssertEqual(trend[1].title, "5月2日")
        XCTAssertEqual(trend[1].missingAmountCount, 1)

        let yearlyTrend = StatisticsCalculator.spendingTrend(
            records: records,
            period: .year,
            displayCurrency: "CNY",
            rates: [usdCny],
            now: now,
            calendar: calendar
        )

        XCTAssertEqual(yearlyTrend.map(\.title), ["2026年4月", "2026年5月"])
        XCTAssertEqual(yearlyTrend[0].amount, 99, accuracy: 0.001)
        XCTAssertEqual(yearlyTrend[1].amount, 90, accuracy: 0.001)
    }

    func testRecordsInTrendBucketUsesDayAndMonthIntervals() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let records = [
            MealRecord(
                foodName: "早餐",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 5, day: 1, calendar: calendar)
            ),
            MealRecord(
                foodName: "晚餐",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: calendar.date(
                    byAdding: .hour,
                    value: 20,
                    to: date(year: 2026, month: 5, day: 1, calendar: calendar)
                )!
            ),
            MealRecord(
                foodName: "下月",
                wheelTitle: "正常",
                wheelKind: .normal,
                date: date(year: 2026, month: 6, day: 1, calendar: calendar)
            )
        ]

        let dayRecords = StatisticsCalculator.recordsInTrendBucket(
            records: records,
            startDate: date(year: 2026, month: 5, day: 1, calendar: calendar),
            component: .day,
            calendar: calendar
        )
        XCTAssertEqual(dayRecords.map(\.foodName), ["晚餐", "早餐"])

        let monthRecords = StatisticsCalculator.recordsInTrendBucket(
            records: records,
            startDate: date(year: 2026, month: 5, day: 1, calendar: calendar),
            component: .month,
            calendar: calendar
        )
        XCTAssertEqual(monthRecords.map(\.foodName), ["晚餐", "早餐"])
    }

    func testTrendInsightComputesAverageAndAnomalies() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let trend = [
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 1, calendar: calendar),
                title: "5月1日",
                amount: 20,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            ),
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 2, calendar: calendar),
                title: "5月2日",
                amount: 30,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            ),
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 3, calendar: calendar),
                title: "5月3日",
                amount: 100,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            ),
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 4, calendar: calendar),
                title: "5月4日",
                amount: 0,
                pricedRecordCount: 0,
                missingAmountCount: 1,
                missingRateCount: 0
            )
        ]

        let insight = StatisticsCalculator.trendInsight(for: trend)

        XCTAssertEqual(try XCTUnwrap(insight.averageAmount), 50, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(insight.anomalyThreshold), 75, accuracy: 0.001)
        XCTAssertEqual(insight.anomalyCount, 1)
        XCTAssertFalse(insight.isAnomalous(trend[0]))
        XCTAssertTrue(insight.isAnomalous(trend[2]))
        XCTAssertFalse(insight.isAnomalous(trend[3]))
    }

    func testTrendInsightRequiresComparableBucketsBeforeFlaggingAnomalies() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let trend = [
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 1, calendar: calendar),
                title: "5月1日",
                amount: 20,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            ),
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 2, calendar: calendar),
                title: "5月2日",
                amount: 100,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            )
        ]

        let insight = StatisticsCalculator.trendInsight(for: trend)

        XCTAssertEqual(try XCTUnwrap(insight.averageAmount), 60, accuracy: 0.001)
        XCTAssertNil(insight.anomalyThreshold)
        XCTAssertEqual(insight.anomalyCount, 0)
    }

    func testTrendBudgetGuideUsesMatchingPeriodBudget() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 1, day: 15, calendar: calendar)
        let summary = StatisticsSummary(
            records: [],
            displayCurrency: "CNY",
            totalConvertedAmount: 0,
            pricedRecordCount: 0,
            missingAmountCount: 0,
            missingRateCount: 0,
            topFoodName: nil,
            ecoCount: 0,
            wheelDistribution: [],
            currencyDistribution: []
        )
        let weeklyStatus = BudgetStatus(cycle: .week, summary: summary, limitAmount: 70)
        let monthlyStatus = BudgetStatus(cycle: .month, summary: summary, limitAmount: 310)

        let dayGuide = try XCTUnwrap(StatisticsCalculator.trendBudgetGuide(
            period: .day,
            budgetStatuses: [monthlyStatus, weeklyStatus],
            now: now,
            calendar: calendar
        ))
        XCTAssertEqual(dayGuide.amountPerBucket, 10, accuracy: 0.001)
        XCTAssertEqual(dayGuide.title, "本周日目标")
        XCTAssertEqual(dayGuide.cycle, .week)

        let monthGuide = try XCTUnwrap(StatisticsCalculator.trendBudgetGuide(
            period: .month,
            budgetStatuses: [monthlyStatus],
            now: now,
            calendar: calendar
        ))
        XCTAssertEqual(monthGuide.amountPerBucket, 10, accuracy: 0.001)
        XCTAssertEqual(monthGuide.title, "本月日目标")

        let yearGuide = try XCTUnwrap(StatisticsCalculator.trendBudgetGuide(
            period: .year,
            budgetStatuses: [monthlyStatus],
            now: now,
            calendar: calendar
        ))
        XCTAssertEqual(yearGuide.amountPerBucket, 310, accuracy: 0.001)
        XCTAssertEqual(yearGuide.title, "月预算线")

        let monthFallbackGuide = try XCTUnwrap(StatisticsCalculator.trendBudgetGuide(
            period: .month,
            budgetStatuses: [weeklyStatus],
            now: now,
            calendar: calendar
        ))
        XCTAssertEqual(monthFallbackGuide.amountPerBucket, 10, accuracy: 0.001)
        XCTAssertEqual(monthFallbackGuide.title, "本周日目标")

        XCTAssertNil(StatisticsCalculator.trendBudgetGuide(
            period: .custom,
            budgetStatuses: [weeklyStatus, monthlyStatus],
            now: now,
            calendar: calendar
        ))
    }

    func testTrendNarrativeHighlightsPeakBudgetAndRecentDelta() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let trend = [
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 1, calendar: calendar),
                title: "5月1日",
                amount: 20,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            ),
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 2, calendar: calendar),
                title: "5月2日",
                amount: 50,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            ),
            SpendingTrendBucket(
                startDate: date(year: 2026, month: 5, day: 3, calendar: calendar),
                title: "5月3日",
                amount: 35,
                pricedRecordCount: 1,
                missingAmountCount: 0,
                missingRateCount: 0
            )
        ]
        let insight = StatisticsCalculator.trendInsight(for: trend)
        let guide = TrendBudgetGuide(amountPerBucket: 30, title: "本周日目标", cycle: .week)

        let narrative = try XCTUnwrap(StatisticsCalculator.trendNarrative(
            for: trend,
            insight: insight,
            budgetGuide: guide
        ))

        XCTAssertEqual(narrative.peakBucketTitle, "5月2日")
        XCTAssertEqual(narrative.peakAmount, 50, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(narrative.peakAverageMultiplier), 50.0 / 35.0, accuracy: 0.001)
        XCTAssertEqual(narrative.budgetGuideTitle, "本周日目标")
        XCTAssertEqual(try XCTUnwrap(narrative.peakBudgetDelta), 20, accuracy: 0.001)
        XCTAssertEqual(narrative.previousBucketTitle, "5月2日")
        XCTAssertEqual(narrative.recentBucketTitle, "5月3日")
        XCTAssertEqual(try XCTUnwrap(narrative.recentAmountDelta), -15, accuracy: 0.001)
    }

    func testHistoryFilterCombinesSearchWheelTagCurrencyAndAmountStatus() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = date(year: 2026, month: 5, day: 22, calendar: calendar)

        let completed = MealRecord(
            foodName: "寿司",
            wheelTitle: "大吃",
            wheelKind: .feast,
            date: date(year: 2026, month: 5, day: 20, calendar: calendar),
            originalAmount: 20,
            originalCurrency: "CNY",
            convertedAmount: 20,
            statisticsCurrency: "CNY",
            note: "海边小店",
            tags: ["海鲜"]
        )
        let missingRate = MealRecord(
            foodName: "汉堡",
            wheelTitle: "正常",
            wheelKind: .normal,
            date: now,
            originalAmount: 12,
            originalCurrency: "USD",
            convertedAmount: nil,
            statisticsCurrency: "CNY",
            tags: ["快餐"]
        )
        let missingAmount = MealRecord(
            foodName: "食堂",
            wheelTitle: "eco",
            wheelKind: .eco,
            date: date(year: 2025, month: 12, day: 31, calendar: calendar),
            originalAmount: nil,
            originalCurrency: "CNY",
            tags: ["工作日"]
        )
        let records = [completed, missingRate, missingAmount]

        let seafoodFilter = HistoryFilter(
            searchText: "海边",
            currency: "CNY",
            wheelTitle: "大吃",
            tag: "海鲜",
            dateScope: .thisMonth,
            amountStatus: .completed
        )
        XCTAssertEqual(seafoodFilter.apply(to: records).map(\.foodName), ["寿司"])

        XCTAssertEqual(
            HistoryFilter(dateScope: .today, calendar: calendar, now: now)
                .apply(to: records)
                .map(\.foodName),
            ["汉堡"]
        )
        XCTAssertEqual(
            HistoryFilter(dateScope: .thisYear, calendar: calendar, now: now)
                .apply(to: records)
                .map(\.foodName),
            ["寿司", "汉堡"]
        )
        XCTAssertEqual(
            HistoryFilter(amountStatus: .missingRate).apply(to: records).map(\.foodName),
            ["汉堡"]
        )
        XCTAssertEqual(
            HistoryFilter(amountStatus: .missingAmount).apply(to: records).map(\.foodName),
            ["食堂"]
        )
    }

    private func date(year: Int, month: Int, day: Int, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}
