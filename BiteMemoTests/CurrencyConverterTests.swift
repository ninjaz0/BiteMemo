import XCTest
@testable import BiteMemo

final class CurrencyConverterTests: XCTestCase {
    func testSameCurrencyKeepsAmount() {
        let result = CurrencyConverter.convert(amount: 88, from: "CNY", to: "CNY", rates: [])

        XCTAssertEqual(result?.amount, 88)
        XCTAssertEqual(result?.rate, 1)
    }

    func testUsesDirectRate() {
        let rate = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7.2,
            rateDate: .now
        )

        let result = CurrencyConverter.convert(amount: 10, from: "USD", to: "CNY", rates: [rate])

        XCTAssertEqual(result?.amount ?? -1, 72, accuracy: 0.001)
    }

    func testUsesReverseRate() {
        let rate = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7.2,
            rateDate: .now
        )

        let result = CurrencyConverter.convert(amount: 72, from: "CNY", to: "USD", rates: [rate])

        XCTAssertEqual(result?.amount ?? 0, 10, accuracy: 0.001)
    }

    func testManualRateOverridesNewerAutomaticRate() {
        let automatic = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7,
            rateDate: Date(timeIntervalSince1970: 2_000),
            source: "Frankfurter",
            fetchedAt: Date(timeIntervalSince1970: 2_000)
        )
        let manual = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7.5,
            rateDate: Date(timeIntervalSince1970: 1_000),
            source: "Manual Override",
            isManual: true,
            fetchedAt: Date(timeIntervalSince1970: 1_000)
        )

        let result = CurrencyConverter.convert(amount: 10, from: "USD", to: "CNY", rates: [automatic, manual])

        XCTAssertEqual(result?.amount ?? -1, 75, accuracy: 0.001)
        XCTAssertEqual(result?.source, "Manual Override")
        XCTAssertEqual(result?.isManual, true)
    }

    func testReverseManualRateOverridesDirectAutomaticRate() {
        let directAutomatic = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7,
            rateDate: .now
        )
        let reverseManual = ExchangeRateSnapshot(
            baseCurrency: "CNY",
            targetCurrency: "USD",
            rate: 0.125,
            rateDate: .now,
            source: "Manual Override",
            isManual: true
        )

        let result = CurrencyConverter.convert(amount: 2, from: "USD", to: "CNY", rates: [directAutomatic, reverseManual])

        XCTAssertEqual(result?.amount ?? -1, 16, accuracy: 0.001)
        XCTAssertEqual(result?.isManual, true)
    }

    func testParsesLocalizedDecimalSeparators() {
        XCTAssertEqual(AppFormatters.decimalNumber(from: "0。14"), 0.14)
        XCTAssertEqual(AppFormatters.decimalNumber(from: "7，25"), 7.25)
        XCTAssertEqual(AppFormatters.decimalNumber(from: "12.5"), 12.5)
    }

    func testBatchUpdaterFillsOnlyMissingAmountsWithConversionSnapshot() {
        let usdCny = ExchangeRateSnapshot(
            baseCurrency: "USD",
            targetCurrency: "CNY",
            rate: 7.2,
            rateDate: Date(timeIntervalSince1970: 100)
        )
        let missing = MealRecord(
            foodName: "面条",
            wheelTitle: "正常",
            wheelKind: .normal
        )
        let completed = MealRecord(
            foodName: "盖饭",
            wheelTitle: "正常",
            wheelKind: .normal,
            originalAmount: 18,
            originalCurrency: "CNY",
            convertedAmount: 18,
            statisticsCurrency: "CNY"
        )

        let updatedCount = MealRecordBatchUpdater.fillMissingAmounts(
            records: [missing, completed],
            amount: 10,
            currency: "USD",
            statisticsCurrency: "CNY",
            rates: [usdCny],
            now: Date(timeIntervalSince1970: 200)
        )

        XCTAssertEqual(updatedCount, 1)
        XCTAssertEqual(missing.originalAmount, 10)
        XCTAssertEqual(missing.originalCurrency, "USD")
        XCTAssertEqual(missing.convertedAmount ?? 0, 72, accuracy: 0.001)
        XCTAssertEqual(missing.statisticsCurrency, "CNY")
        XCTAssertEqual(missing.exchangeRate, 7.2)
        XCTAssertEqual(missing.exchangeRateDate, Date(timeIntervalSince1970: 100))
        XCTAssertEqual(completed.originalAmount, 18)
        XCTAssertEqual(completed.convertedAmount, 18)
    }
}
