import Foundation
import SwiftUI

struct TaskDetailView: View {
    @ObservedObject var store: TaskStore
    let task: ParadigmTask
    let accent: Color
    let onEdit: (ParadigmTask) -> Void
    let onArchive: (ParadigmTask) -> Void
    let onDelete: (ParadigmTask) -> Void

    @Environment(\.dismiss) private var dismiss

    private var current: ParadigmTask {
        store.task(id: task.id) ?? task
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    TaskCapsuleView(
                        task: current,
                        width: 340,
                        height: 64,
                        selected: false,
                        dragging: false,
                        accent: accent
                    )
                    .padding(.top, 14)

                    HStack(spacing: 16) {
                        meta(label: "КОНЕЦ", value: RuDates.short(current.end))
                        meta(label: "ДЛИТЕЛЬНОСТЬ", value: RuDates.duration(current.durationDays))
                        meta(label: "УРОВЕНЬ", value: current.row >= 0 ? "L\(String(format: "%02d", current.row + 1))" : "АВТО")
                    }
                    .padding(.top, 22)

                    if !current.details.isEmpty {
                        SectionLabel(text: "Описание")
                        Text(current.details)
                            .font(PType.body)
                            .foregroundStyle(ParadigmColors.boneDim)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if !current.extra.isEmpty {
                        SectionLabel(text: "Дополнительно")
                        Text(current.extra)
                            .font(PType.bodySmall)
                            .foregroundStyle(ParadigmColors.boneDim)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    SectionLabel(text: "Дата", trailing: RuDates.weekday(current.start).uppercased())
                    HStack(spacing: 10) {
                        dateBlock(title: "НАЧАЛО", date: current.start)
                        dateBlock(title: "ОКОНЧАНИЕ", date: current.end)
                    }

                    Spacer().frame(height: 28)
                }
                .padding(.horizontal, 20)
            }
            footer
        }
        .background(ParadigmColors.bg.ignoresSafeArea())
        .presentationBackground(ParadigmColors.bg)
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(current.category.label.uppercased())
                    .font(PType.label)
                    .tracking(1.3)
                    .foregroundStyle(accent)
                Text("Запись")
                    .font(PType.sheetTitle)
                    .foregroundStyle(ParadigmColors.bone)
            }
            Spacer()
            SquareIconButton(systemName: "xmark", size: 38) { dismiss() }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 6)
    }

    private var footer: some View {
        VStack(spacing: 10) {
            PrimaryActionButton(title: "Изменить", color: accent, contentColor: ParadigmColors.bg) {
                onEdit(current)
            }
            HStack(spacing: 10) {
                OutlineActionButton(title: "В архив") {
                    onArchive(current)
                }
                Button {
                    onDelete(current)
                } label: {
                    Text("УДАЛИТЬ")
                        .font(PType.label)
                        .tracking(0.9)
                        .foregroundStyle(ParadigmColors.danger)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(ParadigmColors.surface)
                        .overlay(Capsule().stroke(ParadigmColors.danger.opacity(0.4), lineWidth: 1))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .overlay(alignment: .top) { Hairline() }
    }

    private func meta(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(PType.labelTiny)
                .foregroundStyle(ParadigmColors.muted)
            Text(value)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ParadigmColors.bone)
        }
    }

    private func dateBlock(title: String, date: Date) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(PType.labelTiny)
                .foregroundStyle(ParadigmColors.muted)
            Text(RuDates.full(date))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(ParadigmColors.bone)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(RuDates.weekday(date))
                .font(PType.monoSmall)
                .foregroundStyle(ParadigmColors.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(ParadigmColors.surface)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(ParadigmColors.line, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
