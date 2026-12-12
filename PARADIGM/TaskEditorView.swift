import Foundation
import SwiftUI

struct TaskEditorView: View {
    @ObservedObject var store: TaskStore
    let initial: ParadigmTask?
    let palette: CapsulePalette
    let defaultRow: Int
    let accent: Color

    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var details: String
    @State private var extra: String
    @State private var category: TaskCategory
    @State private var colorHex: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var hasEnd: Bool
    @State private var automaticRow: Bool
    @State private var row: Int
    @State private var showTitleError = false

    init(
        store: TaskStore,
        initial: ParadigmTask?,
        palette: CapsulePalette,
        defaultRow: Int,
        accent: Color
    ) {
        self.store = store
        self.initial = initial
        self.palette = palette
        self.defaultRow = defaultRow
        self.accent = accent
        let today = Cal.startOfDay(Date())
        let baseColor = ParadigmPalette.base(for: palette).hex
        _title = State(initialValue: initial?.title ?? "")
        _details = State(initialValue: initial?.details ?? "")
        _extra = State(initialValue: initial?.extra ?? "")
        _category = State(initialValue: initial?.category ?? .note)
        _colorHex = State(initialValue: initial?.colorHex ?? baseColor)
        _startDate = State(initialValue: initial?.start ?? today)
        _endDate = State(initialValue: initial?.end ?? today)
        _hasEnd = State(initialValue: initial.map { !$0.isPoint } ?? false)
        _automaticRow = State(initialValue: (initial?.row ?? -1) < 0)
        _row = State(initialValue: max(0, initial?.row ?? (defaultRow >= 0 ? defaultRow : 0)))
    }

    private var swatches: [PaletteSwatch] {
        var list = ParadigmPalette.swatches(for: palette)
        if !list.contains(where: { $0.hex == colorHex }) {
            list.insert(PaletteSwatch(name: "Текущий", hex: colorHex), at: 0)
        }
        return list
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    preview.padding(.top, 16)

                    SectionLabel(text: "Суть", trailing: "01")
                    fieldContainer {
                        TextField("Название записи", text: $title)
                            .font(PType.fieldLarge)
                            .foregroundStyle(ParadigmColors.bone)
                            .tint(accent)
                    }
                    if showTitleError {
                        Text("Название не может быть пустым")
                            .font(PType.labelTiny)
                            .foregroundStyle(ParadigmColors.danger)
                            .padding(.top, 5)
                    }
                    Hairline(color: showTitleError ? ParadigmColors.danger.opacity(0.5) : ParadigmColors.line)
                    Spacer().frame(height: 14)
                    fieldContainer {
                        TextEditor(text: $details)
                            .font(PType.body)
                            .foregroundStyle(ParadigmColors.boneDim)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 90)
                            .overlay(alignment: .topLeading) {
                                if details.isEmpty {
                                    Text("Описание — что это значит для вас")
                                        .font(PType.body)
                                        .foregroundStyle(ParadigmColors.muted.opacity(0.7))
                                        .allowsHitTesting(false)
                                }
                            }
                    }

