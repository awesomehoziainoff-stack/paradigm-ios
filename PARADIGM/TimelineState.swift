import Foundation
import SwiftUI

/// Shared, crash-safe conversions between day coordinates and indices.
///
/// The timeline is evaluated during the very first SwiftUI layout pass, before
/// `TimelineState` has a viewport. At that moment `pixelsPerDay` is 0 and
/// `0 / 0` produces NaN. Swift traps when NaN or infinity is converted to Int,
/// so every such conversion must go through these helpers.
enum TimelineMath {
    /// Roughly 8200 years in either direction. Far beyond any realistic use,
    /// but small enough to keep calendar math and conversions finite.
    static let dayIndexLimit = 3_000_000

    static func clampDayIndex(_ value: Int) -> Int {
        min(max(value, -dayIndexLimit), dayIndexLimit)
    }

    static func dayIndex(from value: Double) -> Int {
        guard value.isFinite else { return 0 }
        let rounded = value.rounded()
        if rounded <= Double(-dayIndexLimit) { return -dayIndexLimit }
        if rounded >= Double(dayIndexLimit) { return dayIndexLimit }
        return Int(rounded)
    }

    static func dayIndex(from value: CGFloat) -> Int {
        dayIndex(from: Double(value))
    }

    static func isFinite(_ value: CGFloat) -> Bool {
        value.isFinite
    }
}

final class TimelineState: ObservableObject {
    @Published var pixelsPerDay: CGFloat = 0
    @Published var offsetX: CGFloat = 0
    @Published var offsetY: CGFloat = 0

    var viewportWidth: CGFloat = 0
    var viewportHeight: CGFloat = 0
    var initialized = false

    let minPixelsPerDay: CGFloat = 0.20
    let maxPixelsPerDay: CGFloat = 50

    private var todayFallbackDay: Double {
        Double(Cal.dayIndex(Date()))
    }

    func ensureInitialized(
        width: CGFloat,
        height: CGFloat,
        defaultScale: DefaultScale,
        today: Date = Date()
    ) {
        guard width.isFinite, height.isFinite, width > 0, height > 0 else { return }
        viewportWidth = width
        viewportHeight = height
        guard !initialized else { return }

        let scale = defaultScale.pointsPerDay
        guard scale.isFinite, scale > 0 else { return }

        pixelsPerDay = scale
        let todayIndex = Cal.dayIndex(today)
        let nextOffset = width * 0.30 - CGFloat(todayIndex) * scale
        offsetX = nextOffset.isFinite ? nextOffset : 0
        offsetY = 0
        initialized = true
    }

    func updateViewport(width: CGFloat, height: CGFloat) {
        guard width.isFinite, height.isFinite, width > 0, height > 0 else { return }
        if viewportWidth > 0, abs(width - viewportWidth) > 1 {
            let nextOffset = offsetX + (width - viewportWidth) / 2
            if nextOffset.isFinite { offsetX = nextOffset }
        }
        viewportWidth = width
        viewportHeight = height
    }

    func x(forDayIndex index: Int) -> CGFloat {
        guard offsetX.isFinite, pixelsPerDay.isFinite else { return offsetX }
        let safeIndex = TimelineMath.clampDayIndex(index)
        let value = offsetX + CGFloat(safeIndex) * pixelsPerDay
        return value.isFinite ? value : offsetX
    }

    func x(for date: Date) -> CGFloat {
        x(forDayIndex: Cal.dayIndex(date))
    }

    func day(atX x: CGFloat) -> Double {
        guard pixelsPerDay.isFinite,
              pixelsPerDay > 0,
              x.isFinite,
              offsetX.isFinite else {
            return todayFallbackDay
        }
        let value = Double(Cal.dayIndex(Cal.anchor)) + Double((x - offsetX) / pixelsPerDay)
        return value.isFinite ? value : todayFallbackDay
    }

    func date(atX x: CGFloat) -> Date {
        Cal.date(fromDayIndex: TimelineMath.dayIndex(from: day(atX: x)))
    }

    func visibleStartDay() -> Double {
        day(atX: 0)
    }

    func visibleEndDay() -> Double {
        day(atX: viewportWidth)
    }

    func setScale(_ target: CGFloat, anchorX: CGFloat) {
        guard target.isFinite, target > 0, anchorX.isFinite else { return }
        let old = pixelsPerDay
        let next = min(maxPixelsPerDay, max(minPixelsPerDay, target))
        guard next.isFinite, next > 0 else { return }

        guard old.isFinite, old > 0 else {
            pixelsPerDay = next
            return
        }
        guard abs(next - old) > 0.0001 else { return }

        let nextOffset = anchorX - (anchorX - offsetX) * (next / old)
        if nextOffset.isFinite { offsetX = nextOffset }
        pixelsPerDay = next
    }

    func pan(dx: CGFloat, dy: CGFloat) {
        guard dx.isFinite, dy.isFinite, offsetX.isFinite, offsetY.isFinite else { return }
        let nextX = offsetX + dx
        let nextY = min(0, offsetY + dy)
        offsetX = nextX.isFinite ? nextX : offsetX
        offsetY = nextY.isFinite ? nextY : offsetY
    }

