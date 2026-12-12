import Foundation
import SwiftUI

enum TaskCategory: String, CaseIterable, Codable, Identifiable, Equatable {
    case principle = "PRINCIPLE"
    case rule = "RULE"
    case idea = "IDEA"
    case task = "TASK"
    case note = "NOTE"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .principle: return "Принцип"
        case .rule: return "Правило"
        case .idea: return "Идея"
        case .task: return "Задача"
        case .note: return "Заметка"
        }
    }
}

struct ParadigmTask: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var details: String = ""
    var extra: String = ""
    var category: TaskCategory = .note
    var colorHex: String
    var start: Date
    var end: Date
    /// -1 means automatic row assignment.
    var row: Int = -1
    var archived: Bool = false
    var keepOnTimeline: Bool = false
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var isPoint: Bool {
        Cal.isDate(start, inSameDayAs: end)
    }

    /// Inclusive duration in days.
    var durationDays: Int {
        max(1, Cal.daysBetween(start, end) + 1)
    }

    var startDay: Int { Cal.dayIndex(start) }
    var endDay: Int { Cal.dayIndex(end) }
}

enum AccentStyle: String, CaseIterable, Identifiable, Equatable {
    case ember, sand, sage, steel
    var id: String { rawValue }
    var label: String {
        switch self {
        case .ember: return "EMBER"
        case .sand: return "SAND"
        case .sage: return "SAGE"
        case .steel: return "STEEL"
        }
    }
    var color: Color {
        switch self {
        case .ember: return Color(hex: "C2754F")
        case .sand: return Color(hex: "C6A77D")
        case .sage: return Color(hex: "98A78A")
        case .steel: return Color(hex: "92A2AC")
        }
    }
    var deep: Color {
        switch self {
        case .ember: return Color(hex: "8B4F33")
        case .sand: return Color(hex: "8C7150")
        case .sage: return Color(hex: "67765C")
        case .steel: return Color(hex: "5D6D77")
        }
    }
}

enum CapsulePalette: String, CaseIterable, Identifiable, Equatable {
    case earth, wine, ash, night
    var id: String { rawValue }
    var label: String {
        switch self {
        case .earth: return "Земля"
        case .wine: return "Вино"
        case .ash: return "Пепел"
        case .night: return "Ночь"
        }
    }
}

struct PaletteSwatch: Identifiable {
    var id: String { hex }
    let name: String
    let hex: String
    var color: Color { Color(hex: hex) }
    var isLight: Bool {
        let (r, g, b) = Color.components(hex: hex)
        return (0.2126 * r + 0.7152 * g + 0.0722 * b) > 0.48
    }
    var contentColor: Color { isLight ? Color(hex: "221B14") : Color(hex: "F3EDE2") }
}

enum ParadigmPalette {
    static let milk = PaletteSwatch(name: "Молоко", hex: "E7DCC8")
    static let milkWarm = PaletteSwatch(name: "Топлёное молоко", hex: "DDCDB4")
    static let cream = PaletteSwatch(name: "Крем", hex: "F0E6D5")

    static let earth: [PaletteSwatch] = [
        milk, milkWarm, cream,
        PaletteSwatch(name: "Бордо", hex: "5C2B30"),
        PaletteSwatch(name: "Терракота", hex: "8A4B32"),
        PaletteSwatch(name: "Глина", hex: "74402F"),
        PaletteSwatch(name: "Ржавчина", hex: "9A5E3E"),
        PaletteSwatch(name: "Умбра", hex: "5E4A35"),
        PaletteSwatch(name: "Олива", hex: "4C4E38"),
        PaletteSwatch(name: "Мох", hex: "3E4A3C"),
        PaletteSwatch(name: "Сланец", hex: "3B444A"),
        PaletteSwatch(name: "Пыль", hex: "5C5750"),
        PaletteSwatch(name: "Охра", hex: "7D6238"),
        PaletteSwatch(name: "Слива", hex: "513748"),
        PaletteSwatch(name: "Графит", hex: "34312E"),
    ]

    static let wine: [PaletteSwatch] = [
        milk, milkWarm,
        PaletteSwatch(name: "Бордо", hex: "56252C"),
        PaletteSwatch(name: "Вино", hex: "6B2F36"),
        PaletteSwatch(name: "Пыльная роза", hex: "7A4145"),
        PaletteSwatch(name: "Кирпич", hex: "864634"),
        PaletteSwatch(name: "Слива", hex: "4F3147"),
        PaletteSwatch(name: "Какао", hex: "5B4032"),
        PaletteSwatch(name: "Терракота", hex: "8B4D34"),
        PaletteSwatch(name: "Пепел", hex: "5A5450"),
        PaletteSwatch(name: "Сланец", hex: "3F444A"),
        PaletteSwatch(name: "Умбра", hex: "51402F"),
    ]

