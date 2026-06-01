import Charts
import SwiftData
import SwiftUI

struct StatisticsTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ExchangeRateService.self) private var exchangeRateService

    @Query(sort: \MealRecord.date, order: .reverse) private var records: [MealRecord]
    @Query(sort: \ExchangeRateSnapshot.rateDate, order: .reverse) private var rates: [ExchangeRateSnapshot]
    @Query private var settings: [CurrencySettings]
    @Query(sort: \BudgetRule.createdAt) private var budgetRules: [BudgetRule]

    @State private var period: StatisticsPeriod = .month
    @State private var displayCurrency = "CNY"
    @State private var reportYear = Calendar.current.component(.year, from: .now)
    @State private var customStartDate = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .now
    @State private var customEndDate = Date.now
    @State private var selectedTrendBucket: TrendBucketSelection?
    @State private var isShowingAnnualReport = false

    private var summary: StatisticsSummary {
        StatisticsCalculator.summary(
            records: records,
            period: period,
            displayCurrency: displayCurrency,
            rates: rates,
            customInterval: customDateInterval
        )
    }

    private var yearlyReport: YearlyFoodReport {
        StatisticsCalculator.yearlyReport(
            records: records,
            year: reportYear,
            displayCurrency: displayCurrency,
            rates: rates
        )
    }

    private var budgetStatuses: [BudgetStatus] {
        guard let settings = settings.first else { return [] }
        return BudgetCycle.allCases.compactMap { cycle in
            guard let amount = convertedBudgetAmount(settings: settings, cycle: cycle) else { return nil }
            return StatisticsCalculator.budgetStatus(
                records: records,
                cycle: cycle,
                limitAmount: amount,
                displayCurrency: displayCurrency,
                rates: rates
            )
        }
    }

    private var budgetRuleStatuses: [BudgetRuleStatus] {
        return StatisticsCalculator.monthlyBudgetRuleStatuses(
            records: records,
            rules: budgetRules,
            displayCurrency: displayCurrency,
            rates: rates
        )
    }

    private var spendingTrend: [SpendingTrendBucket] {
        StatisticsCalculator.spendingTrend(
            records: records,
            period: period,
            displayCurrency: displayCurrency,
            rates: rates,
            customInterval: customDateInterval
        )
    }

    private var comparison: StatisticsComparison? {
        StatisticsCalculator.comparison(
            records: records,
            period: period,
            displayCurrency: displayCurrency,
            rates: rates,
            customInterval: customDateInterval
        )
    }

    private var trendBudgetGuide: TrendBudgetGuide? {
        StatisticsCalculator.trendBudgetGuide(
            period: period,
            budgetStatuses: budgetStatuses
        )
    }

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(alignment: .leading, spacing: 16) {
                Picker("统计尺度", selection: $period) {
                    ForEach(StatisticsPeriod.allCases) { period in
                        Text(period.title).tag(period)
                    }
                }
                .pickerStyle(.segmented)

                if period == .custom {
                    CustomDateRangeCard(
                        startDate: $customStartDate,
                        endDate: $customEndDate
                    )
                }

                HStack(spacing: 12) {
                    Label("展示货币", systemImage: "banknote")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.sgjInk)

                    Picker("展示货币", selection: $displayCurrency) {
                        ForEach(activeCurrencies, id: \.self) { currency in
                            Text(currency).tag(currency)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()

                    Spacer()

                    Button {
                        Task { await refreshRates(force: true) }
                    } label: {
                        if exchangeRateService.isUpdating {
                            ProgressView()
                        } else {
                            Label("更新", systemImage: "arrow.triangle.2.circlepath")
                        }
                    }
                    .sgjGlassButton(tint: Color.sgjCoral)
                }
                .sgjCard()

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatTile(title: "总金额", value: AppFormatters.currency(summary.totalConvertedAmount, code: displayCurrency), symbol: "creditcard.fill", tint: Color.sgjCoral)
                    StatTile(title: "记录数", value: "\(summary.records.count)", symbol: "fork.knife", tint: Color.sgjTeal)
                    StatTile(title: "均价", value: summary.averageAmount.map { AppFormatters.currency($0, code: displayCurrency) } ?? "待补", symbol: "chart.line.uptrend.xyaxis", tint: .purple)
                    StatTile(title: "eco 次数", value: "\(summary.ecoCount)", symbol: "leaf.fill", tint: Color.sgjLeaf)
                }

                if let comparison {
                    PeriodComparisonCard(comparison: comparison)
                }

                if summary.missingAmountCount > 0 || summary.missingRateCount > 0 {
                    PendingRecordsCard(
                        missingAmountRecords: pendingRecords(for: .missingAmount),
                        missingRateRecords: pendingRecords(for: .missingRate)
                    )
                }

                ForEach(budgetStatuses) { status in
                    BudgetProgressCard(status: status)
                }

                if !budgetRuleStatuses.isEmpty {
                    BudgetRuleStatusCard(statuses: budgetRuleStatuses)
                }

                StatisticsChartsCard(
                    trend: spendingTrend,
                    xAxisUnit: trendXAxisUnit,
                    displayCurrency: displayCurrency,
                    budgetGuide: trendBudgetGuide,
                    wheelDistribution: summary.wheelDistribution,
                    currencyDistribution: summary.currencyDistribution
                ) { bucket in
                    selectedTrendBucket = TrendBucketSelection(
                        bucket: bucket,
                        component: trendXAxisUnit
                    )
                }

                AnnualReportCard(
                    report: yearlyReport,
                    availableYears: availableReportYears,
                    selectedYear: $reportYear
                ) {
                    isShowingAnnualReport = true
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("最常吃")
                        .font(.headline)
                    Text(summary.topFoodName ?? "还没有足够记录")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.sgjInk)
                }
                .sgjCard()

                DistributionSection(title: "转盘占比", values: summary.wheelDistribution)
                DistributionSection(title: "币种分布", values: summary.currencyDistribution)

                VStack(alignment: .leading, spacing: 6) {
                    Text("汇率状态")
                        .font(.headline)
                    Text(exchangeRateService.lastUpdateMessage)
                        .foregroundStyle(.secondary)
                    if let error = exchangeRateService.lastError {
                        Text(error)
                            .foregroundStyle(.orange)
                    }
                }
                .sgjCard()
                }
            }
            .padding()
            .padding(.bottom, 96)
        }
        .warmBackground()
        .onAppear {
            displayCurrency = settings.first?.statisticsCurrency ?? "CNY"
        }
        .task(id: displayCurrency) {
            await refreshRates(force: false)
        }
        .onChange(of: period) { _, newPeriod in
            guard newPeriod == .custom else { return }
            normalizeCustomRange()
        }
        .onChange(of: customStartDate) { _, _ in
            normalizeCustomRange()
        }
        .onChange(of: customEndDate) { _, _ in
            normalizeCustomRange()
        }
        .navigationDestination(item: $selectedTrendBucket) { selection in
            TrendBucketRecordsView(
                title: selection.title,
                records: recordsForTrendBucket(selection),
                displayCurrency: displayCurrency,
                rates: rates
            )
        }
        .navigationDestination(isPresented: $isShowingAnnualReport) {
            AnnualReportView(report: yearlyReport)
        }
    }

    private var activeCurrencies: [String] {
        settings.first?.favoriteCurrencies ?? CurrencyConverter.supportedCurrencies
    }

    private func convertedBudgetAmount(settings: CurrencySettings, cycle: BudgetCycle) -> Double? {
        guard let amount = budgetAmount(settings: settings, cycle: cycle) else { return nil }
        if settings.statisticsCurrency.uppercased() == displayCurrency.uppercased() {
            return amount
        }

        return CurrencyConverter.convert(
            amount: amount,
            from: settings.statisticsCurrency,
            to: displayCurrency,
            rates: rates
        )?.amount
    }

    private func budgetAmount(settings: CurrencySettings, cycle: BudgetCycle) -> Double? {
        switch cycle {
        case .week:
            settings.weeklyBudgetAmount
        case .month:
            settings.monthlyBudgetAmount
        case .quarter:
            settings.quarterlyBudgetAmount
        }
    }

    private var trendXAxisUnit: Calendar.Component {
        switch period {
        case .year, .all:
            return .month
        case .day, .week, .month, .custom:
            return .day
        }
    }

    private var availableReportYears: [Int] {
        let currentYear = Calendar.current.component(.year, from: .now)
        return Array(Set(records.map { Calendar.current.component(.year, from: $0.date) } + [currentYear]))
            .sorted(by: >)
    }

    private var customDateInterval: DateInterval? {
        guard period == .custom else { return nil }
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: customStartDate)
        let end = calendar.dateInterval(of: .day, for: customEndDate)?.end ?? customEndDate
        return DateInterval(start: min(start, end), end: max(start, end))
    }

    private func refreshRates(force: Bool) async {
        guard settings.first?.autoUpdateRates ?? true else { return }
        let currencies = Set(records.compactMap { $0.originalAmount == nil ? nil : $0.originalCurrency } + activeCurrencies)
        await exchangeRateService.refreshIfNeeded(
            context: modelContext,
            baseCurrency: displayCurrency,
            targetCurrencies: Array(currencies),
            force: force
        )
        for currency in currencies where currency != displayCurrency {
            await exchangeRateService.refreshIfNeeded(
                context: modelContext,
                baseCurrency: currency,
                targetCurrencies: [displayCurrency],
                force: force
            )
        }
    }

    private func pendingRecords(for status: HistoryAmountStatus) -> [MealRecord] {
        summary.records.filter(status.matches)
    }

    private func normalizeCustomRange() {
        if customStartDate > customEndDate {
            customEndDate = customStartDate
        }
    }

    private func recordsForTrendBucket(_ selection: TrendBucketSelection) -> [MealRecord] {
        StatisticsCalculator.recordsInTrendBucket(
            records: summary.records,
            startDate: selection.startDate,
            component: selection.unit.calendarComponent
        )
    }
}

