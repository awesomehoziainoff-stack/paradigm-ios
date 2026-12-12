import Foundation
import SwiftUI

final class TaskStore: ObservableObject {
    static let shared = TaskStore()

    @Published private(set) var tasks: [ParadigmTask] = []
    @Published private(set) var loaded = false

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("paradigm_tasks.json")
        load()
    }

    var activeTasks: [ParadigmTask] {
        tasks.filter { !$0.archived }
    }

    var archivedTasks: [ParadigmTask] {
        tasks.filter { $0.archived }
    }

    func task(id: UUID) -> ParadigmTask? {
        tasks.first { $0.id == id }
    }

    func upsert(_ task: ParadigmTask) {
        var clean = task
        clean.title = task.title.trimmingCharacters(in: .whitespacesAndNewlines)
        clean.start = Cal.startOfDay(task.start)
        clean.end = Cal.startOfDay(max(task.start, task.end))
        if clean.row >= 0 { clean.row = min(clean.row, 9999) }
        clean.updatedAt = Date()
        if clean.title.isEmpty { return }
        if let index = tasks.firstIndex(where: { $0.id == clean.id }) {
            tasks[index] = clean
        } else {
            tasks.append(clean)
        }
        sortTasks()
        save()
        refreshNotifications(for: clean)
    }

    func delete(_ id: UUID) {
        tasks.removeAll { $0.id == id }
        save()
        TaskNotifications.shared.cancel(taskID: id)
    }

    func archive(_ id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].archived = true
        tasks[index].updatedAt = Date()
        save()
        TaskNotifications.shared.cancel(taskID: id)
    }

    func unarchive(_ id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].archived = false
        tasks[index].keepOnTimeline = true
        tasks[index].updatedAt = Date()
        save()
        TaskNotifications.shared.cancel(taskID: id)
    }

    func keepOnTimeline(_ id: UUID, keep: Bool) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].keepOnTimeline = keep
        tasks[index].updatedAt = Date()
        save()
        if keep {
            TaskNotifications.shared.cancel(taskID: id)
        } else {
            refreshNotifications(for: tasks[index])
        }
    }

    func clearAll() {
        tasks.removeAll()
        save()
        TaskNotifications.shared.cancelAll()
    }

    func autoArchiveExpired() {
        let today = Cal.startOfDay(Date())
        var changed = false
        for index in tasks.indices {
            let task = tasks[index]
            if !task.archived && !task.keepOnTimeline && Cal.startOfDay(task.end) < today {
                tasks[index].archived = true
                tasks[index].updatedAt = Date()
                TaskNotifications.shared.cancel(taskID: task.id)
                changed = true
            }
        }
        if changed { save() }
    }

    func refreshAllNotifications() {
        for task in tasks where !task.archived {
            refreshNotifications(for: task)
        }
        autoArchiveExpired()
    }

    private func refreshNotifications(for task: ParadigmTask) {
        if task.archived || task.keepOnTimeline {
            TaskNotifications.shared.cancel(taskID: task.id)
        } else {
            TaskNotifications.shared.schedule(task: task)
        }
    }

    private func sortTasks() {
        tasks.sort {
            if $0.start == $1.start { return $0.createdAt < $1.createdAt }
            return $0.start < $1.start
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder.paradigm.decode([ParadigmTask].self, from: data) else {
            seed()
            loaded = true
            return
        }
        tasks = decoded.map(sanitize)
        sortTasks()
        loaded = true
        autoArchiveExpired()
    }

    private func sanitize(_ task: ParadigmTask) -> ParadigmTask {
        var clean = task
        clean.title = task.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.title.isEmpty { clean.title = "Без названия" }
        clean.start = Cal.startOfDay(task.start)
        clean.end = Cal.startOfDay(max(task.start, task.end))
        if clean.row >= 0 { clean.row = min(clean.row, 9999) }
        return clean
    }

    private func save() {
        guard let data = try? JSONEncoder.paradigm.encode(tasks) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private func seed() {
        let today = Cal.startOfDay(Date())
        let palette = ParadigmPalette.earth
        func swatch(_ index: Int) -> String {
            palette[max(0, min(palette.count - 1, index))].hex
        }
        tasks = [
            ParadigmTask(
                title: "Личная система",
                details: "Сформулировать принципы, по которым действительно хочется жить.",
                extra: "Пересматривать раз в сезон.",
                category: .principle,
                colorHex: ParadigmPalette.milk.hex,
                start: Cal.addDays(-320, to: today),
                end: Cal.addDays(150, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Глубокая работа",
                details: "Каждое утро — три часа без уведомлений и чужих голосов.",
                extra: "Телефон остаётся в другой комнате.",
                category: .rule,
                colorHex: swatch(3),
                start: Cal.addDays(-210, to: today),
                end: Cal.addDays(300, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Прочитать корпус",
                details: "Закрыть накопившийся список книг, по одной за две недели.",
                category: .task,
                colorHex: swatch(5),
                start: Cal.addDays(-158, to: today),
                end: Cal.addDays(-44, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Северный маршрут",
                details: "Пройти маршрут по озёрам, без связи, в августе.",
                category: .idea,
                colorHex: swatch(10),
                start: Cal.addDays(170, to: today),
                end: Cal.addDays(187, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Ритм недели",
                details: "Понедельник — планирование. Пятница — разбор и пустота.",
                category: .principle,
                colorHex: swatch(13),
                start: Cal.addDays(-390, to: today),
                end: Cal.addDays(420, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Архив голосовых заметок",
                details: "Разобрать и расшифровать записи за весну.",
                category: .note,
                colorHex: swatch(4),
                start: Cal.addDays(-72, to: today),
                end: Cal.addDays(-72, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Финансовая подушка",
                details: "Довести резерв до шести месяцев спокойствия.",
                category: .task,
                colorHex: swatch(6),
                start: Cal.addDays(-96, to: today),
                end: Cal.addDays(204, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Тишина до восхода",
                details: "Не открывать телефон до первого света.",
                category: .rule,
                colorHex: ParadigmPalette.milkWarm.hex,
                start: Cal.addDays(14, to: today),
                end: Cal.addDays(14, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Новая студия",
                details: "Найти помещение с северным светом и тихим двором.",
                category: .idea,
                colorHex: swatch(11),
                start: Cal.addDays(58, to: today),
                end: Cal.addDays(148, to: today),
                keepOnTimeline: true
            ),
            ParadigmTask(
                title: "Письмо себе через год",
                details: "Зафиксировать сегодняшнее состояние и ожидания.",
                category: .note,
                colorHex: swatch(12),
                start: Cal.addDays(356, to: today),
                end: Cal.addDays(356, to: today),
                keepOnTimeline: true
            ),
        ]
        save()
    }
}

extension JSONEncoder {
    static var paradigm: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

extension JSONDecoder {
    static var paradigm: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
