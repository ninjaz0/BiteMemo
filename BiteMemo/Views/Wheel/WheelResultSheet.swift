import SwiftData
import SwiftUI

struct WheelResultSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(ExchangeRateService.self) private var exchangeRateService

    @Query private var settings: [CurrencySettings]

    let wheel: Wheel
    let option: WheelOption
    let retry: () -> Void

    @State private var amountText = ""
    @State private var selectedCurrency = "CNY"
    @State private var note = ""
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                SGJGlassContainer(spacing: 14) {
                    VStack(spacing: 14) {
                        FoodImageView(data: option.imageData, size: 132, cornerRadius: 14)
                            .padding(.top, 8)

                        VStack(spacing: 6) {
                            Text(option.title)
                                .font(.title.weight(.bold))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Color.sgjInk)
                            if !option.detail.isEmpty {
                                Text(option.detail)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.sgjMuted)
                                    .multilineTextAlignment(.center)
                            }
                        }

                        VStack(spacing: 12) {
                            HStack {
                                TextField("本次金额", text: $amountText)
                                    .keyboardType(.decimalPad)
                                Picker("货币", selection: $selectedCurrency) {
                                    ForEach(activeCurrencies, id: \.self) { currency in
                                        Text(currency).tag(currency)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                            .padding(12)
                            .sgjFieldBackground()

                            TextField("先记一句备注", text: $note, axis: .vertical)
                                .lineLimit(2...4)
                                .padding(12)
                                .sgjFieldBackground()
                        }
                        .sgjCard()
                    }
                }
                .padding()
            }
            .warmBackground()
            .safeAreaInset(edge: .bottom) {
                actionBar
            }
            .navigationTitle("今天吃这个")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .onAppear {
            selectedCurrency = settings.first?.defaultEntryCurrency ?? "CNY"
        }
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
                retry()
            } label: {
                Text("再看看呢")
                    .frame(maxWidth: .infinity)
            }
            .sgjGlassButton(tint: Color.sgjMuted)

            Button {
                Task { await saveMeal() }
            } label: {
                if isSaving {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("就这个了！")
                        .frame(maxWidth: .infinity)
                }
            }
            .sgjGlassButton(prominent: true, tint: Color.sgjCoral)
            .disabled(isSaving)
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .sgjBottomGlassBar()
    }

    private var activeCurrencies: [String] {
        settings.first?.favoriteCurrencies ?? CurrencyConverter.supportedCurrencies
    }

    private func saveMeal() async {
        isSaving = true
        defer { isSaving = false }

        let appSettings = settings.first ?? {
            let created = CurrencySettings()
            modelContext.insert(created)
            return created
        }()
        let amount = parseAmount(amountText)
        var conversion: ConversionResult?

        if let amount {
            await exchangeRateService.refreshIfNeeded(
                context: modelContext,
                baseCurrency: selectedCurrency,
                targetCurrencies: [appSettings.statisticsCurrency],
                force: false
            )
            conversion = CurrencyConverter.convert(
                amount: amount,
                from: selectedCurrency,
                to: appSettings.statisticsCurrency,
                rates: exchangeRateService.cachedRates(context: modelContext)
            )
        }

        let record = MealRecord(
            foodName: option.title,
            wheelTitle: wheel.title,
            wheelKind: wheel.kind,
            wheelID: wheel.id,
            optionID: option.id,
            date: .now,
            mealSlot: .current(),
            originalAmount: amount,
            originalCurrency: selectedCurrency,
            convertedAmount: conversion?.amount,
            statisticsCurrency: appSettings.statisticsCurrency,
            exchangeRate: conversion?.rate,
            exchangeRateDate: conversion?.rateDate,
            exchangeRateSource: conversion?.source ?? "Frankfurter",
            exchangeRateIsManual: conversion?.isManual ?? false,
            note: note,
            tags: option.tags
        )
        modelContext.insert(record)
        try? modelContext.save()
        dismiss()
    }

    private func parseAmount(_ text: String) -> Double? {
        AppFormatters.decimalNumber(from: text)
    }
}
