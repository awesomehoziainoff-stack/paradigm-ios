import SwiftUI

struct TimelineRulerView: View {
    @ObservedObject var viewport: TimelineState
    let tasks: [ParadigmTask]
    let selectedID: UUID?
    let accent: Color
    let autoLevels: Bool

    @State private var pinchBase: CGFloat? = nil
    @State private var lastDrag: CGSize = .zero

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(ParadigmColors.line).frame(height: 1)
            GeometryReader { geo in
                let width = geo.size.width
                ZStack {
                    OverviewRail(
                        viewport: viewport,
                        tasks: tasks,
                        selectedID: selectedID,
                        accent: accent
                    )
                    .frame(height: 26)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.horizontal, 14)

                    Canvas { context, size in
                        drawRuler(context: context, size: size)
                    }
                    .padding(.top, 24)
                    .gesture(
                        MagnifyGesture(minimumScaleDelta: 0.01)
                            .onChanged { value in
                                if pinchBase == nil { pinchBase = viewport.pixelsPerDay }
                                let anchorX = value.startAnchor.x * width
                                viewport.setScale((pinchBase ?? viewport.pixelsPerDay) * value.magnification, anchorX: anchorX)
                            }
                            .onEnded { _ in pinchBase = nil }
                            .simultaneously(
                                with: DragGesture(minimumDistance: 4)
                                    .onChanged { value in
                                        let dx = value.translation.width - lastDrag.width
                                        viewport.pan(dx: dx, dy: 0)
                                        lastDrag = value.translation
                                    }
                                    .onEnded { _ in lastDrag = .zero }
                            )
                    )
                    .simultaneousGesture(
                        SpatialTapGesture()
                            .onEnded { value in
                                let date = viewport.date(atX: value.location.x)
                                viewport.center(on: date)
                            }
                    )
                }
            }
            .frame(height: 88)
        }
        .background(ParadigmColors.surface)
    }

    private func drawRuler(context: GraphicsContext, size: CGSize) {
        guard viewport.pixelsPerDay.isFinite,
              viewport.pixelsPerDay > 0,
              viewport.offsetX.isFinite,
              viewport.viewportWidth.isFinite,
              size.width.isFinite else {
            return
        }
        let width = size.width
        let height = size.height
        let start = viewport.visibleStartDay()
        let end = viewport.visibleEndDay()
        let months = viewport.monthsBlend(autoLevels: autoLevels)
        let days = viewport.daysBlend(autoLevels: autoLevels)
        let startDate = Cal.date(fromDayIndex: TimelineMath.dayIndex(from: start))
        let endDate = Cal.date(fromDayIndex: TimelineMath.dayIndex(from: end))

        let baseLine = Path { p in
            p.move(to: CGPoint(x: 0, y: height - 1))
            p.addLine(to: CGPoint(x: width, y: height - 1))
        }
        context.stroke(baseLine, with: .color(ParadigmColors.line), lineWidth: 1)

        // Years.
        if months < 0.999 {
            let yearStart = Cal.calendar.component(.year, from: startDate) - 1
            let yearEnd = Cal.calendar.component(.year, from: endDate) + 1
            for year in yearStart...yearEnd {
                guard let jan = Cal.calendar.date(from: DateComponents(year: year, month: 1, day: 1)),
                      let next = Cal.calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) else { continue }
                let x1 = viewport.x(for: jan)
                let x2 = viewport.x(for: next)
                if x2 < -40 || x1 > width + 40 { continue }
                var path = Path()
                path.move(to: CGPoint(x: x1, y: 0))
                path.addLine(to: CGPoint(x: x1, y: 8))
                context.stroke(path, with: .color(ParadigmColors.bone.opacity(0.22 * (1 - months))), lineWidth: 1)
                let center = (x1 + x2) / 2
                if center > 10, center < width - 10, x2 - x1 > 54 {
                    context.draw(
                        Text(String(year))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundColor(ParadigmColors.bone.opacity(0.78 * (1 - months))),
                        at: CGPoint(x: center, y: 16)
                    )
                }
            }
        }

        // Months.
        if months > 0.001, days < 0.98 {
            let monthStart = Cal.calendar.date(from: Cal.calendar.dateComponents([.year, .month], from: startDate)) ?? startDate
            var month = Cal.addMonths(-1, to: monthStart)
            let limit = Cal.addDays(40, to: endDate)
            while month <= limit {
                let next = Cal.addMonths(1, to: month)
                let x1 = viewport.x(for: month)
                let x2 = viewport.x(for: next)
                if x2 > -30, x1 < width + 30 {
                    let isJanuary = Cal.calendar.component(.month, from: month) == 1
                    var path = Path()
                    path.move(to: CGPoint(x: x1, y: 0))
                    path.addLine(to: CGPoint(x: x1, y: isJanuary ? 8 : 5))
                    context.stroke(
                        path,
                        with: .color(ParadigmColors.bone.opacity((isJanuary ? 0.24 : 0.10) * months)),
                        lineWidth: 1
                    )
                    let monthWidth = x2 - x1
                    if monthWidth > 27, months * (1 - days) > 0.01 {
                        let center = (x1 + x2) / 2
                        if center > 0, center < width {
                            context.draw(
                                Text(RuDates.monthShort(month))
                                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                                    .foregroundColor(
                                        (isJanuary ? accent : ParadigmColors.boneDim)
                                            .opacity((isJanuary ? 0.9 : 0.68) * months * (1 - days))
                                    ),
                                at: CGPoint(x: center, y: 32)
                            )
                        }
                    }
                    if isJanuary, months * (1 - days) > 0.01 {
                        context.draw(
                            Text(String(Cal.calendar.component(.year, from: month)))
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(ParadigmColors.bone.opacity(0.60 * months * (1 - days))),
                            at: CGPoint(x: x1 + 18, y: 16)
                        )
                    }
                }
                month = next
            }
        }

        // Days.
        if days > 0.01 {
            var day = Cal.addDays(-1, to: startDate)
            let limit = Cal.addDays(2, to: endDate)
            while day <= limit {
                let next = Cal.addDays(1, to: day)
                let x1 = viewport.x(for: day)
                let x2 = viewport.x(for: next)
                if x2 > -12, x1 < width + 12 {
                    let first = Cal.calendar.component(.day, from: day) == 1
                    var path = Path()
                    path.move(to: CGPoint(x: x1, y: 0))
                    path.addLine(to: CGPoint(x: x1, y: first ? 8 : 4))
                    context.stroke(
                        path,
                        with: .color(ParadigmColors.bone.opacity((first ? 0.20 : 0.085) * days)),
                        lineWidth: 1
                    )
                    if x2 - x1 > 22 {
                        let center = (x1 + x2) / 2
                        if center > 0, center < width {
                            context.draw(
                                Text(String(Cal.calendar.component(.day, from: day)))
                                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                                    .foregroundColor(
                                        first
                                            ? accent.opacity(0.9 * days)
                                            : ParadigmColors.boneDim.opacity(0.72 * days)
                                    ),
                                at: CGPoint(x: center, y: 33)
                            )
                        }
                    }
                    if first {
                        let mx = min(max(x1 + 6, 6), width - 24)
                        context.draw(
                            Text(RuDates.monthShort(day))
                                .font(.system(size: 8, weight: .medium, design: .monospaced))
                                .foregroundColor(accent.opacity(0.8 * days)),
                            at: CGPoint(x: mx + 7, y: 15)
                        )
                    }
                }
                day = next
            }
        }

        // Today.
        let todayX = viewport.x(for: Date())
        if todayX > -20, todayX < width + 20 {
            var path = Path()
            path.move(to: CGPoint(x: todayX, y: 0))
            path.addLine(to: CGPoint(x: todayX, y: height))
            context.stroke(path, with: .color(accent.opacity(0.55)), lineWidth: 1)
            var triangle = Path()
            triangle.move(to: CGPoint(x: todayX - 3, y: height - 1))
            triangle.addLine(to: CGPoint(x: todayX + 3, y: height - 1))
            triangle.addLine(to: CGPoint(x: todayX, y: height - 5))
            triangle.closeSubpath()
            context.fill(triangle, with: .color(accent))
        }
    }
}

