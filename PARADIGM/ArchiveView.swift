import Foundation
import SwiftUI

struct ArchiveView: View {
    @ObservedObject var store: TaskStore
    let onBack: () -> Void

    @State private var pendingDelete: ParadigmTask?
    @State private var notice: String?

    private var accent: Color { Color(hex: "C2754F") }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(
                eyebrow: "История",
                title: "Архив",
                onBack: onBack,
                trailing: "\(store.archivedTasks.count)"
            )
            Hairline()

            if store.archivedTasks.isEmpty {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "archivebox")
                        .font(.system(size: 24, weight: .light))
                        .foregroundStyle(ParadigmColors.muted)
                        .frame(width: 58, height: 58)
                        .overlay(Circle().stroke(ParadigmColors.line, lineWidth: 1))
                    Text("АРХИВ ПУСТ")
                        .font(PType.label)
                        .tracking(1.2)
                        .foregroundStyle(ParadigmColors.muted)
                    Text("Завершённые записи исчезают с оси\nи собираются здесь")
                        .font(.system(size: 19, weight: .light))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(ParadigmColors.boneDim)
                    Spacer()
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        Text("ЗАПИСИ, СНЯТЫЕ С ОСИ ВРЕМЕНИ")
                            .font(PType.labelTiny)
                            .tracking(1.1)
                            .foregroundStyle(ParadigmColors.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 14)

                        ForEach(store.archivedTasks) { task in
                            archivedRow(task)
                        }

                        Text("Записи хранятся локально. При желании верните их на ось или удалите.")
                            .font(PType.labelTiny)
                            .foregroundStyle(ParadigmColors.muted.opacity(0.7))
                            .padding(.top, 12)
                            .padding(.bottom, 30)
                    }
                    .padding(.horizontal, 18)
                }
            }
        }
        .background(ParadigmColors.bg.ignoresSafeArea())
        .onAppear { store.autoArchiveExpired() }
        .sheet(item: $pendingDelete) { task in
            TripleDeleteView(
                title: "Удалить из архива?",
                message: "«\(task.title)» будет удалена навсегда. Это действие нельзя отменить.",
                accent: accent,
                onConfirm: {
                    store.delete(task.id)
                    pendingDelete = nil
                    showNotice("ЗАПИСЬ УДАЛЕНА")
                },
                onCancel: { pendingDelete = nil }
            )
        }
        .overlay(alignment: .bottom) {
            if let notice {
                NoticePill(text: notice)
                    .padding(.bottom, 26)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: notice)
    }

    private func archivedRow(_ task: ParadigmTask) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: task.colorHex))
                    .frame(width: 3, height: 34)
                VStack(alignment: .leading, spacing: 3) {
                    Text(task.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ParadigmColors.bone)
                        .lineLimit(1)
                    Text("\(RuDates.range(task.start, task.end)) · \(task.category.label.uppercased())")
                        .font(PType.monoSmall)
                        .foregroundStyle(ParadigmColors.muted)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
            }

            HStack(spacing: 8) {
                Button {
                    store.unarchive(task.id)
                    showNotice("ЗАПИСЬ ВОЗВРАЩЕНА НА ОСЬ")
                } label: {
                    Text("НА ОСЬ")
                        .font(PType.labelTiny)
                        .tracking(0.6)
                        .foregroundStyle(ParadigmColors.bone)
                        .padding(.horizontal, 13)
                        .frame(height: 32)
                        .overlay(Capsule().stroke(ParadigmColors.line, lineWidth: 1))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    pendingDelete = task
                } label: {
                    Text("УДАЛИТЬ")
                        .font(PType.labelTiny)
                        .tracking(0.6)
                        .foregroundStyle(ParadigmColors.danger)
                        .padding(.horizontal, 13)
                        .frame(height: 32)
                }
                .buttonStyle(.plain)
                Spacer()
            }
        }
        .padding(14)
        .background(ParadigmColors.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(ParadigmColors.line.opacity(0.9), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func showNotice(_ text: String) {
        withAnimation { notice = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { notice = nil }
        }
    }
}
