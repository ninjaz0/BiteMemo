import Foundation
import SwiftData

struct FrankfurterResponse: Decodable {
    let amount: Double
    let base: String
    let date: String
    let rates: [String: Double]
}

@MainActor
@Observable
final class ExchangeRateService {
    var isUpdating = false
    var lastError: String?
    var lastUpdateMessage = "尚未更新"

    private let calendar = Calendar(identifier: .gregorian)

    func refreshIfNeeded(
        context: ModelContext,
        baseCurrency: String,
        targetCurrencies: [String],
        force: Bool = false
    ) async {
        let normalizedBase = baseCurrency.uppercased()
        let targets = Array(Set(targetCurrencies.map { $0.uppercased() }))
            .filter { $0 != normalizedBase }
            .sorted()

        guard !targets.isEmpty else {
            lastUpdateMessage = "同币种无需换算"
            return
        }

        if !force, hasFreshRates(context: context, baseCurrency: normalizedBase, targetCurrencies: targets) {
            lastUpdateMessage = "汇率仍在 24 小时内"
            return
        }

        await refresh(context: context, baseCurrency: normalizedBase, targetCurrencies: targets)
    }

    func refresh(
        context: ModelContext,
        baseCurrency: String,
        targetCurrencies: [String]
    ) async {
        let normalizedBase = baseCurrency.uppercased()
        let targets = Array(Set(targetCurrencies.map { $0.uppercased() }))
            .filter { $0 != normalizedBase }
            .sorted()

        guard !targets.isEmpty else { return }

        isUpdating = true
        lastError = nil
        defer { isUpdating = false }

        var components = URLComponents(string: "https://api.frankfurter.app/latest")
        components?.queryItems = [
            URLQueryItem(name: "from", value: normalizedBase),
            URLQueryItem(name: "to", value: targets.joined(separator: ","))
        ]

        guard let url = components?.url else {
            lastError = "汇率请求地址无效"
            return
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let httpResponse = response as? HTTPURLResponse, !(200..<300).contains(httpResponse.statusCode) {
                throw URLError(.badServerResponse)
            }

            let decoder = JSONDecoder()
            let payload = try decoder.decode(FrankfurterResponse.self, from: data)
            let rateDate = Self.dateFormatter.date(from: payload.date) ?? .now

            for (currency, rate) in payload.rates {
                let snapshot = ExchangeRateSnapshot(
                    baseCurrency: payload.base,
                    targetCurrency: currency,
                    rate: rate,
                    rateDate: rateDate,
                    source: "Frankfurter"
                )
                context.insert(snapshot)
            }

            updateSettingsTimestamp(context: context)
            try context.save()
            lastUpdateMessage = "已更新 \(payload.base) -> \(targets.joined(separator: ", "))"
        } catch {
            lastError = "汇率更新失败，已继续使用本地缓存"
            lastUpdateMessage = "使用缓存汇率"
        }
    }

    func cachedRates(context: ModelContext) -> [ExchangeRateSnapshot] {
        let descriptor = FetchDescriptor<ExchangeRateSnapshot>(
            sortBy: [SortDescriptor(\.rateDate, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    private func hasFreshRates(
        context: ModelContext,
        baseCurrency: String,
        targetCurrencies: [String]
    ) -> Bool {
        let rates = cachedRates(context: context)
        let freshCutoff = Date().addingTimeInterval(-24 * 60 * 60)
        return targetCurrencies.allSatisfy { target in
            CurrencyConverter.latestRate(from: baseCurrency, to: target, rates: rates)?.fetchedAt ?? .distantPast >= freshCutoff
        }
    }

    private func updateSettingsTimestamp(context: ModelContext) {
        let settings = (try? context.fetch(FetchDescriptor<CurrencySettings>())) ?? []
        if let first = settings.first {
            first.lastUpdatedAt = .now
            first.updatedAt = .now
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

