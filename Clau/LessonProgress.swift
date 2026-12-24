import Foundation

/// Quines lliçons s'han acabat. Es desa a l'aparell i enlloc més.
final class LessonProgress: ObservableObject {
    @Published private(set) var done: Set<String>

    /// Les millors estrelles de cada pas (1 a 3), per «lliçó/instrument/pas». Només es guarda la millor.
    @Published private(set) var stars: [String: Int]

    private let key = "lessons.done"
    private let starsKey = "lessons.stars"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        done = Set(defaults.stringArray(forKey: key) ?? [])
        stars = defaults.dictionary(forKey: starsKey) as? [String: Int] ?? [:]
    }

    private static func starKey(_ lesson: Lesson, _ instrument: Instrument, _ step: Int) -> String {
        "\(lesson.id)/\(instrument.rawValue)/\(step)"
    }

    /// Desa les estrelles d'un pas, si són més que les que ja tenia.
    func record(_ lesson: Lesson, _ instrument: Instrument, step: Int, stars earned: Int) {
        let key = Self.starKey(lesson, instrument, step)
        guard earned > stars[key] ?? 0 else { return }
        stars[key] = earned
        defaults.set(stars, forKey: starsKey)
    }

    /// Les millors estrelles d'un pas (0 si encara no s'ha fet).
    func stars(_ lesson: Lesson, _ instrument: Instrument, step: Int) -> Int {
        stars[Self.starKey(lesson, instrument, step)] ?? 0
    }

    /// Les estrelles de tota la lliçó, i les que s'hi poden guanyar: 3 per cada pas de tocar.
    func stars(_ lesson: Lesson, _ instrument: Instrument) -> (got: Int, max: Int) {
        let steps = lesson.steps(for: instrument)
        let scored = steps.indices.filter { steps[$0].scored }
        return (scored.reduce(0) { $0 + stars(lesson, instrument, step: $1) }, 3 * scored.count)
    }

    func isDone(_ lesson: Lesson) -> Bool { done.contains(lesson.id) }

    func complete(_ lesson: Lesson) {
        guard !done.contains(lesson.id) else { return }
        done.insert(lesson.id)
        defaults.set(Array(done).sorted(), forKey: key)
    }

    /// La primera lliçó que encara no s'ha fet.
    var next: Lesson? { Course.allLessons.first { !done.contains($0.id) } }

    func reset() {
        done = []
        stars = [:]
        defaults.removeObject(forKey: key)
        defaults.removeObject(forKey: starsKey)
    }
}