                    SectionLabel(text: "Время", trailing: "02")
                    HStack(spacing: 10) {
                        dateCard(title: "НАЧАЛО", date: startDate) {
                            startDate = Cal.startOfDay(startDate)
                        }
                        dateCard(title: "ОКОНЧАНИЕ", date: hasEnd ? endDate : nil) {
                            hasEnd.toggle()
                            endDate = startDate
                        }
                    }
                    Toggle(isOn: $hasEnd) {
                        Text("Диапазон")
                            .font(PType.settingSub)
                            .foregroundStyle(ParadigmColors.boneDim)
                    }
                    .tint(accent)
                    .padding(.top, 8)
                    .onChange(of: hasEnd) { value in
                        if !value { endDate = startDate }
                    }
                    if hasEnd {
                        DatePicker("", selection: $endDate, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .tint(accent)
                            .padding(.top, 6)
                    }
                    HStack(spacing: 8) {
                        preset("1 ДЕНЬ") { hasEnd = false; endDate = startDate }
                        preset("1 НЕД") { setRange(days: 7) }
                        preset("1 МЕС") { setRange(days: 31) }
                        preset("1 ГОД") { setRange(days: 365) }
                    }
                    .padding(.top, 10)

                    SectionLabel(text: "Цвет", trailing: swatches.first(where: { $0.hex == colorHex })?.name.uppercased())
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 11) {
                            ForEach(swatches) { swatch in
                                Button {
                                    colorHex = swatch.hex
                                } label: {
                                    ZStack {
                                        Circle().fill(swatch.color)
                                            .frame(width: 36, height: 36)
                                        if swatch.hex == colorHex {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundStyle(swatch.contentColor)
                                        }
                                    }
                                    .padding(4)
                                    .overlay(
                                        Circle().stroke(swatch.hex == colorHex ? ParadigmColors.bone : .clear, lineWidth: 1.4)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    SectionLabel(text: "Категория", trailing: "03")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(TaskCategory.allCases) { item in
                                CapsuleChip(label: item.label, selected: item == category) {
                                    category = item
                                }
                            }
                        }
                    }

                    SectionLabel(text: "Уровень", trailing: automaticRow ? "АВТО" : "L\(String(format: "%02d", row + 1))")
                    HStack(spacing: 8) {
                        CapsuleChip(label: "Авто", selected: automaticRow) {
                            automaticRow = true
                        }
                        if !automaticRow {
                            HStack(spacing: 0) {
                                Button {
                                    row = max(0, row - 1)
                                } label: {
                                    Image(systemName: "minus")
                                        .frame(width: 30, height: 34)
                                }
                                Text("L\(String(format: "%02d", row + 1))")
                                    .font(PType.label)
                                    .frame(width: 44)
                                Button {
                                    row = min(9999, row + 1)
                                } label: {
                                    Image(systemName: "plus")
                                        .frame(width: 30, height: 34)
                                }
                            }
                            .foregroundStyle(ParadigmColors.boneDim)
                            .overlay(Capsule().stroke(ParadigmColors.line, lineWidth: 1))
                            .clipShape(Capsule())
                        }
                    }
                    .onChange(of: automaticRow) { value in
                        if !value && row < 0 { row = 0 }
                    }

                    DisclosureGroup {
                        fieldContainer {
                            TextEditor(text: $extra)
                                .font(PType.bodySmall)
                                .foregroundStyle(ParadigmColors.boneDim)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 70)
                        }
                        .padding(.top, 8)
                    } label: {
                        Text("ДОПОЛНИТЕЛЬНО")
                            .font(PType.label)
                            .foregroundStyle(ParadigmColors.muted)
                    }
                    .tint(ParadigmColors.muted)
                    .padding(.top, 24)

                    Spacer().frame(height: 24)
                }
                .padding(.horizontal, 20)
            }
            footer
        }
        .background(ParadigmColors.surface.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .presentationBackground(ParadigmColors.surface)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(initial == nil ? "НОВАЯ ЗАПИСЬ" : "РЕДАКТИРОВАНИЕ")
                    .font(PType.label)
                    .foregroundStyle(accent)
                Text(initial == nil ? "Нанести на ось" : "Изменить запись")
                    .font(PType.sheetTitle)
                    .foregroundStyle(ParadigmColors.bone)
            }
            Spacer()
            SquareIconButton(systemName: "xmark", size: 38) { dismiss() }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 8)
    }

    private var preview: some View {
        let task = ParadigmTask(
            title: title,
            details: details,
            extra: extra,
            category: category,
            colorHex: colorHex,
            start: startDate,
            end: hasEnd ? max(startDate, endDate) : startDate
        )
        return TaskCapsuleView(
            task: task,
            width: 340,
            height: 58,
            selected: false,
            dragging: false,
            accent: accent
        )
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            OutlineActionButton(title: "Отмена") { dismiss() }
            PrimaryActionButton(
                title: initial == nil ? "Создать" : "Сохранить",
                enabled: !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                color: accent,
                contentColor: ParadigmColors.bg
            ) {
                save()
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(ParadigmColors.surface)
        .overlay(alignment: .top) { Hairline() }
    }

    private func fieldContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .background(ParadigmColors.raised.opacity(0.65))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(ParadigmColors.line.opacity(0.85), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func dateCard(title: String, date: Date?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 7) {
                Text(title)
                    .font(PType.labelTiny)
                    .foregroundStyle(ParadigmColors.muted)
                Text(date.map { RuDates.short($0) } ?? "Не задано")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(date == nil ? ParadigmColors.muted : ParadigmColors.bone)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(date.map { RuDates.weekday($0) } ?? "ТОЧКА")
                    .font(PType.monoSmall)
                    .foregroundStyle(ParadigmColors.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(ParadigmColors.raised)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(ParadigmColors.line, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            DatePicker("", selection: Binding(
                get: { date ?? startDate },
                set: { newValue in
                    if title == "НАЧАЛО" {
                        startDate = Cal.startOfDay(newValue)
                    } else {
                        endDate = Cal.startOfDay(newValue)
                        hasEnd = true
                    }
                }
            ), displayedComponents: .date)
            .datePickerStyle(.compact)
            .labelsHidden()
            .opacity(0.02)
            .frame(width: 44, height: 30)
            .padding(.trailing, 8)
            .padding(.top, 8)
        }
    }

    private func preset(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(PType.labelTiny)
                .foregroundStyle(ParadigmColors.boneDim)
                .padding(.horizontal, 12)
                .frame(height: 30)
                .overlay(Capsule().stroke(ParadigmColors.line, lineWidth: 1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func setRange(days: Int) {
        hasEnd = true
        endDate = Cal.startOfDay(Cal.addDays(days - 1, to: startDate))
    }

    private func save() {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            showTitleError = true
            return
        }
        var task = initial ?? ParadigmTask(
            title: clean,
            category: category,
            colorHex: colorHex,
            start: startDate,
            end: startDate
        )
        task.title = clean
        task.details = details.trimmingCharacters(in: .whitespacesAndNewlines)
        task.extra = extra.trimmingCharacters(in: .whitespacesAndNewlines)
        task.category = category
        task.colorHex = colorHex
        task.start = Cal.startOfDay(startDate)
        task.end = hasEnd ? Cal.startOfDay(max(startDate, endDate)) : task.start
        task.row = automaticRow ? -1 : max(0, row)
        task.updatedAt = Date()
        store.upsert(task)
        dismiss()
    }
}
