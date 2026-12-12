import Foundation
import SwiftUI

struct TimelineScreen: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var lock: LockManager
    let onSettings: () -> Void
    let onArchive: () -> Void

    @StateObject private var timeline = TimelineState()

    @AppStorage("accent") private var accentRaw = AccentStyle.ember.rawValue
    @AppStorage("palette") private var paletteRaw = CapsulePalette.earth.rawValue
    @AppStorage("density") private var densityRaw = DensityStyle.airy.rawValue
    @AppStorage("grid") private var showGrid = true
    @AppStorage("autoLevels") private var autoLevels = true
    @AppStorage("defaultScale") private var defaultScaleRaw = DefaultScale.year.rawValue

    @State private var selectedID: UUID?
    @State private var editorTask: ParadigmTask?
    @State private var editorPresented = false
    @State private var newTaskRow = -1
    @State private var detailTask: ParadigmTask?
    @State private var pendingDelete: ParadigmTask?
    @State private var notice: String?

    private var accent: Color { AccentStyle(rawValue: accentRaw)?.color ?? AccentStyle.ember.color }
    private var palette: CapsulePalette { CapsulePalette(rawValue: paletteRaw) ?? .earth }
    private var density: DensityStyle { DensityStyle(rawValue: densityRaw) ?? .airy }
    private var defaultScale: DefaultScale { DefaultScale(rawValue: defaultScaleRaw) ?? .year }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            contextStrip
            Hairline(color: ParadigmColors.line.opacity(0.9))
            timelineCanvas
            TimelineRulerView(
                viewport: timeline,
                tasks: store.activeTasks,
                selectedID: selectedID,
                accent: accent,
                autoLevels: autoLevels
            )
            .frame(height: 116)
        }
        .background(ParadigmColors.bg.ignoresSafeArea())
        .sheet(isPresented: $editorPresented) {
            TaskEditorView(
                store: store,
                initial: editorTask,
                palette: palette,
                defaultRow: newTaskRow,
                accent: accent
            )
        }
        .sheet(item: $detailTask) { task in
            TaskDetailView(
                store: store,
                task: task,
                accent: accent,
                onEdit: { task in
                    detailTask = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        openEditor(task)
                    }
                },
                onArchive: { task in
                    detailTask = nil
                    store.archive(task.id)
                    showNotice("ЗАПИСЬ ПЕРЕМЕЩЕНА В АРХИВ")
                },
                onDelete: { task in
                    detailTask = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        pendingDelete = task
                    }
                }
            )
        }
        .sheet(item: $pendingDelete) { task in
            TripleDeleteView(
                title: "Удалить запись?",
                message: "«\(task.title)» исчезнет с временной оси. Это действие нельзя отменить.",
                accent: accent,
                onConfirm: {
                    store.delete(task.id)
                    if selectedID == task.id { selectedID = nil }
                    pendingDelete = nil
                    showNotice("ЗАПИСЬ УДАЛЕНА")
                },
                onCancel: { pendingDelete = nil }
            )
        }
        .overlay(alignment: .bottom) {
            if let notice {
                NoticePill(text: notice)
                    .padding(.bottom, 130)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: notice)
    }

    private var topBar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 9) {
                ParadigmLogoMark()
                Text("PARADIGM")
                    .font(PType.wordmark(13))
                    .tracking(4)
                    .foregroundStyle(ParadigmColors.bone)
            }
            .frame(height: 28)

            HStack(spacing: 6) {
                ToolbarActionButton(
                    symbol: "pencil",
                    label: "Изменить",
                    enabled: selectedID != nil,
                    action: {
                        if let task = selectedTask { openEditor(task) }
                    }
                )
                ToolbarActionButton(
                    symbol: "plus",
                    label: "Создать",
                    accent: true,
                    tint: accent,
                    action: {
                        openNewEditor()
                    }
                )
                ToolbarActionButton(
                    letter: "A",
                    label: "Архив",
                    action: onArchive
                )
                ToolbarActionButton(
                    symbol: "line.3.horizontal.decrease",
                    label: "Настройки",
                    action: onSettings
                )
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
        }
        .padding(.top, 2)
        .padding(.bottom, 8)
    }

    private var contextStrip: some View {
        let centerDate = centerDate
        let months = timeline.monthsBlend(autoLevels: autoLevels)
        let days = timeline.daysBlend(autoLevels: autoLevels)
        let label = days > 0.5 || months > 0.5
            ? RuDates.monthYear(centerDate)
            : yearRangeLabel(centerDate)
        let level = days > 0.5 ? "ДНИ" : (months > 0.5 ? "МЕСЯЦЫ" : "ГОДЫ")

        return HStack(spacing: 8) {
            Circle().fill(accent).frame(width: 4, height: 4)
            Text(label.uppercased())
                .font(PType.label)
                .foregroundStyle(ParadigmColors.bone)
                .lineLimit(1)
            Text("·")
                .font(PType.labelTiny)
                .foregroundStyle(ParadigmColors.line)
            Text("\(store.activeTasks.count) записей")
                .font(PType.labelTiny)
                .foregroundStyle(ParadigmColors.muted)
                .lineLimit(1)
            Spacer(minLength: 4)
            Button(action: cycleLevel) {
                HStack(spacing: 4) {
                    Text(level)
                        .font(PType.labelTiny)
                        .foregroundStyle(accent)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(accent.opacity(0.7))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .overlay(Capsule().stroke(ParadigmColors.line, lineWidth: 1))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            Button {
                withAnimation(.easeInOut(duration: 0.35)) { timeline.fit(tasks: store.activeTasks) }
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 13))
                    .foregroundStyle(ParadigmColors.muted)
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            Button {
                withAnimation(.easeInOut(duration: 0.35)) { timeline.goToToday(defaultScale: defaultScale) }
            } label: {
                Image(systemName: "scope")
                    .font(.system(size: 13))
                    .foregroundStyle(ParadigmColors.boneDim)
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .frame(height: 36)
    }

    private var timelineCanvas: some View {
        TimelineCanvasView(
            store: store,
            viewport: timeline,
            accent: accent,
            density: density,
            showGrid: showGrid,
            autoLevels: autoLevels,
            defaultScale: defaultScale,
            selectedID: $selectedID,
            onSelect: { task in
                selectedID = task.id
                detailTask = task
            },
            onMove: { task, dayDelta, rowDelta in
                var updated = task
                updated.start = Cal.addDays(dayDelta, to: task.start)
                updated.end = Cal.addDays(dayDelta, to: task.end)
                if rowDelta != 0 {
                    updated.row = max(0, task.row >= 0 ? task.row + rowDelta : rowDelta)
                }
                store.upsert(updated)
                showNotice("ПЕРЕМЕЩЕНО · \(RuDates.short(updated.start))")
            },
            onCreate: { openNewEditor() }
        )
        .clipped()
    }

    private var selectedTask: ParadigmTask? {
        guard let selectedID else { return nil }
        return store.activeTasks.first { $0.id == selectedID }
    }

    private var centerDate: Date {
        guard timeline.pixelsPerDay.isFinite,
              timeline.pixelsPerDay > 0,
              timeline.viewportWidth.isFinite,
              timeline.viewportWidth > 0 else {
            return Date()
        }
        return timeline.date(atX: timeline.viewportWidth / 2)
    }

    private func yearRangeLabel(_ date: Date) -> String {
        // During the first layout pass the timeline has no viewport yet:
        // pixelsPerDay is 0, so the visible range is NaN. Converting NaN to Int
        // traps with EXC_BREAKPOINT. Fall back to the current year instead.
        guard timeline.pixelsPerDay.isFinite,
              timeline.pixelsPerDay > 0,
              timeline.viewportWidth.isFinite,
              timeline.viewportWidth > 0,
              timeline.offsetX.isFinite else {
            return String(Cal.calendar.component(.year, from: date))
        }

        let startIndex = TimelineMath.dayIndex(from: timeline.visibleStartDay())
        let endIndex = TimelineMath.dayIndex(from: timeline.visibleEndDay())
        let start = Cal.date(fromDayIndex: startIndex)
        let end = Cal.date(fromDayIndex: endIndex)
        let sy = Cal.calendar.component(.year, from: start)
        let ey = Cal.calendar.component(.year, from: end)
        if sy != ey {
            return "\(sy) — \(ey)"
        }
        return String(Cal.calendar.component(.year, from: date))
    }

    private func openNewEditor() {
        let laneHeight = max(1, density.laneHeight)
        guard timeline.offsetY.isFinite else {
            newTaskRow = -1
            editorTask = nil
            editorPresented = true
            return
        }
        let topRow = TimelineMath.dayIndex(from: Double((-timeline.offsetY) / laneHeight))
        newTaskRow = timeline.offsetY < -laneHeight * 0.6 && topRow > 0 ? topRow : -1
        editorTask = nil
        editorPresented = true
    }

    private func openEditor(_ task: ParadigmTask) {
        newTaskRow = -1
        editorTask = task
        editorPresented = true
    }

    private func cycleLevel() {
        let conventionalWidth = timeline.viewportWidth
        guard conventionalWidth.isFinite, conventionalWidth > 0 else { return }
        let target: CGFloat
        if timeline.daysBlend(autoLevels: autoLevels) > 0.5 {
            target = conventionalWidth / 365.2425 * 0.72
        } else if timeline.monthsBlend(autoLevels: autoLevels) > 0.5 {
            target = min(50, conventionalWidth / 16)
        } else {
            target = max(conventionalWidth / 365.2425 * 1.18, 0.8)
        }
        guard target.isFinite, target > 0 else { return }
        withAnimation(.easeInOut(duration: 0.4)) {
            timeline.setScale(target, anchorX: conventionalWidth / 2)
        }
    }

    private func showNotice(_ text: String) {
        withAnimation { notice = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { notice = nil }
        }
    }
}

private struct ToolbarActionButton: View {
    var symbol: String? = nil
    var letter: String? = nil
    let label: String
    var accent: Bool = false
    var enabled: Bool = true
    var tint: Color = Color(hex: "C2754F")
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                if let letter {
                    Text(letter)
                        .font(.system(size: 20, weight: .medium))
                } else if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 17, weight: .regular))
                }
                Text(label.uppercased())
                    .font(.system(size: 7, weight: .regular, design: .monospaced))
                    .tracking(0.35)
            }
            .foregroundStyle(accent ? ParadigmColors.bg : (enabled ? ParadigmColors.bone : ParadigmColors.muted.opacity(0.35)))
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(accent ? tint : ParadigmColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(accent ? tint.opacity(0.4) : ParadigmColors.line.opacity(0.8), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct ParadigmLogoMark: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Capsule().fill(Color(hex: "C2754F")).frame(width: 11, height: 3)
            Capsule().fill(ParadigmColors.bone).frame(width: 22, height: 3)
            Capsule().fill(ParadigmColors.boneDim.opacity(0.6)).frame(width: 15, height: 3)
        }
        .frame(width: 22, height: 22)
    }
}

