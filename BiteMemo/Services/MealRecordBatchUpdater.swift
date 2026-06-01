import Foundation

enum MealRecordBatchUpdater {
    @discardableResult
    static func fillMissingAmounts(
        records: [MealRecord],
        amount: Double,
        currency: String,
        statisticsCurrency: String,
        rates: [ExchangeRateSnapshot],
        now: Date = .now
    ) -> Int {
        var updatedCount = 0
        let normalizedCurrency = currency.uppercased()
        let normalizedStatisticsCurrency = statisticsCurrency.uppercased()

        for record in records where record.originalAmount == nil {
            let conversion = CurrencyConverter.convert(
                amount: amount,
                from: normalizedCurrency,
                to: normalizedStatisticsCurrency,
                rates: rates
            )

            record.originalAmount = amount
            record.originalCurrency = normalizedCurrency
            record.convertedAmount = conversion?.amount
            record.statisticsCurrency = normalizedStatisticsCurrency
            record.exchangeRate = conversion?.rate
            record.exchangeRateDate = conversion?.rateDate
            record.exchangeRateSource = conversion?.source ?? "Frankfurter"
            record.exchangeRateIsManual = conversion?.isManual ?? false
            record.updatedAt = now
            updatedCount += 1
        }

        return updatedCount
    }
}