    func center(on date: Date, fraction: CGFloat = 0.5) {
        guard date.timeIntervalSince1970.isFinite,
              pixelsPerDay.isFinite,
              pixelsPerDay > 0,
              fraction.isFinite,
              viewportWidth.isFinite else {
            return
        }
        let nextOffset = viewportWidth * fraction - CGFloat(Cal.dayIndex(date)) * pixelsPerDay
        if nextOffset.isFinite { offsetX = nextOffset }
    }

    func goToToday(defaultScale: DefaultScale) {
        let scale = defaultScale.pointsPerDay
        guard scale.isFinite, scale > 0 else { return }
        pixelsPerDay = scale
        center(on: Date(), fraction: 0.30)
        offsetY = 0
    }

    func fit(tasks: [ParadigmTask]) {
        guard viewportWidth.isFinite, viewportWidth > 0 else { return }

        let active = tasks.filter { !$0.archived }
        guard !active.isEmpty else {
            goToToday(defaultScale: .year)
            return
        }

        let minDay = active.map(\.startDay).min() ?? Cal.dayIndex(Date())
        let maxDay = active.map(\.endDay).max() ?? minDay
        let span = max(1, maxDay - minDay + 1)
        let rawTarget = (viewportWidth * 0.82) / CGFloat(span)
        let target = min(maxPixelsPerDay, max(minPixelsPerDay, rawTarget))
        guard target.isFinite else { return }

        pixelsPerDay = target
        let nextOffset = viewportWidth / 2 - CGFloat(minDay + maxDay) / 2 * target
        offsetX = nextOffset.isFinite ? nextOffset : offsetX
        offsetY = 0
    }

    func monthsBlend(autoLevels: Bool) -> CGFloat {
        guard autoLevels,
              viewportWidth.isFinite,
              viewportWidth > 0,
              pixelsPerDay.isFinite,
              pixelsPerDay > 0 else {
            return 0
        }
        let pxPerYear = 365.2425 * pixelsPerDay
        return smoothstep(0.78, 1.18, pxPerYear / viewportWidth)
    }

    func daysBlend(autoLevels: Bool) -> CGFloat {
        guard autoLevels,
              viewportWidth.isFinite,
              viewportWidth > 0,
              pixelsPerDay.isFinite,
              pixelsPerDay > 0 else {
            return 0
        }
        let pxPerMonth = 30.436875 * pixelsPerDay
        return smoothstep(0.85, 1.30, pxPerMonth / viewportWidth)
    }

    func visibleDays() -> (Int, Int) {
        let a = TimelineMath.dayIndex(from: visibleStartDay()) - 2
        let b = TimelineMath.dayIndex(from: visibleEndDay()) + 2
        return (a, b)
    }

    private func smoothstep(_ edge0: CGFloat, _ edge1: CGFloat, _ value: CGFloat) -> CGFloat {
        if edge0 == edge1 { return value < edge0 ? 0 : 1 }
        let t = min(1, max(0, (value - edge0) / (edge1 - edge0)))
        return t.isFinite ? t * t * (3 - 2 * t) : 0
    }
}

struct PlacedTask: Identifiable {
    var id: UUID { task.id }
    let task: ParadigmTask
    let row: Int
    let x: CGFloat
    let width: CGFloat
}

struct TimelineLayout {
    let placed: [PlacedTask]
    let rowCount: Int
}

func layoutTasks(
    tasks: [ParadigmTask],
    viewport: TimelineState,
    laneHeight: CGFloat,
    minWidth: CGFloat = 2,
    gap: CGFloat = 10
) -> TimelineLayout {
    guard viewport.pixelsPerDay.isFinite,
          viewport.pixelsPerDay > 0,
          viewport.viewportWidth.isFinite,
          viewport.viewportWidth > 0 else {
        return TimelineLayout(placed: [], rowCount: 1)
    }

    let visibleTasks = tasks.filter { task in
        let x = viewport.x(for: task.start)
        let width = max(minWidth, CGFloat(task.durationDays) * viewport.pixelsPerDay)
        return x + width > -120 && x < viewport.viewportWidth + 120
    }
    let sorted = visibleTasks.sorted {
        if $0.start == $1.start { return $0.createdAt < $1.createdAt }
        return $0.start < $1.start
    }
    var laneEnds: [CGFloat] = []
    var placed: [PlacedTask] = []

    for task in sorted {
        let width = max(minWidth, CGFloat(task.durationDays) * viewport.pixelsPerDay)
        guard width.isFinite else { continue }
        let x = viewport.x(for: task.start)
        guard x.isFinite else { continue }

        var row: Int
        if task.row >= 0 {
            row = min(task.row, 10000)
            while laneEnds.count <= row { laneEnds.append(-CGFloat.greatestFiniteMagnitude) }
        } else {
            row = 0
            while true {
                if row >= laneEnds.count {
                    laneEnds.append(-CGFloat.greatestFiniteMagnitude)
                }
                if x >= laneEnds[row] + gap { break }
                row += 1
            }
        }
        while laneEnds.count <= row { laneEnds.append(-CGFloat.greatestFiniteMagnitude) }
        laneEnds[row] = max(laneEnds[row], x + width)
        placed.append(PlacedTask(task: task, row: row, x: x, width: width))
    }

    let rowCount = max(1, laneEnds.count + 1)
    return TimelineLayout(placed: placed, rowCount: rowCount)
}