    static let ash: [PaletteSwatch] = [
        milk, milkWarm,
        PaletteSwatch(name: "Графит", hex: "2F2E2B"),
        PaletteSwatch(name: "Камень", hex: "3A3834"),
        PaletteSwatch(name: "Пепел", hex: "47433E"),
        PaletteSwatch(name: "Пыль", hex: "57514A"),
        PaletteSwatch(name: "Тауп", hex: "625A50"),
        PaletteSwatch(name: "Сланец", hex: "394147"),
        PaletteSwatch(name: "Сталь", hex: "465159"),
        PaletteSwatch(name: "Мох", hex: "41483C"),
        PaletteSwatch(name: "Кость", hex: "6E675B"),
        PaletteSwatch(name: "Уголь", hex: "252422"),
    ]

    static let night: [PaletteSwatch] = [
        milk, milkWarm,
        PaletteSwatch(name: "Полночь", hex: "223139"),
        PaletteSwatch(name: "Сланец", hex: "2F414B"),
        PaletteSwatch(name: "Сталь", hex: "3A505C"),
        PaletteSwatch(name: "Хвоя", hex: "2C433C"),
        PaletteSwatch(name: "Мох", hex: "3C4A38"),
        PaletteSwatch(name: "Индиго", hex: "343848"),
        PaletteSwatch(name: "Слива", hex: "46354A"),
        PaletteSwatch(name: "Графит", hex: "302F2F"),
        PaletteSwatch(name: "Ржавчина", hex: "72513A"),
        PaletteSwatch(name: "Олива", hex: "4A4D36"),
    ]

    static func swatches(for palette: CapsulePalette) -> [PaletteSwatch] {
        switch palette {
        case .earth: return earth
        case .wine: return wine
        case .ash: return ash
        case .night: return night
        }
    }

    static func base(for palette: CapsulePalette) -> PaletteSwatch {
        swatches(for: palette).first ?? milk
    }
}

enum DensityStyle: String, CaseIterable, Identifiable, Equatable {
    case airy, compact
    var id: String { rawValue }
    var label: String { self == .airy ? "Свободно" : "Плотно" }
    var laneHeight: CGFloat { self == .airy ? 88 : 72 }
    var capsuleHeight: CGFloat { self == .airy ? 60 : 52 }
}

enum DefaultScale: String, CaseIterable, Identifiable, Equatable {
    case overview, year, month
    var id: String { rawValue }
    var label: String {
        switch self {
        case .overview: return "Обзор"
        case .year: return "Год"
        case .month: return "Месяц"
        }
    }
    var pointsPerDay: CGFloat {
        switch self {
        case .overview: return 0.36
        case .year: return 0.62
        case .month: return 1.55
        }
    }
}

enum Cal {
    static var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "ru_RU")
        c.firstWeekday = 2
        return c
    }()

    static var anchor: Date {
        calendar.date(from: DateComponents(year: 2020, month: 1, day: 1)) ?? Date()
    }

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func dayIndex(_ date: Date) -> Int {
        let value = calendar.dateComponents([.day], from: startOfDay(anchor), to: startOfDay(date)).day ?? 0
        return TimelineMath.clampDayIndex(value)
    }

    static func date(fromDayIndex index: Int) -> Date {
        let safeIndex = TimelineMath.clampDayIndex(index)
        return calendar.date(byAdding: .day, value: safeIndex, to: startOfDay(anchor)) ?? anchor
    }

    static func daysBetween(_ start: Date, _ end: Date) -> Int {
        calendar.dateComponents([.day], from: startOfDay(start), to: startOfDay(end)).day ?? 0
    }

    static func isDate(_ date1: Date, inSameDayAs date2: Date) -> Bool {
        calendar.isDate(date1, inSameDayAs: date2)
    }

    static func addDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    static func addMonths(_ months: Int, to date: Date) -> Date {
        calendar.date(byAdding: .month, value: months, to: date) ?? date
    }

    static func addYears(_ years: Int, to date: Date) -> Date {
        calendar.date(byAdding: .year, value: years, to: date) ?? date
    }

    static func isToday(_ date: Date) -> Bool {
        calendar.isDateInToday(date)
    }
}

