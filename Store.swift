import UIKit

struct Mission {
    let name: String
    let detail: String
    let seconds: Int
    let minutes: Int
    let colors: [UIColor]

    static let all = [
        Mission(name: "Spark", detail: "10 seconds, a quick test flight", seconds: 10, minutes: 1,
                colors: [UIColor(hex: 0xFFB36B), UIColor(hex: 0xFF4F8B)]),
        Mission(name: "Deep dive", detail: "25 minutes of one thing", seconds: 1500, minutes: 25,
                colors: [UIColor(hex: 0x5CF2D6), UIColor(hex: 0x3A7BFF)]),
        Mission(name: "Long haul", detail: "50 minutes, phone face down", seconds: 3000, minutes: 50,
                colors: [UIColor(hex: 0xC18CFF), UIColor(hex: 0x5B3DF5)])
    ]
}

struct Session: Codable {
    let mission: Int
    let date: Date
}

final class Store {
    static let shared = Store()
    private let key = "orbit.sessions"
    private(set) var sessions: [Session] = []

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([Session].self, from: data) {
            sessions = saved
        } else {
            // Sample history for the first launch: (mission, days ago)
            let sample = [(1, 6), (2, 5), (1, 4), (1, 3), (2, 2), (1, 1)]
            sessions = sample.map {
                Session(mission: $0.0, date: Date().addingTimeInterval(Double(-$0.1) * 86400))
            }
            save()
        }
    }

    func add(mission: Int) {
        sessions.append(Session(mission: mission, date: Date()))
        save()
    }

    var totalMinutes: Int { return sessions.reduce(0) { $0 + Mission.all[$1.mission].minutes } }

    /// Minutes per day, oldest first, ending today.
    var week: [(day: Date, minutes: Int)] {
        let cal = Calendar.current
        return (0..<7).reversed().map { ago in
            let day = cal.date(byAdding: .day, value: -ago, to: Date()) ?? Date()
            let total = sessions.filter { cal.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + Mission.all[$1.mission].minutes }
            return (day, total)
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
