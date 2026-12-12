import Foundation
import SwiftUI

struct LockView: View {
    @ObservedObject var lock: LockManager

    @State private var pin = ""
    @State private var error = false
    @State private var shake: CGFloat = 0

    private var accent: Color { Color(hex: "C2754F") }

    var body: some View {
        ZStack {
            ParadigmColors.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 30)

                VStack(spacing: 10) {
                    ParadigmLogoMark()
                        .scaleEffect(1.5)
                        .padding(.bottom, 14)
                    Text("PARADIGM")
                        .font(PType.wordmark(15))
                        .tracking(5)
                        .foregroundStyle(ParadigmColors.bone)
                    Text("ЗАЩИЩЕНО PIN-КОДОМ")
                        .font(PType.labelTiny)
                        .tracking(1.6)
                        .foregroundStyle(ParadigmColors.muted)
                }

                Spacer(minLength: 24)

                PinDots(count: pin.count, total: 4, accent: accent, error: error)
                    .offset(x: shake)

                Text(error ? "НЕВЕРНЫЙ КОД" : "ВВЕДИТЕ КОД")
                    .font(PType.labelTiny)
                    .tracking(1.2)
                    .foregroundStyle(error ? ParadigmColors.danger : ParadigmColors.muted)
                    .padding(.top, 18)

                Spacer(minLength: 18)

                PinKeypad(pin: $pin, accent: accent)
                    .padding(.horizontal, 42)

                Spacer(minLength: 36)
            }
        }
        .onChange(of: pin) { value in
            guard value.count == 4 else { return }
            if lock.unlock(value) {
                pin = ""
                error = false
            } else {
                error = true
                withAnimation(.default) { shake = 9 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
                    withAnimation(.default) { shake = -7 }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    withAnimation(.default) { shake = 0 }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                    pin = ""
                    error = false
                }
            }
        }
    }
}

struct PinDots: View {
    let count: Int
    let total: Int
    let accent: Color
    var error: Bool = false

    var body: some View {
        HStack(spacing: 18) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(index < count ? (error ? ParadigmColors.danger : accent) : Color.clear)
                    .frame(width: 13, height: 13)
                    .overlay(
                        Circle().stroke(
                            error ? ParadigmColors.danger.opacity(0.8) : ParadigmColors.line,
                            lineWidth: 1
                        )
                    )
            }
        }
    }
}

struct PinKeypad: View {
    @Binding var pin: String
    var accent: Color
    var maxDigits: Int = 4

    private let keys: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["", "0", "⌫"],
    ]

    var body: some View {
        VStack(spacing: 14) {
            ForEach(0..<keys.count, id: \.self) { row in
                HStack(spacing: 14) {
                    ForEach(0..<keys[row].count, id: \.self) { column in
                        key(keys[row][column])
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func key(_ value: String) -> some View {
        if value.isEmpty {
            Color.clear.frame(maxWidth: .infinity, minHeight: 62, maxHeight: 62)
        } else if value == "⌫" {
            Button {
                guard !pin.isEmpty else { return }
                pin.removeLast()
            } label: {
                Image(systemName: "delete.left")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(ParadigmColors.boneDim)
                    .frame(maxWidth: .infinity, minHeight: 62, maxHeight: 62)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            Button {
                guard pin.count < maxDigits else { return }
                pin.append(value)
            } label: {
                Text(value)
                    .font(.system(size: 25, weight: .light, design: .rounded))
                    .foregroundStyle(ParadigmColors.bone)
                    .frame(maxWidth: .infinity, minHeight: 62, maxHeight: 62)
                    .background(ParadigmColors.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(ParadigmColors.line.opacity(0.8), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

enum PinSetupMode: Equatable {
    case create
    case change
    case disable
}

struct PinSetupView: View {
    @ObservedObject var lock: LockManager
    var mode: PinSetupMode = .create
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var stage = 0
    @State private var pin = ""
    @State private var firstPin = ""
    @State private var error: String?
    @State private var shake: CGFloat = 0

    private var accent: Color { Color(hex: "C2754F") }

    private var stages: [String] {
        switch mode {
        case .create:
            return ["НОВЫЙ PIN-КОД", "ПОВТОРИТЕ PIN-КОД"]
        case .change:
            return ["ТЕКУЩИЙ PIN-КОД", "НОВЫЙ PIN-КОД", "ПОВТОРИТЕ PIN-КОД"]
        case .disable:
            return ["ТЕКУЩИЙ PIN-КОД"]
        }
    }

    var body: some View {
        ZStack {
            ParadigmColors.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("ЗАЩИТА ПРИЛОЖЕНИЯ")
                            .font(PType.label)
                            .tracking(1.3)
                            .foregroundStyle(accent)
                        Text(stages[stage])
                            .font(PType.sheetTitle)
                            .foregroundStyle(ParadigmColors.bone)
                    }
                    Spacer()
                    SquareIconButton(systemName: "xmark", size: 38) { dismiss() }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)

                Spacer(minLength: 18)

                PinDots(count: pin.count, total: 4, accent: accent, error: error != nil)
                    .offset(x: shake)

                Text(error ?? "\(stage + 1) ИЗ \(stages.count)")
                    .font(PType.labelTiny)
                    .tracking(1)
                    .foregroundStyle(error != nil ? ParadigmColors.danger : ParadigmColors.muted)
                    .padding(.top, 18)

                Spacer(minLength: 18)

                PinKeypad(pin: $pin, accent: accent)
                    .padding(.horizontal, 42)

                Spacer(minLength: 30)

                Text("PIN хранится в виде соли и хеша. Восстановить его невозможно.")
                    .font(PType.labelTiny)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(ParadigmColors.muted.opacity(0.7))
                    .padding(.horizontal, 34)
                    .padding(.bottom, 20)
            }
        }
        .presentationBackground(ParadigmColors.bg)
        .onChange(of: pin) { value in
            guard value.count == 4 else { return }
            handle(value)
        }
    }

    private func handle(_ code: String) {
        let stageCount = stages.count
        if mode == .disable {
            if lock.disable(pin: code) {
                onDone()
                dismiss()
            } else {
                fail("НЕВЕРНЫЙ КОД")
            }
            return
        }
        if mode == .change && stage == 0 {
            guard lock.verify(code) else {
                fail("НЕВЕРНЫЙ ТЕКУЩИЙ КОД")
                return
            }
            advance()
            return
        }

        let isConfirmationStage = (mode == .create && stage == 1)
            || (mode == .change && stage == stageCount - 1)
        if isConfirmationStage {
            guard code == firstPin else {
                fail("КОДЫ НЕ СОВПАДАЮТ")
                return
            }
            guard lock.setPin(code) else {
                fail("НЕ УДАЛОСЬ СОХРАНИТЬ КОД")
                return
            }
            onDone()
            dismiss()
            return
        }

        firstPin = code
        advance()
    }

    private func advance() {
        pin = ""
        error = nil
        if stage < stages.count - 1 {
            stage += 1
        }
    }

    private func fail(_ message: String) {
        error = message
        withAnimation(.default) { shake = 9 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            withAnimation(.default) { shake = -7 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            withAnimation(.default) { shake = 0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            pin = ""
            error = nil
        }
    }
}
