import Foundation

struct ConversionResult: Equatable {
    let amount: Double
    let rate: Double
    let rateDate: Date?
    let source: String
    let isManual: Bool
}

struct CurrencyConverter {
    static let supportedCurrencies = ["CNY", "USD", "JPY", "EUR", "GBP", "HKD", "AUD", "CAD", "SGD", "KRW", "THB", "MYR"]

    static func convert(
        amount: Double,
        from sourceCurrency: String,
        to targetCurrency: String,
        rates: [ExchangeRateSnapshot]
    ) -> ConversionResult? {
        let source = sourceCurrency.uppercased()
        let target = targetCurrency.uppercased()

        if source == target {
            return ConversionResult(amount: amount, rate: 1, rateDate: nil, source: "Same currency", isManual: false)
        }

        let direct = latestRate(from: source, to: target, rates: rates)
        let reverse = latestRate(from: target, to: source, rates: rates)

        if let direct, direct.isManual {
            return ConversionResult(
                amount: amount * direct.rate,
                rate: direct.rate,
                rateDate: direct.rateDate,
                source: direct.source,
                isManual: direct.isManual
            )
        }

        if let reverse, reverse.isManual, reverse.rate != 0 {
            let rate = 1 / reverse.rate
            return ConversionResult(
                amount: amount * rate,
                rate: rate,
                rateDate: reverse.rateDate,
                source: reverse.source,
                isManual: reverse.isManual
            )
        }

        if let direct {
            return ConversionResult(
                amount: amount * direct.rate,
                rate: direct.rate,
                rateDate: direct.rateDate,
                source: direct.source,
                isManual: direct.isManual
            )
        }

        if let reverse, reverse.rate != 0 {
            let rate = 1 / reverse.rate
            return ConversionResult(
                amount: amount * rate,
                rate: rate,
                rateDate: reverse.rateDate,
                source: reverse.source,
                isManual: reverse.isManual
            )
        }

        return nil
    }

    static func latestRate(
        from sourceCurrency: String,
        to targetCurrency: String,
        rates: [ExchangeRateSnapshot]
    ) -> ExchangeRateSnapshot? {
        let source = sourceCurrency.uppercased()
        let target = targetCurrency.uppercased()
        let matchingRates = rates
            .filter { $0.baseCurrency == source && $0.targetCurrency == target }

        let manualRates = matchingRates.filter(\.isManual)
        if !manualRates.isEmpty {
            return latest(manualRates)
        }

        return latest(matchingRates)
    }

    private static func latest(_ rates: [ExchangeRateSnapshot]) -> ExchangeRateSnapshot? {
        rates
            .sorted {
                if $0.rateDate == $1.rateDate {
                    return $0.fetchedAt > $1.fetchedAt
                }
                return $0.rateDate > $1.rateDate
            }
            .first
    }
}
