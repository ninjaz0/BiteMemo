import SwiftData
import SwiftUI

struct HistoryTabView: View {
    @Query(sort: \MealRecord.date, order: .reverse) private var records: [MealRecord]

    @State private var searchText = ""
    @State private var selectedCurrency = "全部"
    @State private var selectedWheelTitle = "全部"
    @State private var selectedTag = "全部"
    @State private var dateScope: HistoryDateScope = .all
    @State private var amountStatus: HistoryAmountStatus = .all

    private var filteredRecords: [MealRecord] {
        HistoryFilter(
            searchText: searchText,
            currency: selectedCurrency,
            wheelTitle: selectedWheelTitle,
            tag: selectedTag,
            dateScope: dateScope,
            amountStatus: amountStatus
        )
        .apply(to: records)
    }

    private var currencies: [String] {
        [HistoryFilter.allValue] + Array(Set(records.map(\.originalCurrency))).sorted()
    }

    private var wheelTitles: [String] {
        [HistoryFilter.allValue] + Array(Set(records.map(\.wheelTitle).filter { !$0.isEmpty })).sorted()
    }

    private var tags: [String] {
        [HistoryFilter.allValue] + Array(Set(records.flatMap(\.tags).filter { !$0.isEmpty })).sorted()
    }

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    filterSection

                    if filteredRecords.isEmpty {
                        ContentUnavailableView("还没有记录", systemImage: "book.pages", description: Text("从转盘确认“就这个了！”后会出现在这里。"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                            .sgjCard()
                    } else {
                        ForEach(filteredRecords) { record in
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
                .padding()
                .padding(.bottom, 96)
            }
        }
        .searchable(text: $searchText, prompt: "搜索食物、备注或标签")
        .warmBackground()
    }

    private var filterSection: some View {
        SGJGlassSection("筛选", systemImage: "line.3.horizontal.decrease.circle") {
            VStack(spacing: 10) {
                HStack {
                    Text("日期")
                    Spacer()
                    Picker("日期", selection: $dateScope) {
                        ForEach(HistoryDateScope.allCases) { scope in
                            Text(scope.title).tag(scope)
                        }
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()

                HStack {
                    Text("转盘")
                    Spacer()
                    Picker("转盘", selection: $selectedWheelTitle) {
                        ForEach(wheelTitles, id: \.self) { wheelTitle in
                            Text(wheelTitle).tag(wheelTitle)
                        }
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()

                HStack {
                    Text("标签")
                    Spacer()
                    Picker("标签", selection: $selectedTag) {
                        ForEach(tags, id: \.self) { tag in
                            Text(tag).tag(tag)
                        }
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()

                HStack {
                    Text("货币")
                    Spacer()
                    Picker("货币", selection: $selectedCurrency) {
                        ForEach(currencies, id: \.self) { currency in
                            Text(currency).tag(currency)
                        }
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()

                HStack {
                    Text("金额状态")
                    Spacer()
                    Picker("金额状态", selection: $amountStatus) {
                        ForEach(HistoryAmountStatus.allCases) { status in
                            Text(status.title).tag(status)
                        }
                    }
                    .labelsHidden()
                }
                .padding(10)
                .sgjFieldBackground()
            }
        }
    }
}

enum HistoryDateScope: String, CaseIterable, Identifiable {
    case all
    case today
    case thisWeek
    case thisMonth
    case thisYear

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "全部"
        case .today: "今天"
        case .thisWeek: "本周"
        case .thisMonth: "本月"
        case .thisYear: "今年"
        }
    }

    func matches(_ date: Date, calendar: Calendar, now: Date) -> Bool {
        switch self {
        case .all:
            true
        case .today:
            calendar.isDate(date, inSameDayAs: now)
        case .thisWeek:
            calendar.dateInterval(of: .weekOfYear, for: now)?.contains(date) ?? false
        case .thisMonth:
            calendar.dateInterval(of: .month, for: now)?.contains(date) ?? false
        case .thisYear:
            calendar.dateInterval(of: .year, for: now)?.contains(date) ?? false
        }
    }
}

enum HistoryAmountStatus: String, CaseIterable, Identifiable {
    case all
    case missingAmount
    case missingRate
    case completed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "全部"
        case .missingAmount: "待补金额"
        case .missingRate: "待换算"
        case .completed: "已完成"
        }
    }

    func matches(_ record: MealRecord) -> Bool {
        switch self {
        case .all:
            true
        case .missingAmount:
            record.originalAmount == nil
        case .missingRate:
            record.originalAmount != nil
                && record.originalCurrency != record.statisticsCurrency
                && record.convertedAmount == nil
        case .completed:
            record.originalAmount != nil
                && (record.originalCurrency == record.statisticsCurrency || record.convertedAmount != nil)
        }
    }
}

struct HistoryFilter {
    static let allValue = "全部"

    var searchText = ""
    var currency = allValue
    var wheelTitle = allValue
    var tag = allValue
    var dateScope: HistoryDateScope = .all
    var amountStatus: HistoryAmountStatus = .all
    var calendar = Calendar.current
    var now = Date.now

    init(
        searchText: String = "",
        currency: String = Self.allValue,
        wheelTitle: String = Self.allValue,
        tag: String = Self.allValue,
        dateScope: HistoryDateScope = .all,
        amountStatus: HistoryAmountStatus = .all,
        calendar: Calendar = .current,
        now: Date = .now
    ) {
        self.searchText = searchText
        self.currency = currency
        self.wheelTitle = wheelTitle
        self.tag = tag
        self.dateScope = dateScope
        self.amountStatus = amountStatus
        self.calendar = calendar
        self.now = now
    }

    func apply(to records: [MealRecord]) -> [MealRecord] {
        records.filter(matches)
    }

    func matches(_ record: MealRecord) -> Bool {
        matchesSearch(record)
            && matchesSelection(currency, record.originalCurrency)
            && matchesSelection(wheelTitle, record.wheelTitle)
            && matchesTag(record)
            && dateScope.matches(record.date, calendar: calendar, now: now)
            && amountStatus.matches(record)
    }

    private func matchesSearch(_ record: MealRecord) -> Bool {
        let normalizedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedSearch.isEmpty else { return true }

        return record.foodName.localizedCaseInsensitiveContains(normalizedSearch)
            || record.wheelTitle.localizedCaseInsensitiveContains(normalizedSearch)
            || record.note.localizedCaseInsensitiveContains(normalizedSearch)
            || record.tags.contains { $0.localizedCaseInsensitiveContains(normalizedSearch) }
    }

    private func matchesSelection(_ selection: String, _ value: String) -> Bool {
        selection == Self.allValue || value == selection
    }

    private func matchesTag(_ record: MealRecord) -> Bool {
        tag == Self.allValue || record.tags.contains(tag)
    }
}

struct MealRecordRow: View {
    let record: MealRecord

    var body: some View {
        HStack(spacing: 12) {
            FoodImageView(data: record.imageData, size: 58)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(record.foodName)
                        .font(.headline)
                        .foregroundStyle(Color.sgjInk)
                    if record.rating > 0 {
                        Text(String(repeating: "★", count: record.rating))
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
                Text("\(AppFormatters.shortDate(record.date)) · \(record.wheelTitle) · \(record.mealSlot.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !record.note.isEmpty {
                    Text(record.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(AppFormatters.currency(record.originalAmount, code: record.originalCurrency))
                    .font(.subheadline.weight(.semibold))
                if let converted = record.convertedAmount, record.statisticsCurrency != record.originalCurrency {
                    Text(AppFormatters.currency(converted, code: record.statisticsCurrency))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
