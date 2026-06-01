import XCTest
@testable import BiteMemo

final class WheelRandomizerTests: XCTestCase {
    func testAvoidsRecentMealsWhenAlternativesExist() {
        let wheel = Wheel(title: "正常", kind: .normal, sortIndex: 0)
        let noodles = WheelOption(title: "面条", wheel: wheel)
        let rice = WheelOption(title: "盖饭", wheel: wheel)
        let recent = MealRecord(
            foodName: "面条",
            wheelTitle: "正常",
            wheelKind: .normal,
            optionID: noodles.id,
            date: .now
        )

        let candidates = WheelRandomizer.candidatePool(
            options: [noodles, rice],
            records: [recent],
            avoidRepeatDays: 3
        )

        XCTAssertEqual(candidates.map(\.title), ["盖饭"])
    }

    func testFallsBackWhenAllOptionsAreRecent() {
        let wheel = Wheel(title: "eco", kind: .eco, sortIndex: 0)
        let one = WheelOption(title: "食堂", wheel: wheel)
        let two = WheelOption(title: "饭团", wheel: wheel)
        let records = [
            MealRecord(foodName: "食堂", wheelTitle: "eco", wheelKind: .eco, optionID: one.id, date: .now),
            MealRecord(foodName: "饭团", wheelTitle: "eco", wheelKind: .eco, optionID: two.id, date: .now)
        ]

        let candidates = WheelRandomizer.candidatePool(
            options: [one, two],
            records: records,
            avoidRepeatDays: 3
        )

        XCTAssertEqual(candidates.count, 2)
    }

    func testWeightedPickUsesWeightBoundaries() {
        let wheel = Wheel(title: "正常", kind: .normal, sortIndex: 0)
        let light = WheelOption(title: "轻食", defaultWeight: 1, wheel: wheel)
        let heavy = WheelOption(title: "烤肉", defaultWeight: 3, wheel: wheel)

        let first = WheelRandomizer.pickOption(
            options: [light, heavy],
            records: [],
            avoidRepeatDays: 0,
            randomUnit: 0.2
        )
        let second = WheelRandomizer.pickOption(
            options: [light, heavy],
            records: [],
            avoidRepeatDays: 0,
            randomUnit: 0.9
        )

        XCTAssertEqual(first?.title, "轻食")
        XCTAssertEqual(second?.title, "烤肉")
    }
}

