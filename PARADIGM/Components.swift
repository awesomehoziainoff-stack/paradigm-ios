import SwiftUI

enum PType {
    static func wordmark(_ size: CGFloat = 14) -> Font {
        .system(size: size, weight: .medium, design: .default)
    }
    static let display = Font.system(size: 30, weight: .light)
    static let sheetTitle = Font.system(size: 24, weight: .light)
    static let capsuleTitle = Font.system(size: 14, weight: .medium)
    static let body = Font.system(size: 14, weight: .regular)
    static let bodySmall = Font.system(size: 12, weight: .regular)
    static let label = Font.system(size: 9, weight: .medium, design: .monospaced)
    static let labelTiny = Font.system(size: 8, weight: .regular, design: .monospaced)
    static let monoSmall = Font.system(size: 8.5, weight: .regular, design: .monospaced)
    static let field = Font.system(size: 16, weight: .regular)
    static let fieldLarge = Font.system(size: 21, weight: .regular)
    static let settingTitle = Font.system(size: 15, weight: .regular)
    static let settingSub = Font.system(size: 13, weight: .regular)
}

struct Hairline: View {
    var color: Color = ParadigmColors.lineSoft
    var body: some View {
        Rectangle().fill(color).frame(height: 1)
    }
}

struct SectionLabel: View {
    let text: String
    var trailing: String? = nil
    var body: some View {
        HStack {
            Text(text.uppercased())
                .font(PType.label)
                .tracking(1.2)
                .foregroundStyle(ParadigmColors.muted)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(PType.labelTiny)
                    .foregroundStyle(ParadigmColors.muted.opacity(0.7))
            }
        }
        .padding(.top, 22)
        .padding(.bottom, 8)
    }
}

struct PrimaryActionButton: View {
    let title: String
    var enabled: Bool = true
    var color: Color = Color(hex: "C2754F")
    var contentColor: Color = ParadigmColors.bg
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(PType.label)
                .tracking(1)
                .foregroundStyle(enabled ? contentColor : ParadigmColors.muted)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(enabled ? color : ParadigmColors.surface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct OutlineActionButton: View {
    let title: String
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(PType.label)
                .tracking(1)
                .foregroundStyle(enabled ? ParadigmColors.bone : ParadigmColors.muted)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(ParadigmColors.surface)
                .overlay(Capsule().stroke(ParadigmColors.line, lineWidth: 1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct SquareIconButton: View {
    let systemName: String
    var size: CGFloat = 40
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(ParadigmColors.bone)
                .frame(width: size, height: size)
                .background(ParadigmColors.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 13)
                        .stroke(ParadigmColors.line, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(.plain)
    }
}

struct ParadigmField: View {
    let placeholder: String
    @Binding var text: String
    var multiline: Bool = false
    var font: Font = PType.field
    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text(placeholder)
                    .font(font)
                    .foregroundStyle(ParadigmColors.muted.opacity(0.7))
                    .padding(.top, multiline ? 1 : 0)
            }
            if multiline {
                TextEditor(text: $text)
                    .font(font)
                    .frame(minHeight: 80)
                    .scrollContentBackground(.hidden)
                    .background(.clear)
                    .foregroundStyle(ParadigmColors.bone)
            } else {
                TextField("", text: $text)
                    .font(font)
                    .foregroundStyle(ParadigmColors.bone)
                    .tint(Color(hex: "C2754F"))
            }
        }
    }
}

struct CapsuleChip: View {
    let label: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(label.uppercased())
                .font(PType.labelTiny)
                .tracking(0.7)
                .foregroundStyle(selected ? ParadigmColors.bg : ParadigmColors.boneDim)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(selected ? ParadigmColors.bone : Color.clear)
                .overlay(Capsule().stroke(selected ? ParadigmColors.bone : ParadigmColors.line, lineWidth: 1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct ScreenHeader: View {
    let eyebrow: String
    let title: String
    var onBack: (() -> Void)? = nil
    var trailing: String? = nil

    var body: some View {
        HStack(spacing: 14) {
            if let onBack {
                SquareIconButton(systemName: "arrow.left", action: onBack)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(eyebrow.uppercased())
                    .font(PType.label)
                    .tracking(1.3)
                    .foregroundStyle(Color(hex: "C2754F"))
                Text(title)
                    .font(PType.sheetTitle)
                    .foregroundStyle(ParadigmColors.bone)
            }
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(PType.label)
                    .foregroundStyle(ParadigmColors.muted)
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 62)
    }
}

struct NoticePill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(PType.labelTiny)
            .foregroundStyle(ParadigmColors.bg)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Capsule().fill(ParadigmColors.bone))
    }
}