private struct TimelineCanvasView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var viewport: TimelineState
    let accent: Color
    let density: DensityStyle
    let showGrid: Bool
    let autoLevels: Bool
    let defaultScale: DefaultScale
    @Binding var selectedID: UUID?
    let onSelect: (ParadigmTask) -> Void
    let onMove: (ParadigmTask, Int, Int) -> Void
    let onCreate: () -> Void

    @State private var pinchBase: CGFloat? = nil
    @State private var lastDrag: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let layout = layoutTasks(
                tasks: store.activeTasks,
                viewport: viewport,
                laneHeight: density.laneHeight
            )

            ZStack(alignment: .topLeading) {
                TimelineGrid(
                    viewport: viewport,
                    viewportSize: CGSize(width: width, height: height),
                    rowCount: layout.rowCount,
                    density: density,
                    accent: accent,
                    autoLevels: autoLevels,
                    showGrid: showGrid
                )

                Color.clear
                    .contentShape(Rectangle())
                    .gesture(canvasGesture(width: width))

                ForEach(layout.placed) { placed in
                    let laneTop = 14 + viewport.offsetY + CGFloat(placed.row) * density.laneHeight
                    if placed.x + placed.width > -40,
                       placed.x < width + 40,
                       laneTop < height + density.laneHeight,
                       laneTop + density.laneHeight > -40 {
                        TimelineTaskNode(
                            placed: placed,
                            laneTop: laneTop,
                            capsuleHeight: density.capsuleHeight,
                            laneHeight: density.laneHeight,
                            accent: accent,
                            viewport: viewport,
                            selected: selectedID == placed.task.id,
                            onTap: {
                                selectedID = placed.task.id
                                onSelect(placed.task)
                            },
                            onMove: { dayDelta, rowDelta in
                                onMove(placed.task, dayDelta, rowDelta)
                            }
                        )
                        .zIndex(selectedID == placed.task.id ? 3 : 1)
                    }
                }

                if store.activeTasks.isEmpty && store.loaded {
                    VStack(spacing: 16) {
                        Image(systemName: "scope")
                            .font(.system(size: 22, weight: .light))
                            .foregroundStyle(accent)
                            .frame(width: 50, height: 50)
                            .overlay(Circle().stroke(ParadigmColors.line, lineWidth: 1))
                        Text("ПУСТАЯ ПАРАДИГМА")
                            .font(PType.label)
                            .foregroundStyle(ParadigmColors.muted)
                        Text("Нанесите первую запись на ось времени")
                            .font(.system(size: 24, weight: .light))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(ParadigmColors.bone)
                        PrimaryActionButton(title: "Создать запись", color: accent, action: onCreate)
                            .frame(width: 190)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                Text("УДЕРЖАНИЕ — ПЕРЕМЕСТИТЬ · ЩИПОК — МАСШТАБ")
                    .font(PType.labelTiny)
                    .foregroundStyle(ParadigmColors.muted.opacity(0.35))
                    .padding(.leading, 18)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .padding(.bottom, 10)
                    .allowsHitTesting(false)
            }
            .background(ParadigmColors.canvas)
            .onAppear {
                viewport.ensureInitialized(width: width, height: height, defaultScale: defaultScale)
            }
            .onChange(of: geo.size) { size in
                if !viewport.initialized {
                    viewport.ensureInitialized(width: size.width, height: size.height, defaultScale: defaultScale)
                } else {
                    viewport.updateViewport(width: size.width, height: size.height)
                }
            }
        }
    }

    private func canvasGesture(width: CGFloat) -> some Gesture {
        let pan = DragGesture(minimumDistance: 8)
            .onChanged { value in
                let dx = value.translation.width - lastDrag.width
                let dy = value.translation.height - lastDrag.height
                viewport.pan(dx: dx, dy: dy)
                lastDrag = value.translation
            }
            .onEnded { _ in lastDrag = .zero }

        let magnify = MagnifyGesture(minimumScaleDelta: 0.005)
            .onChanged { value in
                if pinchBase == nil { pinchBase = viewport.pixelsPerDay }
                let anchorX = value.startAnchor.x * width
                viewport.setScale((pinchBase ?? viewport.pixelsPerDay) * value.magnification, anchorX: anchorX)
            }
            .onEnded { _ in pinchBase = nil }

        return pan.simultaneously(with: magnify)
    }
}

