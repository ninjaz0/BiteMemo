import PhotosUI
import SwiftData
import SwiftUI

struct MealDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ExchangeRateService.self) private var exchangeRateService

    @Query private var settings: [CurrencySettings]

    @Bindable var record: MealRecord

    @State private var amountText = ""
    @State private var currency = "CNY"
    @State private var tagsText = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isUpdatingRate = false

    var body: some View {
        ScrollView {
            SGJGlassContainer(spacing: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    SGJGlassSection("这餐照片", systemImage: "photo") {
                        HStack {
                            Spacer()
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                FoodImageView(data: record.imageData, size: 180, cornerRadius: 14)
                            }
                            Spacer()
                        }
                    }

                    SGJGlassSection("基础信息", systemImage: "fork.knife") {
                        TextField("食物", text: $record.foodName)
                            .padding(10)
                            .sgjFieldBackground()
                        DatePicker("时间", selection: $record.date)
                            .padding(10)
                            .sgjFieldBackground()
                        HStack {
                            Text("餐别")
                            Spacer()
                            Picker("餐别", selection: $record.mealSlotRaw) {
                                ForEach(MealSlot.allCases) { slot in
                                    Text(slot.title).tag(slot.rawValue)
                                }
                            }
                            .labelsHidden()
                        }
                        .padding(10)
                        .sgjFieldBackground()
                    }

                    SGJGlassSection("金额", systemImage: "creditcard") {
                        TextField("金额", text: $amountText)
                            .keyboardType(.decimalPad)
                            .padding(10)
                            .sgjFieldBackground()
                        HStack {
                            Text("货币")
                            Spacer()
                            Picker("货币", selection: $currency) {
                                ForEach(activeCurrencies, id: \.self) { currency in
                                    Text(currency).tag(currency)
                                }
                            }
                            .labelsHidden()
                        }
                        .padding(10)
                        .sgjFieldBackground()
                        Button {
                            Task { await updateConversion() }
                        } label: {
                            if isUpdatingRate {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                            } else {
                                Label("更新汇率换算", systemImage: "arrow.triangle.2.circlepath")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .sgjGlassButton(tint: Color.sgjCoral)

                        if let converted = record.convertedAmount {
                            Text("统计金额：\(AppFormatters.currency(converted, code: record.statisticsCurrency))")
                                .foregroundStyle(.secondary)
                            if let exchangeRateDescription {
                                Text(exchangeRateDescription)
                                    .font(.caption)
                                    .foregroundStyle(record.exchangeRateIsManual ? Color.sgjCoral : .secondary)
                            }
                        } else if record.originalAmount != nil {
                            Text("这条记录暂时缺少可用汇率")
                                .foregroundStyle(.orange)
                        }
                    }

                    SGJGlassSection("回忆", systemImage: "book.pages") {
                        TextField("备注", text: $record.note, axis: .vertical)
                            .lineLimit(3...8)
                            .padding(10)
                            .sgjFieldBackground()
                        HStack {
                            Text("评分")
                            Spacer()
                            Picker("评分", selection: $record.rating) {
                                Text("未评分").tag(0)
                                ForEach(1...5, id: \.self) { score in
                                    Text(String(repeating: "★", count: score)).tag(score)
                                }
                            }
                            .labelsHidden()
                        }
                        .padding(10)
                        .sgjFieldBackground()
                        TextField("标签，用逗号分隔", text: $tagsText)
                            .padding(10)
                            .sgjFieldBackground()
                    }
                }
            }
            .padding()
        }
        .navigationTitle(record.foodName)
        .navigationBarTitleDisplayMode(.inline)
        .warmBackground()
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") {
                    Task { await updateConversion() }
                }
            }
        }
        .onAppear {
            amountText = record.originalAmount.map { String(format: "%.2f", $0) } ?? ""
            currency = record.originalCurrency
            tagsText = record.tags.joined(separator: ", ")
        }
        .task(id: selectedPhoto) {
            guard let selectedPhoto else { return }
            if let data = try? await selectedPhoto.loadTransferable(type: Data.self) {
                record.imageData = normalizedImageData(data) ?? data
                record.updatedAt = .now
                try? modelContext.save()
            }
        }
    }

    private var activeCurrencies: [String] {
        settings.first?.favoriteCurrencies ?? CurrencyConverter.supportedCurrencies
    }

    private var exchangeRateDescription: String? {
        guard let rate = record.exchangeRate else { return nil }
        let source = record.exchangeRateIsManual ? "手动覆盖" : record.exchangeRateSource
        let dateText = record.exchangeRateDate.map { AppFormatters.shortDate($0) } ?? "同币种"
        return "汇率：1 \(record.originalCurrency) = \(rate.formatted()) \(record.statisticsCurrency) · \(source) · \(dateText)"
    }

    private func saveLocalFields() {
        record.originalAmount = parseAmount(amountText)
        record.originalCurrency = currency
        record.tags = tagsText
            .split { ",，、 ".contains($0) }
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        record.updatedAt = .now
    }

    private func updateConversion() async {
        isUpdatingRate = true
        defer { isUpdatingRate = false }
        saveLocalFields()

        guard let amount = record.originalAmount else {
            record.convertedAmount = nil
            try? modelContext.save()
            return
        }

        let statisticsCurrency = settings.first?.statisticsCurrency ?? "CNY"
        await exchangeRateService.refreshIfNeeded(
            context: modelContext,
            baseCurrency: currency,
            targetCurrencies: [statisticsCurrency],
            force: false
        )
        let conversion = CurrencyConverter.convert(
            amount: amount,
            from: currency,
            to: statisticsCurrency,
            rates: exchangeRateService.cachedRates(context: modelContext)
        )
        record.convertedAmount = conversion?.amount
        record.statisticsCurrency = statisticsCurrency
        record.exchangeRate = conversion?.rate
        record.exchangeRateDate = conversion?.rateDate
        record.exchangeRateSource = conversion?.source ?? "Frankfurter"
        record.exchangeRateIsManual = conversion?.isManual ?? false
        record.updatedAt = .now
        try? modelContext.save()
    }

    private func parseAmount(_ text: String) -> Double? {
        AppFormatters.decimalNumber(from: text)
    }

    private func normalizedImageData(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let maxSide: CGFloat = 1400
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let targetSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resized.jpegData(compressionQuality: 0.84)
    }
}
