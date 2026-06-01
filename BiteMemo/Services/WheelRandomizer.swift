import Foundation

struct WheelRandomizer {
    static func candidatePool(
        options: [WheelOption],
        records: [MealRecord],
        avoidRepeatDays: Int,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [WheelOption] {
        let enabled = options.filter { $0.isEnabled && !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !enabled.isEmpty, avoidRepeatDays > 0 else { return enabled }

        let filtered = enabled.filter { option in
            let optionAvoidDays = option.avoidRepeatDays > 0 ? option.avoidRepeatDays : avoidRepeatDays
            guard optionAvoidDays > 0 else { return true }
            guard let cutoff = calendar.date(byAdding: .day, value: -optionAvoidDays, to: now) else { return true }

            return !records.contains { record in
                let matchesID = record.optionID == option.id
                let matchesName = record.foodName == option.title
                return (matchesID || matchesName) && record.date >= cutoff
            }
        }

        return filtered.isEmpty ? enabled : filtered
    }

    static func pickOption(
        options: [WheelOption],
        records: [MealRecord],
        avoidRepeatDays: Int,
        now: Date = .now,
        randomUnit: Double = Double.random(in: 0..<1)
    ) -> WheelOption? {
        let candidates = candidatePool(
            options: options,
            records: records,
            avoidRepeatDays: avoidRepeatDays,
            now: now
        )
        guard !candidates.isEmpty else { return nil }

        let totalWeight = candidates.reduce(0) { partial, option in
            partial + max(0.1, option.defaultWeight)
        }
        let threshold = min(max(randomUnit, 0), 0.999_999) * totalWeight

        var runningTotal = 0.0
        for option in candidates {
            runningTotal += max(0.1, option.defaultWeight)
            if threshold <= runningTotal {
                return option
            }
        }

        return candidates.last
    }
}

