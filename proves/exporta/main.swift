import Foundation

// Treu el curs sencer (Course.swift) a un fitxer JSON per a l'app d'Android, perquè les dues apps facin servir
// exactament les mateixes lliçons. Ús: proves/exporta.sh (escriu android/app/src/main/assets/curs.json).

func tone(_ t: Tone) -> [String: Any] {
    var d: [String: Any] = ["m": t.midi, "b": t.beats]
    if t.rest { d["r"] = true }
    if let hold = t.hold { d["h"] = hold }
    if let also = t.also { d["a"] = also }
    if let alsoHold = t.alsoHold { d["ah"] = alsoHold }
    if !t.chord.isEmpty { d["c"] = t.chord }
    if t.flat { d["f"] = true }
    return d
}

func score(_ s: Score) -> [String: Any] {
    var d: [String: Any] = [
        "tones": s.tones.map(tone), "clef": s.clef, "names": s.names, "counts": s.counts, "numbered": s.numbered,
        "bars": s.bars, "bass": s.bass, "ends": s.ends, "repeats": s.repeats, "grand": s.grand, "meter": s.meter,
    ]
    if let rowBeats = s.rowBeats { d["rowBeats"] = rowBeats }
    return d
}

func keyboard(_ k: Keyboard) -> [String: Any] {
    var d: [String: Any] = ["low": k.low, "high": k.high]
    if !k.marked.isEmpty { d["marked"] = k.marked }
    if !k.names.isEmpty { d["names"] = Dictionary(uniqueKeysWithValues: k.names.map { (String($0.key), $0.value) }) }
    if !k.fingers.isEmpty { d["fingers"] = Dictionary(uniqueKeysWithValues: k.fingers.map { (String($0.key), $0.value) }) }
    if !k.flats.isEmpty { d["flats"] = k.flats.sorted() }
    if let s = k.score { d["score"] = score(s) }
    return d
}

func accept(_ a: Accept) -> [String: Any] {
    switch a {
    case .any: return ["kind": "any"]
    case .named(let pc): return ["kind": "named", "value": pc]
    case .exact(let m): return ["kind": "exact", "value": m]
    }
}

func step(_ s: Step) -> [String: Any] {
    switch s {
    case .look(let text, let picture):
        var d: [String: Any] = ["type": "look", "text": text]
        switch picture {
        case .symbol(let name): d["symbol"] = name
        case .keyboard(let k): d["keyboard"] = keyboard(k)
        case .staff(let sc): d["staff"] = score(sc)
        }
        return d
    case .listen(let text, let tones, let bpm, let k, let pulse):
        return ["type": "listen", "text": text, "tones": tones.map(tone), "bpm": bpm, "keyboard": keyboard(k), "pulse": pulse]
    case .play(let text, let goals, let rounds, let k, let distinct):
        let gs: [[String: Any]] = goals.map { g in
            var d: [String: Any] = ["accept": accept(g.accept), "label": g.label]
            if let key = g.key { d["key"] = key }
            return d
        }
        return ["type": "play", "text": text, "goals": gs, "rounds": rounds, "keyboard": keyboard(k), "distinct": distinct]
    case .rhythm(let text, let tones, let bpm, let rounds, let k):
        return ["type": "rhythm", "text": text, "tones": tones.map(tone), "bpm": bpm, "rounds": rounds, "keyboard": keyboard(k)]
    }
}

func lesson(_ l: Lesson) -> [String: Any] {
    var d: [String: Any] = ["id": l.id, "number": l.number, "title": l.title, "summary": l.summary, "minutes": l.minutes,
                            "effort": l.effort.rawValue, "goal": l.goal, "paths": l.paths.map(\.name), "steps": l.steps.map(step), "isPiece": l.isPiece]
    if let screen = l.screenSteps { d["screenSteps"] = screen.map(step) }
    return d
}

let course: [String: Any] = [
    "stages": Course.stages.map { ["id": $0.id, "title": $0.title, "summary": $0.summary, "lessons": $0.lessons.map(lesson)] },
    "levels": Course.levels.map { ["number": $0.number, "title": $0.title, "summary": $0.summary,
                                   "first": $0.stages.lowerBound, "last": $0.stages.upperBound] },
]

let data = try JSONSerialization.data(withJSONObject: course, options: [.sortedKeys])
let path = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "curs.json"
try data.write(to: URL(fileURLWithPath: path))
print("\(Course.allLessons.count) lliçons → \(path) (\(data.count / 1024) KB)")