private struct TrendBucketSelection: Identifiable, Equatable, Hashable {
    let startDate: Date
    let title: String
    let unit: TrendBucketUnit

    var id: String {
        "\(unit.rawValue)-\(startDate.timeIntervalSinceReferenceDate)"
    }

    init(bucket: SpendingTrendBucket, component: Calendar.Component) {
        startDate = bucket.startDate
        title = bucket.title
        unit = TrendBucketUnit(component: component)
    }
}

private enum TrendBucketUnit: String {
    case day
    case month

    init(component: Calendar.Component) {
        self = component == .month ? .month : .day
    }

    var calendarComponent: Calendar.Component {
        switch self {
        case .day:
            .day
        case .month:
            .month
        }
    }
}

struct CustomDateRangeCard: View {
    @Binding var startDate: Date
    @Binding var endDate: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("自定义周期", systemImage: "calendar.badge.clock")
                .font(.headline)

            DatePicker("开始", selection: $startDate, displayedComponents: .date)
            DatePicker("结束", selection: $endDate, displayedComponents: .date)

            Text("\(AppFormatters.shortDate(startDate)) 到 \(AppFormatters.shortDate(endDate))")
                .font(.caption)
                .foregroundStyle(Color.sgjMuted)
        }
        .sgjCard()
    }
}

