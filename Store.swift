import UIKit

struct Mission {
    let name: String
    let detail: String
    let seconds: Int
    let colors: [UIColor]

    static let all = [
        Mission(name: "Искра", detail: "10 секунд, пробный полёт", seconds: 10,
                colors: [UIColor(hex: 0xFFFFFF), UIColor(hex: 0x9A9A9A)]),
        Mission(name: "Погружение", detail: "25 минут на одно дело", seconds: 1500,
                colors: [UIColor(hex: 0xF2F2F2), UIColor(hex: 0x6E6E6E)]),
        Mission(name: "Дальний рейс", detail: "50 минут без телефона", seconds: 3000,
                colors: [UIColor(hex: 0xDADADA), UIColor(hex: 0x555555)])
    ]
}

struct Session: Codable {
    let mission: Int
    let date: Date
}

final class Store {
    static let shared = Store()
    private let key = "orbit.v2.sessions"
    private(set) var sessions: [Session] = []

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([Session].self, from: data) {
            sessions = saved
        } else {
        }
    }

    func add(mission: Int) {
        sessions.append(Session(mission: mission, date: Date()))
        save()
    }

    var totalSeconds: Int { return sessions.reduce(0) { $0 + Mission.all[$1.mission].seconds } }

    /// Seconds per day, oldest first, ending today.
    var week: [(day: Date, seconds: Int)] {
        let cal = Calendar.current
        return (0..<7).reversed().map { ago in
            let day = cal.date(byAdding: .day, value: -ago, to: Date()) ?? Date()
            let total = sessions.filter { cal.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + Mission.all[$1.mission].seconds }
            return (day, total)
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

extension Session {
    var seed: Int { return Int(date.timeIntervalSince1970) }
    var name: String {
        let names = ["Вега", "Орион", "Лира", "Кассини", "Селена", "Нокс", "Арго", "Тея"]
        return "\(names[seed / 7 % names.count])-\(100 + seed % 900)"
    }
    var kind: String { return ["Каменная планета", "Газовый гигант", "Планета с кольцами"][seed % 3] }
}

extension Store {
    var streak: Int {
        let cal = Calendar.current
        let days = Set(sessions.map { cal.startOfDay(for: $0.date) })
        var day = cal.startOfDay(for: Date())
        if !days.contains(day) { day = cal.date(byAdding: .day, value: -1, to: day) ?? day }
        var count = 0
        while days.contains(day) {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }
    var rank: String {
        switch totalSeconds / 60 {
        case ..<25: return "Кадет"
        case ..<150: return "Пилот"
        case ..<500: return "Капитан"
        default: return "Командор"
        }
    }
}

/// Exact focused time, never rounded up.
func durationText(_ seconds: Int) -> String {
    if seconds == 0 { return "0 мин" }
    if seconds < 60 { return "\(seconds) сек" }
    let rest = seconds % 60
    return rest == 0 ? "\(seconds / 60) мин" : "\(seconds / 60) мин \(rest) сек"
}
