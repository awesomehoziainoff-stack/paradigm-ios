import Foundation
import SwiftUI

struct TripleDeleteView: View {
    let title: String
    let message: String
    let accent: Color
    let onConfirm: () -> Void
    let onCancel: () -> Void

    @State private var step = 0
    @State private var swipeOffset: CGFloat = 0
    @State private var dragStart: CGFloat = 0

    private let knobSize: CGFloat = 58

    var body: some View {
        VStack(spacing: 0) {
            header

            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(PType.sheetTitle)
                    .foregroundStyle(ParadigmColors.bone)
                Text(message)
                    .font(PType.body)
                    .foregroundStyle(ParadigmColors.boneDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.top, 8)

            Spacer(minLength: 22)

            stepIndicator
                .padding(.horizontal, 22)

            Spacer(minLength: 22)

            content
                .padding(.horizontal, 22)

            Spacer(minLength: 14)

            Button {
                onCancel()
            } label: {
                Text("ОТМЕНА")
                    .font(PType.label)
                    .tracking(1)
                    .foregroundStyle(ParadigmColors.muted)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 22)
            .padding(.bottom, 18)
        }
        .background(ParadigmColors.surface.ignoresSafeArea())
        .presentationDetents([.height(430)])
        .presentationDragIndicator(.visible)
        .presentationBackground(ParadigmColors.surface)
    }

    private var header: some View {
        HStack {
            Text("УДАЛЕНИЕ")
                .font(PType.label)
                .tracking(1.4)
                .foregroundStyle(ParadigmColors.danger)
            Spacer()
            Text("ШАГ \(step + 1) / 3")
                .font(PType.labelTiny)
                .foregroundStyle(ParadigmColors.muted)
        }
        .padding(.horizontal, 22)
        .padding(.top, 20)
    }

    private var stepIndicator: some View {
        HStack(spacing: 7) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? ParadigmColors.danger : ParadigmColors.line)
                    .frame(height: 2)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: step)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case 0:
            HStack(spacing: 10) {
                OutlineActionButton(title: "Нет") { onCancel() }
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { step = 1 }
                } label: {
                    Text("ДА")
                        .font(PType.label)
                        .tracking(1)
                        .foregroundStyle(ParadigmColors.bone)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(ParadigmColors.danger.opacity(0.22))
                        .overlay(Capsule().stroke(ParadigmColors.danger.opacity(0.55), lineWidth: 1))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        case 1:
            VStack(spacing: 12) {
                Text("ПРОВЕДИТЕ ПОЛЗУНОК ВПРАВО")
                    .font(PType.labelTiny)
                    .tracking(1.1)
                    .foregroundStyle(ParadigmColors.muted)
                swipeTrack
            }
        default:
            VStack(spacing: 12) {
                Text("ПОСЛЕДНЕЕ ПОДТВЕРЖДЕНИЕ")
                    .font(PType.labelTiny)
                    .tracking(1.1)
                    .foregroundStyle(ParadigmColors.muted)
                Button {
                    onConfirm()
                } label: {
                    Text("ДА — ПОДТВЕРЖДАЮ")
                        .font(PType.label)
                        .tracking(0.9)
                        .foregroundStyle(ParadigmColors.bone)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(ParadigmColors.danger.opacity(0.85))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var swipeTrack: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let travel = max(1, width - knobSize - 8)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(ParadigmColors.raised)
                    .overlay(Capsule().stroke(ParadigmColors.line, lineWidth: 1))
                Text("СДВИНЬТЕ →")
                    .font(PType.labelTiny)
                    .tracking(1.2)
                    .foregroundStyle(ParadigmColors.muted.opacity(0.65))
                    .frame(maxWidth: .infinity)

                Circle()
                    .fill(ParadigmColors.danger)
                    .frame(width: knobSize, height: knobSize)
                    .overlay(
                        Image(systemName: "chevron.right.2")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(ParadigmColors.bone)
                    )
                    .padding(.leading, 4)
                    .offset(x: swipeOffset)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let proposed = dragStart + value.translation.width
                                swipeOffset = min(max(0, proposed), travel)
                                if swipeOffset >= travel - 0.5 {
                                    withAnimation(.easeInOut(duration: 0.2)) { step = 2 }
                                    swipeOffset = 0
                                    dragStart = 0
                                }
                            }
                            .onEnded { _ in
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    swipeOffset = 0
                                }
                                dragStart = 0
                            }
                    )
            }
        }
        .frame(height: knobSize)
    }
}
