import SwiftUI

struct TaskCapsuleView: View {
    let task: ParadigmTask
    let width: CGFloat
    let height: CGFloat
    let selected: Bool
    let dragging: Bool
    let accent: Color

    private var color: Color { Color(hex: task.colorHex) }
    private var isLight: Bool {
        let (r, g, b) = Color.components(hex: task.colorHex)
        return (0.2126 * r + 0.7152 * g + 0.0722 * b) > 0.48
    }
    private var contentColor: Color {
        isLight ? Color(hex: "221B14") : ParadigmColors.onCapsule
    }
    private var radius: CGFloat { min(height / 2, max(0, width / 2)) }

    var body: some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: 0,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: height / 2,
            topTrailingRadius: height / 2,
            style: .continuous
        )
        ZStack(alignment: .leading) {
            shape
                .fill(color)
                .overlay(
                    LinearGradient(
                        colors: isLight
                            ? [Color.white.opacity(0.18), .clear, Color.black.opacity(0.05)]
                            : [Color.white.opacity(0.07), .clear, Color.black.opacity(0.14)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .clipShape(shape)
                )
                .overlay(
                    shape.stroke(
                        selected || dragging
                            ? accent.opacity(0.9)
                            : (isLight ? Color.black.opacity(0.12) : Color.white.opacity(0.08)),
                        lineWidth: selected || dragging ? 1.4 : 1
                    )
                )

            if width >= 58 {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        if width >= 130 {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(contentColor.opacity(0.55))
                                    .frame(width: 4, height: 4)
                                Text(task.category.label.uppercased())
                                    .font(PType.monoSmall)
                                    .tracking(0.3)
                                    .foregroundStyle(contentColor.opacity(0.58))
                                    .lineLimit(1)
                                Text(RuDates.range(task.start, task.end))
                                    .font(PType.monoSmall)
                                    .tracking(0.2)
                                    .foregroundStyle(contentColor.opacity(0.68))
                                    .lineLimit(1)
                            }
                        }
                        Text(task.title)
                            .font(width < 175 ? .system(size: 12, weight: .medium) : PType.capsuleTitle)
                            .foregroundStyle(contentColor)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        if width > 265, !task.details.isEmpty {
                            Text(task.details)
                                .font(.system(size: 10.5))
                                .foregroundStyle(contentColor.opacity(0.62))
                                .lineLimit(1)
                        }
                        if dragging {
                            Text("ПЕРЕМЕЩЕНИЕ")
                                .font(PType.monoSmall)
                                .foregroundStyle(contentColor.opacity(0.9))
                        }
                    }
                    .padding(.leading, width < 96 ? 10 : 16)
                    .padding(.trailing, 12)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .clipped()
            }
        }
        .frame(width: max(1, width), height: height)
        .clipShape(shape)
        .shadow(color: .black.opacity(dragging ? 0.55 : 0.25), radius: dragging ? 12 : 3, x: 0, y: dragging ? 6 : 2)
        .contentShape(Rectangle())
    }
}