private struct OverviewRail: View {
    @ObservedObject var viewport: TimelineState
    let tasks: [ParadigmTask]
    let selectedID: UUID?
    let accent: Color

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let active = tasks.filter { !$0.archived }
            let today = Cal.dayIndex(Date())
            let minDay = min(active.map(\.startDay).min() ?? today, today - 365)
            let maxDay = max(active.map(\.endDay).max() ?? today, today + 365)
            let span = CGFloat(max(1, maxDay - minDay + 1))
            Canvas { ctx, size in
                guard viewport.pixelsPerDay.isFinite,
                      viewport.pixelsPerDay > 0,
                      viewport.offsetX.isFinite,
                      viewport.viewportWidth.isFinite,
                      width.isFinite,
                      width > 1,
                      size.width.isFinite,
                      size.height.isFinite else {
                    return
                }
                let midY = size.height / 2
                var line = Path()
                line.move(to: CGPoint(x: 0, y: midY))
                line.addLine(to: CGPoint(x: size.width, y: midY))
                ctx.stroke(line, with: .color(ParadigmColors.line), lineWidth: 1)

                func map(_ day: Int) -> CGFloat {
                    CGFloat(day - minDay) / span * width
                }
                for task in active {
                    let x1 = map(task.startDay)
                    let x2 = map(task.endDay + 1)
                    let rect = CGRect(x: x1, y: midY - 2.5, width: max(1.5, x2 - x1), height: 5)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 2.5), with: .color(task.id == selectedID ? ParadigmColors.bone : Color(hex: task.colorHex)))
                }
                let visStart = max(minDay, TimelineMath.dayIndex(from: viewport.visibleStartDay()))
                let visEnd = min(maxDay, TimelineMath.dayIndex(from: viewport.visibleEndDay()))
                let left = map(visStart)
                let right = map(visEnd)
                let window = CGRect(x: left, y: midY - 9, width: max(10, right - left), height: 18)
                ctx.fill(Path(roundedRect: window, cornerRadius: 5), with: .color(accent.opacity(0.12)))
                ctx.stroke(Path(roundedRect: window, cornerRadius: 5), with: .color(accent.opacity(0.6)), lineWidth: 1)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let fraction = min(1, max(0, value.location.x / max(1, width)))
                        let target = minDay + Int(fraction * span)
                        viewport.center(on: Cal.date(fromDayIndex: target))
                    }
            )
        }
    }
}