struct PeriodComparisonCard: View {
    let comparison: StatisticsComparison

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("上期对比", systemImage: "arrow.left.arrow.right")
                    .font(.headline)
                Spacer()
                Text(rangeText(comparison.previousInterval))
                    .font(.caption2)
                    .foregroundStyle(Color.sgjMuted)
                    .multilineTextAlignment(.trailing)
            }

            ComparisonMetricRow(
                title: "总金额",
                current: AppFormatters.currency(comparison.current.totalConvertedAmount, code: comparison.current.displayCurrency),
                previous: AppFormatters.currency(comparison.previous.totalConvertedAmount, code: comparison.current.displayCurrency),
                delta: signedCurrency(comparison.amountDelta, code: comparison.current.displayCurrency),
                tint: deltaColor(comparison.amountDelta)
            )

            ComparisonMetricRow(
                title: "记录数",
                current: "\(comparison.current.records.count)",
                previous: "\(comparison.previous.records.count)",
                delta: signedNumber(comparison.recordCountDelta),
                tint: deltaColor(Double(comparison.recordCountDelta))
            )

            if let averageDelta = comparison.averageAmountDelta {
                ComparisonMetricRow(
                    title: "均价",
                    current: comparison.current.averageAmount.map { AppFormatters.currency($0, code: comparison.current.displayCurrency) } ?? "待补",
                    previous: comparison.previous.averageAmount.map { AppFormatters.currency($0, code: comparison.current.displayCurrency) } ?? "待补",
                    delta: signedCurrency(averageDelta, code: comparison.current.displayCurrency),
                    tint: deltaColor(averageDelta)
                )
            }

            if comparison.previous.records.isEmpty {
                Text("上期没有记录，这期会作为后续对比基准。")
                    .font(.caption)
                    .foregroundStyle(Color.sgjMuted)
            }
        }
        .sgjCard()
    }

    private func rangeText(_ interval: DateInterval) -> String {
        "\(AppFormatters.shortDate(interval.start)) - \(AppFormatters.shortDate(interval.end))"
    }

    private func signedCurrency(_ delta: Double, code: String) -> String {
        let prefix = delta > 0 ? "+" : delta < 0 ? "-" : ""
        return "\(prefix)\(AppFormatters.currency(abs(delta), code: code))"
    }

    private func signedNumber(_ delta: Int) -> String {
        if delta > 0 { return "+\(delta)" }
        return "\(delta)"
    }

    private func deltaColor(_ delta: Double) -> Color {
        if delta > 0 { return Color.sgjCoral }
        if delta < 0 { return Color.sgjTeal }
        return Color.sgjMuted
    }
}

struct ComparisonMetricRow: View {
    let title: String
    let current: String
    let previous: String
    let delta: String
    let tint: Color

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.sgjInk)
                .frame(width: 64, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text("本期 \(current)")
                    .font(.subheadline.weight(.semibold))
                Text("上期 \(previous)")
                    .font(.caption)
                    .foregroundStyle(Color.sgjMuted)
            }

            Spacer()

            Text(delta)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(tint)
                .monospacedDigit()
        }
    }
}

struct PendingRecordsCard: View {
    let missingAmountRecords: [MealRecord]
    let missingRateRecords: [MealRecord]

    private var missingAmountCount: Int { missingAmountRecords.count }
    private var missingRateCount: Int { missingRateRecords.count }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                statusLabel("待补 \(missingAmountCount) · 待换算 \(missingRateCount)")
                Spacer(minLength: 8)
                actionButtons
            }

            VStack(alignment: .leading, spacing: 12) {
                statusLabel("有 \(missingAmountCount) 条待补金额，\(missingRateCount) 条待换算。")
                actionButtons
            }
        }
        .sgjCard()
    }

    private func statusLabel(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.orange)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            if missingAmountCount > 0 {
                NavigationLink {
                    PendingRecordsView(
                        title: "待补金额",
                        records: missingAmountRecords,
                        status: .missingAmount
                    )
                } label: {
                    Label("去补金额", systemImage: "square.and.pencil")
                }
                .sgjGlassButton(tint: Color.sgjCoral)
            }

            if missingRateCount > 0 {
                NavigationLink {
                    PendingRecordsView(
                        title: "待换算",
                        records: missingRateRecords,
                        status: .missingRate
                    )
                } label: {
                    Label("查待换算", systemImage: "arrow.triangle.2.circlepath")
                }
                .sgjGlassButton(tint: Color.sgjTeal)
            }
        }
    }
}