private struct TimelineGrid: View {
    @ObservedObject var viewport: TimelineState
    let viewportSize: CGSize
    let rowCount: Int
    let density: DensityStyle
    let accent: Color
    let autoLevels: Bool
    let showGrid: Bool

    var body: some View {
        Canvas { context, size in
            guard viewport.pixelsPerDay.isFinite,
                  viewport.pixelsPerDay > 0,
                  viewport.offsetX.isFinite,
                  viewport.offsetY.isFinite,
                  size.width.isFinite,
                  size.height.isFinite else {
                return
            }
            let laneHeight = max(1, density.laneHeight)
            let firstRow = max(0, TimelineMath.dayIndex(from: Double((-viewport.offsetY) / laneHeight)) - 1)
            let lastRow = max(firstRow, TimelineMath.dayIndex(from: Double((size.height - viewport.offsetY) / laneHeight)) + 2)

            for row in firstRow...lastRow {
                let y = 14 + viewport.offsetY + CGFloat(row) * laneHeight
                if y > size.height || y + laneHeight < 0 { continue }
                if row % 2 == 1 {
                    context.fill(
                        Path(CGRect(x: 0, y: y, width: size.width, height: laneHeight)),
                        with: .color(.white.opacity(0.008))
                    )
                }
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(line, with: .color(ParadigmColors.bone.opacity(0.045)), lineWidth: 1)

                context.draw(
                    Text(String(format: "%02d", row + 1))
                        .font(.system(size: 7, weight: .regular, design: .monospaced))
                        .foregroundColor(ParadigmColors.muted.opacity(0.36)),
                    at: CGPoint(x: 16, y: y + 12),
                    anchor: .leading
                )
            }

            if showGrid {
                let start = viewport.visibleStartDay()
                let end = viewport.visibleEndDay()
                let startDate = Cal.date(fromDayIndex: TimelineMath.dayIndex(from: start))
                let endDate = Cal.date(fromDayIndex: TimelineMath.dayIndex(from: end))
                let months = viewport.monthsBlend(autoLevels: autoLevels)
                let days = viewport.daysBlend(autoLevels: autoLevels)

                var year = Cal.calendar.component(.year, from: startDate) - 1
                let endYear = Cal.calendar.component(.year, from: endDate) + 1
                while year <= endYear {
                    if let jan = Cal.calendar.date(from: DateComponents(year: year, month: 1, day: 1)) {
                        let x = viewport.x(for: jan)
                        if x > -2, x < size.width + 2 {
                            var path = Path()
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: size.height))
                            context.stroke(path, with: .color(ParadigmColors.bone.opacity(0.105)), lineWidth: 1)
                        }
                    }
                    year += 1
                }

                if months > 0.03 {
                    var month = Cal.addMonths(-1, to: Cal.calendar.date(from: Cal.calendar.dateComponents([.year, .month], from: startDate)) ?? startDate)
                    let limit = Cal.addDays(40, to: endDate)
                    while month <= limit {
                        let x = viewport.x(for: month)
                        if x > -2, x < size.width + 2 {
                            var path = Path()
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: size.height))
                            context.stroke(
                                path,
                                with: .color(ParadigmColors.bone.opacity(0.035 + 0.025 * months)),
                                lineWidth: 1
                            )
                        }
                        month = Cal.addMonths(1, to: month)
                    }
                }

                if days > 0.02 {
                    var day = Cal.addDays(-1, to: startDate)
                    let limit = Cal.addDays(2, to: endDate)
                    while day <= limit {
                        let x = viewport.x(for: day)
                        if x > -2, x < size.width + 2 {
                            let first = Cal.calendar.component(.day, from: day) == 1
                            var path = Path()
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: size.height))
                            context.stroke(
                                path,
                                with: .color(ParadigmColors.bone.opacity((first ? 0.075 : 0.024) * days)),
                                lineWidth: 1
                            )
                        }
                        day = Cal.addDays(1, to: day)
                    }
                }
            }

            let todayX = viewport.x(for: Date())
            if todayX > -10, todayX < size.width + 10 {
                var path = Path()
                path.move(to: CGPoint(x: todayX, y: 0))
                path.addLine(to: CGPoint(x: todayX, y: size.height))
                context.stroke(path, with: .color(accent.opacity(0.34)), lineWidth: 1)
                context.fill(
                    Path(ellipseIn: CGRect(x: todayX - 2, y: 14 + viewport.offsetY + 1, width: 4, height: 4)),
                    with: .color(accent)
                )
            }

            // Corner registration marks.
            let inset: CGFloat = 10
            let mark: CGFloat = 8
            let mint = ParadigmColors.bone.opacity(0.16)
            var marks = Path()
            marks.move(to: CGPoint(x: inset, y: 0)); marks.addLine(to: CGPoint(x: inset, y: mark))
            marks.move(to: CGPoint(x: 0, y: inset)); marks.addLine(to: CGPoint(x: mark, y: inset))
            marks.move(to: CGPoint(x: size.width - inset, y: 0)); marks.addLine(to: CGPoint(x: size.width - inset, y: mark))
            marks.move(to: CGPoint(x: size.width, y: inset)); marks.addLine(to: CGPoint(x: size.width - mark, y: inset))
            marks.move(to: CGPoint(x: inset, y: size.height)); marks.addLine(to: CGPoint(x: inset, y: size.height - mark))
            marks.move(to: CGPoint(x: 0, y: size.height - inset)); marks.addLine(to: CGPoint(x: mark, y: size.height - inset))
            marks.move(to: CGPoint(x: size.width - inset, y: size.height)); marks.addLine(to: CGPoint(x: size.width - inset, y: size.height - mark))
            marks.move(to: CGPoint(x: size.width, y: size.height - inset)); marks.addLine(to: CGPoint(x: size.width - mark, y: size.height - inset))
            context.stroke(marks, with: .color(mint), lineWidth: 1)
        }
    }
}

