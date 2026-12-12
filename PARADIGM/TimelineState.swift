import Foundation
import SwiftUI

final class TimelineState: ObservableObject {
    @Published var pixelsPerDay: CGFloat = 0
    @Published var offsetX: CGFloat = 0
    @Published var offsetY: CGFloat = 0

    var viewportWidth: CGFloat = 0
    var viewportHeight: CGFloat = 0
    var initialized = false

    let minPixelsPerDay: CGFloat = 0.20
    let maxPixelsPerDay: CGFloat = 50

    func ensureInitialized(
        width: CGFloat,
        height: CGFloat,
        defaultScale: DefaultScale,
        today: Date = Date()
    ) {
        viewportWidth = width
        viewportHeight = height
        guard !initialized, width > 0 else { return }
        pixelsPerDay = defaultScale.pointsPerDay
        offsetX = width * 0.30 - CGFloat(Cal.dayIndex(today)) * pixelsPerDay
        offsetY = 0
        initialized = true
    }

    func updateViewport(width: CGFloat, height: CGFloat) {
        if width > 0, viewportWidth > 0, abs(width - viewportWidth) > 1 {
            offsetX += (width - viewportWidth) / 2
        }
        viewportWidth = width
        viewportHeight = height
    }

    func x(forDayIndex index: Int) -> CGFloat {
        offsetX + CGFloat(index) * pixelsPerDay
    }

    func x(for date: Date) -> CGFloat {
        x(forDayIndex: Cal.dayIndex(date))
    }

    func day(atX x: CGFloat) -> Double {
        Double(Cal.dayIndex(Cal.anchor)) + Double((x - offsetX) / pixelsPerDay)
    }

    func date(atX x: CGFloat) -> Date {
        let index = Int((Double(Cal.dayIndex(Cal.anchor)) + Double((x - offsetX) / pixelsPerDay)).rounded())
        return Cal.date(fromDayIndex: index)
    }

    func visibleStartDay() -> Double {
        day(atX: 0)
    }

    func visibleEndDay() -> Double {
        day(atX: viewportWidth)
    }

    func setScale(_ target: CGFloat, anchorX: CGFloat) {
        let old = pixelsPerDay
        let next = min(maxPixelsPerDay, max(minPixelsPerDay, target))
        guard old > 0, abs(next - old) > 0.0001 else { return }
        offsetX = anchorX - (anchorX - offsetX) * (next / old)
        pixelsPerDay = next
    }

    func pan(dx: CGFloat, dy: CGFloat) {
        offsetX += dx
        offsetY += dy
        offsetY = min(0, offsetY)
    }

    func center(on date: Date, fraction: CGFloat = 0.5) {
        offsetX = viewportWidth * fraction - CGFloat(Cal.dayIndex(date)) * pixelsPerDay
    }

    func goToToday(defaultScale: DefaultScale) {
        pixelsPerDay = defaultScale.pointsPerDay
        center(on: Date(), fraction: 0.30)
        offsetY = 0
    }

    func fit(tasks: [ParadigmTask]) {
        let active = tasks.filter { !$0.archived }
        guard !active.isEmpty else {
            goToToday(defaultScale: .year)
            return
        }
        let minDay = active.map(\.startDay).min() ?? Cal.dayIndex(Date())
        let maxDay = active.map(\.endDay).max() ?? minDay
        let span = max(1, maxDay - minDay + 1)
        let target = min(maxPixelsPerDay, max(minPixelsPerDay, (viewportWidth * 0.82) / CGFloat(span)))
        pixelsPerDay = target
        offsetX = viewportWidth / 2 - CGFloat(minDay + maxDay) / 2 * target
        offsetY = 0
    }

    func monthsBlend(autoLevels: Bool) -> CGFloat {
        guard autoLevels, viewportWidth > 0 else { return 0 }
        let pxPerYear = 365.2425 * pixelsPerDay
        return smoothstep(0.78, 1.18, pxPerYear / viewportWidth)
    }

    func daysBlend(autoLevels: Bool) -> CGFloat {
        guard autoLevels, viewportWidth > 0 else { return 0 }
        let pxPerMonth = 30.436875 * pixelsPerDay
        return smoothstep(0.85, 1.30, pxPerMonth / viewportWidth)
    }

    func visibleDays() -> (Int, Int) {
        let a = Int(visibleStartDay().rounded(.down)) - 2
        let b = Int(visibleEndDay().rounded(.up)) + 2
        return (a, b)
    }

    private func smoothstep(_ edge0: CGFloat, _ edge1: CGFloat, _ value: CGFloat) -> CGFloat {
        if edge0 == edge1 { return value < edge0 ? 0 : 1 }
        let t = min(1, max(0, (value - edge0) / (edge1 - edge0)))
        return t * t * (3 - 2 * t)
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
    guard viewport.pixelsPerDay > 0 else {
        return TimelineLayout(placed: [], rowCount: 1)
    }
    let visibleStart = viewport.visibleStartDay()
    let visibleEnd = viewport.visibleEndDay()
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
        let x = viewport.x(for: task.start)
        var row: Int
        if task.row >= 0 {
            row = task.row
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

    let visualRows = (laneEnds.count + 1)
    let rowCount = max(1, visualRows)
    return TimelineLayout(placed: placed, rowCount: rowCount)
}
