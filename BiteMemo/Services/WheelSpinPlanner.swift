import Foundation

struct WheelSpinPlanner {
    static func targetRotation(
        currentRotation: Double,
        selectedIndex: Int,
        optionCount: Int,
        extraTurns: Int,
        jitterFraction: Double = 0
    ) -> Double {
        guard optionCount > 0 else { return currentRotation }

        let slice = 360.0 / Double(optionCount)
        let clampedJitter = min(max(jitterFraction, -0.35), 0.35) * slice
        let desiredModulo = normalizedDegrees(-((Double(selectedIndex) + 0.5) * slice) + clampedJitter)
        let currentModulo = normalizedDegrees(currentRotation)
        let forwardDelta = normalizedDegrees(desiredModulo - currentModulo)
        return currentRotation + Double(max(extraTurns, 1)) * 360 + forwardDelta
    }

    static func selectedIndex(for rotation: Double, optionCount: Int) -> Int? {
        guard optionCount > 0 else { return nil }

        let slice = 360.0 / Double(optionCount)
        let normalized = normalizedDegrees(-rotation)
        let index = Int(floor(normalized / slice))
        return min(max(index, 0), optionCount - 1)
    }

    private static func normalizedDegrees(_ value: Double) -> Double {
        let remainder = value.truncatingRemainder(dividingBy: 360)
        return remainder >= 0 ? remainder : remainder + 360
    }
}

