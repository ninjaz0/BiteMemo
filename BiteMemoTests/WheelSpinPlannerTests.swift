import XCTest
@testable import BiteMemo

final class WheelSpinPlannerTests: XCTestCase {
    func testTargetRotationLandsOnSelectedIndex() {
        for optionCount in 1...12 {
            for selectedIndex in 0..<optionCount {
                let rotation = WheelSpinPlanner.targetRotation(
                    currentRotation: 23,
                    selectedIndex: selectedIndex,
                    optionCount: optionCount,
                    extraTurns: 4
                )

                XCTAssertEqual(
                    WheelSpinPlanner.selectedIndex(for: rotation, optionCount: optionCount),
                    selectedIndex,
                    "optionCount \(optionCount), index \(selectedIndex)"
                )
            }
        }
    }

    func testJitterStillLandsInsideSelectedSlice() {
        let rotation = WheelSpinPlanner.targetRotation(
            currentRotation: 280,
            selectedIndex: 2,
            optionCount: 6,
            extraTurns: 5,
            jitterFraction: 0.3
        )

        XCTAssertEqual(WheelSpinPlanner.selectedIndex(for: rotation, optionCount: 6), 2)
    }
}