private struct TimelineTaskNode: View {
    let placed: PlacedTask
    let laneTop: CGFloat
    let capsuleHeight: CGFloat
    let laneHeight: CGFloat
    let accent: Color
    @ObservedObject var viewport: TimelineState
    let selected: Bool
    let onTap: () -> Void
    let onMove: (Int, Int) -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var dragging = false

    var body: some View {
        let extra = max(0, 44 - placed.width)
        let hitWidth = max(44, placed.width)
        let x = placed.x - extra / 2
        let hitHeight = max(capsuleHeight, 58)

        ZStack(alignment: .leading) {
            Color.clear
            TaskCapsuleView(
                task: placed.task,
                width: placed.width,
                height: capsuleHeight,
                selected: selected,
                dragging: dragging,
                accent: accent
            )
            .padding(.leading, extra / 2)
            .offset(dragOffset)
        }
        .frame(width: hitWidth, height: hitHeight, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture { onTap() }
        .gesture(
            DragGesture(minimumDistance: 14)
                .onChanged { value in
                    dragging = true
                    dragOffset = value.translation
                }
                .onEnded { value in
                    let dayDelta = TimelineMath.dayIndex(from: Double(value.translation.width / max(viewport.pixelsPerDay, 0.0001)))
                    let rowDelta = TimelineMath.dayIndex(from: Double(value.translation.height / max(laneHeight, 1)))
                    dragOffset = .zero
                    dragging = false
                    if dayDelta != 0 || rowDelta != 0 {
                        onMove(dayDelta, rowDelta)
                    }
                }
        )
        .offset(x: x, y: laneTop)
        .zIndex(dragging ? 5 : 0)
    }
}