enum RuDates {
    static let monthsNominative = [
        "Январь", "Февраль", "Март", "Апрель", "Май", "Июнь",
        "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь",
    ]
    static let monthsGenitive = [
        "января", "февраля", "марта", "апреля", "мая", "июня",
        "июля", "августа", "сентября", "октября", "ноября", "декабря",
    ]
    static let monthsShort = [
        "ЯНВ", "ФЕВ", "МАР", "АПР", "МАЙ", "ИЮН",
        "ИЮЛ", "АВГ", "СЕН", "ОКТ", "НОЯ", "ДЕК",
    ]
    static let weekdays = ["ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ", "ВС"]

    static func short(_ date: Date) -> String {
        let c = Cal.calendar.dateComponents([.day, .month, .year], from: date)
        let d = String(format: "%02d", c.day ?? 1)
        let m = monthsShort[max(0, min(11, (c.month ?? 1) - 1))]
        return "\(d) \(m) \(c.year ?? 0)"
    }

    static func shortNoYear(_ date: Date) -> String {
        let c = Cal.calendar.dateComponents([.day, .month], from: date)
        let d = String(format: "%02d", c.day ?? 1)
        let m = monthsShort[max(0, min(11, (c.month ?? 1) - 1))]
        return "\(d) \(m)"
    }

    static func full(_ date: Date) -> String {
        let c = Cal.calendar.dateComponents([.day, .month, .year], from: date)
        let d = c.day ?? 1
        let m = monthsGenitive[max(0, min(11, (c.month ?? 1) - 1))]
        return "\(d) \(m) \(c.year ?? 0)"
    }

    static func monthYear(_ date: Date) -> String {
        let c = Cal.calendar.dateComponents([.month, .year], from: date)
        let m = monthsNominative[max(0, min(11, (c.month ?? 1) - 1))]
        return "\(m) \(c.year ?? 0)"
    }

    static func monthShort(_ date: Date) -> String {
        let m = Cal.calendar.component(.month, from: date)
        return monthsShort[max(0, min(11, m - 1))]
    }

    static func weekday(_ date: Date) -> String {
        let weekday = Cal.calendar.component(.weekday, from: date)
        return weekdays[(weekday + 5) % 7]
    }

    static func range(_ start: Date, _ end: Date) -> String {
        if Cal.isDate(start, inSameDayAs: end) { return short(start) }
        let sameYear = Cal.calendar.component(.year, from: start) == Cal.calendar.component(.year, from: end)
        let sameMonth = sameYear && Cal.calendar.component(.month, from: start) == Cal.calendar.component(.month, from: end)
        if sameMonth {
            let sd = Cal.calendar.component(.day, from: start)
            let ed = Cal.calendar.component(.day, from: end)
            return "\(String(format: "%02d", sd)) — \(String(format: "%02d", ed)) \(monthShort(end)) \(Cal.calendar.component(.year, from: end))"
        }
        if sameYear {
            let sd = Cal.calendar.component(.day, from: start)
            let sm = monthShort(start)
            let ed = Cal.calendar.component(.day, from: end)
            let em = monthShort(end)
            return "\(String(format: "%02d", sd)) \(sm) — \(String(format: "%02d", ed)) \(em) \(Cal.calendar.component(.year, from: end))"
        }
        return "\(short(start)) — \(short(end))"
    }

    static func duration(_ days: Int) -> String {
        if days <= 1 { return "1 день" }
        if days < 31 { return "\(days) дн." }
        let months = max(1, Int(round(Double(days) / 30.44)))
        if months < 12 { return "\(months) мес." }
        let years = months / 12
        let rest = months % 12
        return rest == 0 ? "\(years) г." : "\(years) г. \(rest) мес."
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r, g, b, a: Double
        if cleaned.count == 8 {
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        } else {
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    static func components(hex: String) -> (Double, Double, Double) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        return (
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255
        )
    }
}

enum ParadigmColors {
    static let bg = Color(hex: "080807")
    static let canvas = Color(hex: "0A0A09")
    static let surface = Color(hex: "121210")
    static let raised = Color(hex: "191917")
    static let line = Color(hex: "262521")
    static let lineSoft = Color(hex: "191815")
    static let bone = Color(hex: "EDE8DE")
    static let boneDim = Color(hex: "BDB6A9")
    static let muted = Color(hex: "7F796D")
    static let danger = Color(hex: "B25B4C")
    static let onCapsule = Color(hex: "F3EDE2")
}