struct PendingRecordsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ExchangeRateService.self) private var exchangeRateService
    @Query private var settings: [CurrencySettings]

    let title: String
    let records: [MealRecord]
    let status: HistoryAmountStatus

    @State private var batchAmountText = ""
    @State private var batchCurrency = "CNY"
    @State private var batchStatusMessage: String?
    @State private var isApplyingBatchAmount = false

    private var visibleRecords: [MealRecord] {
        records
            .filter(status.matches)
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    if visibleRecords.isEmpty {
                        ContentUnavailableView("已经处理完了", systemImage: "checkmark.circle", description: Text("这组记录暂时没有需要补充的内容。"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 44)
                            .sgjCard()
                    } else {
                        if status == .missingAmount {
                            BatchAmountSection(
                                amountText: $batchAmountText,
                                currency: $batchCurrency,
                                currencies: activeCurrencies,
                                isApplying: isApplyingBatchAmount,
                                canApply: canApplyBatchAmount,
                                message: batchStatusMessage
                            ) {
                                Task { await applyBatchAmount() }
                            }
                        }

                        ForEach(visibleRecords) { record in
                            NavigationLink {
                                MealDetailView(record: record)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    MealRecordRow(record: record)
                                    Text(status.title)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.orange)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .background(.orange.opacity(0.12), in: Capsule())
                                }
                                .sgjCard()
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
                .padding(.bottom, 96)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .warmBackground()
        .onAppear {
            batchCurrency = settings.first?.defaultEntryCurrency ?? "CNY"
        }
    }

    private var activeCurrencies: [String] {
        settings.first?.favoriteCurrencies ?? CurrencyConverter.supportedCurrencies
    }

    private var canApplyBatchAmount: Bool {
        AppFormatters.decimalNumber(from: batchAmountText).map { $0 >= 0 } == true
            && visibleRecords.contains { $0.originalAmount == nil }
    }

    private func applyBatchAmount() async {
        guard let amount = AppFormatters.decimalNumber(from: batchAmountText), amount >= 0 else {
            batchStatusMessage = "请输入有效金额"
            return
        }

        let statisticsCurrency = settings.first?.statisticsCurrency ?? "CNY"
        isApplyingBatchAmount = true
        defer { isApplyingBatchAmount = false }

        await exchangeRateService.refreshIfNeeded(
            context: modelContext,
            baseCurrency: batchCurrency,
            targetCurrencies: [statisticsCurrency],
            force: false
        )

        let updatedCount = MealRecordBatchUpdater.fillMissingAmounts(
            records: visibleRecords,
            amount: amount,
            currency: batchCurrency,
            statisticsCurrency: statisticsCurrency,
            rates: exchangeRateService.cachedRates(context: modelContext)
        )
        try? modelContext.save()
        batchStatusMessage = "已补录 \(updatedCount) 条记录"
    }
}

struct BatchAmountSection: View {
    @Binding var amountText: String
    @Binding var currency: String
    let currencies: [String]
    let isApplying: Bool
    let canApply: Bool
    let message: String?
    let apply: () -> Void

    var body: some View {
        SGJGlassSection("批量补录", systemImage: "square.stack.3d.up.fill") {
            HStack {
                TextField("批量金额", text: $amountText)
                    .keyboardType(.decimalPad)
                    .padding(10)
                    .sgjFieldBackground()
                Picker("货币", selection: $currency) {
                    ForEach(currencies, id: \.self) { currency in
                        Text(currency).tag(currency)
                    }
                }
                .pickerStyle(.menu)
            }

            Button {
                apply()
            } label: {
                if isApplying {
                    ProgressView()
                } else {
                    Label("批量补录当前清单", systemImage: "square.stack.3d.up.fill")
                }
            }
            .disabled(!canApply || isApplying)
            .sgjGlassButton(prominent: true, tint: Color.sgjCoral)

            if let message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(Color.sgjMuted)
            }

            Text("会把同一金额和币种填入当前清单内尚未填写金额的记录，并立即生成统计货币换算快照。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct TrendBucketRecordsView: View {
    let title: String
    let records: [MealRecord]
    let displayCurrency: String
    let rates: [ExchangeRateSnapshot]

    private var summary: StatisticsSummary {
        StatisticsCalculator.summary(
            records: records,
            period: .all,
            displayCurrency: displayCurrency,
            rates: rates
        )
    }

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    SGJGlassSection("汇总", systemImage: "chart.bar.doc.horizontal") {
                        HStack {
                            Label("合计", systemImage: "creditcard.fill")
                            Spacer()
                            Text(AppFormatters.currency(summary.totalConvertedAmount, code: displayCurrency))
                                .font(.body.weight(.semibold))
                        }

                        HStack {
                            Label("记录", systemImage: "fork.knife")
                            Spacer()
                            Text("\(records.count)")
                                .font(.body.weight(.semibold))
                        }

                        if summary.missingAmountCount > 0 || summary.missingRateCount > 0 {
                            Label("有 \(summary.missingAmountCount) 条待补金额，\(summary.missingRateCount) 条待换算。", systemImage: "exclamationmark.triangle.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                    }

                    if records.isEmpty {
                        ContentUnavailableView("暂无记录", systemImage: "chart.bar.doc.horizontal")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 44)
                            .sgjCard()
                    } else {
                        SGJGlassSection("明细", systemImage: "list.bullet") {
                            ForEach(records) { record in
                                NavigationLink {
                                    MealDetailView(record: record)
                                } label: {
                                    MealRecordRow(record: record)
                                        .sgjCard()
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 96)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .warmBackground()
    }
}

struct StatisticsChartsCard: View {
    let trend: [SpendingTrendBucket]
    let xAxisUnit: Calendar.Component
    let displayCurrency: String
    let budgetGuide: TrendBudgetGuide?
    let wheelDistribution: [(String, Int)]
    let currencyDistribution: [(String, Int)]
    let onSelectTrendBucket: (SpendingTrendBucket) -> Void

    @State private var chartImageURL: URL?
    @State private var chartExportMessage: String?
    @State private var selectedTrendBucketID: Date?

    private var wheelItems: [DistributionChartItem] {
        wheelDistribution.prefix(6).map { DistributionChartItem(title: $0.0, count: $0.1) }
    }

    private var currencyItems: [DistributionChartItem] {
        currencyDistribution.prefix(6).map { DistributionChartItem(title: $0.0, count: $0.1) }
    }

    private var trendMissingCount: Int {
        trend.reduce(0) { $0 + $1.missingAmountCount + $1.missingRateCount }
    }

    private var selectedTrendBucket: SpendingTrendBucket? {
        guard let selectedTrendBucketID else { return nil }
        return trend.first { $0.id == selectedTrendBucketID }
    }

    private var trendInsight: SpendingTrendInsight {
        StatisticsCalculator.trendInsight(for: trend)
    }

    private var trendNarrative: SpendingTrendNarrative? {
        StatisticsCalculator.trendNarrative(
            for: trend,
            insight: trendInsight,
            budgetGuide: budgetGuide
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("统计图表", systemImage: "chart.bar.xaxis")
                .font(.headline)

            ChartExportActions(
                imageURL: chartImageURL,
                message: chartExportMessage
            ) {
                exportChartImage()
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("花费趋势")
                    .font(.subheadline.weight(.semibold))

                if trend.isEmpty {
                    Text("暂无可绘制记录")
                        .font(.caption)
                        .foregroundStyle(Color.sgjMuted)
                        .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    Chart {
                        ForEach(trend) { bucket in
                            BarMark(
                                x: .value("日期", bucket.startDate, unit: xAxisUnit),
                                y: .value("金额", bucket.amount)
                            )
                            .foregroundStyle(barColor(for: bucket))

                            if trend.count > 1 {
                                LineMark(
                                    x: .value("日期", bucket.startDate, unit: xAxisUnit),
                                    y: .value("金额", bucket.amount)
                                )
                                .foregroundStyle(Color.sgjTeal)
                                .interpolationMethod(.catmullRom)
                            }

                            if trendInsight.isAnomalous(bucket) {
                                PointMark(
                                    x: .value("异常日期", bucket.startDate, unit: xAxisUnit),
                                    y: .value("异常金额", bucket.amount)
                                )
                                .foregroundStyle(.orange)
                                .symbolSize(72)
                                .annotation(position: .top, spacing: 3) {
                                    Image(systemName: "exclamationmark.circle.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.orange)
                                        .accessibilityHidden(true)
                                }
                            }

                            if selectedTrendBucketID == bucket.id {
                                RuleMark(
                                    x: .value("选中日期", bucket.startDate, unit: xAxisUnit)
                                )
                                .foregroundStyle(Color.sgjInk.opacity(0.24))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .annotation(position: .top, alignment: .center, spacing: 4) {
                                    TrendBucketAnnotation(
                                        bucket: bucket,
                                        displayCurrency: displayCurrency
                                    )
                                }
                            }
                        }

                        if let average = trendInsight.averageAmount {
                            RuleMark(y: .value("周期均线", average))
                                .foregroundStyle(Color.sgjInk.opacity(0.34))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                                .annotation(position: .topTrailing, alignment: .trailing) {
                                    Text("均线 \(AppFormatters.currency(average, code: displayCurrency))")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(Color.sgjMuted)
                                }
                        }

                        if let budgetGuide {
                            RuleMark(y: .value("预算目标", budgetGuide.amountPerBucket))
                                .foregroundStyle(Color.sgjLeaf.opacity(0.75))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
                                .annotation(position: .bottomTrailing, alignment: .trailing) {
                                    Text("预算 \(AppFormatters.currency(budgetGuide.amountPerBucket, code: displayCurrency))")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(Color.sgjLeaf)
                                }
                        }
                    }
                    .frame(height: 170)
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 4))
                    }
                    .chartOverlay { proxy in
                        GeometryReader { geometry in
                            Rectangle()
                                .fill(.clear)
                                .contentShape(Rectangle())
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onEnded { value in
                                            guard let plotFrame = proxy.plotFrame else { return }
                                            let plotRect = geometry[plotFrame]
                                            let plotX = value.location.x - plotRect.origin.x
                                            guard plotX >= 0,
                                                  plotX <= plotRect.width,
                                                  let selectedDate: Date = proxy.value(atX: plotX),
                                                  let bucket = nearestTrendBucket(to: selectedDate) else {
                                                return
                                            }
                                            handleTrendBucketTap(bucket)
                                        }
                                )
                        }
                    }
                    .accessibilityLabel("花费趋势图")
                    .accessibilityHint("点按柱子选择趋势桶，选中后可查看明细。")

                    if let average = trendInsight.averageAmount {
                        TrendInsightSummary(
                            averageAmount: average,
                            anomalyCount: trendInsight.anomalyCount,
                            displayCurrency: displayCurrency
                        )
                    }

                    if let budgetGuide {
                        TrendBudgetGuideSummary(
                            guide: budgetGuide,
                            displayCurrency: displayCurrency
                        )
                    }

                    if let trendNarrative {
                        TrendNarrativeSummary(
                            narrative: trendNarrative,
                            displayCurrency: displayCurrency
                        )
                    }

                    if let selectedTrendBucket {
                        TrendBucketSelectionPreview(
                            bucket: selectedTrendBucket,
                            displayCurrency: displayCurrency
                        ) {
                            onSelectTrendBucket(selectedTrendBucket)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    Text("合计 \(AppFormatters.currency(trend.reduce(0) { $0 + $1.amount }, code: displayCurrency))")
                        .font(.caption)
                        .foregroundStyle(Color.sgjMuted)
                }

                if trendMissingCount > 0 {
                    Label("有 \(trendMissingCount) 条记录未计入趋势金额。", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            Divider()

            CountChartSection(
                title: "转盘占比",
                items: wheelItems,
                tint: Color.sgjTeal
            )

            CountChartSection(
                title: "币种分布",
                items: currencyItems,
                tint: Color.sgjLeaf
            )
        }
        .sgjCard()
        .animation(.snappy(duration: 0.2), value: selectedTrendBucketID)
        .onChange(of: trend.map(\.id)) { _, ids in
            guard let selectedTrendBucketID, !ids.contains(selectedTrendBucketID) else { return }
            self.selectedTrendBucketID = nil
        }
    }

    private func nearestTrendBucket(to date: Date) -> SpendingTrendBucket? {
        trend.min {
            abs($0.startDate.timeIntervalSince(date)) < abs($1.startDate.timeIntervalSince(date))
        }
    }

    private func barColor(for bucket: SpendingTrendBucket) -> Color {
        guard let selectedTrendBucketID else { return Color.sgjCoral }
        return bucket.id == selectedTrendBucketID ? Color.sgjCoral : Color.sgjCoral.opacity(0.34)
    }

    private func handleTrendBucketTap(_ bucket: SpendingTrendBucket) {
        if selectedTrendBucketID == bucket.id {
            onSelectTrendBucket(bucket)
        } else {
            selectedTrendBucketID = bucket.id
        }
    }

    private func exportChartImage() {
        do {
            chartImageURL = try BackupService.writeStatisticsChartsImage(
                trend: trend,
                displayCurrency: displayCurrency,
                budgetGuide: budgetGuide,
                wheelDistribution: wheelDistribution,
                currencyDistribution: currencyDistribution
            )
            chartExportMessage = "已生成统计图图片"
        } catch {
            chartImageURL = nil
            chartExportMessage = "导出失败：\(error.localizedDescription)"
        }
    }
}

struct TrendNarrativeSummary: View {
    let narrative: SpendingTrendNarrative
    let displayCurrency: String

    private var peakText: String {
        "峰值 \(narrative.peakBucketTitle) \(AppFormatters.currency(narrative.peakAmount, code: displayCurrency))"
    }

    private var secondaryText: String {
        var parts: [String] = []

        if let multiplier = narrative.peakAverageMultiplier {
            parts.append("约为均线 \(String(format: "%.1f", multiplier)) 倍")
        }

        if let budgetText {
            parts.append(budgetText)
        }

        if let changeText {
            parts.append(changeText)
        }

        return parts.joined(separator: " · ")
    }

    private var budgetText: String? {
        guard let budgetGuideTitle = narrative.budgetGuideTitle,
              let delta = narrative.peakBudgetDelta else {
            return nil
        }

        let amount = AppFormatters.currency(abs(delta), code: displayCurrency)
        if delta > 0 {
            return "高于\(budgetGuideTitle) \(amount)"
        }
        if delta < 0 {
            return "低于\(budgetGuideTitle) \(amount)"
        }
        return "正好贴近\(budgetGuideTitle)"
    }

    private var changeText: String? {
        guard let recentBucketTitle = narrative.recentBucketTitle,
              let previousBucketTitle = narrative.previousBucketTitle,
              let delta = narrative.recentAmountDelta else {
            return nil
        }

        let amount = AppFormatters.currency(abs(delta), code: displayCurrency)
        if delta > 0 {
            return "\(recentBucketTitle) 比 \(previousBucketTitle) 多 \(amount)"
        }
        if delta < 0 {
            return "\(recentBucketTitle) 比 \(previousBucketTitle) 少 \(amount)"
        }
        return "\(recentBucketTitle) 与 \(previousBucketTitle) 持平"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.sgjCoral)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 4) {
                Text(peakText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.sgjInk)
                    .monospacedDigit()

                if !secondaryText.isEmpty {
                    Text(secondaryText)
                        .font(.caption2)
                        .foregroundStyle(Color.sgjMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.sgjCoral.opacity(0.09), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.sgjCoral.opacity(0.14), lineWidth: 1)
        )
    }
}

struct TrendBudgetGuideSummary: View {
    let guide: TrendBudgetGuide
    let displayCurrency: String

    var body: some View {
        HStack(spacing: 10) {
            Label(
                "\(guide.title) \(AppFormatters.currency(guide.amountPerBucket, code: displayCurrency))",
                systemImage: "target"
            )
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.sgjLeaf)

            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.sgjLeaf.opacity(0.1), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct TrendInsightSummary: View {
    let averageAmount: Double
    let anomalyCount: Int
    let displayCurrency: String

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Label(
                "周期均线 \(AppFormatters.currency(averageAmount, code: displayCurrency))",
                systemImage: "waveform.path.ecg"
            )
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.sgjMuted)

            Spacer()

            if anomalyCount > 0 {
                Label("\(anomalyCount) 个偏高点", systemImage: "exclamationmark.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
            } else {
                Text("无明显异常")
                    .font(.caption)
                    .foregroundStyle(Color.sgjMuted)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.sgjPanel.opacity(0.65), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct TrendBucketAnnotation: View {
    let bucket: SpendingTrendBucket
    let displayCurrency: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(bucket.title)
                .font(.caption2.weight(.semibold))
            Text(AppFormatters.currency(bucket.amount, code: displayCurrency))
                .font(.caption2.weight(.bold))
                .monospacedDigit()
        }
        .foregroundStyle(Color.sgjInk)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color.sgjPanel, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.sgjCoral.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 8, y: 4)
    }
}

struct TrendBucketSelectionPreview: View {
    let bucket: SpendingTrendBucket
    let displayCurrency: String
    let openDetails: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(bucket.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.sgjInk)
                HStack(spacing: 8) {
                    Text(AppFormatters.currency(bucket.amount, code: displayCurrency))
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                    Text("\(bucket.recordCount) 条")
                        .font(.caption)
                }
                .foregroundStyle(Color.sgjMuted)

                if bucket.missingAmountCount > 0 || bucket.missingRateCount > 0 {
                    Text("待补 \(bucket.missingAmountCount) · 待换算 \(bucket.missingRateCount)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }

            Spacer()

            Button {
                openDetails()
            } label: {
                Label("查看明细", systemImage: "list.bullet.rectangle")
                    .labelStyle(.iconOnly)
            }
            .sgjGlassButton(prominent: true, tint: Color.sgjCoral)
            .accessibilityLabel("查看明细")
        }
        .padding(10)
        .background(Color.sgjCoral.opacity(0.1), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.sgjCoral.opacity(0.16), lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trendBucketSelectionPreview")
    }
}

struct ChartExportActions: View {
    let imageURL: URL?
    let message: String?
    let exportImage: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                exportImage()
            } label: {
                Label(imageURL == nil ? "生成统计图图片" : "重新生成统计图图片", systemImage: "photo")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .sgjGlassButton(tint: Color.sgjCoral)

            if let imageURL {
                ShareLink(item: imageURL) {
                    Label("分享统计图图片", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .sgjGlassButton(tint: Color.sgjTeal)
            }

            if let message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(Color.sgjMuted)
            }
        }
    }
}

struct CountChartSection: View {
    let title: String
    let items: [DistributionChartItem]
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))

            if items.isEmpty {
                Text("暂无数据")
                    .font(.caption)
                    .foregroundStyle(Color.sgjMuted)
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                Chart(items) { item in
                    BarMark(
                        x: .value("次数", item.count),
                        y: .value(title, item.title)
                    )
                    .foregroundStyle(tint)
                    .annotation(position: .trailing) {
                        Text("\(item.count)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Color.sgjMuted)
                    }
                }
                .frame(height: chartHeight)
                .chartXAxis {
                    AxisMarks(position: .bottom, values: .automatic(desiredCount: 3))
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
            }
        }
    }

    private var chartHeight: CGFloat {
        max(80, CGFloat(items.count) * 34)
    }
}

struct DistributionChartItem: Identifiable {
    let title: String
    let count: Int

    var id: String { title }
}

struct BudgetProgressCard: View {
    let status: BudgetStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label(status.cycle.budgetTitle, systemImage: "gauge.with.dots.needle.67percent")
                    .font(.headline)
                Spacer()
                Text(statusLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(statusColor)
            }

            HStack(alignment: .lastTextBaseline) {
                Text(AppFormatters.currency(status.spentAmount, code: status.summary.displayCurrency))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.sgjInk)
                Text("/ \(AppFormatters.currency(status.limitAmount, code: status.summary.displayCurrency))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: min(status.usageRatio, 1))
                .tint(statusColor)

            Text(detailText)
                .font(.caption)
                .foregroundStyle(statusColor)

            if status.summary.missingAmountCount > 0 || status.summary.missingRateCount > 0 {
                Label("\(status.cycle.reminderPrefix)还有 \(status.summary.missingAmountCount) 条待补金额，\(status.summary.missingRateCount) 条待换算，预算进度可能偏低。", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .sgjCard()
    }

    private var statusColor: Color {
        if status.isOverBudget { return Color.sgjCoral }
        if status.isNearLimit { return .orange }
        return Color.sgjTeal
    }

    private var statusLabel: String {
        if status.isOverBudget { return "已超支" }
        if status.isNearLimit { return "接近预算" }
        return "状态良好"
    }

    private var detailText: String {
        if status.isOverBudget {
            return "已超出 \(AppFormatters.currency(abs(status.remainingAmount), code: status.summary.displayCurrency))"
        }

        return "还剩 \(AppFormatters.currency(status.remainingAmount, code: status.summary.displayCurrency))"
    }
}

struct BudgetRuleStatusCard: View {
    let statuses: [BudgetRuleStatus]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("分类预算", systemImage: "target")
                .font(.headline)

            ForEach(statuses) { status in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(status.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.sgjInk)
                        Spacer()
                        Text(statusLabel(for: status))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(statusColor(for: status))
                    }

                    HStack(alignment: .lastTextBaseline) {
                        Text(AppFormatters.currency(status.spentAmount, code: status.displayCurrency))
                            .font(.headline)
                        if let limitAmount = status.limitAmount {
                            Text("/ \(AppFormatters.currency(limitAmount, code: status.displayCurrency))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("/ 上限待换算")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }

                    ProgressView(value: min(status.usageRatio ?? 0, 1))
                        .tint(statusColor(for: status))

                    if let remainingAmount = status.remainingAmount {
                        Text(remainingAmount >= 0
                             ? "还剩 \(AppFormatters.currency(remainingAmount, code: status.displayCurrency))"
                             : "已超出 \(AppFormatters.currency(abs(remainingAmount), code: status.displayCurrency))")
                            .font(.caption)
                            .foregroundStyle(statusColor(for: status))
                    }

                    if status.missingAmountCount > 0 || status.missingRateCount > 0 || status.limitRateMissing {
                        Label("有 \(status.missingAmountCount) 条待补金额，\(status.missingRateCount) 条待换算。", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                if status.id != statuses.last?.id {
                    Divider()
                }
            }
        }
        .sgjCard()
    }

    private func statusColor(for status: BudgetRuleStatus) -> Color {
        if status.isOverBudget { return Color.sgjCoral }
        if status.isNearLimit || status.limitRateMissing { return .orange }
        return Color.sgjTeal
    }

    private func statusLabel(for status: BudgetRuleStatus) -> String {
        if status.limitRateMissing { return "待换算" }
        if status.isOverBudget { return "已超支" }
        if status.isNearLimit { return "接近上限" }
        return "状态良好"
    }
}

struct AnnualReportCard: View {
    let report: YearlyFoodReport
    let availableYears: [Int]
    @Binding var selectedYear: Int
    let openReport: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("年度食光报告", systemImage: "sparkles")
                    .font(.headline)

                Spacer()

                Picker("年份", selection: $selectedYear) {
                    ForEach(availableYears, id: \.self) { year in
                        Text(String(year)).tag(year)
                    }
                }
                .pickerStyle(.menu)
            }

            HStack(spacing: 18) {
                AnnualPreviewMetric(
                    title: "记录",
                    value: "\(report.records.count)",
                    symbol: "calendar"
                )
                Divider()
                    .frame(height: 44)
                AnnualPreviewMetric(
                    title: "花费",
                    value: AppFormatters.currency(report.totalConvertedAmount, code: report.displayCurrency),
                    symbol: "creditcard"
                )
            }

            HStack {
                Text(report.records.isEmpty ? "查看空白报告" : "查看 \(String(report.year)) 年报告")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(Color.sgjCoral)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(perform: openReport)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(report.records.isEmpty ? "查看空白报告" : "查看 \(String(report.year)) 年报告")
            .accessibilityAddTraits(.isButton)
        }
        .sgjCard()
    }
}

struct AnnualPreviewMetric: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(Color.sgjTeal)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct AnnualReportView: View {
    let report: YearlyFoodReport

    @State private var pdfURL: URL?
    @State private var shareImageURL: URL?
    @State private var exportMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(String(report.year)) 年度食光报告")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Color.sgjInk)
                    Text("记录了 \(report.records.count) 次食光，最常出现的是 \(report.topFoodName ?? "还在积累中")。")
                        .font(.subheadline)
                        .foregroundStyle(Color.sgjMuted)
                }
                .sgjCard()

                AnnualReportExportCard(
                    pdfURL: pdfURL,
                    shareImageURL: shareImageURL,
                    message: exportMessage
                ) {
                    exportPDF()
                } exportShareImage: {
                    exportShareImage()
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatTile(title: "年度总金额", value: AppFormatters.currency(report.totalConvertedAmount, code: report.displayCurrency), symbol: "creditcard.fill", tint: Color.sgjCoral)
                    StatTile(title: "年度均价", value: report.averageAmount.map { AppFormatters.currency($0, code: report.displayCurrency) } ?? "待补", symbol: "chart.line.uptrend.xyaxis", tint: Color.sgjTeal)
                    StatTile(title: "eco 次数", value: "\(report.ecoCount)", symbol: "leaf.fill", tint: Color.sgjLeaf)
                    StatTile(title: "大吃次数", value: "\(report.feastCount)", symbol: "flame.fill", tint: .orange)
                }

                MonthlyRhythmView(report: report)
                AnnualHighlightsView(report: report)

                if report.missingAmountCount > 0 || report.missingRateCount > 0 {
                    Label("还有 \(report.missingAmountCount) 条待补金额，\(report.missingRateCount) 条待换算。", systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                        .sgjCard()
                }
            }
            .padding()
        }
        .warmBackground()
        .navigationTitle("年度报告")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private func exportPDF() {
        do {
            pdfURL = try BackupService.writeAnnualReportPDF(report: report)
            exportMessage = "已生成年度报告 PDF"
        } catch {
            pdfURL = nil
            exportMessage = "导出失败：\(error.localizedDescription)"
        }
    }

    private func exportShareImage() {
        do {
            shareImageURL = try BackupService.writeAnnualReportShareImage(report: report)
            exportMessage = "已生成年度报告分享图"
        } catch {
            shareImageURL = nil
            exportMessage = "导出失败：\(error.localizedDescription)"
        }
    }
}

struct AnnualReportExportCard: View {
    let pdfURL: URL?
    let shareImageURL: URL?
    let message: String?
    let exportPDF: () -> Void
    let exportShareImage: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                exportPDF()
            } label: {
                Label(pdfURL == nil ? "生成年度报告 PDF" : "重新生成年度报告 PDF", systemImage: "doc.richtext")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .sgjGlassButton(prominent: true, tint: Color.sgjCoral)

            if let pdfURL {
                ShareLink(item: pdfURL) {
                    Label("分享年度报告 PDF", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .sgjGlassButton(tint: Color.sgjCoral)
            }

            Button {
                exportShareImage()
            } label: {
                Label(shareImageURL == nil ? "生成年度分享图" : "重新生成年度分享图", systemImage: "photo")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .sgjGlassButton(prominent: true, tint: Color.sgjTeal)

            if let shareImageURL {
                ShareLink(item: shareImageURL) {
                    Label("分享年度图片", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .sgjGlassButton(tint: Color.sgjTeal)
            }

            if let message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(Color.sgjMuted)
            }
        }
        .sgjCard()
    }
}

struct MonthlyRhythmView: View {
    let report: YearlyFoodReport

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("月度节奏")
                    .font(.headline)
                Spacer()
                Text(report.mostActiveMonthTitle ?? "暂无峰值")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.sgjCoral)
            }

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<12, id: \.self) { index in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(index == report.mostActiveMonthIndex ? Color.sgjCoral : Color.sgjTeal.opacity(0.55))
                            .frame(height: barHeight(for: report.monthlyRecordCounts[index]))
                        Text("\(index + 1)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(width: 18)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 112, alignment: .bottom)
        }
        .sgjCard()
    }

    private func barHeight(for count: Int) -> CGFloat {
        let maxCount = max(report.monthlyRecordCounts.max() ?? 0, 1)
        return max(8, CGFloat(count) / CGFloat(maxCount) * 84)
    }
}

struct AnnualHighlightsView: View {
    let report: YearlyFoodReport

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("年度关键词")
                .font(.headline)

            HighlightRow(title: "最常吃", value: report.topFoodName ?? "暂无", symbol: "fork.knife")
            HighlightRow(title: "常用转盘", value: report.topWheelTitle ?? "暂无", symbol: "circle.grid.cross")
            HighlightRow(title: "高频标签", value: report.topTag ?? "暂无", symbol: "tag")
            HighlightRow(title: "主要币种", value: report.currencyDistribution.first?.0 ?? report.displayCurrency, symbol: "banknote")
        }
        .sgjCard()
    }
}

struct HighlightRow: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Color.sgjCoral)
                .frame(width: 24)
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.body.weight(.semibold))
                .multilineTextAlignment(.trailing)
        }
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let symbol: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
                .font(.title3)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.title3.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sgjCard()
    }
}

struct DistributionSection: View {
    let title: String
    let values: [(String, Int)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            if values.isEmpty {
                Text("暂无数据")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(values.prefix(6), id: \.0) { item in
                    HStack {
                        Text(item.0)
                        Spacer()
                        Text("\(item.1)")
                            .font(.body.weight(.semibold))
                    }
                    ProgressView(value: Double(item.1), total: Double(values.first?.1 ?? item.1))
                        .tint(Color.sgjCoral)
                }
            }
        }
        .sgjCard()
    }
}
