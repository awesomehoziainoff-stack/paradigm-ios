import Foundation
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var lock: LockManager
    let onBack: () -> Void
    let onArchive: () -> Void

    @AppStorage("accent") private var accentRaw = AccentStyle.ember.rawValue
    @AppStorage("palette") private var paletteRaw = CapsulePalette.earth.rawValue
    @AppStorage("density") private var densityRaw = DensityStyle.airy.rawValue
    @AppStorage("grid") private var showGrid = true
    @AppStorage("autoLevels") private var autoLevels = true
    @AppStorage("defaultScale") private var defaultScaleRaw = DefaultScale.year.rawValue

    @State private var pinSheet: PinSetupMode?
    @State private var confirmClear = false
    @State private var notice: String?

    private var accent: Color { AccentStyle(rawValue: accentRaw)?.color ?? AccentStyle.ember.color }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(eyebrow: "Система", title: "Настройки", onBack: onBack)
            Hairline()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    SectionLabel(text: "Акцент", trailing: AccentStyle(rawValue: accentRaw)?.label)
                    HStack(spacing: 10) {
                        ForEach(AccentStyle.allCases) { style in
                            Button {
                                accentRaw = style.rawValue
                            } label: {
                                VStack(spacing: 7) {
                                    Circle()
                                        .fill(style.color)
                                        .frame(width: 30, height: 30)
                                        .overlay(
                                            Circle().stroke(
                                                style.rawValue == accentRaw ? ParadigmColors.bone : .clear,
                                                lineWidth: 1.4
                                            )
                                        )
                                        .frame(width: 38, height: 38)
                                    Text(style.label)
                                        .font(PType.labelTiny)
                                        .foregroundStyle(style.rawValue == accentRaw ? ParadigmColors.bone : ParadigmColors.muted)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    SectionLabel(text: "Палитра капсул")
                    HStack(spacing: 8) {
                        ForEach(CapsulePalette.allCases) { palette in
                            Button {
                                paletteRaw = palette.rawValue
                            } label: {
                                VStack(spacing: 7) {
                                    HStack(spacing: 3) {
                                        ForEach(ParadigmPalette.swatches(for: palette).prefix(4)) { swatch in
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(swatch.color)
                                                .frame(width: 8, height: 22)
                                        }
                                    }
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 6)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9)
                                            .stroke(
                                                palette.rawValue == paletteRaw ? ParadigmColors.bone : ParadigmColors.line,
                                                lineWidth: 1
                                            )
                                    )
                                    Text(palette.label)
                                        .font(PType.labelTiny)
                                        .foregroundStyle(palette.rawValue == paletteRaw ? ParadigmColors.bone : ParadigmColors.muted)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    SectionLabel(text: "Плотность")
                    HStack(spacing: 8) {
                        ForEach(DensityStyle.allCases) { style in
                            CapsuleChip(label: style.label, selected: style.rawValue == densityRaw) {
                                densityRaw = style.rawValue
                            }
                        }
                    }

                    SectionLabel(text: "Стартовый масштаб")
                    HStack(spacing: 8) {
                        ForEach(DefaultScale.allCases) { scale in
                            CapsuleChip(label: scale.label, selected: scale.rawValue == defaultScaleRaw) {
                                defaultScaleRaw = scale.rawValue
                            }
                        }
                    }

                    SectionLabel(text: "Ось времени")
                    VStack(spacing: 0) {
                        toggleRow("Сетка месяцев и дней", isOn: $showGrid)
                        Hairline()
                        toggleRow("Автоматические уровни", isOn: $autoLevels)
                    }
                    .padding(.horizontal, 14)
                    .background(ParadigmColors.surface)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(ParadigmColors.line, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    SectionLabel(text: "Защита", trailing: lock.isEnabled ? "ВКЛ" : "ВЫКЛ")
                    VStack(spacing: 0) {
                        if lock.isEnabled {
                            HStack {
                                Text("PIN-код приложения")
                                    .font(PType.settingTitle)
                                    .foregroundStyle(ParadigmColors.bone)
                                Spacer()
                                Text("АКТИВЕН")
                                    .font(PType.labelTiny)
                                    .foregroundStyle(accent)
                            }
                            .padding(.vertical, 14)
                            Hairline()
                            Button {
                                pinSheet = .change
                            } label: {
                                settingsRow("Изменить PIN-код", value: nil)
                            }
                            .buttonStyle(.plain)
                            Hairline()
                            Button {
                                pinSheet = .disable
                            } label: {
                                settingsRow("Отключить PIN-код", value: nil, danger: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Button {
                                pinSheet = .create
                            } label: {
                                settingsRow("Установить PIN-код", value: "4 ЦИФРЫ")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .background(ParadigmColors.surface)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(ParadigmColors.line, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    Text("PIN защищает вход в PARADIGM. Он не мешает удалить приложение или очистить его данные в настройках iOS.")
                        .font(PType.labelTiny)
                        .foregroundStyle(ParadigmColors.muted.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 8)

                    SectionLabel(text: "Данные")
                    VStack(spacing: 0) {
                        Button(action: onArchive) {
                            settingsRow("Архив", value: "\(store.archivedTasks.count)")
                        }
                        .buttonStyle(.plain)
                        Hairline()
                        Button {
                            confirmClear = true
                        } label: {
                            settingsRow("Очистить все данные", value: nil, danger: true)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .background(ParadigmColors.surface)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(ParadigmColors.line, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    SectionLabel(text: "О приложении")
                    VStack(alignment: .leading, spacing: 12) {
                        aboutRow("Продукт", "PARADIGM · временная ось")
                        aboutRow("Версия", appVersion)
                        aboutRow("Автор", "AND1XX")
                        aboutRow("Telegram", "Leonard0_A")
                        Text("PARADIGM — личная система координат для принципов, правил, идей и задач. Всё хранится только на этом устройстве.")
                            .font(PType.bodySmall)
                            .foregroundStyle(ParadigmColors.muted)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ParadigmColors.surface)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(ParadigmColors.line, lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    Spacer().frame(height: 40)
                }
                .padding(.horizontal, 18)
            }
        }
        .background(ParadigmColors.bg.ignoresSafeArea())
        .sheet(item: $pinSheet) { mode in
            PinSetupView(lock: lock, mode: mode) {
                switch mode {
                case .create: showNotice("PIN-КОД УСТАНОВЛЕН")
                case .change: showNotice("PIN-КОД ИЗМЕНЁН")
                case .disable: showNotice("PIN-КОД ОТКЛЮЧЁН")
                }
            }
        }
        .sheet(isPresented: $confirmClear) {
            TripleDeleteView(
                title: "Очистить все данные?",
                message: "Будут удалены все записи и архив. Настройки и PIN сохранятся.",
                accent: accent,
                onConfirm: {
                    store.clearAll()
                    confirmClear = false
                    showNotice("ВСЕ ДАННЫЕ УДАЛЕНЫ")
                },
                onCancel: { confirmClear = false }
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

    private func toggleRow(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(PType.settingTitle)
                .foregroundStyle(ParadigmColors.bone)
        }
        .tint(accent)
        .padding(.vertical, 10)
    }

    private func settingsRow(_ title: String, value: String?, danger: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(PType.settingTitle)
                .foregroundStyle(danger ? ParadigmColors.danger : ParadigmColors.bone)
            Spacer()
            if let value {
                Text(value)
                    .font(PType.labelTiny)
                    .foregroundStyle(ParadigmColors.muted)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ParadigmColors.muted.opacity(0.6))
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    private func aboutRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label.uppercased())
                .font(PType.labelTiny)
                .foregroundStyle(ParadigmColors.muted)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ParadigmColors.boneDim)
                .multilineTextAlignment(.trailing)
        }
    }

    private func showNotice(_ text: String) {
        withAnimation { notice = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { notice = nil }
        }
    }
}

extension PinSetupMode: Identifiable {
    var id: String {
        switch self {
        case .create: return "create"
        case .change: return "change"
        case .disable: return "disable"
        }
    }
}
