import XCTest
@testable import PARADIGM

final class TimelineSafetyTests: XCTestCase {

    func testUninitializedViewportNeverProducesNonFiniteRange() {
        let state = TimelineState()

        XCTAssertEqual(state.pixelsPerDay, 0)
        XCTAssertTrue(state.visibleStartDay().isFinite)
        XCTAssertTrue(state.visibleEndDay().isFinite)
        XCTAssertTrue(state.date(atX: 0).timeIntervalSince1970.isFinite)
        XCTAssertTrue(state.date(atX: .nan).timeIntervalSince1970.isFinite)
        XCTAssertTrue(state.date(atX: .infinity).timeIntervalSince1970.isFinite)
        XCTAssertTrue(state.date(atX: -.infinity).timeIntervalSince1970.isFinite)
    }

    func testZeroSizeInitializationIsIgnored() {
        let state = TimelineState()
        state.ensureInitialized(width: 0, height: 0, defaultScale: .year)
        XCTAssertFalse(state.initialized)
        XCTAssertEqual(state.pixelsPerDay, 0)

        state.ensureInitialized(width: .nan, height: 700, defaultScale: .year)
        XCTAssertFalse(state.initialized)

        state.ensureInitialized(width: 390, height: .infinity, defaultScale: .year)
        XCTAssertFalse(state.initialized)
    }

    func testInitializedViewportProducesFiniteVisibleRange() {
        let state = TimelineState()
        state.ensureInitialized(width: 390, height: 700, defaultScale: .year)

        XCTAssertTrue(state.initialized)
        XCTAssertTrue(state.pixelsPerDay.isFinite)
        XCTAssertTrue(state.pixelsPerDay > 0)
        XCTAssertTrue(state.offsetX.isFinite)
        XCTAssertTrue(state.visibleStartDay().isFinite)
        XCTAssertTrue(state.visibleEndDay().isFinite)
        XCTAssertLessThan(state.visibleStartDay(), state.visibleEndDay())
        XCTAssertLessThanOrEqual(state.date(atX: 0), state.date(atX: 390))
    }

    func testNaNAndInfinityAreRejectedByScaleAndPan() {
        let state = TimelineState()
        state.ensureInitialized(width: 390, height: 700, defaultScale: .year)
        let initialScale = state.pixelsPerDay
        let initialOffset = state.offsetX

        state.setScale(.nan, anchorX: 100)
        XCTAssertEqual(state.pixelsPerDay, initialScale)

        state.setScale(.infinity, anchorX: 100)
        XCTAssertEqual(state.pixelsPerDay, initialScale)

        state.setScale(2, anchorX: .nan)
        XCTAssertEqual(state.pixelsPerDay, initialScale)

        state.pan(dx: .nan, dy: .infinity)
        XCTAssertTrue(state.offsetX.isFinite)
        XCTAssertTrue(state.offsetY.isFinite)
        XCTAssertEqual(state.offsetX, initialOffset)
        XCTAssertEqual(state.offsetY, 0)
    }

    func testScaleWithoutInitializedViewportStaysFinite() {
        let state = TimelineState()
        state.setScale(5, anchorX: 100)
        XCTAssertTrue(state.pixelsPerDay.isFinite)
        XCTAssertTrue(state.pixelsPerDay > 0)

        state.setScale(.nan, anchorX: 100)
        XCTAssertTrue(state.pixelsPerDay.isFinite)
    }

    func testDayIndexConversionClampsAndRejectsNonFiniteValues() {
        XCTAssertEqual(TimelineMath.dayIndex(from: Double.nan), 0)
        XCTAssertEqual(TimelineMath.dayIndex(from: Double.infinity), 0)
        XCTAssertEqual(TimelineMath.dayIndex(from: -Double.infinity), 0)
        XCTAssertEqual(TimelineMath.dayIndex(from: 1e12), TimelineMath.dayIndexLimit)
        XCTAssertEqual(TimelineMath.dayIndex(from: -1e12), -TimelineMath.dayIndexLimit)
        XCTAssertEqual(TimelineMath.dayIndex(from: 12.4), 12)
    }

    func testCalendarDateFromExtremeIndexesIsSafe() {
        let maximum = Cal.date(fromDayIndex: Int.max)
        let minimum = Cal.date(fromDayIndex: Int.min)
        XCTAssertTrue(maximum.timeIntervalSince1970.isFinite)
        XCTAssertTrue(minimum.timeIntervalSince1970.isFinite)
        XCTAssertEqual(Cal.dayIndex(Cal.date(fromDayIndex: 0)), 0)
    }

    func testFitWithEmptyTasksDoesNotCrash() {
        let state = TimelineState()
        state.fit(tasks: [])
        XCTAssertTrue(state.offsetX.isFinite)
        XCTAssertTrue(state.offsetY.isFinite)
        XCTAssertTrue(state.pixelsPerDay.isFinite)

        state.updateViewport(width: 390, height: 700)
        state.fit(tasks: [])
        XCTAssertTrue(state.offsetX.isFinite)
        XCTAssertTrue(state.pixelsPerDay.isFinite)
    }

    func testFitWithTasksKeepsValuesFinite() {
        let state = TimelineState()
        state.updateViewport(width: 390, height: 700)
        let today = Cal.startOfDay(Date())
        let tasks = [
            ParadigmTask(
                title: "Проверка",
                colorHex: "E7DCC8",
                start: Cal.addDays(-30, to: today),
                end: Cal.addDays(30, to: today)
            ),
        ]
        state.fit(tasks: tasks)
        XCTAssertTrue(state.pixelsPerDay.isFinite)
        XCTAssertTrue(state.pixelsPerDay > 0)
        XCTAssertTrue(state.offsetX.isFinite)
        XCTAssertTrue(state.offsetY.isFinite)
    }

    func testLayoutWithUninitializedViewportIsEmpty() {
        let state = TimelineState()
        let tasks = [
            ParadigmTask(
                title: "Проверка",
                colorHex: "E7DCC8",
                start: Date(),
                end: Date()
            ),
        ]
        let layout = layoutTasks(tasks: tasks, viewport: state, laneHeight: 88)
        XCTAssertTrue(layout.placed.isEmpty)
        XCTAssertEqual(layout.rowCount, 1)
    }

    func testLayoutWithZeroWidthViewportIsEmpty() {
        let state = TimelineState()
        state.ensureInitialized(width: 390, height: 700, defaultScale: .year)
        state.viewportWidth = 0
        let layout = layoutTasks(tasks: [], viewport: state, laneHeight: 88)
        XCTAssertTrue(layout.placed.isEmpty)
        XCTAssertEqual(layout.rowCount, 1)
    }
}
