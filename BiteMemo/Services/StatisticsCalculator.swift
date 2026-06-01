import Foundation

struct StatisticsSummary {
    let records: [MealRecord]
    let displayCurrency: String
    let totalConvertedAmount: Double
    let pricedRecordCount: Int
    let missingAmountCount: Int
    let missingRateCount: Int
    let topFoodName: String?
    let ecoCount: Int
    let wheelDistribution: [(String, Int)]
    let currencyDistribution: [(String, Int)]

    var averageAmount: Double? {
        guard pricedRecordCount > 0 else { return nil }
        return totalConvertedAmount / Double(pricedRecordCount)
    }
}

struct StatisticsComparison {
    let current: StatisticsSummary
    let previous: StatisticsSummary
    let currentInterval: DateInterval
    let previousInterval: DateInterval

    var amountDelta: Double {
        current.totalConvertedAmount - previous.totalConvertedAmount
    }

    var recordCountDelta: Int {
        current.records.count - previous.records.count
    }

    var averageAmountDelta: Double? {
        guard let currentAverage = current.averageAmount,
              let previousAverage = previous.averageAmount else {
            return nil
        }
        return currentAverage - previousAverage
    }
}

struct BudgetStatus: Identifiable {
    let cycle: BudgetCycle
    let summary: StatisticsSummary
    let limitAmount: Double

    var id: String { cycle.id }

    var monthlyBudgetAmount: Double {
        limitAmount
    }

    var spentAmount: Double {
        summary.totalConvertedAmount
    }

    var remainingAmount: Double {
        limitAmount - spentAmount
    }

    var usageRatio: Double {
        guard limitAmount > 0 else { return 0 }
        return spentAmount / limitAmount
    }

    var isNearLimit: Bool {
        usageRatio >= 0.8 && usageRatio < 1
    }

    var isOverBudget: Bool {
        usageRatio >= 1
    }
}

struct BudgetRuleStatus: Identifiable {
    let id: UUID
    let title: String
    let displayCurrency: String
    let limitAmount: Double?
    let spentAmount: Double
    let pricedRecordCount: Int
    let missingAmountCount: Int
    let missingRateCount: Int
    let limitRateMissing: Bool

    var remainingAmount: Double? {
        limitAmount.map { $0 - spentAmount }
    }

    var usageRatio: Double? {
        guard let limitAmount, limitAmount > 0 else { return nil }
        return spentAmount / limitAmount
    }

    var isNearLimit: Bool {
        guard let usageRatio else { return false }
        return usageRatio >= 0.8 && usageRatio < 1
    }

    var isOverBudget: Bool {
        guard let usageRatio else { return false }
        return usageRatio >= 1
    }
}

struct SpendingTrendBucket: Identifiable {
    let startDate: Date
    let title: String
    let amount: Double
    let pricedRecordCount: Int
    let missingAmountCount: Int
    let missingRateCount: Int

    var id: Date { startDate }

    var recordCount: Int {
        pricedRecordCount + missingAmountCount + missingRateCount
    }
}

struct SpendingTrendInsight {
    let averageAmount: Double?
    let anomalyThreshold: Double?
    let anomalousBucketIDs: Set<Date>

    var anomalyCount: Int {
        anomalousBucketIDs.count
    }

    func isAnomalous(_ bucket: SpendingTrendBucket) -> Bool {
        anomalousBucketIDs.contains(bucket.id)
    }
}

struct TrendBudgetGuide: Equatable {
    let amountPerBucket: Double
    let title: String
    let cycle: BudgetCycle
}

struct SpendingTrendNarrative: Equatable {
    let peakBucketID: Date
    let peakBucketTitle: String
    let peakAmount: Double
    let peakAverageMultiplier: Double?
    let recentBucketTitle: String?
    let previousBucketTitle: String?
    let recentAmountDelta: Double?
    let budgetGuideTitle: String?
    let peakBudgetDelta: Double?
}

struct YearlyFoodReport {
    let year: Int
    let records: [MealRecord]
    let displayCurrency: String
    let totalConvertedAmount: Double
    let pricedRecordCount: Int
    let missingAmountCount: Int
    let missingRateCount: Int
    let topFoodName: String?
    let topWheelTitle: String?
    let topTag: String?
    let ecoCount: Int
    let feastCount: Int
    let currencyDistribution: [(String, Int)]
    let monthlyRecordCounts: [Int]
    let monthlyConvertedAmounts: [Double]

    var averageAmount: Double? {
        guard pricedRecordCount > 0 else { return nil }
        return totalConvertedAmount / Double(pricedRecordCount)
    }

    var mostActiveMonthIndex: Int? {
        guard let maxCount = monthlyRecordCounts.max(), maxCount > 0 else { return nil }
        return monthlyRecordCounts.firstIndex(of: maxCount)
    }

    var mostActiveMonthTitle: String? {
        mostActiveMonthIndex.map { "\($0 + 1)月" }
    }
}

struct StatisticsCalculator {
    static func summary(
        records: [MealRecord],
        period: StatisticsPeriod,
        displayCurrency: String,
        rates: [ExchangeRateSnapshot],
        customInterval: DateInterval? = nil,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> StatisticsSummary {
        let scopedRecords = scopedRecords(
            records,
            period: period,
            customInterval: customInterval,
            now: now,
            calendar: calendar
        )
        var total = 0.0
        var pricedCount = 0
        var missingAmountCount = 0
        var missingRateCount = 0

        for record in scopedRecords {
            guard let originalAmount = record.originalAmount else {
                missingAmountCount += 1
                continue
            }

            if record.statisticsCurrency == displayCurrency, let converted = record.convertedAmount {
                total += converted
                pricedCount += 1
                continue
            }

            if let converted = CurrencyConverter.convert(
                amount: originalAmount,
                from: record.originalCurrency,
                to: displayCurrency,
                rates: rates
            ) {
                total += converted.amount
                pricedCount += 1
            } else {
                missingRateCount += 1
            }
        }

        let topFood = groupedCounts(scopedRecords.map(\.foodName)).first?.0
        let wheelDistribution = groupedCounts(scopedRecords.map(\.wheelTitle))
        let currencyDistribution = groupedCounts(scopedRecords.map { $0.originalCurrency.uppercased() })
        let ecoCount = scopedRecords.filter { $0.wheelKind == .eco }.count

        return StatisticsSummary(
            records: scopedRecords,
            displayCurrency: displayCurrency,
            totalConvertedAmount: total,
            pricedRecordCount: pricedCount,
            missingAmountCount: missingAmountCount,
            missingRateCount: missingRateCount,
            topFoodName: topFood,
            ecoCount: ecoCount,
            wheelDistribution: wheelDistribution,
            currencyDistribution: currencyDistribution
        )
    }

    static func spendingTrend(
        records: [MealRecord],
        period: StatisticsPeriod,
        displayCurrency: String,
        rates: [ExchangeRateSnapshot],
        customInterval: DateInterval? = nil,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [SpendingTrendBucket] {
        let bucketComponent = trendBucketComponent(for: period)
        var buckets: [Date: (amount: Double, priced: Int, missingAmount: Int, missingRate: Int)] = [:]

        for record in scopedRecords(
            records,
            period: period,
            customInterval: customInterval,
            now: now,
            calendar: calendar
        ) {
            let bucketDate = bucketStart(for: record.date, component: bucketComponent, calendar: calendar)
            var bucket = buckets[bucketDate] ?? (amount: 0, priced: 0, missingAmount: 0, missingRate: 0)

            guard let originalAmount = record.originalAmount else {
                bucket.missingAmount += 1
                buckets[bucketDate] = bucket
                continue
            }

            if let converted = convertedAmount(
                for: record,
                originalAmount: originalAmount,
                displayCurrency: displayCurrency,
                rates: rates
            ) {
                bucket.amount += converted
                bucket.priced += 1
            } else {
                bucket.missingRate += 1
            }

            buckets[bucketDate] = bucket
        }

        return buckets
            .map { date, bucket in
                SpendingTrendBucket(
                    startDate: date,
                    title: trendBucketTitle(for: date, component: bucketComponent, calendar: calendar),
                    amount: bucket.amount,
                    pricedRecordCount: bucket.priced,
                    missingAmountCount: bucket.missingAmount,
                    missingRateCount: bucket.missingRate
                )
            }
            .sorted { $0.startDate < $1.startDate }
    }

    static func comparison(
        records: [MealRecord],
        period: StatisticsPeriod,
        displayCurrency: String,
        rates: [ExchangeRateSnapshot],
        customInterval: DateInterval? = nil,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> StatisticsComparison? {
        guard let currentInterval = comparisonInterval(
            for: period,
            customInterval: customInterval,
            now: now,
            calendar: calendar
        ) else {
            return nil
        }
        let previousInterval = previousComparisonInterval(
            before: currentInterval,
            period: period,
            calendar: calendar
        )

        return StatisticsComparison(
            current: summary(
                records: records,
                period: .custom,
                displayCurrency: displayCurrency,
                rates: rates,
                customInterval: currentInterval,
                now: now,
                calendar: calendar
            ),
            previous: summary(
                records: records,
                period: .custom,
                displayCurrency: displayCurrency,
                rates: rates,
                customInterval: previousInterval,
                now: previousInterval.end,
                calendar: calendar
            ),
            currentInterval: currentInterval,
            previousInterval: previousInterval
        )
    }

    static func recordsInTrendBucket(
        records: [MealRecord],
        startDate: Date,
        component: Calendar.Component,
        calendar: Calendar = .current
    ) -> [MealRecord] {
        let interval = trendBucketInterval(
            startingAt: startDate,
            component: component,
            calendar: calendar
        )
        return records
            .filter { interval.contains($0.date) }
            .sorted { $0.date > $1.date }
    }

    static func trendInsight(
        for trend: [SpendingTrendBucket],
        anomalyMultiplier: Double = 1.5,
        minimumComparableBuckets: Int = 3
    ) -> SpendingTrendInsight {
        let pricedBuckets = trend.filter { $0.pricedRecordCount > 0 }
        guard !pricedBuckets.isEmpty else {
            return SpendingTrendInsight(
                averageAmount: nil,
                anomalyThreshold: nil,
                anomalousBucketIDs: []
            )
        }

        let average = pricedBuckets.reduce(0) { $0 + $1.amount } / Double(pricedBuckets.count)
        guard pricedBuckets.count >= minimumComparableBuckets, average > 0, anomalyMultiplier > 1 else {
            return SpendingTrendInsight(
                averageAmount: average,
                anomalyThreshold: nil,
                anomalousBucketIDs: []
            )
        }

        let threshold = average * anomalyMultiplier
        let anomalousIDs = Set(
            pricedBuckets
                .filter { $0.amount >= threshold }
                .map(\.id)
        )
        return SpendingTrendInsight(
            averageAmount: average,
            anomalyThreshold: threshold,
            anomalousBucketIDs: anomalousIDs
        )
    }

    static func trendBudgetGuide(
        period: StatisticsPeriod,
        budgetStatuses: [BudgetStatus],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> TrendBudgetGuide? {
        switch period {
        case .day:
            if let weeklyStatus = budgetStatuses.first(where: { $0.cycle == .week }) {
                return TrendBudgetGuide(
                    amountPerBucket: weeklyStatus.limitAmount / Double(daysInWeek(containing: now, calendar: calendar)),
                    title: "本周日目标",
                    cycle: .week
                )
            }
            if let monthlyStatus = budgetStatuses.first(where: { $0.cycle == .month }) {
                return TrendBudgetGuide(
                    amountPerBucket: monthlyStatus.limitAmount / Double(daysInMonth(containing: now, calendar: calendar)),
                    title: "本月日目标",
                    cycle: .month
                )
            }
            return nil
        case .week:
            if let status = budgetStatuses.first(where: { $0.cycle == .week }) {
                return TrendBudgetGuide(
                    amountPerBucket: status.limitAmount / Double(daysInWeek(containing: now, calendar: calendar)),
                    title: "本周日目标",
                    cycle: .week
                )
            }
            if let status = budgetStatuses.first(where: { $0.cycle == .month }) {
                return TrendBudgetGuide(
                    amountPerBucket: status.limitAmount / Double(daysInMonth(containing: now, calendar: calendar)),
                    title: "本月日目标",
                    cycle: .month
                )
            }
            return nil
        case .month:
            if let status = budgetStatuses.first(where: { $0.cycle == .month }) {
                return TrendBudgetGuide(
                    amountPerBucket: status.limitAmount / Double(daysInMonth(containing: now, calendar: calendar)),
                    title: "本月日目标",
                    cycle: .month
                )
            }
            if let status = budgetStatuses.first(where: { $0.cycle == .week }) {
                return TrendBudgetGuide(
                    amountPerBucket: status.limitAmount / Double(daysInWeek(containing: now, calendar: calendar)),
                    title: "本周日目标",
                    cycle: .week
                )
            }
            return nil
        case .year:
            if let status = budgetStatuses.first(where: { $0.cycle == .month }) {
                return TrendBudgetGuide(
                    amountPerBucket: status.limitAmount,
                    title: "月预算线",
                    cycle: .month
                )
            }
            if let status = budgetStatuses.first(where: { $0.cycle == .quarter }) {
                return TrendBudgetGuide(
                    amountPerBucket: status.limitAmount / 3,
                    title: "季度月目标",
                    cycle: .quarter
                )
            }
            return nil
        case .custom, .all:
            return nil
        }
    }

    static func trendNarrative(
        for trend: [SpendingTrendBucket],
        insight: SpendingTrendInsight,
        budgetGuide: TrendBudgetGuide? = nil
    ) -> SpendingTrendNarrative? {
        let pricedBuckets = trend
            .filter { $0.pricedRecordCount > 0 }
            .sorted { $0.startDate < $1.startDate }
        guard let peakBucket = pricedBuckets.max(by: { first, second in
            if first.amount == second.amount {
                return first.startDate < second.startDate
            }
            return first.amount < second.amount
        }) else {
            return nil
        }

        let recentPair = pricedBuckets.suffix(2)
        let previousBucket = recentPair.count == 2 ? recentPair[recentPair.startIndex] : nil
        let recentBucket = recentPair.count == 2 ? recentPair[recentPair.index(after: recentPair.startIndex)] : nil

        return SpendingTrendNarrative(
            peakBucketID: peakBucket.id,
            peakBucketTitle: peakBucket.title,
            peakAmount: peakBucket.amount,
            peakAverageMultiplier: insight.averageAmount.flatMap { average in
                average > 0 ? peakBucket.amount / average : nil
            },
            recentBucketTitle: recentBucket?.title,
            previousBucketTitle: previousBucket?.title,
            recentAmountDelta: recentBucket.flatMap { recent in
                previousBucket.map { recent.amount - $0.amount }
            },
            budgetGuideTitle: budgetGuide?.title,
            peakBudgetDelta: budgetGuide.map { peakBucket.amount - $0.amountPerBucket }
        )
    }

    static func yearlyReport(
        records: [MealRecord],
        year: Int,
        displayCurrency: String,
        rates: [ExchangeRateSnapshot],
        calendar: Calendar = .current
    ) -> YearlyFoodReport {
        let scopedRecords = records.filter {
            calendar.component(.year, from: $0.date) == year
        }
        var total = 0.0
        var pricedCount = 0
        var missingAmountCount = 0
        var missingRateCount = 0
        var monthlyRecordCounts = Array(repeating: 0, count: 12)
        var monthlyConvertedAmounts = Array(repeating: 0.0, count: 12)

        for record in scopedRecords {
            let monthIndex = max(0, min(11, calendar.component(.month, from: record.date) - 1))
            monthlyRecordCounts[monthIndex] += 1

            guard let originalAmount = record.originalAmount else {
                missingAmountCount += 1
                continue
            }

            if let converted = convertedAmount(
                for: record,
                originalAmount: originalAmount,
                displayCurrency: displayCurrency,
                rates: rates
            ) {
                total += converted
                monthlyConvertedAmounts[monthIndex] += converted
                pricedCount += 1
            } else {
                missingRateCount += 1
            }
        }

        return YearlyFoodReport(
            year: year,
            records: scopedRecords,
            displayCurrency: displayCurrency,
            totalConvertedAmount: total,
            pricedRecordCount: pricedCount,
            missingAmountCount: missingAmountCount,
            missingRateCount: missingRateCount,
            topFoodName: groupedCounts(scopedRecords.map(\.foodName)).first?.0,
            topWheelTitle: groupedCounts(scopedRecords.map(\.wheelTitle)).first?.0,
            topTag: groupedCounts(scopedRecords.flatMap(\.tags)).first?.0,
            ecoCount: scopedRecords.filter { $0.wheelKind == .eco }.count,
            feastCount: scopedRecords.filter { $0.wheelKind == .feast }.count,
            currencyDistribution: groupedCounts(scopedRecords.map { $0.originalCurrency.uppercased() }),
            monthlyRecordCounts: monthlyRecordCounts,
            monthlyConvertedAmounts: monthlyConvertedAmounts
        )
    }

    static func monthlyBudgetStatus(
        records: [MealRecord],
        monthlyBudgetAmount: Double?,
        displayCurrency: String,
        rates: [ExchangeRateSnapshot],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> BudgetStatus? {
        budgetStatus(
            records: records,
            cycle: .month,
            limitAmount: monthlyBudgetAmount,
            displayCurrency: displayCurrency,
            rates: rates,
            now: now,
            calendar: calendar
        )
    }

    static func budgetStatus(
        records: [MealRecord],
        cycle: BudgetCycle,
        limitAmount: Double?,
        displayCurrency: String,
        rates: [ExchangeRateSnapshot],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> BudgetStatus? {
        guard let limitAmount, limitAmount > 0 else { return nil }

        return BudgetStatus(
            cycle: cycle,
            summary: summary(
                records: records,
                period: statisticsPeriod(for: cycle),
                displayCurrency: displayCurrency,
                rates: rates,
                customInterval: customInterval(for: cycle, now: now, calendar: calendar),
                now: now,
                calendar: calendar
            ),
            limitAmount: limitAmount
        )
    }

    static func monthlyBudgetRuleStatuses(
        records: [MealRecord],
        rules: [BudgetRule],
        displayCurrency: String,
        rates: [ExchangeRateSnapshot],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [BudgetRuleStatus] {
        let monthlyRecords = records.filter {
            StatisticsPeriod.month.contains($0.date, now: now, calendar: calendar)
        }

        return rules
            .filter { $0.isEnabled && $0.monthlyLimitAmount > 0 }
            .sorted {
                if $0.createdAt == $1.createdAt {
                    return $0.title.localizedStandardCompare($1.title) == .orderedAscending
                }
                return $0.createdAt < $1.createdAt
            }
            .map { rule in
                var spentAmount = 0.0
                var pricedRecordCount = 0
                var missingAmountCount = 0
                var missingRateCount = 0

                for record in monthlyRecords where recordMatches(record, rule: rule) {
                    guard let originalAmount = record.originalAmount else {
                        missingAmountCount += 1
                        continue
                    }

                    if let converted = convertedAmount(
                        for: record,
                        originalAmount: originalAmount,
                        displayCurrency: displayCurrency,
                        rates: rates
                    ) {
                        spentAmount += converted
                        pricedRecordCount += 1
                    } else {
                        missingRateCount += 1
                    }
                }

                let convertedLimit = convertLimitAmount(
                    amount: rule.monthlyLimitAmount,
                    from: rule.currency,
                    to: displayCurrency,
                    rates: rates
                )

                return BudgetRuleStatus(
                    id: rule.id,
                    title: rule.title,
                    displayCurrency: displayCurrency,
                    limitAmount: convertedLimit,
                    spentAmount: spentAmount,
                    pricedRecordCount: pricedRecordCount,
                    missingAmountCount: missingAmountCount,
                    missingRateCount: missingRateCount,
                    limitRateMissing: convertedLimit == nil
                )
            }
    }

    private static func scopedRecords(
        _ records: [MealRecord],
        period: StatisticsPeriod,
        customInterval: DateInterval?,
        now: Date,
        calendar: Calendar
    ) -> [MealRecord] {
        records.filter { record in
            if period == .custom {
                return customInterval?.contains(record.date) ?? true
            }

            return period.contains(record.date, now: now, calendar: calendar)
        }
    }

    private static func comparisonInterval(
        for period: StatisticsPeriod,
        customInterval: DateInterval?,
        now: Date,
        calendar: Calendar
    ) -> DateInterval? {
        switch period {
        case .day:
            return calendar.dateInterval(of: .day, for: now)
        case .week:
            return calendar.dateInterval(of: .weekOfYear, for: now)
        case .month:
            return calendar.dateInterval(of: .month, for: now)
        case .year:
            return calendar.dateInterval(of: .year, for: now)
        case .custom:
            return customInterval
        case .all:
            return nil
        }
    }

    private static func previousComparisonInterval(
        before interval: DateInterval,
        period: StatisticsPeriod,
        calendar: Calendar
    ) -> DateInterval {
        switch period {
        case .day:
            return shiftedInterval(before: interval, component: .day, calendar: calendar)
        case .week:
            return shiftedInterval(before: interval, component: .weekOfYear, calendar: calendar)
        case .month:
            return shiftedInterval(before: interval, component: .month, calendar: calendar)
        case .year:
            return shiftedInterval(before: interval, component: .year, calendar: calendar)
        case .custom, .all:
            return DateInterval(start: interval.start.addingTimeInterval(-interval.duration), end: interval.start)
        }
    }

    private static func shiftedInterval(
        before interval: DateInterval,
        component: Calendar.Component,
        calendar: Calendar
    ) -> DateInterval {
        guard let shiftedDate = calendar.date(byAdding: component, value: -1, to: interval.start),
              let shiftedInterval = calendar.dateInterval(of: component, for: shiftedDate) else {
            return DateInterval(start: interval.start.addingTimeInterval(-interval.duration), end: interval.start)
        }
        return shiftedInterval
    }

    private static func statisticsPeriod(for cycle: BudgetCycle) -> StatisticsPeriod {
        switch cycle {
        case .week:
            return .week
        case .month:
            return .month
        case .quarter:
            return .custom
        }
    }

    private static func customInterval(
        for cycle: BudgetCycle,
        now: Date,
        calendar: Calendar
    ) -> DateInterval? {
        guard cycle == .quarter else { return nil }
        let month = calendar.component(.month, from: now)
        let quarterStartMonth = ((month - 1) / 3) * 3 + 1
        var components = calendar.dateComponents([.year], from: now)
        components.month = quarterStartMonth
        components.day = 1
        guard let start = calendar.date(from: components),
              let end = calendar.date(byAdding: .month, value: 3, to: start) else {
            return nil
        }
        return DateInterval(start: start, end: end)
    }

    private static func trendBucketComponent(for period: StatisticsPeriod) -> Calendar.Component {
        switch period {
        case .year, .all:
            return .month
        case .day, .week, .month, .custom:
            return .day
        }
    }

    private static func bucketStart(
        for date: Date,
        component: Calendar.Component,
        calendar: Calendar
    ) -> Date {
        switch component {
        case .month:
            let components = calendar.dateComponents([.year, .month], from: date)
            return calendar.date(from: components) ?? calendar.startOfDay(for: date)
        default:
            return calendar.startOfDay(for: date)
        }
    }

    private static func trendBucketTitle(
        for date: Date,
        component: Calendar.Component,
        calendar: Calendar
    ) -> String {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)

        if component == .month {
            return "\(year)年\(month)月"
        }

        return "\(month)月\(day)日"
    }

    private static func trendBucketInterval(
        startingAt startDate: Date,
        component: Calendar.Component,
        calendar: Calendar
    ) -> DateInterval {
        let intervalComponent: Calendar.Component = component == .month ? .month : .day
        return calendar.dateInterval(of: intervalComponent, for: startDate)
            ?? DateInterval(start: calendar.startOfDay(for: startDate), duration: 24 * 60 * 60)
    }

    private static func daysInWeek(containing date: Date, calendar: Calendar) -> Int {
        calendar.range(of: .weekday, in: .weekOfYear, for: date)?.count ?? 7
    }

    private static func daysInMonth(containing date: Date, calendar: Calendar) -> Int {
        calendar.range(of: .day, in: .month, for: date)?.count ?? 30
    }

    private static func convertedAmount(
        for record: MealRecord,
        originalAmount: Double,
        displayCurrency: String,
        rates: [ExchangeRateSnapshot]
    ) -> Double? {
        if record.statisticsCurrency == displayCurrency, let converted = record.convertedAmount {
            return converted
        }

        return CurrencyConverter.convert(
            amount: originalAmount,
            from: record.originalCurrency,
            to: displayCurrency,
            rates: rates
        )?.amount
    }

    private static func convertLimitAmount(
        amount: Double,
        from sourceCurrency: String,
        to displayCurrency: String,
        rates: [ExchangeRateSnapshot]
    ) -> Double? {
        if sourceCurrency.uppercased() == displayCurrency.uppercased() {
            return amount
        }

        return CurrencyConverter.convert(
            amount: amount,
            from: sourceCurrency,
            to: displayCurrency,
            rates: rates
        )?.amount
    }

    private static func recordMatches(_ record: MealRecord, rule: BudgetRule) -> Bool {
        switch rule.scope {
        case .wheelKind:
            return record.wheelKind.rawValue == rule.targetValue
        case .mealSlot:
            return record.mealSlot.rawValue == rule.targetValue
        case .tag:
            return record.tags.contains {
                $0.caseInsensitiveCompare(rule.targetValue) == .orderedSame
            }
        }
    }

    private static func groupedCounts(_ values: [String]) -> [(String, Int)] {
        Dictionary(grouping: values.filter { !$0.isEmpty }, by: { $0 })
            .map { ($0.key, $0.value.count) }
            .sorted {
                if $0.1 == $1.1 {
                    return $0.0.localizedStandardCompare($1.0) == .orderedAscending
                }
                return $0.1 > $1.1
            }
    }
}
